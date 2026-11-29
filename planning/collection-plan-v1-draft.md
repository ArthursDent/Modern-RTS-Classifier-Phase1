# DRAFT: Four-Model Multi-Map Research Collection Plan (v1)

> **STATUS: DRAFT.** Adapted from [research-run-plan-20261127.md](research-run-plan-20261127.md) for all three maps (Original, Two-site, Fronts).
> **Dependency:** Depends on the **GPT-OSS-20B pilot** ($1 cap) that the main session will run to confirm prompt size, latency, and data validity before any formal collection is authorized. Paid collection is **not authorized**.

## Models and scope

| Model ID | Developer country | Proposed single host | Input / output USD per million tokens |
| --- | --- | --- | --- |
| `openai/gpt-oss-20b` | OpenAI, US | Darkbloom | 0.0153 / 0.0765 |
| `qwen/qwen3.6-35b-a3b` | Alibaba, China | Darkbloom (or CoreWeave reasoning-off if benchmarked) | 0.05 / 0.70 |
| `meta-llama/llama-4-scout` | Meta, US | DeepInfra standard | 0.10 / 0.30 |
| `deepseek/deepseek-v4.1-flash-1017` | DeepSeek, China | Pearl Research FP8 (structured outputs verified) | 0.15 / 0.60 |

Host-specific prices are carried from [research-run-plan-20261127.md](research-run-plan-20261127.md) (checked Nov 27, 2026; DeepSeek host updated to Pearl Research FP8 per `tools/two_site_review/README.md` since DeepSeek's direct host failed structured-output compatibility). Standard endpoint prices without caching discounts. No silent fallback or model replacement.

## Multi-map adaptation (Original, Two-site, Fronts)

Instead of running all 16 matched groups on a single frozen map, the 128 main runs and 32 pilot runs are split across all three maps:

1. **Original map (`theatre`, `tools/experiments/run_experiment.py`)**:
   - Single-base economy + combat map (`match.gd`, `scenario=economy`, `win=construction_center`).
   - Uses existing seeded terrain + Development / Pressure / Opportunity / Recovery fixtures.
2. **Two-site map (`two_site_hub_resources_v1`, `tools/two_site_review/run.py`)**:
   - Prepared opposing southern bases (`blue_south` vs `red_south`), site-local economies, hauled materials, and workbook balance.
   - Note: `tests/test_two_site_commander_review.gd` currently hardcodes Blue=balanced / Red=aggressive; multi-map collection requires parameterizing `side` and `seed` in the two-site runner.
3. **Fronts map (`fronts`, `world/two_site_start.gd` + `fronts_commander.gd`)**:
   - 10 x 6 km map with rear logistics hub, V-roads, two forward outposts per side, shared economy, and 30 s unopposed outpost capture win condition.
   - Requires the scripted Blue commander (currently in progress by main session) and start-parity / Export Hub parity resolution (see `tests/test_start_parity.gd`).

## Run matrix and partitions (128 main + 32 pilot = 160 runs)

Each matched group contains all four models on both sides (**8 runs per matched group**: 4 models x 2 sides against the map's scripted opponent). A side swap is a separate run against the scripted opponent, never model-vs-model.

| Map | Pilot groups (300 s) | Pilot runs | Train groups | Dev groups | Test groups | Main groups | Main runs (900 s) | Total runs |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Original (`theatre`) | 1 (seed 2190) | 8 | 3 | 1 | 2 | 6 | 48 | 56 |
| Two-site (`prepared`) | 1 (seed 2290) | 8 | 3 | 1 | 1 | 5 | 40 | 48 |
| Fronts (`fronts`) | 2 (seeds 2390, 2490) | 16 | 2 | 1 | 1 | 4 (or 5)* | 40 | 56 |
| **Total** | **4** | **32** | **8** | **3** | **4** | **16** | **128** | **160** |

*\*Note on group split: 6 + 5 + 5 = 16 matched groups (128 main runs): 8 train (64 runs), 4 dev (32 runs), 4 test (32 runs) by allocating 3/1/2 on Original, 3/1/1 on Two-site, and 2/2/1 on Fronts (or 3/1/1 on Fronts and 2/2/2 on Original). Fronts receives 2 pilot groups (16 runs) because it introduces multi-site Tab/hub+outpost state and outpost-capture win rules.*

Full runs stop at **900 simulation seconds** or map victory (Construction Center destruction on Original/Two-site; holding both enemy outposts on Fronts). Decisions occur at `t=0` and every `10` simulation seconds: at most **91 decisions/run** for main runs, **31 decisions/run** for 300 s pilots.

- Main ceiling: 128 runs x 91 = **11,648 decision requests** (2,912/model).
- Pilot ceiling: 32 runs x 31 = **992 decision requests** (248/model).
- Combined ceiling: **160 runs, 12,640 decision requests** (before bounded retries).

## Per-map data-validity gates (mandatory before full collection on each map)

Full collection on a map **must not start** until that map passes its own pilot data-validity gate using free mock checks first and then its designated pilot group(s):

### Gate 1: Original map (`theatre`)
- **Prerequisite:** Free `--dry-run` passes on all planned conditions and both sides (`run_experiment.py`).
- **Pilot validity:** The 8-run Original pilot produces complete `decisions.jsonl`, `execution.jsonl`, `outcome.jsonl`, and `manifest.json` with matching `collection.sha256`.
- **Thresholds:** >=95% schema-valid responses; >=95% request-time legal orders; >=1 uninterrupted 12-decision segment per model; 0 unrecoverable Godot hangs/crashes; outcome accurately records `blue_won` / `red_won` / `timeout`.

### Gate 2: Two-site map (`prepared`)
- **Prerequisite:** `test_two_site_commander_review` passes in scripted mode on both sides; runner supports `model_side` swap (Blue and Red) and deterministic seeds.
- **Pilot validity:** The 8-run Two-site pilot produces complete recordings under `data/matches/`, atomic `recording-status.json == "complete"` for all 8 slots, and passes `prepare_comparison.py --review-only` export without schema or window-alignment errors.
- **Thresholds:** >=95% schema-valid responses; >=95% request-time legal orders; independent site economy/production verified (`blue_south` vs `red_south` step counts match ticks); 0 timeouts/crashes.

### Gate 3: Fronts map (`fronts`)
- **Prerequisite:** Scripted Blue commander is implemented; `test_start_parity` differences (notably Blue-only Export Hub and `delivery_truck` placement) are documented or resolved; GPT-OSS-20B pilot ($1 cap, main session) confirms usable prompt size and response latency on the larger 10 x 6 km state.
- **Pilot validity:** Both Fronts pilot groups (16 runs) produce complete `decisions.jsonl`, `execution.jsonl`, and `outcome` logs across hub + north + south sites, with valid outpost-capture transitions and no tick-jump skipped decisions.
- **Thresholds:** >=95% schema-valid responses; >=95% request-time legal orders; >=1 uninterrupted 12-decision segment per model; prompt token count fits within budget envelope (rebudget before Gate 3 main if >8,000 planning / >24,000 stress tokens).

If any gate fails on a map, fix the harness/fixture for that map and repeat only that map's affected pilot cells within its pilot allocation. Other maps that pass their gates remain unblocked only for their own pilots; formal main collection requires all three gates or an explicit scope-reduction decision.

## Inference controls

Carry forward [research-run-plan-20261127.md](research-run-plan-20261127.md):
- `temperature = 0.7`, `top_p = 1.0`, `max_tokens = 8192`, `request_timeout_s = 180` (with `effort = low` where supported; omit for Scout if unsupported).
- Require JSON schema support (`structured_outputs`) on pinned single host, fallback disabled.
- At most 1 retry per transient transport/rate-limit failure; charge every attempt to a persistent per-model ledger.

## Recomputed token budget ($100 combined ceiling)

Planning case assumes **8,000 input tokens and 1,000 total billed output tokens per attempt** (no cache savings, full-length runs, no retries). Stress case assumes **24,000 input and 8,192 output tokens per attempt**.
*Note: Fronts observations include 3 locations (hub + 2 outposts) and larger map state; the GPT-OSS-20B pilot will measure actual input tokens on Fronts. If Fronts prompts exceed 8,000 input tokens, rebudget before authorizing Gate 3 main runs.*

### Cost by map (planning case: 8k in / 1k out)

| Model | Original (56 runs, 4,616 calls) | Two-site (48 runs, 3,960 calls) | Fronts (56 runs, 4,064 calls*) | Combined (160 runs, 12,640 calls) | Stress case combined (24k in / 8,192 out) |
| --- | --- | --- | --- | --- | --- |
| `openai/gpt-oss-20b` | $0.46 (max? no: $0.92)* | — | — | — | — |

Wait—let's compute exact figures:
Calls per model:
- Original: 1 pilot group (31 calls/model) + 6 main groups (6 x 91 = 546 calls/model) = **577 calls/model** (x 4 models x 2 sides? Wait: 1 group = 2 sides per model = 2 runs/model! Let's be exact!).

Let's check the call math carefully!
In `research-run-plan-20261127.md`:
- 1 matched group = 4 models x 2 sides = 8 runs = 2 runs per model.
- Main: 16 groups = 32 runs per model x 91 decisions = **2,912 calls/model** (11,648 total).
- Pilot: 4 groups = 8 runs per model x 31 decisions = **248 calls/model** (992 total).
- Combined: **3,160 calls/model** (12,640 total).

Per map (per model):
- **Original** (1 pilot + 6 main = 7 groups = 14 runs/model): `(1 * 2 * 31) + (6 * 2 * 91) = 62 + 1,092 = 1,154 calls/model` (4,616 total across 4 models).
- **Two-site** (1 pilot + 5 main = 6 groups = 12 runs/model): `(1 * 2 * 31) + (5 * 2 * 91) = 62 + 910 = 972 calls/model` (3,888 total across 4 models).
- **Fronts** (2 pilot + 5 main = 7 groups = 14 runs/model): `(2 * 2 * 31) + (5 * 2 * 91) = 124 + 910 = 1,034 calls/model` (4,136 total across 4 models).
- **Check sum:** `1,154 + 972 + 1,034 = 3,160 calls/model` (`4,616 + 3,888 + 4,136 = 12,640 total`). Exact!

Now let's compute exact USD per model (`calls * (8000 * in_price + 1000 * out_price) / 1e6`):
- **GPT-OSS** ($0.0153/M in, $0.0765/M out -> $0.0001989/call planning, $0.0009939/call stress):
  - Original (1,154): $0.23
  - Two-site (972): $0.19
  - Fronts (1,034): $0.21
  - Combined (3,160): **$0.63** (Stress: **$3.14**)
- **Qwen** ($0.05/M in, $0.70/M out -> $0.00110/call planning, $0.0069344/call stress):
  - Original (1,154): $1.27
  - Two-site (972): $1.07
  - Fronts (1,034): $1.14
  - Combined (3,160): **$3.48** (Stress: **$21.91**)
- **Scout** ($0.10/M in, $0.30/M out -> $0.00110/call planning, $0.0048576/call stress):
  - Original (1,154): $1.27
  - Two-site (972): $1.07
  - Fronts (1,034): $1.14
  - Combined (3,160): **$3.48** (Stress: **$15.35**)
- **DeepSeek** ($0.15/M in, $0.60/M out -> $0.00180/call planning, $0.0085152/call stress):
  - Original (1,154): $2.08
  - Two-site (972): $1.75
  - Fronts (1,034): $1.86
  - Combined (3,160): **$5.69** (Stress: **$26.91**)
- **Total planning:** `$0.63 + $3.48 + $3.48 + $5.69 = $13.27` (Original $4.85, Two-site $4.08, Fronts $4.34).
- **Total stress:** `$3.14 + $21.91 + $15.35 + $26.91 = $67.31` (+25% contingency = **$16.59 planning / $84.14 stress**).

| Model | Original (1,154 calls) | Two-site (972 calls) | Fronts (1,034 calls) | Combined planning (3,160 calls) | Stress combined | Hard ceiling |
| --- | --- | --- | --- | --- | --- | --- |
| GPT-OSS | $0.23 | $0.19 | $0.21 | $0.63 | $3.14 | $5 |
| Qwen | $1.27 | $1.07 | $1.14 | $3.48 | $21.91 | $30 |
| Scout | $1.27 | $1.07 | $1.14 | $3.48 | $15.35 | $25 |
| DeepSeek | $2.08 | $1.75 | $1.86 | $5.69 | $26.91 | $40 |
| **Total** | **$4.85** | **$4.08** | **$4.34** | **$13.27** | **$67.31** | **$100** |

Per-stage spending caps (within the $100 combined ceiling):
- **GPT-OSS-20B pre-gate pilot (main session):** $1 cap (separate from or credited against GPT-OSS's $5 ceiling).
- **Pilot allocations (32 runs):** $12 total ($1 GPT-OSS, $4 Qwen, $3 Scout, $4 DeepSeek).
- **Main allocations (128 runs):** $88 total ($4 GPT-OSS, $26 Qwen, $22 Scout, $36 DeepSeek).
