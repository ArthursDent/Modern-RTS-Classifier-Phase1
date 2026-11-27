"""Bounded model pilots on the updated map; separate from formal collection."""
import argparse
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import socket
import subprocess
import sys
import time
from types import SimpleNamespace

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tools/commander_helper'))
import preflight

spec = importlib.util.spec_from_file_location('experiment_runner', ROOT / 'tools/experiments/run_experiment.py')
experiment = importlib.util.module_from_spec(spec)
spec.loader.exec_module(experiment)

MODELS = ['openai/gpt-oss-20b', 'qwen/qwen3.6-35b-a3b',
          'meta-llama/llama-4-scout', 'deepseek/deepseek-v4.1-flash-1017']
PLAN = {
    'name': 'two-site-review-fixes-20261127', 'models': MODELS, 'helper_port_base': 18871,
    'providers': dict(zip(MODELS, ['Darkbloom', 'Darkbloom', 'DeepInfra', 'Pearl Research'])),
    'time_limit_s': 300, 'decision_interval_s': 10,
    'mission': 'Command your force to destroy the opposing Construction Center while preserving your own.',
    'sites': ['blue_south', 'red_south'], 'model_side': 'blue', 'seed': 2711,
    'opponent': 'scripted aggressive', 'pilot_only': True,
    'wall_timeout_s': 2400,
    'budget': {'per_model_max_cost_usd': dict.fromkeys(MODELS, 3.0),
               'per_model_max_calls': 40, 'max_tokens': 8192, 'effort': 'low',
               'request_timeout_s': dict.fromkeys(MODELS, 180)},
}
# The speed review's candidate: its own name, so its ledger and records never pool with the four-model pilot.
QWEN_OFF = dict(PLAN, name='two-site-qwen-off-20261127', models=[MODELS[1]],
                providers={MODELS[1]: 'CoreWeave'},
                budget=dict(PLAN['budget'], per_model_max_cost_usd={MODELS[1]: 0.5},
                            effort='off', request_timeout_s={MODELS[1]: 180}))


def acceptance(recording):
    """How the game answered the model's (Blue's) orders when it tried to carry them out."""
    path = recording / 'execution.jsonl'
    counts = {'accepted': 0, 'rejected': 0, 'reasons': {}}
    for line in path.read_text(encoding='utf-8').splitlines() if path.exists() else []:
        try:
            row = json.loads(line)
        except json.JSONDecodeError:
            continue
        # Rows with a type are later progress reports on an order already counted.
        if row.get('side') != 'blue' or 'type' in row or row.get('status') not in ('accepted', 'rejected'):
            continue
        counts[row['status']] += 1
        if row['status'] == 'rejected':
            counts['reasons'][row['reason']] = counts['reasons'].get(row['reason'], 0) + 1
    return counts


def save_status(recording, value):
    path = recording / 'recording-status.json'
    temporary = path.with_suffix('.tmp')
    temporary.write_text(json.dumps(value, indent=2) + '\n')
    temporary.replace(path)


def pilot_result(content, model, match_id, exit_code, elapsed, timed_out=False):
    row = {'error': 'No completed result'}
    for line in content.splitlines():
        if line.startswith('RESULT_JSON '):
            try:
                row = json.loads(line.split(' ', 1)[1])
                break
            except json.JSONDecodeError:
                continue
    if 'error' not in row and row.get('match_id') != match_id:
        row = {'error': 'Result does not identify the requested recording'}
    status = 'interrupted' if timed_out else 'failed' if exit_code or row.get('model_errors') or row.get('error') else 'complete'
    row.update(model=model, match_id=match_id, exit_code=exit_code, wall_seconds=round(elapsed, 1),
               recording_status=status, timed_out=timed_out)
    return row


def fingerprint():
    result = experiment.collection_manifest(PLAN, experiment.git_revision())
    for folder in ['world', 'tools/two_site_review', 'tools/classifier_data']:
        for path in (ROOT / folder).rglob('*'):
            if path.suffix in ['.gd', '.py', '.tscn']:
                result['source_sha256'][path.relative_to(ROOT).as_posix()] = hashlib.sha256(path.read_bytes()).hexdigest()
    result.pop('sha256')
    result['sha256'] = hashlib.sha256(json.dumps(result, sort_keys=True).encode()).hexdigest()
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument('--preflight', action='store_true', help='read-only API catalogue/key check; no model calls')
    mode.add_argument('--paid', action='store_true', help='paid pilot runs; obtain approval first; $3/model, $12 total (--qwen-off: $0.50)')
    parser.add_argument('--qwen-off', action='store_true', help='one Qwen pilot on CoreWeave with reasoning off')
    args = parser.parse_args()
    if args.qwen_off:
        PLAN.update(QWEN_OFF)
    models = PLAN['models']
    folder = ROOT / 'outputs' / PLAN['name']
    results_path = folder / 'pilot-results.jsonl'
    if results_path.exists() or (folder / 'collection.json').exists() or any(folder.glob('budget-*.json')):
        raise SystemExit('Pilot evidence/ledgers already exist; review them before any further calls.')
    folder.mkdir(parents=True, exist_ok=True)
    (folder / 'plan.json').write_text(json.dumps(PLAN, indent=2) + '\n')
    preflight.MODELS = {str(i): model for i, model in enumerate(models)}
    verified = preflight.preflight()
    (folder / 'catalogue-check.json').write_text(json.dumps(verified, indent=2))
    print('Catalogue and key verified for %d model(s); no model calls in preflight.' % len(models), flush=True)
    if args.preflight:
        return
    # Never create another allowance or overwrite pilot records on a second invocation.
    for port in range(18871, 18871 + len(models)):
        with socket.socket() as sock:
            sock.bind(('127.0.0.1', port))
    frozen = fingerprint()
    (folder / 'collection.json').write_text(json.dumps(frozen, indent=2))
    helpers, processes = experiment.start_helpers(PLAN, folder, True)
    try:
        for model in models:
            if fingerprint() != frozen:
                raise RuntimeError('Research sources changed during the pilot; stop before another model call.')
            config = {'match_id': 'pilot-' + PLAN['name'] + '-' + experiment.short(model),
                      'port': helpers[model]['port'], 'time_limit_s': 300, 'mission': PLAN['mission'],
                      'rules': experiment.rules_text(PLAN, 'blue') +
                      ' This pilot uses the updated two-site map, one opposing southern base per commander. '
                      'Production uses normal hauled materials and site-local resources. Only offered JSON actions are available.',
                      'collection': frozen}
            config_path = folder / ('config-' + experiment.short(model) + '.json')
            config_path.write_text(json.dumps(config, indent=2))
            recording = ROOT / 'data/matches' / config['match_id']
            recording.mkdir(parents=True, exist_ok=False)
            save_status(recording, {'match_id': config['match_id'], 'recording_status': 'running'})
            env = dict(os.environ, TWO_SITE_REVIEW_CONFIG=str(config_path))
            print('Starting', model, config['match_id'], flush=True)
            started = time.monotonic()
            log_path = folder / ('runner-' + experiment.short(model) + '.log')
            timeout = PLAN['wall_timeout_s']
            outer_timeout = False
            with log_path.open('w') as log:
                try:
                    completed = subprocess.run([sys.executable, str(ROOT / 'tools/run_regression.py'),
                        'test_two_site_commander_review', '--workers', '1', '--timeout', str(timeout)],
                        cwd=ROOT, env=env, stdout=log, stderr=subprocess.STDOUT, timeout=timeout+50)
                except subprocess.TimeoutExpired:
                    outer_timeout = True
                    completed = SimpleNamespace(returncode=124)
            suite_log = ROOT / 'outputs/regression/selected/test_two_site_commander_review.log'
            content = suite_log.read_text(encoding='utf-8', errors='replace') if suite_log.exists() else ''
            (folder / ('game-' + experiment.short(model) + '.log')).write_text(content, encoding='utf-8')
            timed_out = outer_timeout or 'TIMEOUT test_two_site_commander_review' in log_path.read_text()
            result = pilot_result(content, model, config['match_id'], completed.returncode,
                                  time.monotonic()-started, timed_out)
            result['execution'] = acceptance(recording)
            save_status(recording, result)
            with results_path.open('a') as out:
                out.write(json.dumps(result) + '\n')
            print(json.dumps(result), flush=True)
            # One bad slot must not erase its status or prevent the untouched slots being tested.
        rows = [json.loads(line) for line in results_path.read_text().splitlines()]
        if any(row['recording_status'] != 'complete' for row in rows):
            raise RuntimeError('Pilot batch has incomplete/failed slots; no combined export. Review status files before any rerun.')
        command = [sys.executable, str(ROOT / 'tools/classifier_data/prepare_comparison.py'),
                   '--matches', str(ROOT / 'data/matches'), '--out', str(folder / 'inspection-export'),
                   '--review-only', '--window', '6', '--stride', '3']
        for model in models:
            command += ['--match-id', 'pilot-' + PLAN['name'] + '-' + experiment.short(model)]
        subprocess.run(command, cwd=ROOT, check=True, timeout=120)
    finally:
        for process in processes:
            process.terminate()
            process.wait(timeout=10)


if __name__ == '__main__':
    main()
