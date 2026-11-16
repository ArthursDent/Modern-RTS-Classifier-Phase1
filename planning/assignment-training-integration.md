# Training integration

Principal works solo on campaign training, production queue snapshots, kill count,
combat bonuses, world controls, workbook settings and versioned save/load.

Acceptance: 5/15 global player kills gate 250g/60s and 500g/90s upgrades;
chosen 1–2x/1–3x recruitment duration grants proportional accuracy/damage/range;
queued profiles are immutable; stopped nearby field retraining costs 25g/50g
and only the additional time, pauses outside an operational Barracks, and cannot
overlap Javelin rearm. Exercise normal world controls and save/load. Render UI.

Factory art is independently assigned in assignment-factory-art.md. Principal
owns production_view.gd, world.gd, world_save.gd and all campaign interfaces.

Integrated in campaign/training.gd with normal production, squad controls and
development save version 20. test_training passes headless and Compatibility
render. Independent review found UAV bonus inheritance and posthumous kill
credit gaps; both fixed and covered. Training UI inspected in
planning/media/world-training.png. Full regression result is recorded in M1.md.
