# Two site commander pilot review

November 27, 2026. The collection/export pipeline passed an inspection test on
four fresh model pilots. **Formal collection is not cleared.** Order acceptance,
the Qwen endpoint's wall time, and opposing-site integration need work first.
No classifier training or accuracy evaluation was performed.

## Frozen version and scope

- Gameplay checkpoint: `93d0814`; tested research source:
  `3cfa1a2b2dd73f4cf078bf84b64a019bbc1d886d` on `research/review-20261127`.
- Worktree: `outputs/research-review-20261127` inside the main project (removed after the
  merge; its ignored recordings and outputs were copied to the same relative paths
  in the main folder). Gameplay
  edits in the main working copy were left separate.
- Map: `two_site_slice_2b_v1`, the updated two-site location, with **one opposing
  southern base per commander**, as selected by the user for this first test.
- Normal world physics and workbook balance, normal hauling restrictions, separate
  site economies, ten-second decision cadence, fixed 60 Hz ticks and combat seed
  2711. Simulation pauses while a provider answers.
- Existing prepared Blue/Red templates; each additionally receives one Commander,
  one packed 105 mm battery and three Small ISR UAVs. These template loadouts differ;
  this is an integration/pipeline pilot, not a side-balanced behavioral experiment.
- Free scripted pair: Blue balanced versus Red aggressive, 300 simulated seconds.
  Model pilots replace Blue with one of the four models, against the same Red.
- Shared instructions updated to prompt v3: actual map/home coordinates, site-local
  resources, hauled materials, construction/queue progress, Commander prerequisites
  and the meaning of execution feedback. Helpers preserve exact prompts/schema.
- Four model slots authorized, with persistent $3/model limits ($12 combined),
  40 outbound attempts/model, 8,192 output tokens, low reasoning where supported.
  Provider sampling defaults were used; the formal proposal's explicit temperature
  and top-p settings have not been implemented by this pilot.

Collection fingerprint:
`7fd44cf12233d491f2244411daa7be601f5a3c92e43aba1f481ef6329c4688a6`.

## Results

| Model and pinned host | Run status | Valid recorded decisions | Accepted / issued orders | Median reply | Wall time | Local USD charged or reserved |
| --- | --- | --- | --- | --- | --- | --- |
| GPT-OSS-20B, Darkbloom | 300 s draw | 31 | 7 / 14 (50.0%) | 5.42 s | 282.0 s | 0.003770 |
| Qwen3.6-35B-A3B, Darkbloom | Incomplete; 1,500 s wall timeout, complete replies through t=280 | 29 | 60 / 82 (73.2%) | 40.30 s | 1,500.3 s | 0.112251 |
| Llama 4 Scout, DeepInfra | Red victory at t=206.7 | 21 | 22 / 32 (68.8%) | 2.36 s | 132.6 s | 0.016800 |
| DeepSeek V4.1 Flash 1017, Pearl Research | 300 s draw | 31 | 34 / 40 (85.0%) | 7.53 s | 356.0 s | 0.019191 |

Total local charge/reservation: **$0.1520118149**, including schema probes and
repair attempts. Qwen has an uncertain in-flight request reservation retained
after termination; that component is not a verified final provider bill. All
helpers stopped. The two untouched model slots continued with their existing
ledgers after Qwen's timeout; GPT and Qwen were not rerun or given new allowances.
DeepSeek's own host failed the structured-output preflight before any model call,
so the same model ID was pinned to Pearl Research's compatible FP8 endpoint.

All completed replies had zero surfaced API-error slots. DeepSeek required one
additional JSON repair attempt after an empty response. Early terminal runs are
valid; Scout was not extended or discarded for losing. Empty decisions remain
behavior: GPT 18, Qwen 1, Scout 10 and DeepSeek 6. No model meets the proposed 95%
order-acceptance gate in this fixture. These are descriptive pilot observations,
not model rankings or country comparisons.

Common rejection findings:

- GPT: duplicate ISR launches, HE aimed at a non-contact target, packed/reloading
  guns. These constraints are already documented in the shared instructions.
- Qwen and DeepSeek: artillery/UAV targets beyond range; Qwen also attempted an
  attack UAV against a contact that was no longer current.
- Scout: stopped-operator and deployment requirements, invalid/missing order
  parameters and suppliers, repeated birthrate subsidy, and one unavailable unit.

The action catalogue offers broad unit/target lists rather than guaranteeing that
every combination is executable. Before interpreting rejection rates purely as
model capability, audit and expose per-unit range/readiness restrictions and
offer accurate choices. Keep instructions shared across models.

## Formal pipeline inspection

The canonical comparison exporter produced **112 synchronized structured/PNG
examples, 32 six-decision windows (stride three), four model runs and one matched
group**. There are no train/development/test partitions or accuracy results from
this one group. Export metadata is `review_only: true`, `training_eligible: false`.
The ordinary baseline builder skips pilot-prefixed recordings as well.

Verified on the real recordings:

- Exact system/user/schema prompt hashes and synchronous spatial time/tick agree.
- All four sources share the frozen collection fingerprint.
- Every window stays inside one run and group with consecutive decision indices.
- Provider metadata, annotations, privileged evaluation state and current execution
  outcomes are absent from structured sample top-level inputs; numeric features
  exclude current rejection outcomes. Raw entity/faction fields still require the
  previously planned loader filtering before any training.
- Scripted-opponent rows are excluded; genuine empty model responses are retained.
- Zero clipped position occurrences and zero unresolved order targets in the
  exported image index. The tactical contact sheet was visually inspected.
- Default export refuses an actual pilot recording. The unmodified, incomplete
  Qwen JSONL is also refused, even in inspection mode.

Qwen's hard stop left 29 complete model records and a 26,385-byte incomplete
trailing row. Its original recording was not edited. Explicit inspection copies
under `outputs/two-site-model-review/review-sources/` retain complete newline-ended
records; each manifest records original path/hash, retained byte count, omitted
trailing bytes and incomplete-run status. The other three copies retain all rows.
No missing choices or no-order responses were fabricated. The four-label export
uses those marked copies and remains ineligible for training.

## Game and collection readiness

The free five-minute scripted pair completed 31 decisions per side and issued 29
orders, all accepted. Both sides produced units and observed contacts. Focused
checks verified map anchors, faction ownership, independent spending, and exactly
one economy advance per site per normal physics tick. A rendered 20-second check
also passed; the opposing bases and updated map were visually inspected.

Open integration issues found during review:

1. The inherited capture-point update receives only Blue's economy in this
   one-opponent harness. Wire and test both sites' capture rewards before formal
   collection. These pilots are not evidence of symmetric capture economics.
2. Normal production completes through world steps, but this harness does not yet
   route completion callbacks back into both commander order books. No
   `unit_built` feedback events were recorded. Add the callbacks and focused checks.
3. A hard wall timeout can leave a buffered JSONL tail. Formal collection needs
   explicit interruption/flush/resume handling; the strict exporter correctly
   refused this case. Preserve originals and report any review derivation.
4. Qwen/Darkbloom did not finish this pilot inside the wall-time envelope. Review
   endpoint latency/settings and bounded time estimates before another pilot.
5. The harness has no authored defensive-work sites, multi-site control, or
   rail/pipeline/logistics JSON commands. It does not support ordinary save/load
   of the opposing-base fixture. These limits are recorded, not collection-ready
   support for the full two-site game.

Checks actually run: focused helper/fire-mission/world-harness checks 3/3 PASS;
classifier comparison/resume/helper checks 3/3 PASS; rendered normal-world smoke
PASS. Scripted 300-second harness checks passed repeatedly during implementation.
The full game regression suite was not rerun for this isolated harness.

**Next action:** fix opposing-site capture and production-completion feedback,
then free-check accurate range/readiness choices and interruption handling before
reviewing another paid pilot. Retain this frozen pilot baseline and its evidence;
use a new collection identity for subsequent game/prompt changes. The proposed
four-family 128-run collection remains unimplemented and unauthorized.

## Evidence locations in the research worktree

- `outputs/two-site-model-review/audit.json`: per-model counts, costs, rejections
  and export summary.
- `outputs/two-site-model-review/inspection-export/`: paired examples, windows,
  baseline CSV and archived prompt provenance.
- `outputs/two-site-model-review/inspection-contact-sheet.png`: first/last tactical
  examples for each model, labelled only in this review illustration.
- `outputs/two-site-model-review/scripted-map.png`: rendered updated-map check.
- `outputs/two-site-model-review/collection.json`, `plan.json`, `preflight.json`,
  `budget-*.json`, `game-*.log`, `pilot-results.jsonl`: frozen controls and receipts.
- `data/matches/pilot-two-site-review-20261127-*`: untouched original recordings.
