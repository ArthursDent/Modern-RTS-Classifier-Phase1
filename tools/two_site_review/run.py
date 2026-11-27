"""Bounded four-model pilots on the updated map; separate from formal collection."""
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

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tools/commander_helper'))
import preflight

spec = importlib.util.spec_from_file_location('experiment_runner', ROOT / 'tools/experiments/run_experiment.py')
experiment = importlib.util.module_from_spec(spec)
spec.loader.exec_module(experiment)

MODELS = ['openai/gpt-oss-20b', 'qwen/qwen3.6-35b-a3b',
          'meta-llama/llama-4-scout', 'deepseek/deepseek-v4.1-flash-1017']
PLAN = {
    'name': 'two-site-review-20261127', 'models': MODELS, 'helper_port_base': 18871,
    'providers': dict(zip(MODELS, ['Darkbloom', 'Darkbloom', 'DeepInfra', 'Pearl Research'])),
    'time_limit_s': 300, 'decision_interval_s': 10,
    'mission': 'Command your force to destroy the opposing Construction Center while preserving your own.',
    'sites': ['blue_south', 'red_south'], 'model_side': 'blue', 'seed': 2711,
    'opponent': 'scripted aggressive', 'pilot_only': True,
    'budget': {'per_model_max_cost_usd': dict.fromkeys(MODELS, 3.0),
               'per_model_max_calls': 40, 'max_tokens': 8192, 'effort': 'low',
               'request_timeout_s': dict.fromkeys(MODELS, 180)},
}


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
    mode.add_argument('--paid', action='store_true', help='four authorized pilot runs; $3/model, $12 total')
    args = parser.parse_args()
    folder = ROOT / 'outputs/two-site-model-review'
    folder.mkdir(parents=True, exist_ok=True)
    (folder / 'plan.json').write_text(json.dumps(PLAN, indent=2) + '\n')
    preflight.MODELS = {str(i): model for i, model in enumerate(MODELS)}
    verified = preflight.preflight()
    (folder / 'catalogue-check.json').write_text(json.dumps(verified, indent=2))
    print('Catalogue and key verified for four models; no model calls in preflight.', flush=True)
    if args.preflight:
        return
    # Never create another allowance or overwrite pilot records on a second invocation.
    results_path = folder / 'pilot-results.jsonl'
    if results_path.exists() or any(folder.glob('budget-*.json')):
        raise SystemExit('Pilot evidence/ledgers already exist; review them before any further calls.')
    for port in range(18871, 18875):
        with socket.socket() as sock:
            sock.bind(('127.0.0.1', port))
    frozen = fingerprint()
    (folder / 'collection.json').write_text(json.dumps(frozen, indent=2))
    helpers, processes = experiment.start_helpers(PLAN, folder, True)
    try:
        for model in MODELS:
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
            env = dict(os.environ, TWO_SITE_REVIEW_CONFIG=str(config_path))
            print('Starting', model, config['match_id'], flush=True)
            started = time.monotonic()
            log_path = folder / ('runner-' + experiment.short(model) + '.log')
            with log_path.open('w') as log:
                completed = subprocess.run([sys.executable, str(ROOT / 'tools/run_regression.py'),
                    'test_two_site_commander_review', '--workers', '1', '--timeout', '1500'],
                    cwd=ROOT, env=env, stdout=log, stderr=subprocess.STDOUT, timeout=1550)
            suite_log = ROOT / 'outputs/regression/selected/test_two_site_commander_review.log'
            content = suite_log.read_text(encoding='utf-8', errors='replace')
            (folder / ('game-' + experiment.short(model) + '.log')).write_text(content, encoding='utf-8')
            result = next((json.loads(line.split(' ', 1)[1]) for line in content.splitlines()
                           if line.startswith('RESULT_JSON ')), {'error': 'No completed result'})
            result.update(model=model, exit_code=completed.returncode,
                          wall_seconds=round(time.monotonic() - started, 1))
            with results_path.open('a') as out:
                out.write(json.dumps(result) + '\n')
            print(json.dumps(result), flush=True)
            if completed.returncode or result.get('model_errors'):
                raise RuntimeError('Pilot failed; inspect recorded evidence before spending more.')
        command = [sys.executable, str(ROOT / 'tools/classifier_data/prepare_comparison.py'),
                   '--matches', str(ROOT / 'data/matches'), '--out', str(folder / 'inspection-export'),
                   '--review-only', '--window', '6', '--stride', '3']
        for model in MODELS:
            command += ['--match-id', 'pilot-' + PLAN['name'] + '-' + experiment.short(model)]
        subprocess.run(command, cwd=ROOT, check=True, timeout=120)
    finally:
        for process in processes:
            process.terminate()
            process.wait(timeout=10)


if __name__ == '__main__':
    main()
