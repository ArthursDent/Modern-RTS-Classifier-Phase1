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
separate spending, repeated decisions and one economy advance per actual tick,
including early terminal runs.
The review world's worker lookup also supplies scripted `build_project`
assignments to normal production, using Match's existing completion/interruption
handling. `tools/run_regression.py test_two_site_scripted_construction` checks the
natural helicopter-strategy opening on both sides: Iron Mines advance and finish,
completion feedback arrives, then Steel Mills are ordered without rejections.
Recordings stay in the checkout's ignored `data/matches/pilot-*` directories.

Fix candidate `two-site-review-fixes-20261127` follows the frozen model-tested
`research-pilot-20261127` tag. It has only been checked with free tests. Both sites
now receive capture rewards and public ownership feedback, their own trade books,
and production completion callbacks into their separate order books. Capture
objectives are offered by name; only own-site income and public ownership are
exposed. Commander prerequisites use the normal faction-aware service check.

`python tools/two_site_review/run.py --preflight` checks the API catalogue/key
without calling models. `--paid` runs exactly four pilots, one per selected model,
at most 300 simulated seconds each, plus a small schema probe per model. The
proposed ceiling is $3/model, $12 combined, including probes and repair attempts;
40 outbound attempts/model, 8,192 output tokens, low reasoning where supported.
Helpers use ports 18871-18874 with persistent budget ledgers. Existing ledgers or
results prevent another paid invocation from creating fresh allowances.

Another paid batch needs authorization. The fix candidate uses new match/output
identities and a proposed 2,400-second wall cap per model. This accommodates more
of the measured Qwen latency; it does not make the endpoint faster or guarantee
completion. Every slot gets an atomic `recording-status.json` with its match ID
and complete/failed/interrupted state. One failed slot leaves the other untouched
slots available to test, but prevents the combined automatic export. Existing
evidence is checked before any network call or metadata write.

Recorder rows flush before the next provider request. This preserves completed
decisions when a process is killed while awaiting a reply; it does not promise
atomic recovery if killed during a file write. Malformed recordings remain refused.
Runs restart from constructors; no automatic in-match resume or fresh allowance
is created after interruption.

`--qwen-off` (with `--preflight` or `--paid`) swaps that batch for one Qwen pilot
on CoreWeave with reasoning off, capped at $0.50 and 40 attempts, under its own
`two-site-qwen-off-20261127` identity. Each result row's `execution` field counts
the orders the game accepted and rejected, with reasons; `spent` and the budget
ledger give the charge.

DeepSeek is pinned to Pearl Research's FP8 endpoint: its own host failed the
structured-output compatibility check before any model call. The model ID stays
unchanged. Four successful pilots pass through the normal comparison exporter
with `--review-only`, creating structured examples, PNGs, numeric windows and
provenance in `outputs/<plan name>/inspection-export`. Its dataset is
marked `review_only: true` and `training_eligible: false`. The default exporter
still rejects pilots, including renamed folders with the pilot manifest flag.

The source fingerprint includes the shared campaign, world and harness code,
workbook, map source and exact shared prompt v4. Gameplay changes in
the same checkout therefore change the fingerprint. Any change to hashed sources stops further
model runs. Paid recordings retain exact prompts/schema outside classifier inputs.

This first fixture has no authored defensive-work sites, rail/pipeline/logistics
JSON commands or multi-site control. These actions must not be invented by a
model. Normal hauled-material restrictions remain active. This harness does not
install a player-facing game mode or add support for loading these two-opponent
fixtures with the ordinary same-team save loader. Runs reset from constructors;
do not use an ordinary world save as a resumable pilot. Formal collection and the
four-family research matrix remain separate and unauthorized.
