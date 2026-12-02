"""Regression runner process-tree termination and error-detection tests."""
import ctypes
from ctypes import wintypes
import importlib.util
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import time
import unittest

ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location("run_regression", ROOT / "tools/run_regression.py")
runner = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(runner)


def _pid_running(pid):
    if os.name == "nt":
        k32 = ctypes.WinDLL("kernel32", use_last_error=True)
        k32.OpenProcess.argtypes = [wintypes.DWORD, wintypes.BOOL, wintypes.DWORD]
        k32.OpenProcess.restype = wintypes.HANDLE
        k32.GetExitCodeProcess.argtypes = [wintypes.HANDLE, ctypes.POINTER(wintypes.DWORD)]
        k32.GetExitCodeProcess.restype = wintypes.BOOL
        k32.CloseHandle.argtypes = [wintypes.HANDLE]
        handle = k32.OpenProcess(0x0400, False, pid)  # PROCESS_QUERY_INFORMATION
        if not handle:
            return False
        try:
            code = wintypes.DWORD()
            if not k32.GetExitCodeProcess(handle, ctypes.byref(code)):
                return False
            return code.value == 259  # STILL_ACTIVE
        finally:
            k32.CloseHandle(handle)
    try:
        os.kill(pid, 0)
        return True
    except OSError:
        return False


class RunRegressionTests(unittest.TestCase):
    def _run_temp_godot_script(self, script_name, source, timeout=15, fail_fast=False):
        with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
            tmp_dir = Path(tmp)
            tests_dir = tmp_dir / "tests"
            tests_dir.mkdir()
            # Minimal project.godot so Godot --headless --path <tmp> can run standalone scripts fast.
            (tmp_dir / "project.godot").write_text('config_version=5\n[application]\nconfig/name="RunnerTest"\n', encoding="utf-8")
            script = tests_dir / f"{script_name}.gd"
            script.write_text(source, encoding="utf-8")
            out_dir = tmp_dir / "out"
            out_dir.mkdir()
            result = runner.run_suite(script_name, script, out_dir, root=tmp_dir, timeout=timeout, fail_fast=fail_fast)
            log_text = (out_dir / f"{script_name}.log").read_text(encoding="utf-8", errors="replace")
            return result, log_text

    def test_passing_godot_suite(self):
        result, log_text = self._run_temp_godot_script(
            "test_tmp_pass",
            'extends SceneTree\nfunc _initialize():\n\tprint("PASS: ok")\n\tquit(0)\n',
        )
        self.assertTrue(result["passed"], log_text)
        self.assertFalse(result["timed_out"])
        self.assertFalse(result["aborted"])
        self.assertEqual(result["exit_code"], 0)

    def test_runtime_script_error_terminates_promptly_with_backtrace(self):
        t0 = time.monotonic()
        result, log_text = self._run_temp_godot_script(
            "test_tmp_runtime_err",
            'extends SceneTree\nfunc _initialize():\n\tcall_deferred("go")\nfunc go():\n\tvar arr := []\n\tprint(arr[0])\n\tquit(0)\n',
            timeout=20,
        )
        elapsed = time.monotonic() - t0
        self.assertFalse(result["passed"])
        self.assertTrue(result["aborted"], log_text)
        self.assertFalse(result["timed_out"])
        self.assertLess(elapsed, 8.0)
        self.assertIn("SCRIPT ERROR:", log_text)
        self.assertIn("GDScript backtrace", log_text)

    def test_assert_failure_terminates_promptly(self):
        result, log_text = self._run_temp_godot_script(
            "test_tmp_assert",
            'extends SceneTree\nfunc _initialize():\n\tcall_deferred("go")\nfunc go():\n\tassert(false, "boom")\n\tquit(0)\n',
            timeout=20,
        )
        self.assertFalse(result["passed"])
        self.assertTrue(result["aborted"], log_text)
        self.assertFalse(result["timed_out"])
        self.assertIn("Assertion failed", log_text)

    def test_parse_error_fails_without_hanging(self):
        result, log_text = self._run_temp_godot_script(
            "test_tmp_parse_err",
            'extends SceneTree\nfunc _initialize():\n\tvar x: int = "bad"\n\tquit(0)\n',
            timeout=20,
        )
        self.assertFalse(result["passed"])
        self.assertFalse(result["timed_out"])
        self.assertIn("Parse Error:", log_text)

    def test_timeout_kills_hung_godot_without_hanging(self):
        t0 = time.monotonic()
        result, log_text = self._run_temp_godot_script(
            "test_tmp_hang",
            'extends SceneTree\nfunc _initialize():\n\tprinterr("FAIL: hung after failure")\n',
            timeout=2,
        )
        elapsed = time.monotonic() - t0
        self.assertFalse(result["passed"])
        self.assertTrue(result["timed_out"])
        self.assertLess(elapsed, 8.0)
        self.assertIn("FAIL: hung after failure", log_text)

    def test_fail_fast_aborts_after_fail_line(self):
        t0 = time.monotonic()
        result, log_text = self._run_temp_godot_script(
            "test_tmp_fail_fast",
            'extends SceneTree\nfunc _initialize():\n\tprinterr("FAIL: stop early")\n',
            timeout=20,
            fail_fast=True,
        )
        elapsed = time.monotonic() - t0
        self.assertFalse(result["passed"])
        self.assertTrue(result["aborted"], log_text)
        self.assertFalse(result["timed_out"])
        self.assertLess(elapsed, 8.0)
        self.assertIn("FAIL: stop early", log_text)

    def test_grandchild_processes_are_terminated_on_script_error(self):
        with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as tmp:
            tmp_dir = Path(tmp)
            tests_dir = tmp_dir / "tests"
            tests_dir.mkdir()
            (tmp_dir / "project.godot").write_text('config_version=5\n[application]\nconfig/name="RunnerTest"\n', encoding="utf-8")
            pid_file = tmp_dir / "child.pid"
            child_script = tmp_dir / "sleep_child.py"
            child_script.write_text(
                f"import os, pathlib, time\npathlib.Path({str(pid_file)!r}).write_text(str(os.getpid()))\ntime.sleep(60)\n",
                encoding="utf-8",
            )
            gd = (
                "extends SceneTree\n"
                "func _initialize():\n"
                f'\tOS.create_process({sys.executable!r}, [{str(child_script)!r}])\n'
                '\tcall_deferred("crash")\n'
                "func crash():\n"
                "\tOS.delay_msec(400)\n"
                "\tvar arr := []\n"
                "\tprint(arr[0])\n"
            )
            script = tests_dir / "test_tmp_child.gd"
            script.write_text(gd, encoding="utf-8")
            out_dir = tmp_dir / "out"
            out_dir.mkdir()
            result = runner.run_suite("test_tmp_child", script, out_dir, root=tmp_dir, timeout=15)
            self.assertFalse(result["passed"])
            self.assertTrue(result["aborted"])
            self.assertTrue(pid_file.exists(), "Child process should have started before crash")
            child_pid = int(pid_file.read_text(encoding="utf-8").strip())
            time.sleep(0.2)
            self.assertFalse(_pid_running(child_pid), f"Grandchild PID {child_pid} should be dead")


if __name__ == "__main__":
    unittest.main()
