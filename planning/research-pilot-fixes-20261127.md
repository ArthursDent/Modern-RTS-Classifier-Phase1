# Two site pilot fixes

November 27, 2026. The four mechanical issues from the pilot review are fixed in
the isolated `research/review-20261127` worktree. This is a **free-tested fix
candidate**, not a newly model-tested version or clearance for formal collection.
No additional paid calls, collection or training were started.

## Changes

- Both opposing sites now receive capture gold/population at their own building
  rates. Public ownership changes reach both commanders, while credited income
  remains site-local. Public capture objectives are available by name; hidden
  contestants are not exposed. Each side also retains its own trade book.
- Normal world factory completions close the correct commander's queued order,
  identify the produced unit and add completion feedback once. The normal
  faction-aware Commander-service check is reused, including carried Commanders.
- Fire-mission offers bind one battery, ammunition and in-range targets together.
  HE offers respect known reports and friendly blast space; stale reports remain
  legal. Packed, moving and reloading guns receive no immediate fire-mission offer.
  UAV offers exclude unavailable roles and restrict FPV to current in-range contacts.
- Prompt v4 retains all separate fire offers, numeric gun ranges, launch errors,
  public capture information and unit-built events. The previous compactor dropped
  numeric ranges and would overwrite all but the last fire-offer entry. These are
  interface corrections, not evidence that every earlier rejection reflected poor
  model capability. Execution still checks current state and may reject conflicting
  or stale orders.
- Recording rows flush before the next provider request. A real forced-timeout
  test confirms that two completed large JSONL rows survive while the process waits
  for the next provider. A kill during a write can still produce an incomplete row;
  malformed JSON remains refused, and originals are never silently repaired.
- Pilot slots keep their match ID and atomic complete/failed/interrupted status,
  including hard timeouts and partial result lines. Simulation-time draws count
  as completed games; wall-time cutoffs do not. Stale results are rejected. One
  failed slot leaves untouched slots available to test, but prevents a combined
  automatic export. Both dataset builders reject non-complete status for ordinary
  training exports. Inspection exports remain explicitly ineligible for training.
- Existing evidence is checked before any network call or metadata write. The new
  identity is `two-site-review-fixes-20261127`; it cannot overwrite or pool with the
  frozen pilot. The proposed wall limit is 2,400 s/model, following the earlier Qwen
  timeout. This does not improve endpoint latency or authorize another paid batch.
  Monetary/call guards remain $3/model and 40 attempts; a new paid pilot requires
  authorization. There is no automatic in-match resume or fresh allowance.

## Verification

- All **18 commander GDScript suites PASS**, including live/duel behavior, replay,
  economy, aircraft, external mock helpers, faction parity and the new action-offer
  checks. This wider run completed in 284 s.
- Final **6/6 PASS** after the last changes: commander helper, classifier comparison,
  interruption/status checks, opposing-site fix acceptance, normal world model
  duel with mock providers, and existing two-site capture integration (78 s).
- Fresh free five-minute scripted pair: **31 decisions per side, 29/29 issued
  orders accepted, 17 unit-built events recorded**. It verifies one economy advance
  per site per actual physics tick. No model helpers are used by this run.
- Direct opposing-site acceptance checks exact own-site capture gold/population,
  public capture feedback, independent queued production and each produced unit's
  order completion. Commander prerequisites preserve the active perspective, and
  normal ticks retain both trade books.
- Free prompt preview and tactical snapshot generated from the new scripted
  recording. Snapshot visually inspected: zero clipped positions and zero unresolved
  targets. Output: `outputs/two-site-review-fixes-20261127/free-prompt.json` and
  `free-snapshot.png` inside the research worktree.
- Existing pilot/data safeguards tested: ordinary export and the numeric builder
  reject interrupted recordings even when their JSON is valid; preflight/paid
  entry points reject existing ledgers before network calls or metadata changes.
- Whitespace check clean. The full game regression suite was not rerun. The new
  focused world fixture still reports a small Godot resource warning at process
  shutdown (9 ObjectDB instances / 2 resources); its assertions pass and each test
  process exits. Cleanup of that test-only warning is deferred.

## Frozen evidence and next action

Original model-tested source stays at tag `research-pilot-20261127` (`3cfa1a2`).
Its review remains [the original pilot review](research-pilot-review-20261127.md),
with its original acceptance rates and Qwen timeout unchanged. The verified archive
`outputs/research-pilot-evidence-20261127.zip` in the main workspace is unchanged;
its SHA-256 is `370bdd350882144218dd19a0c492d8f21c1de20ecdbb705f89e815211890d816`.
The new source candidate is labelled `research-fixes-20261127` after committing.

**Next action:** review a new bounded quality pilot on this candidate before any
formal collection. No new model order-acceptance rate or endpoint timing has been
measured. The four scenario families, broader run matrix and its budget remain
separate proposals. Multi-site control, authored defensive-work sites, additional
rail/pipeline/logistics JSON commands and ordinary save/load of the opposing-base
fixture remain outside this harness. In-progress interrupted games restart as new
runs after review, rather than resuming from an ordinary world save.
