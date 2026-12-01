"""Validate all 4 starting points × 3 difficulties × 6 commanders × 3 maps (216 cells).

Usage:
  python tools/validate_starts.py --out outputs/strategy-batch/validate-starts-20261201 --limit 60 --jobs 5
  python tools/validate_starts.py --out outputs/strategy-batch/validate-starts-20261201 --analyze-only
"""
from collections import Counter, defaultdict
from pathlib import Path
import argparse
import json
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'tools'))
from strategy_batch import DIFFICULTIES, MAPS, STARTS, STRATEGIES, _match_stem

CUMULATIVE_GOLD = {'start_1': 0.0, 'start_2': 500.0, 'start_3': 1000.0, 'start_4': 2000.0}
CUMULATIVE_BUILDINGS = {
    'start_1': {},
    'start_2': {'iron_mine': 1, 'steel_mill': 1, 'uav_factory': 1},
    'start_3': {'iron_mine': 1, 'steel_mill': 1, 'uav_factory': 1, 'embassy': 1},
    'start_4': {
        'iron_mine': 1, 'steel_mill': 1, 'uav_factory': 1, 'embassy': 1,
        'rare_earth_mine': 1, 'chip_factory': 1, 'munitions_foundry': 1,
        'helo_factory': 1, 'air_factory': 1, 'gold_mine': 1,
    },
}
# Minimum expected unit deltas vs start_1 (miner may be >= expected due to mine-included miners).
CUMULATIVE_UNITS_MIN = {
    'start_1': {},
    'start_2': {'miner': 2, 'anti_armor': 2, 'drone_infantry': 2, 'artillery_105': 1},
    'start_3': {'miner': 2, 'anti_armor': 2, 'drone_infantry': 2, 'artillery_105': 3, 'bmp2': 2, 'ew_vehicle': 1},
    'start_4': {
        'miner': 2, 'anti_armor': 2, 'drone_infantry': 2, 'artillery_105': 3,
        'bmp2': 2, 'ew_vehicle': 1, 'abrams': 2, 'chinook': 1, 'apache': 1,
        'f18': 1, 'uas_team_medium': 2, 'artillery_155': 2,
    },
}
CUMULATIVE_STOCKPILES = {
    'start_1': {},
    'start_2': {},
    'start_3': {},
    'start_4': {
        'steel': 50, 'advanced_munitions': 10,
        'uas_small_isr': 10, 'uas_small_attack': 10,
        'uas_medium_isr': 10, 'uas_medium_attack': 10,
        'uas_large_isr': 10, 'uas_large_attack': 10,
    },
}


def validate_folder(folder: Path, maps=MAPS, difficulties=DIFFICULTIES, commanders=STRATEGIES, starts=STARTS, min_decisions=5):
    cells = {}
    issues = []
    rejected_tally = Counter()
    symmetry_notes = []

    for m in maps:
        for d in difficulties:
            for c in commanders:
                for s in starts:
                    stem = _match_stem(m, c, c, d, s, d)
                    path = folder / f'{stem}.json'
                    key = (m, d, c, s)
                    if not path.exists():
                        issues.append({'cell': key, 'category': 'missing_file', 'detail': path.name})
                        continue
                    try:
                        row = json.loads(path.read_text(encoding='utf-8'))
                    except (OSError, ValueError) as exc:
                        issues.append({'cell': key, 'category': 'bad_json', 'detail': str(exc)})
                        continue
                    cells[key] = row

                    # 1. Execution result
                    res = row.get('result')
                    if res not in ('red', 'blue', 'time_limit', 'draw'):
                        issues.append({'cell': key, 'category': 'runtime_error', 'detail': row.get('error', str(res))})
                        continue

                    # 2. Rejected orders
                    rej = row.get('rejected', {})
                    for side in ('red', 'blue'):
                        side_rej = rej.get(side, {}) or {}
                        for reason, count in side_rej.items():
                            if int(count) > 0:
                                rejected_tally[(m, d, c, s, side, reason)] += int(count)
                                issues.append({'cell': key, 'category': 'rejected_order', 'detail': f'{side}: {reason} (x{count})'})

                    # 3. Active decisions
                    decs = row.get('decisions', {})
                    if res == 'time_limit':
                        for side in ('red', 'blue'):
                            if int(decs.get(side, 0)) < min_decisions:
                                issues.append({
                                    'cell': key, 'category': 'low_decisions',
                                    'detail': f'{side} decisions={decs.get(side, 0)} < {min_decisions}',
                                })

                    # 4. In-engine start_audit
                    audit = row.get('start_audit')
                    if not isinstance(audit, dict):
                        issues.append({'cell': key, 'category': 'missing_start_audit', 'detail': 'start_audit absent'})
                    elif not audit.get('ok', False):
                        for err in audit.get('errors', ['unknown start_audit error']):
                            issues.append({'cell': key, 'category': 'start_audit', 'detail': str(err)})

                    # 5. Red/Blue t=0 symmetry check
                    if isinstance(audit, dict) and 'sides' in audit:
                        b_side = audit['sides'].get('blue', {})
                        r_side = audit['sides'].get('red', {})
                        for field in ('gold', 'buildings', 'units', 'stockpiles'):
                            if b_side.get(field) != r_side.get(field):
                                symmetry_notes.append({
                                    'cell': key, 'field': field,
                                    'blue': b_side.get(field), 'red': r_side.get(field),
                                })

    # 6. Cumulative delta checks vs start_1 for each (map, difficulty, commander, side)
    if 'start_1' in starts:
        for m in maps:
            for d in difficulties:
                for c in commanders:
                    base_row = cells.get((m, d, c, 'start_1'))
                    if not base_row or not isinstance(base_row.get('start_audit'), dict):
                        continue
                    base_sides = base_row['start_audit'].get('sides', {})
                    for s in starts:
                        if s == 'start_1':
                            continue
                        row = cells.get((m, d, c, s))
                        if not row or not isinstance(row.get('start_audit'), dict):
                            continue
                        sides = row['start_audit'].get('sides', {})
                        for side in ('blue', 'red'):
                            b0 = base_sides.get(side, {})
                            bs = sides.get(side, {})
                            # Gold delta
                            dg = round(float(bs.get('gold', 0.0)) - float(b0.get('gold', 0.0)), 2)
                            exp_g = CUMULATIVE_GOLD[s]
                            if abs(dg - exp_g) > 0.01:
                                issues.append({
                                    'cell': (m, d, c, s), 'category': 'gold_delta',
                                    'detail': f'{side} gold delta {dg} != {exp_g}',
                                })
                            # Building deltas
                            for bkind, exp_cnt in CUMULATIVE_BUILDINGS[s].items():
                                db = int(bs.get('buildings', {}).get(bkind, 0)) - int(b0.get('buildings', {}).get(bkind, 0))
                                if db < exp_cnt:
                                    issues.append({
                                        'cell': (m, d, c, s), 'category': 'building_delta',
                                        'detail': f'{side} {bkind} delta {db} < {exp_cnt}',
                                    })
                            # Unit deltas
                            for ukind, exp_cnt in CUMULATIVE_UNITS_MIN[s].items():
                                du = int(bs.get('units', {}).get(ukind, 0)) - int(b0.get('units', {}).get(ukind, 0))
                                if du < exp_cnt:
                                    issues.append({
                                        'cell': (m, d, c, s), 'category': 'unit_delta',
                                        'detail': f'{side} {ukind} delta {du} < {exp_cnt}',
                                    })
                            # Stockpile deltas
                            for skey, exp_cnt in CUMULATIVE_STOCKPILES[s].items():
                                ds = int(bs.get('stockpiles', {}).get(skey, 0)) - int(b0.get('stockpiles', {}).get(skey, 0))
                                if ds < exp_cnt:
                                    issues.append({
                                        'cell': (m, d, c, s), 'category': 'stockpile_delta',
                                        'detail': f'{side} {skey} delta {ds} < {exp_cnt}',
                                    })

    total_expected = len(maps) * len(difficulties) * len(commanders) * len(starts)
    issue_cells = {item['cell'] for item in issues}
    passed_cells = total_expected - len(issue_cells)
    by_category = Counter(item['category'] for item in issues)

    lines = [
        '# Starting-Point Matrix Validation Report',
        '',
        f'- **Matrix:** {len(maps)} maps × {len(difficulties)} difficulties × {len(commanders)} commanders × {len(starts)} starts = **{total_expected} cells**',
        f'- **Passed cells (0 issues):** **{passed_cells} / {total_expected}**',
        f'- **Cells with issues:** **{len(issue_cells)}** (total issue entries: {len(issues)})',
        f'- **Red/Blue t=0 symmetry differences:** **{len(symmetry_notes)}**',
        '',
    ]
    if by_category:
        lines += ['## Issue counts by category', '', '| Category | Count |', '|---|---:|']
        for cat, cnt in by_category.most_common():
            lines.append(f'| {cat} | {cnt} |')
        lines.append('')

    lines += [
        '## Pass matrix by Map × Difficulty × Start',
        '',
        '| Map | Difficulty | Start | Passed / Total | Errors | Rejected orders |',
        '|---|---|---|---:|---:|---:|',
    ]
    for m in maps:
        for d in difficulties:
            for s in starts:
                sub = [(m, d, c, s) for c in commanders]
                sub_pass = sum(1 for k in sub if k not in issue_cells)
                sub_err = sum(1 for item in issues if item['cell'] in sub and item['category'] in ('runtime_error', 'missing_file', 'bad_json'))
                sub_rej = sum(v for (rm, rd, rc, rs, _, _), v in rejected_tally.items() if (rm, rd, rs) == (m, d, s))
                lines.append(f'| {m} | {d} | {s} | {sub_pass}/{len(sub)} | {sub_err} | {sub_rej} |')

    if rejected_tally:
        lines += [
            '', '## Rejected orders detail', '',
            '| Map | Difficulty | Commander | Start | Side | Reason | Count |',
            '|---|---|---|---|---|---|---:|',
        ]
        for (m, d, c, s, side, reason), cnt in sorted(rejected_tally.items()):
            lines.append(f'| {m} | {d} | {c} | {s} | {side} | `{reason}` | {cnt} |')

    non_rej_issues = [item for item in issues if item['category'] != 'rejected_order']
    if non_rej_issues:
        lines += [
            '', '## Non-rejection issues', '',
            '| Map | Difficulty | Commander | Start | Category | Detail |',
            '|---|---|---|---|---|---|',
        ]
        for item in non_rej_issues:
            m, d, c, s = item['cell']
            lines.append(f"| {m} | {d} | {c} | {s} | {item['category']} | `{item['detail']}` |")

    if symmetry_notes:
        lines += [
            '', '## Red/Blue t=0 symmetry differences (first 20)', '',
            '| Map | Difficulty | Commander | Start | Field | Blue | Red |',
            '|---|---|---|---|---|---|---|',
        ]
        for note in symmetry_notes[:20]:
            m, d, c, s = note['cell']
            lines.append(f"| {m} | {d} | {c} | {s} | {note['field']} | `{note['blue']}` | `{note['red']}` |")

    report_md = '\n'.join(lines) + '\n'
    (folder / 'validation_report.md').write_text(report_md, encoding='utf-8')
    report_data = {
        'total_expected': total_expected,
        'passed_cells': passed_cells,
        'failed_cells': len(issue_cells),
        'issue_counts': dict(by_category),
        'issues': [dict(cell=list(i['cell']), category=i['category'], detail=i['detail']) for i in issues],
        'symmetry_differences': len(symmetry_notes),
    }
    (folder / 'validation_report.json').write_text(json.dumps(report_data, indent=2) + '\n', encoding='utf-8')
    return report_data, report_md


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--out', required=True)
    parser.add_argument('--maps', nargs='+', choices=MAPS, default=MAPS)
    parser.add_argument('--difficulties', nargs='+', choices=DIFFICULTIES, default=DIFFICULTIES)
    parser.add_argument('--commanders', nargs='+', choices=STRATEGIES, default=STRATEGIES)
    parser.add_argument('--starts', nargs='+', choices=STARTS, default=STARTS)
    parser.add_argument('--limit', type=float, default=60.0)
    parser.add_argument('--jobs', type=int, default=5)
    parser.add_argument('--min-decisions', type=int, default=5)
    parser.add_argument('--analyze-only', action='store_true')
    parser.add_argument('--resume', action='store_true', default=True)
    args = parser.parse_args(argv)

    folder = Path(args.out).resolve()
    if not args.analyze_only:
        cmd = [
            sys.executable, str(ROOT / 'tools' / 'strategy_batch.py'),
            '--maps', *args.maps,
            '--difficulties', *args.difficulties,
            '--red', *args.commanders,
            '--blue', *args.commanders,
            '--starts', *args.starts,
            '--mirrors-only',
            '--limit', str(args.limit),
            '--jobs', str(args.jobs),
            '--out', str(folder),
        ]
        if args.resume:
            cmd.append('--resume')
        proc = subprocess.run(cmd, cwd=ROOT)
        if proc.returncode != 0:
            print(f'strategy_batch.py exited with code {proc.returncode}', file=sys.stderr)
            return proc.returncode

    report_data, _ = validate_folder(
        folder, maps=args.maps, difficulties=args.difficulties,
        commanders=args.commanders, starts=args.starts, min_decisions=args.min_decisions,
    )
    print(f"VALIDATION COMPLETE: {report_data['passed_cells']}/{report_data['total_expected']} passed, "
          f"{report_data['failed_cells']} failed, {report_data['symmetry_differences']} symmetry diffs")
    print(f"Report: {folder / 'validation_report.md'}")
    return 0 if report_data['failed_cells'] == 0 else 1


if __name__ == '__main__':
    raise SystemExit(main())
