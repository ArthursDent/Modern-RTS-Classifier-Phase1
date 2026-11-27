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

## Continuity

This context makes the simulation's role as a research data generator explicit. It does **not** independently reprioritize the user's current gameplay requests or authorize new experiments. Resume implementation from the current handoff at the top of [M1.md](M1.md). Use this context when the user asks to scope the course project, revise the proposal, prepare data, train/evaluate a classifier or write the final report.
