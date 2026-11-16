# Production and economy

Current implementation as of 2026-11-15, save version 18. The balance workbook (`balance/RTS Buildout.xlsx`) supplies live values at normal startup and F6 reload; code defaults are the fallback. Historical decisions and original sheets are preserved in [production history](archive/production-history.md). Start at [the handoff](M1.md) for verification and pending work.

## Starting package

500g, 100 Fuel, one operational Construction Center, one Infantry squad and one Bulldozer. Passive Gold starts at 25/min and grows 5% every two minutes. Gold Mines add 0.25g/s each; Gold Miners load 1.25g/s with capacity 50. Ore loading stays 1.25 units/s. Miner Vehicles cost 100g and need no Vehicle Factory; resource mines include one Miner when finished.

## Construction and recruitment

Select a Bulldozer for the build cards. Place on valid terrain; Ctrl+click adds sites to its queue. Gold is paid on placement. A stopped Bulldozer works only on its assigned project, one at a time. A move order retains the queue; the Repair button replaces the queue with one repair assignment. Repair takes half the original build time and costs half the original building cost for a full repair, pausing without Gold. Cancelled sites refund their cost.

Select an operational building to recruit. Five orders fit in its queue; cancelling refunds Gold and charged materials. Units deploy at the building bay, then follow its rally point. Right-click ground with a building selected sets its rally point.

| Building | Role |
| --- | --- |
| Construction Center | Bulldozers |
| Barracks | Infantry, Engineer Infantry, Drone Infantry, Infantry + Javelin |
| Vehicle Factory | Technical variants, BMP-2, Bradley, Abrams, EW vehicle |
| Artillery Facility | 105mm and 155mm artillery; same building stats/inputs as Vehicle Factory |
| UAV Factory | UAV stock production, upgrades, Medium and Long Range teams |
| Gold / Iron / Rare Earth Mine | Included Miner and Miner recruitment; resource collection |
| Steel Mill / Chip Factory | Refine delivered ore into shared Steel / Chips |
| Oil Well / Oil Refinery | Pump crude and refine Fuel |
| Advanced Munitions Foundry | Convert Steel, Chips and Fuel into Advanced Munitions |
| Embassy | Supplier agreements, imports and standing Fuel orders; needs a Gold Mine |

Gold and supported materials are charged per recruitment order. Technical variants, Bulldozers and Miners need no imported materials. Personnel is recorded but not consumed. See `Diplomacy.production_inputs` for exact material costs.

## Resource chains

- Iron Mine on a free iron deposit -> Miner hauling -> Steel Mill: 5 Ore -> 1 Steel every 10s.
- Rare Earth Mine on a mountain deposit -> Miner hauling -> Chip Factory: 5 Rare Earth -> 1 Semiconductor Chip every 10s. The mine supplies its road pad; a Bulldozer road on the access cell lets vehicles reach it.
- Oil Well anywhere on valid open ground -> automatic crude pipeline -> Refinery: 5 crude -> 1 Fuel every 2s. One Well + Refinery supports 30 Fuel/min.
- Foundry unlock: operational Iron Mine, Steel Mill, Rare Earth Mine, Chip Factory, Oil Well and Refinery. Foundry costs 300g/60s, 400HP. Approved recipe: 1 Steel + 1 Chip + 1 Fuel -> 1 Advanced Munitions every 30s; pauses without stock. Recipe and time are workbook-backed.

Deposits are infinite. Infantry can capture neutral expansion deposits; enemy recapture remains backlog work. The Embassy offers paid deliveries of supported stockpiles. Fuel standing orders change in steps of 5/min, cost 2g per Fuel, and skip unaffordable deliveries.

## Fuel and UAVs

Each blue vehicle formation consumes 1 Fuel/min while moving and 0.1/min stationary. Infantry and flying UAVs consume none. At zero Fuel, vehicles move at half speed.

An operational UAV Factory makes 5 Small ISR + 15 Small Attack UAVs/min. Upgrade Level 1->2 costs 500g/60s; Level 2->3 costs 1000g/90s. Imports and team recruitment use these level gates. Medium teams cost 150g/40s and require Level 2; Long Range teams cost 275g/50s and require Level 3. Both also require an operational Vehicle Factory and consume one Advanced Munitions per team.

Drone Infantry can launch any unlocked size from stock; teams launch their own size. Each may have one ISR and one Attack UAV airborne, and must stay stopped until they land. Intact returns replenish stock; losses consume it. Separate Go to UAV buttons select and centre the active ISR/Attack drone. Teams move like Technicals; their drones use Drone Infantry speeds. Medium leash: 900 map units; Long Range: 810 (half the map length). The EW vehicle intercepts observed Small UAVs only.

## Infantry, combat and works

Standard Infantry may train with a Javelin (100g/50s total), or field-rearm for 50g/30s while stopped within 100 map units of an operational Barracks. Rifle retained; Javelin secondary does 30 DPS with 100% armor penetration. Engineer and Drone Infantry are excluded.

Armor, penetration, target types, terrain movement, direct-fire accuracy, suppression, cover and experience are implemented. Hill shooters gain 15% accuracy against lower ground; Hills provides 20% natural cover, replaced by stronger cover. Unarmored vehicles receive half-weight suppression events; armored vehicles remain immune. Theatre artillery HE/smoke reloads at half the sheet fire rate; UAV flight pacing is unchanged. Fifteen Game Placeholders settings expose combat tuning, applied at startup/F6 with fallback defaults. Direct fire and artillery kills award the surviving attacker the existing kill XP; attack-UAV kills credit the controlling squad/team, including each blast kill. Only enemy kills count, once per victim. Existing hover/status displays show the earned level. Barracks training quality remains future work. Engineer Infantry and Engineer Technicals build walls, bunkers and minefields in Stonecross; Bulldozers build mountain roads. Dug-in infantry show trenches. The wall, minefield and trench visuals are thin mesh models; bunker unchanged.

## Verification and decisions

Current suite status and hand-check requirements live only in [M1.md](M1.md). The latest hand-check decisions are recorded in [the archived decision entry](archive/production-history.md#hand-check-changes-2026-11-15-after-d5bf3ad); earlier interviews there are historical, not outstanding tasks. Development saves reject older versions; there is no migration.
