# Four-Model, Three-Map Research Collection Plan (v2)

Updated 2026-12-02. **Pilot complete (32/32 recordings); Main paid execution remains unauthorized.** User authorized completing the scripted sweep, rebalancing the forecast, researching Scout replacements, and resizing EC2 on 2026-12-02, then selected Gemma 3 27B for a separate validation pilot. Paid candidate testing remains unauthorized.

Supersedes [collection-plan-v1-draft.md](collection-plan-v1-draft.md) based on Gate 2 scripted stand-in runs, Gate 3 classifier validation (`tools/classifier_data/validate_classifiers.py`), and measured Fronts token/cost telemetry from GPT-OSS-20B and DeepSeek v4.1 Flash.

## 1. Agreed Comparison Contract

- **Interface:** Frozen factual **Interface v10** ([model-interface-v10-freeze.json](model-interface-v10-freeze.json)), split **50/50 Playbook RAG OFF vs ON** at the matched-group level (all 4 models and both sides inside a group always share the identical RAG setting — zero confounding). This maximizes tactical/behavioral variance and enables three evaluations from one dataset: pooled group-disjoint CV, RAG OFF vs ON separability, and cross-regime generalization (train OFF → test ON and vice versa).
- **Models (4):** All 4 lineup models across US/China developers verified **2026-12-02** via OpenRouter's free `/api/v1/models/<id>/endpoints` catalog (recorded in `tools/model_runner/lineup.json`; zero paid calls made):
  | Model ID | Developer | Host (`tag`, quant) | Verified Pricing (USD / 1M in / out / cache) | Capabilities |
  | --- | --- | --- | --- | --- |
  | `openai/gpt-oss-20b` | OpenAI (US) | Darkbloom (`darkbloom/fp4`, fp4) | `0.017 / 0.085 / 0.0085` (was `0.0153 / 0.0765`) | `structured_outputs`, `reasoning`, 131k ctx |
  | `qwen/qwen3.6-35b-a3b` | Alibaba (China) | Darkbloom (`darkbloom/fp4`, fp4) | `0.05 / 0.70 / 0.025` (exact match) | `structured_outputs`, `reasoning`, 262k ctx |
  | `meta-llama/llama-4-scout` | Meta (US) | DeepInfra (`deepinfra/fp8`, fp8) | `0.10 / 0.30` (exact match; flex `0.08/0.24`, priority `0.15/0.45`) | `structured_outputs`, **no `reasoning`** (auto-omitted by `helper.py`), 327k ctx / 16k max_out |
  | `deepseek/deepseek-v4.1-flash-1017` | DeepSeek (China) | Pearl Research (`pearl-research/fp4`, fp4) | `0.06 / 0.30 / 0.003` (down from `0.15 / 0.60`) | `structured_outputs`, `reasoning`, 1M ctx |
- **Matched group definition:** 1 group = 1 fixed setup (`map` × `start_preset` × `opponent` × `difficulty` × `playbook` × `combat_seed`) played by **all 4 models on both sides (Red & Blue)** = **8 runs/group**. All 8 runs stay in the same Train / Dev / Test partition (verified group-disjoint by `validate_classifiers.py`).
- **Match durations & cadence:** Decision every 10 simulated seconds (`t = 0, 10, ...`, simulation paused for synchronous replies):
  - **Pilot runs:** `300 s` (≤ 31 slots/run) on all 3 maps.
  - **Main runs (mixed duration):** **`900 s`** (≤ 91 slots/run) on **Original** and **Two-site**; **`1800 s`** (≤ 181 slots/run) on **Fronts** (captures late-game outpost captures/wins observed at `797–1723 s` in exploratory Fronts runs).
- **Combat-dense variation across groups:**
  - **Starts (32 main groups):** Weighted toward immediate combined-arms combat — **`4 × start_1`, `8 × start_2`, `10 × start_3`, `10 × start_4`** (87.5% start with artillery, anti-armor, drones, armor, or air from `t = 0`).
  - **Opponents (32 main groups):** All 6 validated scripted commanders, weighted toward active pressure — `infantry_rush` (6), `armor` (6), `air` (6), `drone_raid` (6), `helicopter_flank` (5), `turtle` (3, one per map for siege/breaching).
  - **Difficulty (32 main groups):** **`22 Hard / 10 Medium`** (Hard builds field works, flanks through woods, and counter-attacks aggressively, inducing denser reactive orders).
  - **Seeds:** Distinct combat `seed` per group.
- **Collection ID:** Fresh unified collection fingerprint (`commander-comparison-v4-multimap-v10`) run exclusively through `tools/model_runner/run.py` so every recording shares one `collection.sha256` and `training_eligible: true` for main runs (pilots remain `pilot: true`, `training_eligible: false`).

## 2. Matrix: 4 Pilot Groups (32 Runs) + 32 Main Groups (256 Runs) = 288 Runs

| Map | Main duration | Pilot groups (runs) | Train groups | Dev groups | Test groups | Main groups (runs) | Total runs |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Original** | 900 s | 1 (8) | 7 | 2 | 2 | 11 (88) | 96 |
| **Two-site** | 900 s | 1 (8) | 7 | 2 | 2 | 11 (88) | 96 |
| **Fronts** | 1800 s | 2 (16) | 6 | 2 | 2 | 10 (80) | 96 |
| **Total** | — | **4 (32)** | **20 (160)** | **6 (48)** | **6 (48)** | **32 (256)** | **288** |

### Group Schedule (36 Matched Groups: 18 RAG OFF / 18 RAG ON)

Balanced 50/50 across partitions: Pilot **2 OFF / 2 ON**, Train **10 OFF / 10 ON**, Dev **3 OFF / 3 ON** (1 OFF + 1 ON per map), Test **3 OFF / 3 ON** (1 OFF + 1 ON per map). Main groups: `4 × start_1` / `8 × start_2` / `10 × start_3` / `10 × start_4`; **22 Hard / 10 Medium**.

| Group | Map | Partition | Playbook RAG | Start | Opponent | Difficulty | Combat seed | Duration |
| --- | --- | --- | --- | --- | --- | --- | ---: | ---: |
| `pilot-O-01` | Original | pilot | OFF | `start_2` | `infantry_rush` | `hard` | 4190 | 300 s |
| `pilot-T-01` | Two-site | pilot | ON | `start_3` | `drone_raid` | `hard` | 4290 | 300 s |
| `pilot-F-01` | Fronts | pilot | OFF | `start_2` | `armor` | `medium` | 4390 | 300 s |
| `pilot-F-02` | Fronts | pilot | ON | `start_4` | `helicopter_flank` | `hard` | 4391 | 300 s |
| `O-01` | Original | train | OFF | `start_1` | `infantry_rush` | `medium` | 4101 | 900 s |
| `O-02` | Original | train | ON | `start_2` | `armor` | `hard` | 4102 | 900 s |
| `O-03` | Original | train | OFF | `start_3` | `air` | `hard` | 4103 | 900 s |
| `O-04` | Original | train | ON | `start_4` | `drone_raid` | `hard` | 4104 | 900 s |
| `O-05` | Original | train | OFF | `start_3` | `helicopter_flank` | `hard` | 4105 | 900 s |
| `O-06` | Original | train | ON | `start_2` | `turtle` | `medium` | 4106 | 900 s |
| `O-07` | Original | train | OFF | `start_4` | `infantry_rush` | `hard` | 4107 | 900 s |
| `O-08` | Original | dev | OFF | `start_3` | `drone_raid` | `medium` | 4108 | 900 s |
| `O-09` | Original | dev | ON | `start_4` | `armor` | `hard` | 4109 | 900 s |
| `O-10` | Original | test | OFF | `start_2` | `air` | `hard` | 4110 | 900 s |
| `O-11` | Original | test | ON | `start_3` | `helicopter_flank` | `hard` | 4111 | 900 s |
| `T-01` | Two-site | train | ON | `start_1` | `infantry_rush` | `medium` | 4201 | 900 s |
| `T-02` | Two-site | train | OFF | `start_2` | `armor` | `hard` | 4202 | 900 s |
| `T-03` | Two-site | train | ON | `start_3` | `air` | `hard` | 4203 | 900 s |
| `T-04` | Two-site | train | OFF | `start_4` | `drone_raid` | `hard` | 4204 | 900 s |
| `T-05` | Two-site | train | ON | `start_4` | `helicopter_flank` | `hard` | 4205 | 900 s |
| `T-06` | Two-site | train | OFF | `start_3` | `turtle` | `medium` | 4206 | 900 s |
| `T-07` | Two-site | train | ON | `start_2` | `armor` | `medium` | 4207 | 900 s |
| `T-08` | Two-site | dev | OFF | `start_4` | `air` | `hard` | 4208 | 900 s |
| `T-09` | Two-site | dev | ON | `start_1` | `infantry_rush` | `hard` | 4209 | 900 s |
| `T-10` | Two-site | test | OFF | `start_3` | `drone_raid` | `medium` | 4210 | 900 s |
| `T-11` | Two-site | test | ON | `start_4` | `helicopter_flank` | `hard` | 4211 | 900 s |
| `F-01` | Fronts | train | OFF | `start_1` | `infantry_rush` | `hard` | 4301 | 1800 s |
| `F-02` | Fronts | train | ON | `start_2` | `armor` | `medium` | 4302 | 1800 s |
| `F-03` | Fronts | train | OFF | `start_3` | `air` | `hard` | 4303 | 1800 s |
| `F-04` | Fronts | train | ON | `start_4` | `drone_raid` | `hard` | 4304 | 1800 s |
| `F-05` | Fronts | train | OFF | `start_2` | `helicopter_flank` | `medium` | 4305 | 1800 s |
| `F-06` | Fronts | train | ON | `start_3` | `infantry_rush` | `hard` | 4306 | 1800 s |
| `F-07` | Fronts | dev | OFF | `start_2` | `turtle` | `medium` | 4307 | 1800 s |
| `F-08` | Fronts | dev | ON | `start_4` | `air` | `hard` | 4308 | 1800 s |
| `F-09` | Fronts | test | OFF | `start_3` | `drone_raid` | `hard` | 4309 | 1800 s |
| `F-10` | Fronts | test | ON | `start_4` | `armor` | `hard` | 4310 | 1800 s |

## 3. Budget Forecast & Hard Cumulative Ledger Caps

Calls per model (worst case, zero early wins):
- Pilot: `8 × 31 = 248` calls
- Original main: `22 × 91 = 2,002` calls
- Two-site main: `22 × 91 = 2,002` calls
- Fronts main: `20 × 181 = 3,620` calls
- **Total per model:** `7,872` calls (**31,488** calls across all 4 models before retries).

Pilot-calibrated Main forecast: scale each model's clean pilot spend by `7,624 / 248 = 30.7419` maximum Main/pilot decision slots (GPT-OSS used 237 pilot decisions, so its slot-normalized estimate is about $9.30 rather than $8.89). This assumes pilot-average cost per decision, full-length matches, unchanged medium effort and hosts. It is an extrapolation, not a worst-case token-cost bound: longer observations, retries and price changes can increase spend. No caching discount is assumed beyond the recorded cost. Pilot spend remains separate: $5.128082 clean / $5.343126 cumulative ledger, within its unchanged $15 cap.

| Model | Main forecast (64 runs) | Rebalanced draft Main cap | Headroom |
| --- | ---: | ---: | ---: |
| `openai/gpt-oss-20b` | $9.30 | $11.00 | $1.70 |
| `qwen/qwen3.6-35b-a3b` | $93.87 | $96.00 | $2.13 |
| `meta-llama/llama-4-scout` (provisional fourth slot) | $26.75 | $28.00 | $1.25 |
| `deepseek/deepseek-v4.1-flash-1017` | $28.14 | $30.00 | $1.86 |
| **Combined** | **$158.06** | **$165.00** | **$6.94** |

These are planning allocations only; the frozen pilot plan and existing ledgers are untouched. Main's $165 ceiling and the $180 combined authorization ceiling remain unchanged. The runner enforces per-model, per-stage and combined cumulative caps across restarts/reruns. The current lineup leaves little margin, especially for Qwen; keeping medium effort preserves the pilot configuration but does not guarantee completion within the cap.

### Scout replacement shortlist (free endpoint catalog verified 2026-12-02)

All three listed standard DeepInfra endpoints advertise `structured_outputs` and `response_format`; catalog snapshot: `outputs/scout-replacement-endpoints-20261202.json`. User selected **Gemma 3 27B** as the candidate. No paid candidate probes have been run. Draft `experiments/commander-comparison-v4-multimap-v10/gemma-validation-plan.json` stages the same four pilot groups, both sides, 300 seconds each (8 runs); `run.py --list` verified 8 cells. Proposed separate validation cap: **$1**, not yet authorized. The original pilot plan and ledgers remain untouched.

| Candidate | Developer | Standard endpoint | USD / 1M input / output | Illustrative Main cost |
| --- | --- | --- | ---: | ---: |
| [Gemma 3 27B](https://openrouter.ai/google/gemma-3-27b-it) | Google (US) | `deepinfra/fp8` | $0.08 / $0.16 | $11.59 |
| [Mistral Small 3.2 24B](https://openrouter.ai/mistralai/mistral-small-3.2-24b-instruct) | Mistral (France) | `deepinfra/fp8` | $0.075 / $0.20 | $11.82 |
| [Llama 3.3 70B](https://openrouter.ai/meta-llama/llama-3.3-70b-instruct) | Meta (US) | `deepinfra/turbo` | $0.10 / $0.32 | $16.77 |

Illustrations use 7,624 calls at 14,000 input / 2,500 output tokens each, not Scout's passive 159-output-token profile. These are unmeasured candidate estimates. Gemma is the first candidate to test if the agreed two-US/two-China developer balance matters; Mistral adds a different family but changes that design contract; Llama retains Meta while changing architecture and size. None is proven to issue active, legal game orders. A matched RAG OFF/ON candidate pilot should check nonempty-order rate, legality, truncation, latency and cost before freezing Main; paid testing requires a separate explicit authorization.

For the selected Gemma candidate, the proposed Main allocation is **GPT-OSS $11 / Qwen $99 / DeepSeek $35 / Gemma $20 = $165**. Combined forecast is **$142.90** ($9.30 + $93.87 + $28.14 + $11.59), leaving **$22.10** of forecast margin. This allocation is conditional on measured Gemma behavior; Main's final lineup is not frozen and Qwen effort remains medium. The separate proposed $1 validation pilot is not included in the $165 Main cap; any authorization must account for it explicitly.

### Main compute preparation

On 2026-12-02, user-authorized resize of EC2 `i-09322998d21928337` in `us-east-1a` from `c7i.large` to **`c7i.2xlarge` (8 vCPU / 16 GiB, x86_64)** completed and was verified with `describe-instances`; instance remains **stopped**. Target Main concurrency is `--jobs 8`. At the pilot's ~920 MB per Fronts match, eight matches need ~7.2 GiB before helpers/OS; longer-match peak memory and eight-way throughput still need a free mock load check after startup. Keep the existing swap and disk. EC2 compute/storage costs are separate from the $165 model-API cap. Do not start paid Main until authorized.

### Pre-Main helper robustness and verification (2026-12-02)

OpenRouter responses with missing, null, empty or non-dictionary `usage` now raise a transient error and use the existing bounded retry path for decisions and probes. Capped failed attempts retain their conservative request reservation. Tests cover recovery, retained charges and retry exhaustion. The historical `model-interface-v10-freeze.json` is preserved: this transport/accounting fix changes a referenced source file without changing the prompt/schema; new collection manifests must fingerprint the changed helper and Playbook. Do not resume a paid output folder frozen against older sources.

Verification passed: **71 Python tests** (`test_commander_helper` 44, `test_model_runner` 5, `test_classifier_comparison` 16, `test_classifier_validation` 6), **9 focused Godot suites** (commander budget/external/async/duel/replay/fire_mission and Fronts pilot/commander/blue_commander), plus **2/2 free mock smoke recordings** (Two-site Red RAG OFF and Fronts Red RAG ON, 30 simulated seconds, 4 decisions per side, zero model errors/rejections). Evidence: `outputs/regression/selected/` and `outputs/pre-main-smoke-20261202/retry/`. The first smoke attempt was invalidated by concurrent source edits; a fresh-ID rerun passed. No paid calls were made.

## 4. Mandatory Pre-Pilot Engineering Gates (All 5 Free, In Order)

Do not start any paid pilot until all 5 gates pass and the collection fingerprint is frozen:

1. **Medium vs Easy scripted ordering fix** (`campaign/commander/difficulty_strategy.gd`): Skip Medium's forced Engineer on site-less maps and delay Medium development until ahead (`t >= 300` + gold surplus); re-verify the 36-match `medium:easy` 3-map sweep (Two-site must not regress) + full regression.
2. **Enable `capture_spatial` on Fronts** (`tools/fronts_pilot/match.gd` / `tools/model_runner/`): Record synchronized `spatial-v1` terrain/hill/visibility grids on Fronts so exported 512×512 PNGs show terrain/visibility and use full map `bounds` (eliminating rear-hub unit clipping).
3. **Wire Fronts Red-side model path** (`tools/fronts_pilot/match.gd` + `tools/model_runner/run.py`): Allow the external LLM commander to play either `blue` or `red` on Fronts against the scripted opponent on the opposite side, with symmetric recording/manifest verification.
4. **Multi-seed + `start_1`–`start_4` + per-group `playbook` + `--paid`/budget ledger in `tools/model_runner/run.py`**: Support distinct per-group `seed`, `start_preset` (`start_1`–`start_4`), `opponent`, `difficulty`, `playbook` (`false`/`true`), and `time_limit` across all 3 maps, plus cumulative per-model/stage/total spending caps and resume-on-matching-hash. Free mock dry-run across all 3 maps × both sides × `start_1`–`start_4` × RAG OFF/ON.
5. **Two-site 512×512 fixed corridor crop** (`tools/classifier_data/prepare_comparison.py`): Add a deterministic per-map viewport/crop for Two-site so active units fill the 480×512 map panel cleanly instead of ~25%×40%, and visually inspect the rendered PNGs + re-run `test_classifier_comparison.py` and `test_classifier_validation.py`.

## 5. Stage Authorization Protocol

1. Complete all 5 free gates above and verify live hosts/prices for Qwen3.6-35B and Llama-4-Scout.
2. Present free dry-run evidence + verified pricing to user for **Pilot authorization (\$15 cap, 32 runs)**.
3. After Pilot completes, run `prepare_comparison.py --review-only` + `validate_classifiers.py` on the 32 pilot runs; check legality (≥95% target), truncation (0), latency, and actual per-model spend.
4. Present Pilot report + updated main-stage cost/time forecast to user for **Main authorization (\$165 cap, 256 runs)**.
