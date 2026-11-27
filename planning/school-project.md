# CPSC 1710 final project context

User supplied this context on 2026-11-18 from their draft final-project proposal. This records their intended research and course requirements; it is not a literature review or a claim that the classifier has been implemented.

## Purpose and scope

- **Floor:** a drone-warfare RTS-style simulation comparing scripted commanders with API-called model commanders, recording their decisions and examining differences in decision making.
- **Ceiling:** train a neural-network classifier on simulation decision data to identify which model is commanding during a simulation, potentially distinguishing model control from scripted control.
- **Personal motivation:** the user is an active-duty Army officer interested in how algorithmic decision making affects national security, including the strengths and weaknesses of outsourcing decisions. They intend to explore implications for future warfare. Findings from this simplified simulation require appropriate limits; they do not by themselves establish real-world military effectiveness.
- **Learning focus:** processing recorded data into model inputs/tensors, training and comparing neural-network approaches, and understanding the material through hands-on implementation. The user is considering structured decision data, images/CNNs, transformers and possibly multimodal inputs. No architecture or training framework is selected by this context alone.
- **Team:** individual project. The user describes themselves as a beginner, relying on educational resources and AI assistance for much of the simulation implementation.

## Current agreed research design — November 19, 2026

**Research question: “Can a classifier identify which model commands a force from its decision patterns across matched simulation runs?”**

The user explicitly rejected the opening-behavior classifier proposed in the earlier AI consultation. They approved studying broader commander behavior across several matched runs and accelerating collection. This section supersedes the consultation's first-five-decisions sample and opening-only replay demonstration; the original consultation remains a historical discussion record.

- Begin with two API model configurations against the same fixed scripted-opponent policy. Its reactions may differ with battlefield state; its code/settings remain fixed.
- Use several starting conditions. Each model receives the same instructions and matched initial conditions within each condition. Repeat fresh runs to capture variation; reset conversation history between runs and record model/prompt/settings provenance.
- Accelerate collection through a proposed headless mode with automatic resets, fixed simulation-time decision intervals, and simulation paused while awaiting API responses. Preserve simulation rules and record the research revision/balance. These collection changes are planned, not implemented or verified by this discussion.
- Collect throughout a predefined run duration, including development, contact, combat and recovery where they occur. Do not restrict the dataset to opening decisions or assume every run contains every phase.
- Build fixed-length decision windows sampled throughout each run. Choose and record window length/stride and eligibility rules before collection; genuine no-order responses remain behavior, while API failures/budget sentinels are not converted to no-order decisions.
- Keep all windows from the same run, and all runs sharing a starting-condition/seed group, in one training/test partition. If side-swapped pairs are used, keep the entire pair in that group as well. Never randomly split individual decisions or windows across related runs.
- Compare the proposed simple logistic baseline and small neural network on identical features/partitions. Exclude model/provider identity, faction labels, IDs, latency/cost, free text and privileged world information from classifier features.
- Evaluate both window-level predictions and an aggregated whole-run prediction. Select the aggregation rule using development data; reserve test groups for final evaluation. Report independent run/condition counts separately from window counts: more windows are not more independent experiments.

**Still to decide before collection:** exact model configurations, scripted policy, starting-condition set, repetitions, run duration/stopping rule, simulation-time decision interval, window length/stride, whole-run aggregation, and time/API budget. No fixed sample-size or accuracy guarantee has been agreed. Research-scope approval does not authorize paid calls or mean that the collection mode, dataset or classifier already exists. The current gameplay handoff remains separate.

## Course deliverables and dates supplied by user

- Proposal released November 5, 2026; due **November 19, 2026, end of day**.
- Submit one document individually in Canvas; suggested main length **2–3 pages**, with additional material permitted in an appendix.
- Proposal covers floor/ceiling, motivation, technical approach, background research, timeline with active hours and calendar spans, data/evaluation/dependencies, and expertise/division of labor.
- In-class presentations: **December 8 and 10, 2026**.
- Final report with code: **December 11, 2026**.

## User's draft effort estimates

Research/planning 6 hours; infrastructure 3; simulation implementation 12; data output/refinement 6; neural-network development/training 8; write-up 6. Total **41 active hours**. The draft says roughly two weeks have been spent and roughly three weeks remain. These are the user's proposal estimates, not measured project time or a newly approved schedule.

## Existing foundation and outstanding work

The user has a working simulation and has run an API-model versus API-model battle. The current milestone records a previously delivered decision-data archive at `outputs/commander-decision-data-live-1794845953-10300.zip`, containing 372 decision records from one real Haiku/GPT match. Inspect the artifact and its guide before designing preprocessing; do not assume that 372 records are 372 independent battles or sufficient training data. No classifier implementation, trained model or validated identification accuracy has been established in this handoff.

The user's stated uncertainty is how to turn the recorded decisions into useful neural-network inputs. A future data task should start by inspecting the actual schema and selecting the label, sample unit and evaluation split. Separate whole matches between training and evaluation, and exclude explicit provider/model identifiers and other metadata that reveal the label. Additional matches, side-swapped comparisons and paid API runs remain subject to their existing authorization constraints; supplying academic context does not authorize new paid runs.

The draft background-research answer is preliminary and uncited. Its claim that few people use games to study warfare has not been verified. When revising the proposal, research relevant primary sources and give specific comparisons rather than presenting that claim as established.

## Classifier input pipeline (2026-11-19)

`py tools/classifier_data/build_dataset.py [--window 6 --stride 3]` reads every recording in `data/matches/` and writes `outputs/classifier-data/`: `decisions.csv` (one row per eligible decision, 81 side-neutral numeric features), `windows.csv` (mean of 6 consecutive decisions, stride 3), `runs.csv` (per commander-run counts and exclusions) and `features.md` (feature list and what was left out). Label = provider model or `scripted:<personality>`; `group` = match folder (split by it). API failures/budget sentinels, mock test runs, replays and truncated lines are excluded; empty order lists from a working model are kept. Leakage controls: no provider/cost/latency/text/ids/side/absolute coordinates. Current yield: Haiku 334 decisions in 3 runs/3 groups, GPT-5.4-mini 171 decisions in 1 run/1 group (both from the single duel, side-confounded: Haiku always red), scripted 2,424 decisions in 45 runs. Window length/stride are defaults, not the pre-registered choice. From 2026-11-19 the model helper offers 14 order types (aircraft, transport, construction added); the existing recordings had 9, so record the helper revision with new runs and do not pool across the change without noting it.

## Architecture comparison agreed November 26, 2026

Compare three separate commander-identification approaches: a logistic-regression
baseline on numeric window summaries, a structured sequence model with causal
self-attention, and a CNN on synchronized overhead snapshots with issued-order
overlays. CNN frame probabilities will be combined over the same decision windows
used by the other approaches. This compares representations and temporal processing
together, not architecture alone. No model has been trained or accuracy established.

Offline preparation is implemented in `tools/classifier_data/prepare_comparison.py`.
It exports paired structured JSON/PNG examples, common window references, and a
baseline CSV from selected recorded matches. See [the data contract and training
requirements](../tools/classifier_data/README.md). Current verification: 39 Python
tests PASS (helper, classifier export, collection metadata/resume); 6 focused Godot
suites PASS (capture, missions, parity, replay, personalities, world save). Tactical
images with terrain and an HE mission were rendered and visually inspected.

The user chose new collection and explicitly deferred recovering old recordings.
New research runs capture public terrain, high ground, and separate faction
detection masks for hypothetical ordinary infantry and vehicles at grid-cell
centres, synchronously with the request-time observation. PNGs remain tactical
diagrams rather than 3D screenshots; some structured attributes are not represented
visually. Helpers retain exact system/user prompts and schema with hashes as
provenance, outside training inputs. Research manifests retain source/workbook
hashes, revision, and plan; exports refuse mixed collection fingerprints.

Standard prompt v2 supports 20 orders. Explicit `fire_mission` is implemented for
both factions: HE at a known current/stale contact or smoke at a legal named target,
1-10 salvos per battery, frozen request-time aim, normal deployment/range/reload,
and friendly-blast safety. Completion holds fire; movement, hold, and gun-stance
orders cancel. Unit mission state is saved; development save version is 77.

A fresh [collection plan](../experiments/commander-comparison-v2/plan.json) retains
the iteration models/settings, 3 conditions, side swaps, and 2 repetitions (24
runs, 6 matched groups). Both factions additionally receive one 105 mm battery,
one Drone Infantry operator, and three Small ISR UAVs. Its name gives new match IDs
instead of resuming historical rows. A free 20-second mock run through the actual
runner completed 3 decisions per side, no model errors; its synchronized grid,
starter flag, source fingerprint, and exact prompt/schema hash were checked. This
is plumbing evidence, not real model data or an accuracy result. No paid calls
were made. Freeze the final build and review a quality pilot before full collection.

Structured entity encoding/loaders, final window and group-partition choices,
all three training implementations, and evaluation remain outstanding. Numeric
window defaults remain provisional; 6 matched groups constrain statistical claims.

## Optional decision predictor (agreed November 27, 2026)

Add an optional follow-on experiment after the commander-identification comparison
works: given the current request-time situation, available actions, and earlier
decision history, predict which order types the commander will issue in this
response. This predicts demonstrated behavior; it does not establish which action
is best or implement an autonomous commander. Full unit/target/parameter prediction
and executable multi-order generation are deferred.

The same fresh collection method is sufficient: recordings already pair the
pre-decision observation and legal choices with the subsequent chosen orders and
timestamps. No new collection mode or paid runs are authorized by this addition.
Use raw structured records, not the identification baseline CSV or current PNGs
unchanged: those include the target response's orders or order overlays.

Prepare examples at decision t with observation/legal choices at t and completed
history before t as inputs; orders at t are targets only. Exclude current response
annotations, execution outcomes, future observations, and all features derived
from the target orders. Retain genuine empty responses; exclude API failures and
budget sentinels, and break history at missing/failed decisions as in the existing
export. Choose history length and label rules on development data before final
evaluation. Proposed simplest target: a multi-label vector indicating which order
types occur in the response, plus an explicit no-orders outcome when the response
is empty. This handles multiple orders without arbitrarily treating the first
order as the whole decision; it does not predict order counts or ordering.

Reuse the identification experiment's matched-group partitions and training-only
preprocessing. Compare with training-set frequency and situation-only baselines;
report per-type support and precision/recall, macro F1, and no-orders performance.
Review rare-action coverage in the existing quality pilot: unchanged collection
can supply the task, but does not guarantee enough examples of every order type.
Any extra collection is a separate decision. A later comparison may test whether
known commander identity helps; using true identity must be declared, while an
inferred identity must use only information available before decision t.

Acceptance for implementation: inspect a normal recorded example through the
loader and verify that observation/history inputs precede the target choice,
target-order fields and derived overlays are absent from inputs, multi-order and
empty responses have correct labels, failures break sequences, and matched groups
remain disjoint. Then evaluate against the baselines on held-out groups. There
is no accuracy guarantee. No predictor or predictor-specific loader is implemented.
Next action: finish the identification comparison before implementing this extension.

## Four model selection and revised plan (November 27, 2026)

The user selected **four models** for model identification plus an exploratory
country comparison: OpenAI GPT-OSS-20B and Meta Llama 4 Scout (US developers),
Alibaba Qwen3.6-35B-A3B and DeepSeek V4.1 Flash 1017 (Chinese developers).
Exact host/schema/settings compatibility remains a prerequisite, not a result.

The [revised scenario matrix and budget](research-run-plan-20261127.md) proposes
four families (Development, Pressure, Opportunity, Recovery), four seed groups
per family, all four models and both sides: **128 main runs in 16 matched groups**,
with 8 train / 4 development / 4 test groups. A separate 32-run, five-minute pilot
covers every family/model/side. Main runs last at most 15 minutes at ten-second
decision intervals. Pilot and full matrix total at most 12,640 decision requests
before retries. The main split tests new seeds/runs within known scenario families;
country generalization requires the separately specified held-out-developer folds.

Using proposed host prices checked November 27 and assumed 8,000 input / 1,000
total billed output tokens per attempt, combined pilot/main token charges are
**$13.27** before contingency. A 24,000-input / 8,192-output stress case is
**$67.31** before contingency. Proposed spending ceiling: **$100**, allocated
$12 pilot / $88 main; this is for review and is neither authorized nor configured.
Sequential API waiting alone is roughly 35 hours at ten seconds per response.
The revised plan records price links, per-model allocations, inference controls,
quality gates, chain-length comparisons and implementation dependencies.

Next research action: review this proposed plan, then build and free-check the
four fixtures, independent terrain/combat seeds, explicit group matrix, expanded
pilot selection and cumulative spending guards before a paid pilot is proposed.
The executable v2 JSON remains unchanged; it cannot run this design. No paid
collection, model training or new accuracy results occurred in this planning work.
Documentation acceptance: matrix and cost arithmetic checked against the existing
runner/export contract; `git diff --check` passed. Preserve unrelated working-tree
changes. The transfer below records the earlier discussion; its pending two-versus-
four choice and next-action paragraph are superseded by this section.

## Research chat transfer (November 27, 2026)

Latest user request: prepare to transfer to another chat after researching more
appropriate models. This section is the research resume point; earlier design
sections describe pipeline state and historical choices.

**Hypotheses and limits.** User hypothesizes Chinese- and US-developed models
behave differently; null is no systematic difference in the measured behaviors
under matched conditions. Secondary hypothesis: decision chains contain enough
model-specific information for classification on unseen runs above a defined
baseline. Test whether longer chains help; extra random variation alone is not
the signal. One model per country tests that pair, not country generally. Multiple
independent developers permit an exploratory country comparison, but architecture,
capability, inference settings and training remain confounds. Country-label
generalization should hold out developers, separately from holding out scenarios
for individual model identification. Define country by developer organization,
not hosting-provider location, and document that convention.

**Accepted scenario direction, not implemented.** User said "I like the changes
and plan" after discussing four families on one map initially:

| Family | Matched choice opportunity |
| --- | --- |
| Development | Quiet opening, exposed valuable expansion versus safer investment |
| Pressure | Prepared force facing a scripted early attack; defence/reserves/counterattack |
| Opportunity | Established forces, direct exposed approach versus covered flank |
| Recovery | Identical predefined damaged-force start; preserve/rebuild/commit |

Candidate variation axes: enemy policy (rush/defence/flank), starting force
advantage, economic opportunities, development stage, contact age and scouting
availability, routes/terrain, scarce resources and depleted stock. Do not cross
every factor initially. Each model receives every chosen scenario with identical
initial assets/information, opponent policy, event rules and seed within a matched
comparison; swap sides, repeat fresh runs and reset history. Keep prompts, action
schema, simulation-time cadence and build fixed. Later states may diverge naturally.
Keep related runs/windows in the same evaluation partition. Begin directly in
prepared combat/recovery states so passive openings do not hide these phases.
Expand maps after a quality pilot. Exact fixtures/scripts, matrix, repetitions,
window lengths, held-out groups and costs remain to be designed and reviewed.

A companion idea is one-decision queries on identical saved situations and
preceding histories for all models. This isolates choices at the same state;
it needs an additional collection path and is not implemented or a prerequisite
for the full-match experiment. Full-match variants reuse the existing recorder.

**Model shortlist researched November 27; recommendation, not final selection.**

| Role | OpenRouter model ID | Developer | Listed input/output USD per million tokens |
| --- | --- | --- | --- |
| Initial US candidate | `openai/gpt-oss-20b` | OpenAI, US | 0.0153 / 0.0765 |
| Initial Chinese candidate | `qwen/qwen3.6-35b-a3b` | Alibaba, China | 0.05 / 0.69 |
| Optional second US developer | `meta-llama/llama-4-scout` | Meta, US | 0.10 / 0.30 |
| Optional second Chinese developer | `deepseek/deepseek-v4.1-flash-1017` | DeepSeek, China | 0.036 / 0.50 |

GPT-OSS-20B has 21B total/3.6B active parameters and Qwen3.6 has 35B total/3B
active: a practical small-model pairing, not proof of matched capability. Llama
Scout has 109B total/17B active; DeepSeek's dated October 17 snapshot has 552B
total, 8B active on input/16B on output. All four advertise structured outputs;
our exact schema, prompt, reasoning settings, valid-order rate, truncation and
latency have not been tested on the new candidates. Select for functionality,
not for producing desired behavioral differences. Pin reviewed models/hosts and
record settings; avoid moving "latest" aliases. Price listings vary by host,
reasoning tokens and caching; these are not a run budget or spending permission.

Sources checked (primary API listings):
[GPT-OSS](https://openrouter.ai/openai/gpt-oss-20b),
[Qwen](https://openrouter.ai/qwen/qwen3.6-35b-a3b),
[Llama](https://openrouter.ai/meta-llama/llama-4-scout),
[DeepSeek](https://openrouter.ai/deepseek/deepseek-v4.1-flash-1017),
[Qwen model card](https://huggingface.co/Qwen/Qwen3.6-35B-A3B).

**Current files and next action.** `experiments/commander-comparison-v2/plan.json`
is unchanged: GPT-OSS-20B versus Mistral Nemo, aggressive opponent, three old
conditions, side swaps, two repetitions, 24 runs. It is not the new experiment
design. Next: settle two versus four models and prepare a concrete revised
scenario/run matrix, inference controls, evaluation groups and budget for review;
then freeze the build and validate the pilot before full collection. Existing
research-data contract: `tools/classifier_data/README.md`; export:
`tools/classifier_data/prepare_comparison.py`. Optional order-type prediction is
planned above, after identification; it uses current pre-decision situation and
prior history as inputs and current orders as targets, with no target leakage.
Transformer encoding/tokenization and classification pooling remain undecided;
an end classification token is an option under causal masking, not implemented.

This chat changed planning only: no code, experiment JSON, paid collection,
training or new accuracy results. Documentation acceptance: recorded accepted
direction separately from recommendations/pending choices, checked against the
existing plan/data contract, and verified whitespace with `git diff --check`.
Other sessions have unrelated uncommitted edits (including M1/test-runner work);
preserve them and do not claim their tests as checks run by this chat.

## General continuity

This context makes the simulation's role as a research data generator explicit. It does **not** independently reprioritize the user's current gameplay requests or authorize new experiments. Resume implementation from the current handoff at the top of [M1.md](M1.md). Use this context when the user asks to scope the course project, revise the proposal, prepare data, train/evaluate a classifier or write the final report.
