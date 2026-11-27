# Qwen speed comparison — November 27, 2026

**Recommendation:** CoreWeave with reasoning disabled is the best speed candidate
for the next reviewed live pilot. It returned in about four seconds, roughly ten
times faster than Darkbloom with low effort in this small test. Do not treat this
as a validated gameplay configuration: an unaffordable import remained in one
response. No game/helper defaults were changed and formal collection remains closed.

## Method and limits

- Model: `qwen/qwen3.6-35b-a3b`; three settings, three calls each, nine calls total.
- Identical prompt v4 snapshots at simulation times 0, 150 and 300 seconds from
  `pilot-two-site-scripted-fixes-20261127`, Blue South against Red South on the
  updated map. Source candidate: `research-fixes-20261127` (`324125c`).
- Fresh memory and no prior results at every snapshot; these are independent
  decisions, not a continuous match or a test of memory/strategy/win rate.
- Same shared instructions, schema, 8192 output-token ceiling, no sampling
  overrides, no automatic model retries, 180-second request timeout. Request order
  rotates by situation. Every setting received the same situation/prompt hashes.
- Hosts pinned with fallback disabled and endpoint price ceilings. Endpoint
  catalogue confirms Darkbloom **FP4** and CoreWeave **FP8**. Host results include
  precision differences; this does not isolate hardware speed.
- Low setting: `reasoning: {"effort":"low"}`. Off setting:
  `reasoning: {"enabled":false}`. Off returned **zero reasoning tokens in all
  three responses**, confirming effective disablement on this endpoint.
- One sample per setting/situation; provider load, stochastic choices and cache
  effects remain. CoreWeave low used 7,392 cached input tokens in one call;
  off used 7,392 / 7,392 / 2,112. Darkbloom had no reported cache hits. Neither
  the timing ratio nor cost savings is a cold-cache guarantee.

## Results

| Setting | Response times (seconds, t=0/150/300) | Median | Valid schema | Offered choices* | Cost, three calls |
|---|---|---:|---:|---:|---:|
| Darkbloom, low | 39.031 / 42.390 / 32.281 | 39.031 s | 3/3 | 8/9 orders | $0.011210 |
| CoreWeave, low | 28.047 / 23.344 / 21.844 | 23.344 s | 3/3 | 6/8 orders | $0.013970 |
| CoreWeave, off | 3.953 / 4.094 / 2.657 | 3.953 s | 3/3 | 11/11 orders | $0.002800 |

*Static membership in the same offered entry, not game execution acceptance.
This check does not simulate shared spending, queues, changing state or order
interactions. Missing fire-mission quantity defaults to one, matching Orders.

Total reported charge: **$0.02797993**, nine attempts, below the original $1 cap.
All responses ended normally (`stop`); no truncation, provider fallback or HTTP
failure. CoreWeave low was about 1.67 times faster than Darkbloom low; off was
about 5.91 times faster than CoreWeave low and 9.87 times faster than Darkbloom low.

Reasoning tokens explain much of the gap: Darkbloom low produced
4,004 / 4,435 / 4,030; CoreWeave low 4,337 / 3,680 / 3,806; CoreWeave off 0 / 0 / 0.
Off completion totals were only 674 / 647 / 348 tokens. Low effort did not impose
a small reasoning budget on either endpoint in this experiment.

## Quality review

All nine responses parsed and satisfied the strict shared schema. Static choice
mismatches were CoreWeave low's invented target `central` instead of
`capture:central` at t=0, and both low settings requesting an artillery fire
mission at t=150 when none was offered. Off avoided these mismatches.

Off still needs a live acceptance check: at t=150 it ordered **20 Steel at 10g
each with only 187.5g**, so that 200g import cannot be paid. All individual choice
labels were offered, but the full order is unaffordable. Its t=0 attack/scout
group also included a Bulldozer; strategic utility was not scored. Thus 11/11
offered choices must not be reported as 100% accepted orders or equivalent
gameplay strength. The other settings also moved builders in combat groups.

The next action is a separately approved, bounded live Qwen pilot using
CoreWeave/off, with execution acceptance, shared spending and gameplay observed.
Retain this as a distinct configuration and batch; do not pool it with the
original Darkbloom/low evidence. A budget reminder or deterministic spending
check can be considered before that pilot, using the same policy for all models.

## Evidence and verification

Runner: `tools/two_site_review/qwen_speed.py`. Evidence is local under
`outputs/qwen-speed-20261127/`: frozen cases, source/prompt hashes, plan,
endpoint catalogue, exact request/response files, original result log, assessed
results, summary and persistent ledger. `--assess` reevaluates saved responses
without network calls. Benchmark data is outside `data/matches` and explicitly
not eligible for training.

After the fourth response, Windows denied replacing the ledger file. The process
stopped before dispatching request five. Original ledger, pending file and result
log were copied to `interruption-*`; reconciliation used the four saved response
costs, preserving four attempts and the same nine-call/$1 allowance. Only the five
untouched calls were continued. Local persistence now retries temporary Windows
file locks; there are no automatic API retries. `results.jsonl` retains that
local error, while `assessed-results.json` recovers its valid saved response.

Checks: recursive shared-schema and cross-entry choice self-checks PASS; repeat
entry refused existing evidence before network; free reassessment PASS; nine raw
responses and reported costs reconciled. No game code changed; full game regression
and live execution replay were not run.

API control reference: [OpenRouter reasoning controls](https://openrouter.ai/docs/guides/best-practices/reasoning-tokens).
Live provider catalogue was saved directly from OpenRouter's model endpoints API.
