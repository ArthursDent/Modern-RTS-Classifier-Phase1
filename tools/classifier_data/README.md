# Commander classifier data

Prepare matched data for four separate commander-identification classifiers
(`dataset.json:models` numbers them):

| # | Model | Input for a shared decision window |
| --- | --- | --- |
| 1 | Logistic regression baseline | Mean of numeric situation and order features (`baseline.csv`) |
| 2 | Structured model with causal self-attention | Ordered situation, legal choices, and chosen-order records; elapsed times |
| 3 | CNN with order parameters | `samples/*-params.png` (spatial parameters drawn) plus the exact `params.csv` vector, joined before the classifier head; combine frame probabilities over the window |
| 4 | CNN, image only | `samples/*.png`: chosen-order overlays and order-type counts, no parameters; combine frame probabilities over the window |

Model 3 sees the same order numbers as model 1, so it is a hybrid. Model 4 keeps the
image-only question ("does seeing the battlefield help?") clean.

Model 3's image adds, over model 4's: route bends (north/south lane through a point offset
20% of the home-objective span), end markers by strike priority, fire-mission discs sized by
the firing unit's blast radius with ring width = salvos (max 5), UAV launch rings sized by
airframe and coloured by role, and withdraw-threshold rings around ordered units.
`params.csv` holds the build_dataset order columns (`dataset.json:param_columns`) plus
`trade_quantity`, `launch_size_*` and `lay_guns_automatic`. Fit its scaler on training groups only.

`--review-only` also labels scripted commanders (`scripted:<personality>`) so scripted
stand-in recordings can exercise the pipeline; those exports stay `training_eligible: false`.

These compare complete approaches, including representations and access to temporal
structure. They do not isolate architecture as the only experimental difference.
Logistic regression is a classification baseline; ordinary least-squares regression
is not the intended model. Also report the majority-class baseline.

## Export

Requires Python and Pillow (available in the bundled Codex Python runtime).
Select recording folders explicitly, after reviewing collection quality and choosing
the latest recording for each planned match. Do not select archived originals and
their replacements together. No APIs or running game are required.

```
python tools/classifier_data/prepare_comparison.py --matches data/matches --match-id MATCH_A --match-id MATCH_B --window 6 --stride 3 --out outputs/comparison-v2
```

The output folder must be new or empty. Sources must have `manifest.json` and
nonempty `decisions.jsonl`; missing sources fail instead of silently yielding an
apparently complete experiment. Malformed JSON also fails. Mock requests, API
failures, unlabelled/scripted decisions, pilot folders, and replays are excluded
or refused. Real empty-order decisions are retained.

For explicit pilot pipeline inspection, add `--review-only`. This permits pilot
sources while retaining chronology, fingerprint, spatial and prompt checks and
failure/mock exclusions. `dataset.json` then marks `review_only: true` and
`training_eligible: false`. Do not train on these inspection exports. The default
still rejects pilots by folder prefix or manifest flag.

When a source has `recording-status.json`, ordinary exports also require
`recording_status: complete`. The numeric dataset builder skips pilot manifests
and non-complete statuses too. Inspection mode may read a valid interrupted
recording, but it still refuses malformed JSON and marks the result ineligible
for training. Absence of a status file preserves the historical recording contract.

- `index.jsonl`: label, run, matched group, time, source line, and paired file paths.
- `samples/*.json`: request-time observation, legal actions, legal-option counts,
  events, and chosen orders. No current execution outcomes, provider information,
  model annotations, retained prose, privileged evaluation state, or state hash.
- `samples/*.png`: synchronized 512 x 512 overhead diagrams reconstructed from
  that exact observation, with chosen-order overlays. These are not 3D screenshots.
- `windows.jsonl`: ordered sample references and times shared by all three models.
  A failure or missing decision breaks a sequence. When cadence is recorded, a
  time gap greater than 1.5 times that cadence also breaks it.
- `baseline.csv`: means of numeric features for exactly those windows. The first
  four columns are identifiers/labels, never input features. Current execution
  rejection counts are excluded because they occur after the choice.
- `dataset.json`: export version, counts, vocabulary, feature columns, and source/
  exporter hashes. `provenance/` preserves source manifests outside model inputs.

New experiment runs enable `capture_spatial` automatically. Other commander matches
can opt in through the same match configuration flag. Each observation includes a
`spatial-v1` grid captured before requesting orders: public terrain, high ground,
and separate ordinary-infantry/vehicle detection masks from that faction's own
observers. Grid time/tick must match the decision context; the exporter rejects
mismatches and incomplete or invalid layers. The helper also supplies these grids
to the model, encoded as row-major [value,count] runs. Grid width is 32 cells;
height follows map aspect ratio up to 64. Detection is sampled at cell centres,
not a guarantee of detecting every target throughout a cell or every stealth type.

Every successful helper response now includes the exact shared system/user prompt
and response schema plus their combined fingerprint in `provider.usage.prompt`.
The exporter validates that fingerprint and archives the copy in
`provenance/prompts/`; the index references its hash, never as a model input.
Research manifests retain plan, source/workbook hashes, revision, and a collection
fingerprint. Exports refuse mixed collection fingerprints (including mixing a new
fingerprinted recording with an old unversioned one). Future collections must use
a new experiment name/folder so the resumable runner does not skip old match IDs.

If no window is long enough, the index and samples still export, but there is no
`baseline.csv`. A window of six and stride of three are provisional defaults,
not an approved final experimental protocol or sample-size guarantee.

## Image convention and limitations

Friendly home is at normalized (0,0), the primary enemy objective at (1,0).
With spatial capture, the entire recorded public map bounds are rotated into that
frame and fitted into the map panel at a fixed scale per run, preserving aspect
ratio. Terrain colors encode surface type, with high ground brightened slightly.
Cells where ordinary infantry would be detectable are brightest; vehicle-only detection is
intermediate; otherwise public terrain is dimmed. Enemy objects still come only
from recorded reports, never from hidden world state. Without spatial capture,
legacy records use the fixed normalized extent
x from -0.25 to 1.25 and y from -0.75 to 0.75. A changed home/objective within a
run is refused. Friendly objects are blue, current enemy contacts red, remembered
reports amber, objectives neutral, and order paths purple (HE missions amber and
smoke missions pale grey). Artillery has triangular
symbols and buildings square outlines. Health is shown by a small bar.

The right panel has fixed rows from `dataset.json:action_panel_rows`: each row is
an order-type count, capped visually at ten. A bottom white marker indicates an
empty response. Orders targeting a known objective, contact, site, or expansion
get paths from selected friendly units. Unsupported/unresolved named targets and
out-of-bounds position occurrences are counted in the index, not silently treated
as complete visual coverage. IDs, model names, faction names, and prose are not
printed in images. The legacy `set_economy` row remains for historical records;
artillery actions and `breach` have dedicated rows/features. Export format
`commander-comparison-v3` adds the `breach` row and `order_breach` feature for the
shared factual interface v5. Re-export older datasets before comparing numeric
columns or image panels; keep the original collection/prompt provenance.

This image format does not encode all structured attributes: numeric order
parameters, exact report ages, resources, and detailed unit types are not fully
represented. Units/buildings are drawn only where the observation gives positions.
For legacy records without spatial capture, the background remains unknown;
terrain and visibility are never reconstructed from omniscient world evaluation.
Document these representation differences in the report.

## Training contract

Keep every run with the same condition and seed in one partition, including both
models and both sides. For recordings without a condition, the match folder is
the group. Fix one reviewed train/development/test group assignment and reuse it
for all three models; this exporter intentionally does not pick test groups.
Do not combine unrelated prompt/game revisions just because feature shapes agree.

Treat structured JSON as an intermediate format, not a tensor ready for training.
An attention-model loader must select numeric/categorical fields, normalize
positions consistently, use arbitrary entity IDs only to join orders to entities,
omit absolute faction labels and free text, encode variable entity/order sets,
and create padding and causal attention masks. Fit scalers and learned vocabularies
on training groups only. CNN normalization must also use training data only.

Use identical window IDs for evaluation. Train the CNN on frames from training
groups only, then aggregate its frame probabilities over each shared window.
For the structured sequence model, classify using only that window and its past
steps, with no look-ahead. Logistic regression uses `baseline.csv` feature columns.
Select hyperparameters and probability aggregation using development groups.
Report balanced accuracy, macro F1, confusion matrices, and whole-run predictions,
with independent run/group counts alongside correlated frame/window counts.
Account for unequal run lengths so long surviving runs do not dominate training.

## Current collection prerequisites

The user chose fresh collection rather than recovering historical recordings.
Prepare a new named experiment with frozen settings before real training.
Use the synthetic review fixture only to inspect the pipeline, never for accuracy.

`experiments/commander-comparison-v2/plan.json` is the prepared fresh plan: same
iteration models/hosts/caps and 24 matched runs, with `fire_support_start` enabled.
Each faction receives one additional 105 mm battery, one Drone Infantry operator,
and three Small ISR UAVs. This supplies usable choices without forcing their use;
the guns start packed. Plan listing and one 20-second free mock run were verified
(3 decisions per side, no helper errors, synchronized grids and hashes checked).
The mock recording is excluded from training. No paid collection has started.

Standard commander prompt v2 and `fire_mission` are implemented for both factions.
Missions select ready guns, a named target, HE/smoke, and 1-10 salvos per battery.
HE can use a stale contact; aim binds to the report in the original decision
observation and never tracks unseen movement. Safety is rechecked each salvo;
after its quota a battery holds fire. Existing movement, hold, and gun-stance
orders cancel a mission. Mission state persists in unit saves (save version 77).
No new price or ammunition economy was introduced; missions reuse existing HE,
smoke, range, deployment, reload, and damage rules. No paid collection or model
training is started by this exporter.
