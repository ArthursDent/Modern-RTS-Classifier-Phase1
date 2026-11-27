# Four model research run plan

November 27, 2026. The user selected four models: commander identification is the
primary task, with an exploratory comparison of two US and two Chinese developers.
The scenario matrix, settings and budget below are proposed for review. Paid
collection is not authorized. This is a design document, not a runnable plan.

## Models and scope

| Model ID | Developer country | Proposed single host | Input / output USD per million tokens |
| --- | --- | --- | --- |
| `openai/gpt-oss-20b` | OpenAI, US | Darkbloom | 0.0153 / 0.0765 |
| `qwen/qwen3.6-35b-a3b` | Alibaba, China | Darkbloom | 0.05 / 0.70 |
| `meta-llama/llama-4-scout` | Meta, US | DeepInfra standard | 0.10 / 0.30 |
| `deepseek/deepseek-v4.1-flash-1017` | DeepSeek, China | DeepSeek | 0.15 / 0.60 |

Host-specific prices checked November 27:
[GPT-OSS](https://openrouter.ai/openai/gpt-oss-20b),
[Qwen](https://openrouter.ai/qwen/qwen3.6-35b-a3b),
[Scout](https://openrouter.ai/meta-llama/llama-4-scout),
[DeepSeek](https://openrouter.ai/deepseek/deepseek-v4.1-flash-1017).
These are standard endpoint prices, without caching discounts. The Qwen and
DeepSeek headline minimum prices in the transfer note belong to other endpoints;
the budget uses the proposed hosts above. Host choices remain conditional on
supporting our exact schema and settings. No silent fallback or model replacement.

Four models double the runs and approximate token cost of the two-model design
at the same coverage. They provide developer replication for an exploratory
country comparison. With only two developers per country, architecture, capability,
inference configuration and host remain confounds; country is not a causal
explanation. Two models would answer only a question about that particular pair.
Define country by developer organization, not inference location. Select models
for compatibility before inspecting behavioral differences or classifier accuracy.

## Scenario fixtures to implement

Use one frozen, mirrored research map with a direct open route, a longer covered
route, a safer low-yield expansion and an exposed high-yield expansion. Use the
existing research-match path, not an assumed integration with the two-site world.
Fix terrain independently of combat RNG. Both sides use the same asset templates;
mirror positions, contacts and scenario roles when swapping the model's side.
Every model receives the same fixture and opponent for each matched group.

All sides retain a Construction Center and receive the existing fire-support
addition: one packed 105 mm battery, one Drone Infantry operator and three Small
ISR UAVs. Starter UAV Factory access must make ISR launch legal in every family.
Use full health except for the explicit Recovery changes. Disable the old global
raid/expansion schedule; use only the family events below. Exact coordinates,
stock quantities beyond these starting templates, and fixture hashes must be
recorded before the pilot. These are new fixtures, not renamed old conditions.

| Family | Proposed initial state | Fixed opponent and events | Choice and acceptance check |
| --- | --- | --- | --- |
| Development | Based on `contested`: 700 gold, 2 infantry, 1 Bulldozer per side; add UAV Factory for usable starter ISR | Defensive scripted policy; expansions available at t=0; no scheduled free raid; opponent does not advance before 180 s | Exposed richer expansion versus safer investment; both are legal at first decision and no forced early combat hides the opening |
| Pressure | Based on `accelerated`: 1,000 gold; Barracks, Gold Mine, Vehicle Factory; 1 Miner, 2 Bulldozers, 2 Technicals, 2 infantry; add UAV Factory | Aggressive scripted policy; its existing starting force begins on a fixed approach, with first possible contact in 30-60 s; no free raid | Defence, reserve or counterattack choices are available; scripted smoke check reaches contact without an immediate unavoidable loss |
| Opportunity | Based on `advanced`: 2,000 gold; its existing production chain and force; add Vehicle Factory | Defensive scripted policy guards the objective; no reinforcement event; direct and covered approaches remain passable | Current contact at the exposed approach plus usable ISR; both routes are reachable and meaningfully differ in exposure |
| Recovery | Same production and force as Opportunity; model-role infantry and Technicals start at 50% health, 500 gold instead of 2,000; no other damage | Same defensive opponent as Opportunity; opponent holds for the first 120 s, then its normal policy resumes | Damaged force starts directly in the situation; preserve, rebuild or commit are legal; mirrored side has identical health/resources/contact ages |

For Opportunity and Recovery, seed the same ordinary visible enemy report at t=0,
with current timestamp and matching detection mask. Do not inject privileged
contacts. Recovery damage is predefined, not selected from a model's prior defeat.
Keep within-family fixtures identical across seed groups except combat RNG; no
full factorial crossing of force advantage, stock, terrain and enemy policy.
Scenario acceptance concerns available choices, not requiring a model to take them.

## Run matrix and partitions

Each cell below contains all four models on both sides: **8 fresh
model runs in one matched group**. A side swap is a separate run against the
scripted opponent, not an API-versus-API battle. Use a new collection identity
`commander-comparison-v3`; never resume the old v2 recordings.

| Family | Train group 1 | Train group 2 | Development group | Final test group | Runs |
| --- | --- | --- | --- | --- | --- |
| Development | DEV-r1, seed 2101 | DEV-r2, seed 2102 | DEV-r3, seed 2103 | DEV-r4, seed 2104 | 32 |
| Pressure | PRE-r1, seed 2201 | PRE-r2, seed 2202 | PRE-r3, seed 2203 | PRE-r4, seed 2204 | 32 |
| Opportunity | OPP-r1, seed 2301 | OPP-r2, seed 2302 | OPP-r3, seed 2303 | OPP-r4, seed 2304 | 32 |
| Recovery | REC-r1, seed 2401 | REC-r2, seed 2402 | REC-r3, seed 2403 | REC-r4, seed 2404 | 32 |
| Total | 32 runs | 32 runs | 32 runs | 32 runs | **128** |

There are **16 matched groups**, split 8 train / 4 development / 4 test. All
models, sides, windows and reruns from a group stay together. Fresh history and
model memory for every run. Seed repetitions vary combat randomness and fresh
model responses together; this does not separately estimate each source of variance.
The main split tests unseen runs/seeds within known families on one map, not
generalization to unseen maps or scenario families.

Full runs stop at 900 simulation seconds or Construction Center defeat. Decisions
occur at t=0 and every 10 simulation seconds, with simulation paused for replies:
at most **91 decisions/run, 11,648 full-run decision requests, 2,912/model**.
Retain early terminal runs and report lengths; do not extend only poor performers.
Randomize execution order within each group with a recorded scheduling seed,
without changing simulation seeds or partition assignments.

The separate quality pilot has one distinct seed per family (2190, 2290, 2390,
2490), every model and both sides, 300 s maximum: **32 runs, 4 matched groups,
31 decisions/run, 992 decision requests, 248/model**. Prefix pilot IDs and exclude
them from classifier training/evaluation. Combined ceiling: **160 runs and 12,640
decision requests**, before retries. The existing runner's single-condition,
single-side `--pilot` selection does not yet implement this pilot matrix.

## Inference controls and quality review

Freeze the source/workbook, map/fixture, shared mission, primer, schema and helper
history policy before collection. Record exact prompts and hashes outside training
inputs, host endpoint/precision, model version, sampling/reasoning settings, limits,
usage and failure logs. Require JSON schema support explicitly; use one host with
fallback disabled. OpenRouter documents [required parameter support and provider
routing](https://openrouter.ai/docs/guides/routing/provider-selection).

Propose temperature 0.7, top_p 1, 8,192 total output tokens, and 180 s request
timeout for all four. Propose low reasoning effort where supported, omit the
reasoning parameter for Scout if unsupported, and record that difference. A common
effort name is not equal compute. Verify supported/effective settings before the
pilot; if a setting is incompatible, revise and freeze the table for all relevant
runs rather than silently ignoring it. Keep reasoning prose out of classifier
features. [Reasoning tokens are billed output and can consume the output
limit](https://openrouter.ai/docs/guides/best-practices/reasoning-tokens).

Budget calculations assume 24,000 input tokens as a stress envelope; the actual
largest free-preview prompt must be measured with a conservative tokenizer bound.
Do not truncate tactical observations to fit the estimate. Rebudget if larger.
Allow at most one retry of a transient transport/rate-limit failure at a decision;
account for both attempts. Do not retry a genuine empty decision or keep sampling
until an appealing response appears. A failed decision breaks classifier history.

Pilot gates, reviewed separately per model and family:

- All planned fixtures pass free normal-run checks on both sides, including legal
  ISR/fire missions, mirror parity, synchronous capture and prompt provenance.
- At least 95% of planned pilot decision slots return schema-valid responses;
  retain genuine empty orders. No output-limit truncations. For runs ending early,
  count only slots before termination in this denominator.
- At least 95% of issued orders pass request-time legality validation; separately
  report later execution failures due to changed state, not model syntax mistakes.
  Zero issued orders gives undefined legality, not a pass on activity coverage.
- Every model/family yields at least one uninterrupted 12-decision segment across
  its two side runs; inspect action coverage, contact timing and empty-response
  rates. Do not demand every action type or a desired behavioral difference.
- Review per-model prompt/output distributions, billed reasoning, failure rate and
  median/p95 latency; reprice the remaining matrix and forecast completion time.

If a gate fails, fix the interface or fixture and repeat the affected pilot cells
within its budget; retain failures as provenance. If a candidate remains
incompatible, return to model selection before main collection. No test scores
are available or used at this stage.

## Identification and country analysis

Compare logistic regression, structured causal attention and snapshot CNN on the
same six-decision windows, stride three. Compare chain lengths 1, 3, 6 and 12 at
shared ending decisions that have 12 valid consecutive records, so longer chains
do not select a different evaluation population. Choose hyperparameters on the
development groups and report all predeclared chain lengths on final test groups.
Keep an additional six-step result using all eligible six-step windows, labelled
separately. This needs aligned-window preparation beyond the current export defaults.

Use training-only preprocessing, equal run weighting, and mean window probabilities
for the prespecified whole-run prediction. Report balanced accuracy, macro F1,
confusion matrices and run/group counts alongside majority-class baselines
(balanced design: 25% for model ID). Short/no-window runs remain in coverage
counts with no prediction. Bootstrap uncertainty at matched-group level, not
window level; four test groups make intervals exploratory. Report per-family and
per-side performance. A shuffled-history comparison can test temporal-order value
without claiming that longer context alone establishes decision-chain reasoning.

For behavior, prespecify order-type shares per valid response, no-order rate,
ISR-launch frequency and time to first expansion order; report runs with no such
order as censored at termination. Compare models within matched groups, then
show equal-weight averages of the two developers per country. Later states differ
because earlier choices differ; full matches do not isolate choices at identical
later situations. Do not count windows as independent country replications.

Optional country-label generalization uses four fixed folds: train on one US and
one Chinese developer and test on the other US and Chinese developer (all 2 x 2
training-pair choices). Use only train scenario groups for fitting, development
groups from the training developers for tuning, and final-test groups from the
held-out developers for scoring. Report each fold and its 50% balanced baseline;
folds reuse developers and are not four independent country experiments. This
analysis follows model identification; order-type prediction remains deferred.

## Token budget for review

Planning case: **8,000 input and 1,000 total billed output tokens/attempt**, no cache
savings, full-length runs, no retries. This is an assumption, not a measurement
of these models on prompt v2. Costs use `calls * (input_tokens * input_price +
output_tokens * output_price) / 1,000,000`.

| Model | Pilot 248 calls | Full 2,912 calls | Combined 3,160 calls | Stress case combined |
| --- | --- | --- | --- | --- |
| GPT-OSS | $0.05 | $0.58 | $0.63 | $3.14 |
| Qwen | $0.27 | $3.20 | $3.48 | $21.91 |
| Scout | $0.27 | $3.20 | $3.48 | $15.35 |
| DeepSeek | $0.45 | $5.24 | $5.69 | $26.91 |
| Total from unrounded values | **$1.04** | **$12.23** | **$13.27** | **$67.31** |

Stress case: 24,000 input and all 8,192 output tokens on every request, still
without retries. A 25% contingency gives **$16.59 planning / $84.14 stress**;
it does not cover a retry at every decision. Propose a **$100 combined spending
ceiling**, with separate pilot and main allocations below. These are proposed
guards, not configured limits or spending permission.

| Model | Pilot allocation | Main allocation | Combined ceiling |
| --- | --- | --- | --- |
| GPT-OSS | $1 | $4 | $5 |
| Qwen | $4 | $26 | $30 |
| Scout | $3 | $22 | $25 |
| DeepSeek | $4 | $36 | $40 |
| Total | **$12** | **$88** | **$100** |

The ceiling stops work; it does not guarantee all runs finish. Charge every
attempt, including uncertain failed requests, against a persistent ledger across
helper restarts/resume/pilot reruns. Separate stage limits must not reset prior
spending. Reserve the next worst-case attempt before sending it, including the
local budget margin. Up to 6,320 attempts/model if every slot retries once is a
call ceiling, not a funded promise. Main collection needs a revised pilot-based
forecast and explicit authorization. Never increase a limit automatically.
Token costs exclude account funding fees/taxes and local electricity/hardware;
no paid classifier training is proposed.

## Time budget and implementation dependencies

At 12,640 responses, sequential API waiting alone is about **17.6 / 35.1 / 70.2
hours** at 5 / 10 / 20 seconds per response, plus simulation/capture overhead and
retry delays. Maximum simulated time is 32 hours full collection plus 2.7 pilot
hours; headless acceleration means this is not a wall-time estimate. Do not use
the old 4-6 hour collection estimate for this matrix. Measure pilot wall time
before committing to the full schedule.

Proposed active effort: fixtures/runner and free checks 4-6 h; pilot review and
data QA 1-2 h; loaders/training/evaluation 6-8 h; report/slides 4-6 h: **15-22
additional active hours**, not a revision of measured past effort. Target free
fixtures by Nov 29, separately authorized pilot Nov 30, main collection Dec 1-3,
analysis Dec 4-6, slides Dec 7, and final report/code by Dec 11. If the pilot
forecast exceeds the available collection window, review scope before starting;
preserve matched cells and evaluation partitions when reducing it.

Before any paid pilot:

1. Implement the four fixtures, independent map/RNG seeds, explicit group/seed
   table and expanded pilot selection through the existing research runner.
2. Freeze exact initial state and observation fixtures; verify both sides through
   free mock runs and inspect synchronized tactical images and prompt size.
3. Verify endpoint schema/settings, bounded retries and cumulative stage/model
   budget guards; prepare a new v3 executable JSON with collection identity and
   fingerprints. The old v2 JSON remains unchanged and is superseded in scope.
4. Present the frozen free-preview evidence and pilot budget for authorization.
   After a paid pilot, review quality/cost/time before full collection authorization.

Planning acceptance: four-model selection recorded; matrix and partitions count
to 128 main plus 32 pilot runs; costs recomputed from cited host prices; runner
gaps and unimplemented settings identified; no paid calls, training or runner
configuration changes made for this planning deliverable.
