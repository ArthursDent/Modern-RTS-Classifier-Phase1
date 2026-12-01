"""Gate 2: one plan-driven model runner over Original, Two-site and Fronts.

A plan lists maps x models x model sides x opponents x difficulties x starts (see plan-example.json). Fronts cells
use tools/fronts_pilot; Original/Two-site cells use tools/model_runner/match.gd. Dry-run only here: free mock helpers.
  python tools/model_runner/run.py plan.json --list
  python tools/model_runner/run.py plan.json --dry-run [--limit N]
"""
import argparse, hashlib, itertools, json, os, subprocess, sys, time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tools/experiments'))
import run_experiment as exp
sys.path.insert(0, str(ROOT / 'tools/fronts_pilot'))
import run as fronts  # RULES, inspect_recording for Fronts recordings


def fingerprint(plan):
    """Collection manifest plus the sources this runner and its map adapters run from."""
    frozen = exp.collection_manifest(plan, exp.git_revision())
    for folder in ['world', 'tools/fronts_pilot', 'tools/model_runner', 'tools/strategy_maps', 'tools/two_site_review']:
        for path in (ROOT / folder).rglob('*'):
            if path.suffix in ['.gd', '.py', '.tscn', '.json']:
                frozen['source_sha256'][path.relative_to(ROOT).as_posix()] = hashlib.sha256(path.read_bytes()).hexdigest()
    frozen.pop('sha256')
    frozen['sha256'] = hashlib.sha256(json.dumps(frozen, sort_keys=True).encode()).hexdigest()
    return frozen


def inspect(cell, row):
    """Recording provenance: manifest matches the cell, model decisions are 10 s apart and match the result."""
    folder = ROOT / 'data/matches' / cell['match_id']
    manifest = json.loads((folder / 'manifest.json').read_text(encoding='utf-8'))
    for key, want in [('model_side', cell['model_side']), ('opponent', cell['opponent']), ('start_preset', cell['start'])]:
        if manifest.get(key) != want:
            raise ValueError('manifest %s is %r, expected %r' % (key, manifest.get(key), want))
    if manifest['collection']['sha256'] != row['collection_sha256']:
        raise ValueError('manifest collection fingerprint differs from the frozen one')
    if cell['map'] == 'fronts':
        return fronts.inspect_recording(folder, row)
    rows = [json.loads(l) for l in (folder / 'decisions.jsonl').read_text(encoding='utf-8').splitlines()]
    mine = [r for r in rows if r.get('side') == cell['model_side']]
    if len(mine) != row['decisions'][cell['model_side']] or not mine:
        raise ValueError('model decision count does not match the result')
    times = [r['context']['time'] for r in mine]
    if any(abs(b - a - 10) > 0.06 for a, b in zip(times, times[1:])):
        raise ValueError('model cadence is not 10 simulated seconds')
    if any(r['observation']['side'] != cell['model_side'] for r in mine):
        raise ValueError('model observation has the wrong faction')
    return dict(model_decisions=len(mine))


def cells(plan):
    lineup = json.loads((Path(__file__).parent / 'lineup.json').read_text(encoding='utf-8'))['models']
    unknown = [m for m in plan['models'] if m not in lineup and not m.startswith('scripted:')]
    if unknown:
        raise SystemExit('Models missing from tools/model_runner/lineup.json: %s' % unknown)
    keys = ['map', 'model', 'model_side', 'opponent', 'difficulty', 'start']
    plural = dict(map='maps', model='models', model_side='model_sides', opponent='opponents', difficulty='difficulties', start='starts')
    for values in itertools.product(*[plan[plural[k]] for k in keys]):
        cell = dict(zip(keys, values))
        if cell['map'] == 'fronts' and cell['model_side'] != 'blue':
            continue  # The Fronts model path is Blue-only today (tools/fronts_pilot/match.gd).
        if cell['map'] == 'fronts' and cell['model'].startswith('scripted:'):
            continue  # fronts_pilot/match.gd only takes a helper-backed model.
        cell['match_id'] = '-'.join([plan['name'], cell['map'], exp.short(cell['model']).replace(':', '-'), cell['model_side'],
                                     cell['opponent'], cell['difficulty'], cell['start']])
        yield cell


def play(plan, cell, helpers, folder, frozen):
    recording = ROOT / 'data/matches' / cell['match_id']
    if recording.exists():
        raise SystemExit('Refusing to overwrite recording %s' % recording)
    seconds = plan['time_limit_s']
    config = dict(cell, port=helpers.get(cell['model'], {}).get('port', 0), seed=plan.get('seed', 2711), time_limit_s=seconds, seconds=seconds,
                  mission=plan['mission'], rules=exp.rules_text(plan, cell['model_side']), timeout_ms=395000, collection=frozen)
    env = dict(os.environ)
    if cell['map'] == 'fronts':
        config.update(opponent_difficulty=cell['difficulty'],
                      mission='Command Blue to capture both enemy outposts while defending your own.',
                      rules=fronts.RULES.replace('300 simulated seconds', '%g simulated seconds' % seconds))
    path = folder / 'configs' / (cell['match_id'] + '.json')
    path.parent.mkdir(exist_ok=True)
    path.write_text(json.dumps(config, indent=2), encoding='utf-8')
    if cell['map'] == 'fronts':
        env['FRONTS_PILOT_CONFIG'] = str(path)
        command = ['--script', 'res://tools/fronts_pilot/match.gd']
    else:
        command = ['--script', 'res://tools/model_runner/match.gd', '--', '--config', str(path)]
    if fingerprint(plan)['sha256'] != frozen['sha256']:
        raise SystemExit('Sources changed before match launch')
    done = subprocess.run([exp.godot_path(), '--headless', '--path', str(ROOT)] + command, cwd=ROOT, env=env, capture_output=True,
                          text=True, encoding='utf-8', errors='replace', timeout=1800 + 4 * seconds)
    row = next((json.loads(l.split(' ', 1)[1]) for l in done.stdout.splitlines() if l.startswith('RESULT_JSON ')),
               dict(error='no result (exit %d): %s' % (done.returncode, (done.stderr or done.stdout)[-300:])))
    row = dict(cell, **row, collection_sha256=frozen['sha256'])
    if 'error' not in row:
        try:
            row['execution'] = inspect(cell, row)
            if fingerprint(plan)['sha256'] != frozen['sha256']:
                raise ValueError('Sources changed during match')
        except (OSError, ValueError, KeyError) as error:
            row['recording_error'] = str(error)
    row['match_id'] = cell['match_id']
    return row


def main():
    parser = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    parser.add_argument('plan')
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument('--list', action='store_true')
    mode.add_argument('--dry-run', action='store_true')
    parser.add_argument('--limit', type=int)
    parser.add_argument('--time-limit', type=float)
    args = parser.parse_args()
    plan_path = Path(args.plan).resolve()
    plan = json.loads(plan_path.read_text(encoding='utf-8'))
    todo = list(cells(plan))[:args.limit]
    if args.list:
        print('\n'.join(c['match_id'] for c in todo), '\n%d cells' % len(todo), sep='')
        return 0
    if args.time_limit:
        plan['time_limit_s'] = args.time_limit
    folder = plan_path.parent / ('dry-' + str(time.time_ns()))
    folder.mkdir()
    live = dict(plan, models=[m for m in plan['models'] if not m.startswith('scripted:')])
    helpers, processes = exp.start_helpers(live, folder, False) if live['models'] else ({}, [])
    frozen = fingerprint(plan)
    (folder / 'collection.json').write_text(json.dumps(frozen, indent=2), encoding='utf-8')
    failed = 0
    try:
        for cell in todo:
            row = play(plan, cell, helpers, folder, frozen)
            failed += 'error' in row or 'recording_error' in row
            with open(folder / 'results.jsonl', 'a', encoding='utf-8') as out:
                out.write(json.dumps(row) + '\n')
            print(row['match_id'], row.get('result', row.get('error')), row.get('recording_error', 'recording ok'), 'decisions', row.get('decisions'), flush=True)
    finally:
        for process in processes:
            process.terminate()
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
