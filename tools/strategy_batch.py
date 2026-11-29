"""Free six-strategy scripted batches on Original, Two-site and Fronts.

python tools/strategy_batch.py --maps original two_site --out outputs/strategy-batch/prepared --resume
python tools/strategy_batch.py --maps original two_site fronts --mirrors-only --limit 120 --jobs 3 --out outputs/strategy-batch/smoke
"""
from concurrent.futures import ThreadPoolExecutor, as_completed
from pathlib import Path
import argparse
import hashlib
import json
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
from run_regression import GODOT, _has_fatal_marker, _terminate_tree

STRATEGIES = ['infantry_rush', 'armor', 'air', 'helicopter_flank', 'turtle', 'drone_raid']
MAPS = ['original', 'two_site', 'fronts']


def fingerprint():
    paths = [ROOT / 'balance/RTS Buildout.xlsx', Path(__file__).resolve(), ROOT / 'tools/fronts_match.gd']
    for folder in ['campaign', 'shared', 'world', 'simulation', 'tools/strategy_maps', 'tools/two_site_review']:
        paths.extend(p for p in (ROOT / folder).rglob('*') if p.suffix in ['.gd', '.tscn', '.json'])
    return {p.relative_to(ROOT).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(set(paths))}


def run_match(map_name, red, blue, limit, seed, folder, resume, wall_timeout):
    stem = f'{map_name}-{red}-vs-{blue}'
    out, log = folder / (stem + '.json'), folder / (stem + '.log')
    if resume and out.exists() and log.exists():
        try:
            row = json.loads(out.read_text(encoding='utf-8'))
        except (OSError, ValueError):
            row = {}
        if row.get('result') in ['red', 'blue', 'time_limit', 'draw'] and not _has_fatal_marker(log.read_text(encoding='utf-8', errors='replace')):
            return row
    script = 'tools/fronts_match.gd' if map_name == 'fronts' else 'tools/strategy_maps/match.gd'
    command = [GODOT, '--headless', '--path', str(ROOT), '--script', 'res://' + script, '--',
               f'map={map_name}', f'red={red}', f'blue={blue}', f'seed={seed}', f'limit={limit}',
               f'out={out.as_posix()}', f'id={folder.name}-{stem}', 'progress=120']
    out.unlink(missing_ok=True)
    started = time.monotonic()
    error = ''
    with log.open('w', encoding='utf-8') as handle:
        process = subprocess.Popen(command, stdout=handle, stderr=subprocess.STDOUT, cwd=ROOT)
        try:
            while process.poll() is None:
                time.sleep(0.25)
                if _has_fatal_marker(log.read_text(encoding='utf-8', errors='replace')):
                    error = 'Godot script error'
                    break
                if time.monotonic() - started > wall_timeout:
                    error = 'Wall timeout'
                    break
        finally:
            if process.poll() is None:
                _terminate_tree(process)
            process.wait(timeout=15)
    if error or process.returncode or not out.exists():
        row = dict(map=map_name, red=red, blue=blue, seed=seed, limit=limit, result='error',
                   error=error or f'Exit {process.returncode}; completed result {out.exists()}')
    else:
        row = json.loads(out.read_text(encoding='utf-8'))
        row.update(map=map_name, seed=seed)
        if _has_fatal_marker(log.read_text(encoding='utf-8', errors='replace')):
            row.update(result='error', error='Godot script error')
    row['wall_seconds'] = round(time.monotonic() - started, 2)
    out.write_text(json.dumps(row, indent=2) + '\n', encoding='utf-8')
    return row


def summary(rows):
    lines = ['# Six-strategy map batches', '',
             'Targets: 30-70% non-mirror wins per strategy; fewer than 20% time limits. Each pairing is one observation.', '',
             '| Map | Complete | Red wins | Blue wins | Time limits | Errors |', '|---|---:|---:|---:|---:|---:|']
    for map_name in MAPS:
        group = [r for r in rows if r['map'] == map_name]
        if not group:
            continue
        counts = {key: sum(r['result'] == key for r in group) for key in ['red', 'blue', 'time_limit', 'error']}
        lines.append(f"| {map_name} | {len(group) - counts['error']} | {counts['red']} | {counts['blue']} | {counts['time_limit']} | {counts['error']} |")
    lines += ['', '| Map | Strategy | Non-mirror wins / games | Red wins / games | Blue wins / games | Rejected orders |',
              '|---|---|---:|---:|---:|---:|']
    for map_name in MAPS:
        for name in STRATEGIES:
            games = [(r, side) for r in rows if r['map'] == map_name and r['result'] != 'error'
                     for side in ['red', 'blue'] if r[side] == name]
            if not games:
                continue
            non_mirrors = [(r, side) for r, side in games if r['red'] != r['blue']]
            score = lambda cells: f"{sum(r['result'] == side for r, side in cells)}/{len(cells)}"
            rejected = sum(sum(r.get('rejected', {}).get(side, {}).values()) for r, side in games)
            lines.append(f"| {map_name} | {name} | {score(non_mirrors)} | {score([(r, s) for r, s in games if s == 'red'])} | {score([(r, s) for r, s in games if s == 'blue'])} | {rejected} |")
    lines += ['', 'Per-match JSON contains decisions, rejected-order reasons and resource/army timelines. ',
              'Original uses the matched accelerated fixture plus a connected oil chain on each side; Two-site uses ',
              'the opposing southern review fixture with equal Bulldozers. Fronts uses its existing world runner. ',
              'These results describe their declared batch starts, not ordinary new-game balance.']
    return '\n'.join(lines) + '\n'


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--maps', nargs='+', choices=MAPS, default=MAPS)
    parser.add_argument('--red', nargs='+', choices=STRATEGIES, default=STRATEGIES)
    parser.add_argument('--blue', nargs='+', choices=STRATEGIES, default=STRATEGIES)
    parser.add_argument('--mirrors-only', action='store_true')
    parser.add_argument('--limit', type=float, default=1800)
    parser.add_argument('--seed', type=int, default=1, help='Fronts currently supports its existing fixed seed 1 only')
    parser.add_argument('--jobs', type=int, default=3)
    parser.add_argument('--wall-timeout', type=float, default=3600)
    parser.add_argument('--out', required=True)
    parser.add_argument('--resume', action='store_true')
    args = parser.parse_args(argv)
    if min(args.limit, args.jobs, args.wall_timeout) <= 0 or ('fronts' in args.maps and args.seed != 1):
        parser.error('positive limits/jobs required; Fronts supports only seed 1')
    pairs = [(m, r, b) for m in args.maps for r in args.red for b in args.blue if not args.mirrors_only or r == b]
    if not pairs:
        parser.error('No matching strategy pairs selected')
    folder = Path(args.out).resolve()
    folder.mkdir(parents=True, exist_ok=True)
    manifest = dict(maps=args.maps, red=args.red, blue=args.blue, mirrors_only=args.mirrors_only,
                    limit=args.limit, seed=args.seed, source_sha256=fingerprint())
    manifest_path = folder / 'manifest.json'
    if manifest_path.exists():
        previous = json.loads(manifest_path.read_text(encoding='utf-8'))
        if not args.resume or previous != manifest:
            parser.error('Output already exists or sources/settings differ; choose a new folder or resume the unchanged batch')
    elif args.resume and list(folder.glob('*.json')):
        parser.error('Cannot resume results without a manifest')
    manifest_path.write_text(json.dumps(manifest, indent=2) + '\n', encoding='utf-8')
    rows = []
    print(f'{len(pairs)} scripted matches, {args.jobs} jobs -> {folder}', flush=True)
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        futures = [pool.submit(run_match, m, r, b, args.limit, args.seed, folder, args.resume, args.wall_timeout) for m, r, b in pairs]
        for future in as_completed(futures):
            row = future.result()
            rows.append(row)
            (folder / 'results.json').write_text(json.dumps(rows, indent=2) + '\n', encoding='utf-8')
            (folder / 'summary.md').write_text(summary(rows), encoding='utf-8')
            print(f"[{len(rows)}/{len(pairs)}] {row['map']} {row['red']} vs {row['blue']}: {row['result']}", flush=True)
    return int(any(r['result'] == 'error' for r in rows))


if __name__ == '__main__':
    sys.exit(main())
