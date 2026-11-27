# Updated two site commander review

Isolated development pilots on map `two_site_slice_2b_v1`, using one prepared
opposing southern base per commander and workbook balance. The world subclass
uses normal world physics and site economy steps; Match supplies observations,
legal actions, validation and recording. It never runs the old Match economy loop.

Each base additionally receives one fielded Commander, one packed 105 mm battery
and three Small ISR UAVs. Blue balanced versus Red aggressive is the free check.
Model pilots replace Blue only; every model meets the same Red policy and seed.
Prepared Blue/Red templates differ, so this is interface/development evidence,
not a side-balanced experiment or a test of country behavior.

Run `tools/run_regression.py test_two_site_commander_review` for the free
five-minute scripted test. The check verifies actual map homes, faction ownership,
separate spending, repeated decisions and exactly 18,000 economy steps per side.
Recordings stay in this worktree's ignored `data/matches/pilot-*` directories.

`python tools/two_site_review/run.py --preflight` checks the API catalogue/key
without calling models. `--paid` runs exactly four pilots, one per selected model,
at most 300 simulated seconds each, plus a small schema probe per model. The
authorized ceiling is $3/model, $12 combined, including probes and repair attempts;
40 outbound attempts/model, 8,192 output tokens, low reasoning where supported.
Helpers use ports 18871-18874 with persistent budget ledgers. Existing ledgers or
results prevent another paid invocation from creating fresh allowances.

DeepSeek is pinned to Pearl Research's FP8 endpoint: its own host failed the
structured-output compatibility check before any model call. The model ID stays
unchanged. Four successful pilots pass through the normal comparison exporter
with `--review-only`, creating structured examples, PNGs, numeric windows and
provenance in `outputs/two-site-model-review/inspection-export`. Its dataset is
marked `review_only: true` and `training_eligible: false`. The default exporter
still rejects pilots, including renamed folders with the pilot manifest flag.

The source fingerprint includes the shared campaign, world and harness code,
workbook, map source and exact shared prompt v3. Gameplay development in the main
workspace cannot affect this worktree. Any change to hashed sources stops further
model runs. Paid recordings retain exact prompts/schema outside classifier inputs.

This first fixture has no authored defensive-work sites, rail/pipeline/logistics
JSON commands or multi-site control. These actions must not be invented by a
model. Normal hauled-material restrictions remain active. This harness does not
install a player-facing game mode or add support for loading these two-opponent
fixtures with the ordinary same-team save loader. Runs reset from constructors;
do not use an ordinary world save as a resumable pilot. Formal collection and the
four-family research matrix remain separate and unauthorized.
