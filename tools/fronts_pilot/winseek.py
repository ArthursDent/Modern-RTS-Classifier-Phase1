"""Exploratory Fronts matches: stop on a verified win; $5 across persistent phase ledgers."""
import argparse
import json
import os
from pathlib import Path
import sys
import time

sys.path.insert(0, str(Path(__file__).resolve().parent))
import run as pilot

ROOT = pilot.ROOT
PHASES = [('openai/gpt-oss-20b', 'Darkbloom', 0.50, 1),
          ('openai/gpt-5.4-mini', 'OpenAI', 4.50, 3)]
OPPONENT = 'infantry_rush'
SESSION = 'fronts-winseek-20261129'


def phase_plan(model, provider, cap, attempts, name, paid):
    return dict(name=name, models=[model], providers={model: provider},
                helper_port_base=18981, model_side='blue', opponent=OPPONENT,
                time_limit_s=1800 if paid else 20, decision_interval_s=10,
                exploratory=True, training_eligible=False,
                budget=dict(per_model_max_cost_usd={model: cap}, per_model_max_calls=attempts * 400 + 1,
                            max_tokens=8192, effort='medium', request_timeout_s={model: 180}))


def play(plan, folder, helper, frozen, attempt, paid):
    name = plan['name'] + '-match-' + str(attempt)
    recording = ROOT / 'data/matches' / name
    if recording.exists():
        raise ValueError('Refusing to overwrite a match recording')
    seconds = plan['time_limit_s']
    config = dict(match_id=name, port=helper['port'], seconds=seconds, opponent=OPPONENT,
                  opponent_difficulty=plan.get('opponent_difficulty', 'easy'),
                  mission='Command Blue to capture both enemy outposts while defending your own.',
                  rules=pilot.RULES.replace('300 simulated seconds', f'{seconds} simulated seconds'), collection=frozen)
    config_path = folder / (name + '-config.json')
    config_path.write_text(json.dumps(config, indent=2), encoding='utf-8')
    recording.mkdir(parents=True)
    pilot.save_status(recording, dict(match_id=name, recording_status='running', training_eligible=False))
    if pilot.fingerprint(plan) != frozen:
        raise ValueError('Sources changed before match launch')
    os.environ['FRONTS_PILOT_CONFIG'] = str(config_path)
    match_folder = folder / ('match-' + str(attempt))
    match_folder.mkdir()
    run = pilot.checks.run_suite('test_fronts_pilot', ROOT / 'tests/test_fronts_pilot.gd', match_folder,
                                 timeout=14400 if paid else 240)
    lines = (match_folder / 'test_fronts_pilot.log').read_text(encoding='utf-8', errors='replace').splitlines()
    results = [json.loads(line.split(' ', 1)[1]) for line in lines if line.startswith('RESULT_JSON ')]
    result = results[-1] if results else dict(error='No completed result')
    complete = bool(run['passed'] and result.get('match_id') == name and
                    not result.get('model_errors') and 'error' not in result)
    if complete:
        try:
            result['execution'] = pilot.inspect_recording(recording, result)
            manifest = json.loads((recording / 'manifest.json').read_text(encoding='utf-8'))
            assert manifest['opponent'] == OPPONENT
            assert manifest['grants'] == 'normal fronts start; none added'
            assert manifest['time_limit'] == seconds
            assert pilot.fingerprint(plan) == frozen, 'Sources changed during match'
            if result['result'] == 'blue_won':
                assert all(owner == 'blue' for site, owner in result['outposts'].items() if site.startswith('red_'))
                assert len([site for site in result['outposts'] if site.startswith('red_')]) == 2
        except (OSError, ValueError, KeyError, AssertionError) as error:
            result['recording_error'] = str(error)
            complete = False
    result.update(model=plan['models'][0], opponent=OPPONENT, run=run,
                  recording_status='complete' if complete else 'failed', training_eligible=False,
                  verified_win=complete and result.get('result') == 'blue_won',
                  collection_sha256=frozen['sha256'])
    (folder / (name + '-result.json')).write_text(json.dumps(result, indent=2), encoding='utf-8')
    pilot.save_status(recording, result)
    print(json.dumps({key: result.get(key) for key in ['match_id', 'model', 'result', 'time', 'model_spent',
                       'verified_win', 'recording_error', 'last_error', 'execution']}), flush=True)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument('--paid', action='store_true')
    mode.add_argument('--dry-run', action='store_true')
    parser.add_argument('--resume', action='store_true', help='Explicit recovery using existing phase ledgers; never resets caps')
    args = parser.parse_args()
    assert sum(phase[2] for phase in PHASES) == 5.0
    name = SESSION if args.paid else SESSION + '-mock-' + str(time.time_ns())
    folder = ROOT / 'outputs' / name
    if args.resume and not args.paid:
        parser.error('--resume requires --paid')
    authorization = dict(total_cap_usd=5, phases=PHASES, opponent=OPPONENT,
                         stop='first verified win, exhausted phases, or budget limit',
                         exploratory=True, training_eligible=False)
    authorization_path = folder / 'authorization.json'
    if args.resume:
        if json.loads(authorization_path.read_text(encoding='utf-8')) != json.loads(json.dumps(authorization)):
            raise ValueError('Recovery authorization differs; refusing altered caps or opponent')
    else:
        folder.mkdir()  # Existing sessions can never silently acquire a fresh allowance.
        authorization_path.write_text(json.dumps(authorization, indent=2), encoding='utf-8')
    result_path = folder / 'results.json'
    results = json.loads(result_path.read_text(encoding='utf-8')) if args.resume and result_path.exists() else []
    if any(r.get('verified_win') for r in results):
        return 0
    for index, (model, provider, cap, attempts) in enumerate(PHASES if args.paid else PHASES[:1]):
        phase_folder = folder / ('phase-' + str(index + 1))
        phase_folder.mkdir(exist_ok=args.resume)
        plan = phase_plan(model, provider, cap, attempts, name + '-phase-' + str(index + 1), args.paid)
        plan_path = phase_folder / 'plan.json'
        if plan_path.exists():
            if json.loads(plan_path.read_text(encoding='utf-8')) != plan:
                raise ValueError('Recovery plan differs from the persistent budget plan')
            if not list(phase_folder.glob('budget-*.json')):
                raise ValueError('Recovery ledger missing; refusing a fresh allowance')
        else:
            plan_path.write_text(json.dumps(plan, indent=2), encoding='utf-8')
        frozen = pilot.fingerprint(plan)
        snapshot = 'collection-recovery-' + str(time.time_ns()) + '.json' if args.resume else 'collection.json'
        (phase_folder / snapshot).write_text(json.dumps(frozen, indent=2), encoding='utf-8')
        helpers, processes = pilot.experiment.start_helpers(plan, phase_folder, args.paid)
        try:
            for attempt in range(1, attempts + (2 if args.resume else 1) if args.paid else 2):
                if (phase_folder / (plan['name'] + '-match-' + str(attempt) + '-config.json')).exists():
                    continue
                result = play(plan, phase_folder, helpers[model], frozen, attempt, args.paid)
                results.append(result)
                result_path.write_text(json.dumps(results, indent=2), encoding='utf-8')
                if result['verified_win']:
                    return 0
                if result['recording_status'] != 'complete':
                    return 1  # Inspect failures before making any more paid requests.
        finally:
            os.environ.pop('FRONTS_PILOT_CONFIG', None)
            for process in processes:
                process.terminate()
                process.wait(timeout=10)
    return 0 if all(r['recording_status'] == 'complete' for r in results) else 1


if __name__ == '__main__':
    sys.exit(main())
