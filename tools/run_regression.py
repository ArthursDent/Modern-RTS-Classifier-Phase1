"""Headless Godot test runner.

    python tools/run_regression.py                 # every tests/test_*.gd and tests/test_*.py
    python tools/run_regression.py --smoke         # quick set for shared-rule changes
    python tools/run_regression.py test_world_save test_forces

Logs and results.json go to outputs/regression/<full|smoke|selected>/.
Set the GODOT environment variable to use another Godot executable.
"""
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path
import argparse, json, os, subprocess, sys, time

ROOT = Path(__file__).resolve().parents[1]
GODOT = os.environ.get('GODOT') or str(Path(os.environ.get('LOCALAPPDATA', ''))
    / 'Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe')

SMOKE = '''
    balance_sheet commander_parity commander_replay
    defense drones economy forces fuel mining movement population trade
    world_combat world_economy world_orders world_save world_selection
    world_two_site_capture world_two_site_map world_two_site_unlocks
'''.split()

parser = argparse.ArgumentParser()
parser.add_argument('suites', nargs='*', help='suite names, e.g. test_world_save')
parser.add_argument('--smoke', action='store_true')
parser.add_argument('--workers', type=int, default=max(1, (os.cpu_count() or 2) // 2 - 1),
    help='parallel suites (default: about physical cores minus one)')
# The slowest passing suites took about 300 s with three running at once.
parser.add_argument('--timeout', type=int, default=600, help='seconds per suite')
parser.add_argument('--list', action='store_true', help='show the selection and exit')
args = parser.parse_args()
if args.smoke and args.suites:
    parser.error('use --smoke or suite names, not both')

available = {p.stem: p for suffix in ('gd', 'py') for p in (ROOT / 'tests').glob('test_*.' + suffix)}
wanted = ['test_' + s for s in SMOKE] if args.smoke else args.suites or sorted(available)
missing = [s for s in wanted if s not in available]
if missing:
    parser.error('no such suite: ' + ', '.join(missing))
if args.list:
    print('\n'.join(wanted))
    print(f'{len(wanted)} suites, {args.workers} workers, {args.timeout}s timeout')
    sys.exit(0)

OUT = ROOT / 'outputs/regression' / ('smoke' if args.smoke else 'selected' if args.suites else 'full')
OUT.mkdir(parents=True, exist_ok=True)
started = time.time()


def run(suite):
    # A separate APPDATA per suite keeps save files from colliding.
    profile = OUT / 'profiles' / suite
    profile.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ, APPDATA=str(profile))
    log = OUT / (suite + '.log')
    begin = time.time()
    timed_out = False
    python = available[suite].suffix == '.py'
    command = ([sys.executable, '-B', str(available[suite])] if python
        else [GODOT, '--headless', '--path', str(ROOT), '--script', f'res://tests/{suite}.gd'])
    with log.open('w', encoding='utf-8') as stream:
        process = subprocess.Popen(command,
            cwd=ROOT, env=env, stdout=stream, stderr=subprocess.STDOUT)
        while process.poll() is None:
            time.sleep(0.25)
            content = log.read_text(encoding='utf-8', errors='replace')
            timed_out = time.time() - begin > args.timeout
            if timed_out or 'SCRIPT ERROR:' in content or 'Parse Error:' in content:
                # The console exe starts a child Godot process; kill both.
                if os.name == 'nt':
                    subprocess.run(['taskkill', '/T', '/F', '/PID', str(process.pid)], capture_output=True)
                else:
                    process.kill()
                break
        code = process.wait(timeout=15)
    content = log.read_text(encoding='utf-8', errors='replace')
    # unittest reports through its exit code; Godot suites must also print PASS.
    passed = code == 0 and not timed_out and (python or (
        any(line.startswith('PASS') for line in content.splitlines())
        and not any(s in content for s in ['SCRIPT ERROR:', 'Parse Error:', 'FAIL:'])))
    return dict(suite=suite, passed=passed, exit_code=code, timed_out=timed_out,
        seconds=round(time.time() - begin, 2), log=str(log.relative_to(ROOT)))


results = []
print(f'Running {len(wanted)} suites, {args.workers} at a time', flush=True)
with ThreadPoolExecutor(max_workers=args.workers) as pool:
    for future in as_completed([pool.submit(run, s) for s in wanted]):
        result = future.result()
        results.append(result)
        report = dict(total=len(wanted), completed=len(results), passed=sum(r['passed'] for r in results),
            elapsed_seconds=round(time.time() - started, 1), results=sorted(results, key=lambda r: r['suite']))
        (OUT / 'results.json').write_text(json.dumps(report, indent=2))
        status = 'PASS' if result['passed'] else 'TIMEOUT' if result['timed_out'] else 'FAIL'
        print(f"{status} {result['suite']} ({result['seconds']}s) [{len(results)}/{len(wanted)}]", flush=True)
failed = sorted(r['suite'] for r in results if not r['passed'])
print(f'{len(results) - len(failed)}/{len(results)} passed in {time.time() - started:.0f}s')
if failed:
    print('Failed: ' + ' '.join(failed))
sys.exit(1 if failed else 0)
