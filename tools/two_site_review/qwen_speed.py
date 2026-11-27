"""Nine-call Qwen snapshot benchmark; never writes training data or changes game settings."""
import argparse
from decimal import Decimal
import hashlib
import json
import os
from pathlib import Path
import statistics
import sys
import time
import urllib.request

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tools/commander_helper'))
import helper
import preflight
from budget import RequestBudget as BaseBudget

MODEL = 'qwen/qwen3.6-35b-a3b'
OUT = ROOT / 'outputs/qwen-speed-20261127'
VARIANTS = [('darkbloom-low', 'Darkbloom', {'effort': 'low'}),
            ('coreweave-low', 'CoreWeave', {'effort': 'low'}),
            ('coreweave-off', 'CoreWeave', {'enabled': False})]


class RequestBudget(BaseBudget):
    def _save(self):
        # OneDrive/Windows can briefly hold the destination open; retry only local persistence.
        for attempt in range(10):
            try:
                return super()._save()
            except PermissionError:
                if attempt == 9:
                    raise
                time.sleep(0.1 * (attempt + 1))


def schema_valid(value, schema):
    if 'anyOf' in schema:
        return any(schema_valid(value, s) for s in schema['anyOf'])
    kind = schema.get('type')
    types = {'object': dict, 'array': list, 'string': str, 'null': type(None),
             'number': (int, float), 'integer': int}
    if kind and (not isinstance(value, types[kind]) or kind in ('integer', 'number') and isinstance(value, bool)):
        return False
    if 'enum' in schema and value not in schema['enum']:
        return False
    if kind == 'object':
        props = schema.get('properties', {})
        return (all(k in value for k in schema.get('required', [])) and
                (schema.get('additionalProperties', True) or not set(value) - set(props)) and
                all(schema_valid(v, props[k]) for k, v in value.items() if k in props))
    if kind == 'array':
        return all(schema_valid(v, schema['items']) for v in value)
    return True


def offered(order, offers):
    """Static membership only, not execution: no shared spending, queues or order interactions."""
    for offer in offers['orders']:
        if order['type'] != offer['type']:
            continue
        good = True
        for field, plural in [('units', 'units'), ('target', 'targets'), ('role', 'roles'),
                              ('size', 'sizes'), ('ammo', 'ammunition'), ('site', 'sites')]:
            if plural not in offer:
                continue
            value = order.get(field)
            if field == 'units':
                good &= bool(value) and all(u in offer[plural] for u in value)
            elif offer[plural]:
                good &= value in offer[plural]
        for field in ['action', 'supplier', 'carrier', 'kind', 'work']:
            if field in offer:
                good &= order.get(field) == offer[field]
        if 'products' in offer:
            good &= order.get('product') in [p['product'] for p in offer['products']]
        if 'structures' in offer:
            good &= order.get('kind') in [s['kind'] for s in offer['structures']]
        if 'actions' in offer:
            good &= any(order.get('action') == a['action'] and order.get('supplier') == a['supplier'] for a in offer['actions'])
        if 'salvos_min' in offer:
            quantity = order.get('quantity', 1)  # normal Orders default after null fields are cleaned
            good &= isinstance(quantity, int) and offer['salvos_min'] <= quantity <= offer['salvos_max']
        if good:
            return True
    return False


def self_check():
    assert schema_valid({'orders': [], 'annotation': '', 'notes': ''}, helper.SCHEMA)
    assert not schema_valid({'orders': [], 'annotation': ''}, helper.SCHEMA)
    assert not schema_valid(True, {'type': 'integer'})
    offers = {'orders': [{'type': 'fire_mission', 'units': ['a'], 'targets': ['x'], 'ammunition': ['HE'], 'salvos_min': 1, 'salvos_max': 10},
                         {'type': 'fire_mission', 'units': ['b'], 'targets': ['y'], 'ammunition': ['smoke'], 'salvos_min': 1, 'salvos_max': 10}]}
    assert offered({'type': 'fire_mission', 'units': ['a'], 'target': 'x', 'ammo': 'HE', 'quantity': 2}, offers)
    assert not offered({'type': 'fire_mission', 'units': ['a'], 'target': 'y', 'ammo': 'smoke', 'quantity': 2}, offers)
    assert offered({'type': 'fire_mission', 'units': ['a'], 'target': 'x', 'ammo': 'HE'}, offers)
    assert not offered({'type': 'trade', 'action': 'import', 'supplier': 'fuel'},
                       {'orders': [{'type': 'trade', 'actions': [{'action': 'import', 'supplier': 'steel'}]}]})
    assert not offered({'type': 'build_structure', 'units': ['a'], 'kind': 'air_factory'},
                       {'orders': [{'type': 'build_structure', 'units': ['a'], 'structures': [{'kind': 'iron_mine'}]}]})


def main(paid, resume=False):
    self_check()
    if not resume and ((OUT / 'ledger.json').exists() or (OUT / 'results.jsonl').exists()):
        raise SystemExit('Existing benchmark evidence: refusing another batch or overwrite.')
    OUT.mkdir(parents=True, exist_ok=True)
    endpoints = (list(json.loads((OUT / 'endpoints.json').read_text()).values()) if resume else
                 preflight.get('models/' + MODEL + '/endpoints')['data']['endpoints'])
    selected = {}
    for host in ['Darkbloom', 'CoreWeave']:
        rows = [e for e in endpoints if e['provider_name'] == host and '/flex' not in e.get('tag', '')]
        assert len(rows) == 1, 'Ambiguous host endpoint'
        assert {'reasoning', 'structured_outputs'} <= set(rows[0]['supported_parameters'])
        selected[host] = rows[0]
    if not resume:
        (OUT / 'endpoints.json').write_text(json.dumps(selected, indent=2))
    source = ROOT / 'data/matches/pilot-two-site-scripted-fixes-20261127/decisions.jsonl'
    rows = [json.loads(line) for line in source.read_text().splitlines()]
    selected_rows = [r for r in rows if r['side'] == 'blue' and r['context']['time'] in (0, 150, 300)]
    assert len(selected_rows) == 3
    template = json.loads((ROOT / 'outputs/two-site-review-fixes-20261127/free-request.json').read_text())
    cases = []
    for row in selected_rows:
        request = dict(template, observation=row['observation'], context=row['context'], actions=row['available_actions'], results=[])
        case = {'time': row['context']['time'], 'request': request,
                'system': helper.build_system(request),
                'user': helper.build_user(helper.Memory(), request['observation'], request['actions'], request['context'], [])}
        case['prompt_sha256'] = hashlib.sha256((case['system'] + '\n' + case['user']).encode()).hexdigest()
        cases.append(case)
    if resume:
        assert cases == json.loads((OUT / 'cases.json').read_text())
    else:
        (OUT / 'cases.json').write_text(json.dumps(cases, indent=2))
        (OUT / 'plan.json').write_text(json.dumps({'model': MODEL, 'variants': VARIANTS, 'source': str(source.relative_to(ROOT)),
        'source_sha256': hashlib.sha256(source.read_bytes()).hexdigest(), 'max_calls': 9, 'max_cost_usd': 1,
        'max_tokens': 8192, 'timeout_s': 180, 'no_retries': True, 'fresh_memory_per_snapshot': True,
        'training_eligible': False, 'quality_check': 'schema and static offered-choice membership, not execution acceptance'}, indent=2))
    print('Self-check and preflight PASS; three frozen prompts, nine calls maximum, $1 cap.', flush=True)
    if not paid:
        return
    key = os.environ['OPENROUTER_API_KEY']
    preflight.get('key', key)
    budget = RequestBudget(1, 9, OUT / 'ledger.json')
    if resume:
        # Resume only fully accounted responses. Unknown network outcomes require manual review.
        responses = list(OUT.glob('*-response.json'))
        assert budget.attempts == len(responses) == 4
        assert not (OUT / '150-coreweave-off-request.json').exists()
        for filename in ['ledger.json', 'ledger.tmp', 'results.jsonl']:
            (OUT / ('interruption-' + filename)).write_bytes((OUT / filename).read_bytes())
        budget.charged = sum((Decimal(str(json.loads(p.read_bytes())['usage']['cost'])) for p in responses), Decimal(0))
        budget._save()
        (OUT / 'reconciliation.json').write_text(json.dumps({'completed_requests': 4,
            'unsent_failed_reservation': 'Fifth reserve failed before request artifact and network dispatch; persisted ledger still four attempts.',
            'charged_from_four_saved_responses': str(budget.charged), 'same_limits': {'usd': 1, 'calls': 9}}, indent=2))
    for i, case in enumerate(cases):
        # Rotate first host to reduce consistent time/order advantage.
        for name, host, reasoning in VARIANTS[i:] + VARIANTS[:i]:
            stem = '%03d-%s' % (case['time'], name)
            if resume and (OUT / (stem + '-response.json')).exists():
                continue
            endpoint = selected[host]
            prices = endpoint['pricing']
            backend = helper.OpenRouter(key)
            backend.model = MODEL
            backend.limits = {'max_tokens': 8192, 'provider': host, 'supported_parameters': endpoint['supported_parameters'],
                'prices': dict(prices, input_bound=max(prices['prompt'], prices.get('input_cache_read', '0'), key=Decimal))}
            body = json.loads(backend.payload(case['system'], case['user']))
            body['reasoning'] = reasoning
            payload = json.dumps(body).encode()
            held = budget.reserve((Decimal(len(payload) + 4096) * Decimal(backend.limits['prices']['input_bound']) +
                2 * 8192 * Decimal(prices['completion']) + Decimal(prices.get('request', '0'))) * Decimal('1.25'))
            (OUT / (stem + '-request.json')).write_bytes(payload)
            result = {'variant': name, 'host': host, 'time': case['time'], 'prompt_sha256': case['prompt_sha256'],
                      'schema_valid': False, 'orders': 0, 'offered_orders': 0}
            start = time.monotonic()
            print('Starting', stem, flush=True)
            try:
                req = urllib.request.Request('https://openrouter.ai/api/v1/chat/completions', data=payload,
                    headers={'Authorization': 'Bearer ' + key, 'Content-Type': 'application/json', 'X-Title': 'Qwen snapshot speed benchmark'})
                with urllib.request.urlopen(req, timeout=180) as response:
                    raw = response.read()
                result['seconds'] = round(time.monotonic() - start, 3)
                (OUT / (stem + '-response.json')).write_bytes(raw)
                data = json.loads(raw)
                usage = data.get('usage', {})
                cost, uncertain = budget.settle(held, usage.get('cost'))
                result.update(cost_usd=cost, cost_uncertain=uncertain, usage=usage, actual_provider=data.get('provider'))
                choice = data['choices'][0]
                result['finish_reason'] = choice.get('finish_reason')
                answer = json.loads(choice['message']['content'])
                result['schema_valid'] = schema_valid(answer, helper.SCHEMA)
                if result['schema_valid']:
                    cleaned = [helper.clean_order(o)[0] for o in answer['orders']]
                    result['orders'] = len(cleaned)
                    result['offered_orders'] = sum(offered(o, case['request']['actions']) for o in cleaned)
                    result['cleaned_orders'] = cleaned
            except Exception as error:
                result.update(error=str(error)[:300], seconds=round(time.monotonic() - start, 3))
            with (OUT / 'results.jsonl').open('a') as out:
                out.write(json.dumps(result) + '\n')
                out.flush()
            print(json.dumps(result), flush=True)
    assess(cases, budget.describe())


def assess(cases, budget):
    results = [json.loads(line) for line in (OUT / 'results.jsonl').read_text().splitlines()]
    # Reassess saved responses with the same static checks, including the response whose ledger settlement failed.
    for result in results:
        path = OUT / ('%03d-%s-response.json' % (result['time'], result['variant']))
        if not path.exists():
            continue
        data = json.loads(path.read_bytes())
        result.update(usage=data['usage'], cost_usd=data['usage']['cost'], actual_provider=data.get('provider'),
                      finish_reason=data['choices'][0].get('finish_reason'))
        try:
            answer = json.loads(data['choices'][0]['message']['content'])
            result['schema_valid'] = schema_valid(answer, helper.SCHEMA)
            if result['schema_valid']:
                cleaned = [helper.clean_order(o)[0] for o in answer['orders']]
                case = next(c for c in cases if c['time'] == result['time'])
                result.update(orders=len(cleaned), offered_orders=sum(offered(o, case['request']['actions']) for o in cleaned), cleaned_orders=cleaned)
        except (ValueError, KeyError, TypeError):
            pass
    (OUT / 'assessed-results.json').write_text(json.dumps(results, indent=2))
    summary = {}
    for name, _, _ in VARIANTS:
        subset = [r for r in results if r['variant'] == name]
        summary[name] = {'calls': len(subset), 'median_seconds': statistics.median(r['seconds'] for r in subset),
                         'valid_json': sum(r['schema_valid'] for r in subset), 'orders': sum(r['orders'] for r in subset),
                         'offered_orders': sum(r['offered_orders'] for r in subset)}
    (OUT / 'summary.json').write_text(json.dumps({'variants': summary, 'budget': budget}, indent=2))
    print(json.dumps(summary), flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--paid', action='store_true')
    parser.add_argument('--assess', action='store_true', help='Free reassessment of already saved responses')
    parser.add_argument('--resume', action='store_true', help='Resume this specific four-response interruption within original allowance')
    args = parser.parse_args()
    if args.resume and not args.paid:
        parser.error('--resume requires --paid')
    if args.assess:
        if args.paid or args.resume:
            parser.error('--assess cannot send requests')
        self_check()
        assess(json.loads((OUT / 'cases.json').read_text()), RequestBudget(1, 9, OUT / 'ledger.json').describe())
    else:
        main(args.paid, args.resume)
