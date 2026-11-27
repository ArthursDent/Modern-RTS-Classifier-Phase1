"""Reruns preserve damaged research recordings and skip healthy matches."""
import importlib.util
import json
from pathlib import Path
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location("experiment", Path(__file__).resolve().parents[1] / "tools/experiments/run_experiment.py")
runner = importlib.util.module_from_spec(spec)
spec.loader.exec_module(runner)


class ResumeTests(unittest.TestCase):
    def test_prompt_rules_use_exact_overridden_duration(self):
        self.assertIn("after 20 seconds", runner.rules_text({"time_limit_s":20,"decision_interval_s":10}, "blue"))

    def test_collection_fingerprint_changes_with_source_and_preserves_plan(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root/"campaign").mkdir()
            script = root/"campaign/rules.gd"
            script.write_text("first rules")
            plan = {"mission": "same mission"}
            with patch.object(runner, "ROOT", root):
                before = runner.collection_manifest(plan, "test-revision")
                script.write_text("changed rules")
                after = runner.collection_manifest(plan, "test-revision")
            self.assertEqual(before["plan"], plan)
            self.assertNotEqual(before["sha256"], after["sha256"])
            self.assertIn("campaign/rules.gd", before["source_sha256"])

    PLAN = {"name": "sample", "models": ["test/model"], "conditions": ["advanced"],
            "model_sides": ["blue", "red"], "repetitions": 1, "seed_base": 100,
            "time_limit_s": 1500, "decision_interval_s": 10, "mission": "test",
            "opponent": {"personality": "aggressive"}, "pilot": {"condition": "advanced", "model_side": "blue", "time_limit_s": 450},
            "budget": {"request_timeout_s": {"test/model": 100}}}

    def run_main(self, root, flags, execute):
        plan_path = root / "plan.json"
        plan_path.write_text(json.dumps(self.PLAN))
        with patch.object(runner, "ROOT", root), patch.object(runner, "godot_path", return_value="godot"), \
             patch.object(runner, "git_revision", return_value="test"), \
             patch.object(runner, "start_helpers", return_value=({"test/model": {"port": 8771, "info": {}}}, [])), \
             patch.object(runner.subprocess, "run", side_effect=execute) as run, \
             patch.object(runner.sys, "argv", ["runner", str(plan_path)] + flags):
            runner.main()
        return run

    def check_rerun(self, flag, prefix, results_name):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            runs = runner.runs_of(self.PLAN)
            if flag == "--pilot":
                runs = [r for r in runs if r["model_side"] == "blue"]
            rows = [dict(run, match_id=prefix + run["match_id"], result="timeout", decisions={"blue": 10, "red": 10},
                         model_errors=8 if run["model_side"] == "blue" else 0) for run in runs]
            results = root / results_name
            original = "".join(json.dumps(row) + "\n" for row in rows)
            results.write_text(original)
            recording = root / "data/matches" / (prefix + runs[0]["match_id"])
            recording.mkdir(parents=True)
            (recording / "decisions.jsonl").write_text("original\n")
            def execute(*args, **kwargs):
                (recording / "decisions.jsonl").write_text("replacement\n")
                return SimpleNamespace(stdout='RESULT_JSON {"result":"timeout","model_errors":0}\n', stderr="", returncode=0)
            run = self.run_main(root, [flag, "--rerun-errors-over", "0.2"], execute)
            self.assertEqual(run.call_count, 1)
            archived = next((root / "reruns").iterdir())
            self.assertEqual((archived / results_name).read_text(), original)
            self.assertEqual((archived / (prefix + runs[0]["match_id"]) / "decisions.jsonl").read_text(), "original\n")
            self.assertEqual(len(results.read_text().splitlines()), len(rows) + 1)

    def test_rerun_archives_originals_and_appends_replacement(self):
        self.check_rerun("--paid", "", "results.jsonl")

    def test_rerun_finds_prefixed_pilot_matches(self):
        self.check_rerun("--pilot", "pilot-", "pilot-results.jsonl")

    def test_half_written_row_is_rerun_and_does_not_swallow_the_next(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            results = root / "dry-run-results.jsonl"
            results.write_text('{"match_id": "dry-sa')
            execute = lambda *a, **k: SimpleNamespace(stdout='RESULT_JSON {"result":"timeout"}\n', stderr="", returncode=0)
            self.run_main(root, ["--dry-run", "--limit", "1"], execute)
            self.assertEqual(json.loads(results.read_text().splitlines()[1])["result"], "timeout")

    def test_arguments_that_would_mislabel_or_run_everything_are_refused(self):
        for flags in (["--paid", "--time-limit", "120"], ["--dry-run", "--limit", "0"]):
            with tempfile.TemporaryDirectory() as directory, patch.object(runner.sys, "stderr"):
                with self.assertRaises(SystemExit):
                    self.run_main(Path(directory), flags, None)

    def test_another_helper_is_refused(self):
        good = {"backend": "openrouter", "model": "test/model", "budget": {"limit": 3.0}}
        runner.check_helper(good, "test/model", True, 3)
        for wrong in ({**good, "model": "test/other"}, {**good, "backend": "mock"}, {**good, "budget": {"limit": 9.0}}):
            with self.assertRaises(SystemExit):
                runner.check_helper(wrong, "test/model", True, 3)

    def test_busy_port_starts_nothing(self):
        with runner.socket.socket() as other, tempfile.TemporaryDirectory() as directory:
            other.bind(("127.0.0.1", 0))
            other.listen()
            plan = {"models": ["test/model"], "helper_port_base": other.getsockname()[1]}
            with patch.object(runner.subprocess, "Popen") as popen, self.assertRaises(SystemExit):
                runner.start_helpers(plan, Path(directory), False)
            popen.assert_not_called()

    def test_hung_match_is_stopped_and_recorded_for_retry(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            seen = {}
            def execute(command, **kwargs):
                seen["timeout"] = kwargs.get("timeout")
                seen["config"] = json.loads(Path(command[-1]).read_text())
                raise runner.subprocess.TimeoutExpired(command, kwargs.get("timeout"))
            self.run_main(root, ["--dry-run", "--limit", "1"], execute)
            # The game waits out two 100 s requests plus their rate-limit waits; the match timeout covers every decision.
            self.assertEqual(seen["config"]["timeout_ms"], 235000)
            self.assertGreaterEqual(seen["timeout"], 150 * 235)
            row = json.loads((root / "dry-run-results.jsonl").read_text().splitlines()[0])
            self.assertIn("match stopped", row["error"])
            self.assertNotIn("result", row)


if __name__ == "__main__":
    unittest.main()
