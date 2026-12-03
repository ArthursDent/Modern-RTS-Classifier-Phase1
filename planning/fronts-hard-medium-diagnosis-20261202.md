# Fronts Hard versus Medium diagnosis

2026-12-02. Free scripted matches only; gameplay sources unchanged from the pre-Main verification in `2b311e5`. This is a diagnosis, not a validated tactics fix.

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

## Next scoped change

Implement a Hard-only Fronts recovery operation for a lost home outpost. Keep the surviving point's defence requirement and actual threat checks; explicitly choose the lost point, permit a ready recovery force to launch, and prevent the ownership-count rule alone from recalling that recovery force. Preserve Medium/Easy and Construction-Center map behaviour. Verify order selection, defence retention and recall behaviour with focused fixtures, then repeat these four matches before a broader three-map ordering sweep. Do not claim this alone restores overall Hard > Medium; the opening and army mix can still matter.

Historical `planning/model-interface-v10-freeze.json` remains unchanged. A later paid collection must fingerprint its actual sources in a new collection; these diagnostics do not authorize Gemma validation or Main.
