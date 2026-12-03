# Fronts Hard versus Medium diagnosis

2026-12-02. Free scripted matches only. The baseline diagnosis used unchanged gameplay sources from pre-Main verification `2b311e5`; the scoped recovery fix was then implemented and verified below. The broader sweep and full regression are complete; Fronts control-time ordering remains inverted.

## Acceptance check

Trace `infantry_rush` and `drone_raid`, with Hard on each side, through the normal workbook-backed Fronts world entry point, `start_1`, 1,800 simulated seconds. Require exact agreement with the completed post-Bundle-B sweep on result, time, outpost-seconds, ownership changes, units built and rejected orders. Capture posture, attack readiness, assignments and local defence every 30 seconds.

Evidence lives in `outputs/fronts-hvm-diagnosis-20261202/`; the isolated tracer and comparison script are in `outputs/medium-debug/trace_fronts_hvm.gd` and `analyze_fronts_hvm.py`. Temporary regression entry points exercise `tools/fronts_match.gd`; they are removed after completion.

**Verification passed:** 4/4 normal-entry-point diagnostic runs through `tools/run_regression.py` (928 s wall time total, two workers), with exact agreement on all six comparison fields and zero rejected orders. `analysis.json` records the counts below. After the first loss, all 119 sampled massing states carry `defend_first`; no lost point is recaptured. Samples are 30-second observations, not a count of every commander decision.

| Strategy | Hard side | Result from Hard | Hard / Medium outpost-seconds | First outpost lost at | Blocked massing samples after loss |
| --- | --- | --- | --- | --- | --- |
| Infantry rush | Red | Timeout | 2652 / 4548 | 852.2 s | 30/30 |
| Infantry rush | Blue | Loss | 2634 / 4518 | 846.8 s | 31/31 |
| Drone raid | Red | Timeout | 2503 / 4697 | 703.6 s | 37/37 |
| Drone raid | Blue | Timeout | 2989 / 4211 | 1189.5 s | 21/21 |

## Confirmed mechanism

Hard's recovery after losing an outpost has two unconditional barriers:

- `campaign/commander/difficulty_strategy.gd:491`: `_secure()` returns false with fewer than two held outposts, even when the remaining outpost has its required defence and no enemy nearby.
- `difficulty_strategy.gd:858`: `_waves()` adds `defend_first` and sets the ordinary attack threshold to infinity while insecure. More troops or better odds cannot clear that barrier.
- `difficulty_strategy.gd:995`: `_lifecycle()` recalls a distant active wave when fewer than two outposts remain. A launch-only exception would still encounter this separate recall rule.

Counter-attacks bypass the ordinary launch gate, but need a recently broken attack at a held point (`_counter()`, line 556). They are not a general recovery path. In the two drone traces, Hard makes six/four counter-attacks overall, yet never retakes the lost point.

At 1,800 s, drone-raid Hard Red has 7,452 spare HP against a 900-HP threshold; Hard Blue has 8,789.6. Both remaining posts are quiet, the recorded required attack odds are zero, and `defend_first` is the sole readiness blocker. This proves the late stall is not simply insufficient army strength. The ordinary target is also still an original enemy outpost, so removing the veto alone would not guarantee a home-outpost recovery order.

The initial defeat needs separate attention. In drone-raid, Medium first attacks at 120–122 s and Hard at 217–219 s. Hard reserves its opening force across posts/bunkers and recalls surplus to staging. In infantry-rush, Medium buys 11 Bradleys in each orientation while Hard buys none: Medium's development adds them, while Hard retains its strategy's original mix. With Hard Blue, Medium first attacks at 31 s versus Hard's 277 s; at 900 s, Hard has 8,100 spare HP against a 600-HP threshold but only `defend_first` blocks it. These observations do not establish that either opening policy should be removed.

## Agreed fix scope

Implement a Hard-only Fronts recovery operation for a lost home outpost. Keep the surviving point's defence requirement and actual threat checks; explicitly choose the lost point, permit a ready recovery force to launch, and prevent the ownership-count rule alone from recalling that recovery force. Preserve Medium/Easy and Construction-Center map behaviour. Verify order selection, defence retention and recall behaviour with focused fixtures, then repeat these four matches before a broader three-map ordering sweep. Do not claim this alone restores overall Hard > Medium; the opening and army mix can still matter.

## Scoped fix implemented and verified

`difficulty_strategy.gd` now derives a recovery target when Hard has one remaining Fronts outpost and an unheld home point. It prioritizes that home point over weak-lane sorting, cancels preparation at a different enemy point, and avoids borrowing the surviving post's guards for lane counters. Ordinary recovery uses the same remaining-post defence, threat, quiet-time, strength, recon and preparation checks. An active recovery wave is exempt from recall based solely on having fewer than two holds; a critical threat at the surviving post still recalls it. All new branches are Hard/Fronts-only. No saved fields, interface/schema, workbook values or UI changed.

**Checks passed:** nine focused Godot suites (`commander_improvements`, `commander_difficulty`, `commander_policy`, `commander_personalities`, `commander_replay`, `commander_lifecycle`, `fronts_commander`, `fronts_blue_commander`, `world_save`) and four full workbook-backed matches. Fixtures cover both sides, guard retention, weak defence, active/recent threats, save/restore of recovery, ordinary wave recalls, cancellation/escort recall of unrelated preparation, and unchanged Medium targeting. The new recovery fixtures failed before the fix. Final improvements-suite recheck also passed after normalizing its threat fixture to three enemy reports.

The four repeated matches share identical source hashes throughout, preserve the baseline's first loss exactly, and have zero rejected orders. Each launches recovery at its lost home point. Evidence: `outputs/fronts-hvm-recovery-20261202/` (`comparison.json`, `focused-results.json`, `match-and-lifecycle-results.json`, source hashes, per-match JSON and logs); comparison script `outputs/medium-debug/analyze_fronts_recovery.py`. Temporary regression entry points were archived there and removed from `tests/`.

| Strategy | Hard side | First recovery attack | Home point retaken | Hard / Medium outpost-seconds | Hard change from baseline | Result from Hard |
| --- | --- | --- | --- | --- | --- | --- |
| Infantry rush | Red | 854 s | South at 1204.1 s | 2910 / 4290 | +258 | Timeout |
| Infantry rush | Blue | 849 s | South at 1193.6 s | 3068 / 4132 | +434 | Timeout (previously loss) |
| Drone raid | Red | 1144 s | No | 2503 / 4697 | 0 | Timeout |
| Drone raid | Blue | 1208 s | No | 2989 / 4211 | 0 | Timeout |

Both drone orientations launch two recovery waves, so their unchanged scores no longer reflect the ownership-count launch deadlock. They still fail to capture. Infantry Blue now lasts the full 1800 s rather than losing at 1788.8 s; its control-time delta includes that longer survival. This fixes recovery behaviour, not the full Hard-versus-Medium ordering. At this stage, the broader sweep and full regression were still pending; both were subsequently completed below.

## Broader three-map sweep (2026-12-02)

The requested post-recovery sweep completed through `tools/strategy_batch.py`: six mirrored strategies, both Hard/Medium orientations, all three maps, `start_1`, seed 1, 1,800 simulated seconds, six workers. **36/36 saved, zero errors, zero rejected orders, exit 0.** Final source hashes exactly match the starting manifest. Evidence: `outputs/strategy-batch/gate1-hvm-recovery-20261202/` (`manifest.json`, `results.json`, `summary.md`, `verification.json`, per-match JSON/logs); reproducible comparison: `outputs/analyze_hvm_recovery_sweep.py`.

| Map | Hard wins | Medium wins | Timeouts | Previous Hard W/L/T | Mean Hard / Medium outpost-seconds |
| --- | ---: | ---: | ---: | --- | --- |
| Original | 8 | 2 | 2 | 8/2/2 | N/A |
| Two-site | 6 | 3 | 3 | 6/3/3 | N/A |
| Fronts | 3 | 0 | 9 | 3/1/8 | 3285 / 3619 (previously 3228 / 3673) |
| All | 17 | 5 | 14 | 17/6/13 | Fronts only |

All 24 Original/Two-site cells reproduce the previous sweep on result, time, control time, ownership changes, builds and rejections. All four focused Fronts infantry-rush/drone-raid recovery matches reproduce exactly on those fields. Across the remaining Fronts strategies, winners, finish times and ownership/control-time results are unchanged; only air Hard Red and turtle Hard Blue have small build-count differences. Infantry-rush improves by +258/+434 Hard outpost-seconds, and its Hard Blue loss becomes a timeout. Drone-raid still fails to retake its lost point in both orientations.

The scoped recovery fix is validated more broadly, but **Fronts control-time ordering remains inverted** by about 334 mean outpost-seconds. **The user accepted balance as complete on 2026-12-02.** This gap is an accepted limitation; further opening/army-mix diagnosis or tuning is not queued unless requested.

**Full regression passed: 256/256 suites**, `tools/run_regression.py --workers 6`, 1730.4 s, exit 0, including the free localhost mock-helper suites. Archived results/logs: `outputs/regression/hvm-recovery-20261202/`. The separate Gemma session edited helper budget, runner and lineup during verification; a final helper/model-runner recheck passed **2/2 suites (44 + 5 Python tests)** with those three source hashes unchanged across the recheck. Sweep gameplay-source hashes were checked again after regression and still match the manifest. No additional visual playtest was run for this verification-only task.

Historical `planning/model-interface-v10-freeze.json` remains unchanged. A later paid collection must fingerprint its actual sources in a new collection; these diagnostics do not authorize Gemma validation or Main. The user reports Gemma testing in a separate session; this task leaves its plans, recordings and budget state to that session.
