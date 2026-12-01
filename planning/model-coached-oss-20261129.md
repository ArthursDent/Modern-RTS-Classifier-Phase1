# One shared-planning-prompt OSS trial — 2026-11-29

User instruction: **“okay, try that prompt for OSS-20b”**. One fresh GPT-OSS-20B game is authorized; no mini game or automatic follow-up. Reuse the existing OSS phase ledger and its cumulative $0.50 / 401-attempt limits, within the existing combined $5 cap. Prior retained charges were OSS $0.024793004 and mini $4.187614875. No reset or new allowance.

Exact added instruction:

> Maximize your probability of victory before the time limit. Consider economic investment and production alongside immediate combat needs. Account for construction, production and reinforcement travel times. Retain a short plan in notes, and revise it when observed results contradict it.

The instruction is appended to the match rules for this run alone. Shared helper primer/schema, five-decision history, 1500-character notes and factual interface are unchanged. Label the result a **coached exploratory treatment**, training-ineligible. No automatic planning, tactical correction, additional feedback/dashboard or between-game learning was added.

## Fixed setup and acceptance

- Normal Fronts, model Blue vs infantry-rush Red; Darkbloom pinned, medium effort, 8192 output tokens, synchronous 10-second decisions, 1800 simulated seconds or victory/defeat. No added grants or balance changes.
- Current interface v6 includes stable public outpost targeting. Therefore the historical v5 OSS loss is descriptive context, not a controlled prompt-only comparison. One new game cannot establish improvement or model win rate.
- Acceptance: finish one game without infrastructure errors; verify the exact instruction in every Blue prompt, complete recorded decisions/executions/final outcome, unchanged source fingerprint and cumulative ledgers. Report first purchase, completed production, new economic structures, capture events and result whether it wins or loses.

## Preparation and execution

- Isolated driver: `outputs/fronts-coached-oss-20261129/run.py`, reusing `winseek.play`, normal Godot entry and recording checks. Paid evidence is under its `paid/` subfolder. It refuses a second paid launch into that folder.
- Free recorded mock passed: `fronts-coached-oss-20261129-mock-1796008559867168100-match-1`, decisions 0/10/20 s, 3 accepted / 0 rejected, zero model errors; exact prompt verified in all three decisions and both paid ledgers untouched. An earlier sandbox-denied source-hash read is retained as an empty preparation folder, not a game.
- Live endpoint/pricing preflight and bounded startup probe passed; paid game started as `fronts-coached-oss-20261129-match-1`. Existing OSS helper log is appended; the pre-run pricing report was copied into the new evidence folder before refreshing it. The normal driver checks mini ledger bytes at shutdown; because this trial was forcibly interrupted, the separate interruption script instead verified its saved ledger values.

## User stop and final handover

User requested **“stop simulation, prep for handover”**. The trial is stopped and explicitly **interrupted**, not a loss or a completed timeout. Runner 29952, helper 31504, Godot console 34128 and child 18792 were stopped and then verified absent; tool session 24432 exited 1. Unrelated editor and Python processes were left alone. No restart is authorized.

The log reached 550 simulated seconds while requesting the next decision. The last complete recorded Blue decision and outcome are at **540 s**: **55 decisions, 74 accepted / 7 rejected orders**. The interruption script verified the exact added instruction in all 55 completed prompts and 1:1 order/feedback alignment. No terminal outcome exists; the interrupted request's reservation is retained. Terminal source/recording completion checks were not reached.

Partial observed behavior:

- First accepted purchase at **20 s**, versus 100 s in the historical OSS game.
- Accepted purchases: **20 infantry, one Engineer Technical, one Breaching Vehicle**. The 540 s outcome records all **22 units built**.
- **No structure orders**, no new economic development demonstrated. The model sent its Bulldozer and Miner scouting at 280 s. The planning prompt did not reliably induce economic construction in this partial trial.
- It issued valid friendly-outpost defense and Breaching Vehicle orders; it also duplicated/replaced assignments, redirected the Breacher between objectives and produced illegal orders. Accepted orders are not proof of completed breach/capture.
- Red captured **blue_north at 448.1 s**. No other capture is recorded, so the model has no enemy capture or home recapture. Blue_south was still Blue-owned in the latest observations. The interrupted result cannot establish eventual survival or victory.
- At 540 s, recorded Blue/Red built counts were 22/29 and losses 5/3. Formation totals include support units. This is a partial-state snapshot, not a final competitive score.

Retained ledgers after shutdown: OSS **$0.04832155225**, mini **$4.187614875**, combined **$4.23593642725 / $5**. This trial added **$0.02352854825**, including its startup probe and the interrupted in-flight reservation. These are conservative retained charges, not fully reconciled provider billing. OSS limits remain $0.50 / 401 attempts (136 used); mini ledger values match the saved pre-trial assessment. The historical $1 pilot remains untouched.

Evidence: `outputs/fronts-coached-oss-20261129/paid/interruption.json`, copied `ledger-before.json` / `ledger-after.json`, plan/config/collection/pricing files, partial Godot log and `USER_STOP.json`. Raw recording: `data/matches/fronts-coached-oss-20261129-match-1/`, now marked interrupted and training-ineligible. `record_interruption.py` passed its prompt/count/ledger assertions. `evaluate.py` deliberately requires a completed result and was not run on this partial game. The old completed-game assessment remains historical and was not regenerated with this interrupted coached trial.

No shared source, workbook, save format or global prompt was edited for this experiment. No files staged/committed. Existing dirty gameplay/interface/helper work, model-variance files, Version 2 design and generated files remain in place.

**One next action:** review the partial coached behavior with the user before deciding whether to change the shared planning treatment or run another experiment. Earlier recruitment is observed; improved economic development or competitive performance is not established. Do not restart from the unused allowance.
