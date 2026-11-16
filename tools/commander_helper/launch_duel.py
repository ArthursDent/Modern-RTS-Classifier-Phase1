"""Launch a visible, zero-cost two-mock spectator game. Never uses API keys.

Real-model helpers can later be started separately and selected through
Godot's --model-duel --blue-port=... --red-port=... arguments.
"""
import argparse
import json
import os
from pathlib import Path
import shutil
import socket
import subprocess
import sys
import time
import urllib.request

ROOT = Path(__file__).resolve().parents[2]


def find_godot():
    found = shutil.which("godot.exe")
    if found:
        return found
    packages = Path(os.environ["LOCALAPPDATA"]) / "Microsoft/WinGet/Packages"
    candidates = sorted(packages.glob("GodotEngine.GodotEngine_*/Godot*_win64.exe"))
    if not candidates:
        raise RuntimeError("Godot not found; open project.godot with Godot 4.7.2.")
    return str(candidates[-1])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--smoke-test", action="store_true", help="check the visible launcher, then close after 240 frames")
    args = parser.parse_args()
    godot = find_godot()
    ports = {"blue": 8766, "red": 8765}
    # Fail before launching anything if another helper owns either port.
    for port in ports.values():
        with socket.socket() as probe:
            probe.bind(("127.0.0.1", port))
    processes = []
    logs = []
    (ROOT / "outputs").mkdir(exist_ok=True)
    try:
        for side, port in ports.items():
            log = (ROOT / "outputs" / ("duel-%s-helper.log" % side)).open("w", encoding="utf-8")
            logs.append(log)
            process = subprocess.Popen(
                [sys.executable, str(Path(__file__).with_name("helper.py")), "--backend", "mock",
                 "--port", str(port), "--mock-delay", "0.4", "--mock-name", side + "-mock"],
                cwd=ROOT, stdout=log, stderr=subprocess.STDOUT,
                creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
            processes.append(process)
            deadline = time.monotonic() + 10
            while True:
                if process.poll() is not None:
                    raise RuntimeError("%s helper exited; see outputs/duel-%s-helper.log" % (side, side))
                try:
                    with urllib.request.urlopen("http://127.0.0.1:%d/info" % port, timeout=0.5) as response:
                        info = json.load(response)
                    if info.get("backend") != "mock" or info.get("model") != side + "-mock":
                        raise RuntimeError("Unexpected helper identity; refusing to launch")
                    break
                except OSError:
                    if time.monotonic() >= deadline:
                        raise RuntimeError("Timed out waiting for %s mock helper" % side)
                    time.sleep(0.05)
        print("Watching BLUE mock versus RED mock. No model calls or charges.")
        print("Space pauses; WASD / middle drag / wheel move the camera. Close the game to stop helpers.")
        command = [godot, "--path", str(ROOT)]
        game_log = ROOT / "outputs/duel-launcher.log"
        if args.smoke_test:
            command += ["--quit-after", "240", "--log-file", str(game_log)]
        command += ["--", "--model-duel", "--blue-port=8766", "--red-port=8765"]
        result = subprocess.call(command, cwd=ROOT)
        if args.smoke_test and result == 0:
            text = game_log.read_text(encoding="utf-8")
            if "SCRIPT ERROR:" in text or "ERROR:" in text:
                raise RuntimeError("Game reported an error; see outputs/duel-launcher.log")
            for side in ports:
                text = (ROOT / "outputs" / ("duel-%s-helper.log" % side)).read_text(encoding="utf-8")
                if " orders " not in text:
                    raise RuntimeError("%s helper did not complete a decision" % side)
            print("PASS: visible launcher started both mocks and both completed decisions; zero paid calls")
        return result
    finally:
        for process in processes:
            if process.poll() is None:
                process.terminate()
                try:
                    process.wait(timeout=3)
                except subprocess.TimeoutExpired:
                    process.kill()
                    process.wait()
        for log in logs:
            log.close()


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (OSError, RuntimeError) as error:
        print("Cannot start model duel: %s" % error, file=sys.stderr)
        sys.exit(1)
