> Historical rules assignment. The preserved draft at `planning/drafts/training.gd.txt` is inactive; integrated implementation now lives in `campaign/training.gd`. See `assignment-training-integration.md` and M1.md for current verification.

# Barracks training rules

Exclusive specialist scope: `campaign/training.gd`, `tests/test_training.gd`, this assignment. Principal owns production, forces, world UI, workbook and save integration.

Implement global-kill-gated Barracks upgrades (5 kills: Level 2, 250g/60s; 15 kills: Level 3, 500g/90s), selectable extra recruitment duration, and paid field retraining. Factors 1–2 at Level 2 and 1–3 at Level 3 grant 10% per extra duration factor to accuracy, damage and range. Retraining uses only additional training time, costs 25g through factor 2 and 50g above, requires a stopped Barracks infantry formation within 100 units, and pauses while moving or the assigned Barracks is unavailable. Javelin rearm remains separate and cannot run concurrently.

Acceptance: focused rules test exercises kill gates, exact upgrade completion, range bonus replacement without stacking, field time/cost, eligibility, pause/resume and snapshot metadata. Principal verifies normal world entry, damage, queued profiles and full save round-trip.

API: `upgrade_error(production,id,gold,kills)`, `upgrade(production,id,economy,kills)`, `step_buildings(delta,production)`, `maximum_factor(building)`, `bonus(factor)`, `apply(unit,bonus)`, `field_error(unit_id,forces,production,factor,gold)`, `start_field(unit_id,forces,production,factor,economy)`, `step_field(delta,forces,production)`.
