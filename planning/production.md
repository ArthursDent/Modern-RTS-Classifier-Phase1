# Production buildings and queues

Agreed with the user on 2026-11-13. Replaces the single Produce menu in the merged world (`world/world.gd`).

## Decisions

- **Buildings produce units through a queue.** The player picks a building from a Build menu, sees its cost, then clicks a free open spot near the outpost on the terrain. It appears as a construction site and becomes operational after its build time. Each operational building has a menu listing the units it can produce with their costs and times, and a production queue.
- **Gold only for now.** The Input columns (Personnel, Steel, Rare Earth, Advanced Munitions) are recorded in the data but not charged. They become stockpiles in a later increment.
- **The old Produce menu is replaced.** Rifle squads and technicals come from buildings. The gold mine becomes a buildable. Starting units remain.
- **Unit rows are pending.** The user will send the full table (unit names, per-unit gold and time). Until then only the building rows below are fixed.

## Buildings (from the user's table; image text was truncated at the edges)

| Building | Cost | Build time | Health | Units produced (names truncated in the image) | Inputs (not charged yet) |
|---|---|---|---|---|---|
| Vehicle Factory | 500g | 60 s | 500 | Unarmored vehicle, Anti-Armo(r…) | Gold, Personnel, Steel |
| Barracks | 200g | 30 s | 300 | Infantry, Drone Infa(ntry…), Engineer | Gold, Personnel |
| UAV Factory | 250g | 30 s | 250 | FPV, Short Ran(ge…) | Gold, Rare Earth, Advanced Munitions |

## Units (from the user's sheet, 2026-11-13)

| Unit | Building | Gold | Time | Members | Formation HP | Needs | Simulation mapping |
|---|---|---|---|---|---|---|---|
| Technical | Vehicle Factory | 100 | 30 s | 4 | 100 | — | `technical` |
| Anti-Armor Technical | Vehicle Factory | 150 | 40 s | 4 | 100 | — | `technical` with `anti_armor` flag |
| Infantry | Barracks | 50 | 20 s | 12 | 150 | — | `rifle` |
| Drone Infantry | Barracks | 75 | 40 s | 4 | 80 | UAV Factory | `rifle` with an attached drone |
| Engineer Infantry | Barracks | 50 | 20 s | 6 | 100 | — | `rifle` with the engineer ability |

Each unit's sheet columns are stored in `campaign/production_data.gd`. Modelled: damage (members × attack × shots per second, scaled by remaining HP), range and observation (4 sheet units per map unit). Not modelled: armor, armor penetration, target types, movement and personnel. Support buildings from the later sheets: Construction Center 500g/60 s/1000 HP (Construction Bulldozer 150g/30 s/250 HP, unarmed) and Mining Facility 350g/30 s/1000 HP (Miner Vehicle 75g/30 s/150 HP, unarmed); both vehicles need an operational Vehicle Factory. The UAV Factory lists FPV and Short-range drone, which are shown as "stats pending" and cannot be ordered.

## Built (2026-11-13)

- **Rules:** `campaign/production.gd` owns buildings, construction, queues, requirements and refunds; `campaign/production_data.gd` holds the sheet values; `Forces.add_product` spawns units with the sheet's members and health.
- **Controls:** `world/production_view.gd`. A **Build** menu (Barracks, Vehicle Factory, UAV Factory, Mining Facility, Construction Center, Gold mine) shows costs and times and disables what gold cannot buy. Choosing a building shows a green or red ghost on the terrain; left-click places, right-click or Esc cancels. Sites rise as they build and show their percentage. Clicking a building opens a right-hand panel with its products (cost, time, locked reasons, sheet tooltip) and its queue with the running job marked and an ✕ per order.
- **Rules as built:** gold is charged when a building is placed or a unit is queued; cancelling refunds in full; five orders per queue, one running at a time; units appear just south of their building. Buildings go within 220 map units (about 900 m) of the outpost on open ground, 14 units apart. The outpost starts with an operational Barracks, Vehicle Factory and Construction Center so the 300 starting gold buys units. New buildings need a Construction Bulldozer at the site (see below).
- **Verification:** `tests/test_production.gd`: sheet values, placement rules, exact queue timing, refunds, requirements and the world controls through the viewport. Headless and rendered ([placement](media/world-placement.png), [queue panel](media/world-production.png)). Full headless regression 40/40, no errors or warnings. The rendered run used the AMD integrated GPU, not the GTX 1650.

## Open items

- Model armor and armor penetration (no armored enemies yet) and sheet movement speeds. Damage per member, rate, range and observation are modelled.
- Miner Vehicles do not mine yet (sheet: 5g per second; needs ore deposits).
- Charge Personnel, Steel, Rare Earth and Advanced Munitions once they exist as stockpiles.
- Stats for FPV and Short-range drone.
- Buildings have Health but nothing damages them yet; decide whether raiders attack buildings.
- The gold mine is still an economy-only item (no building on the terrain).
- Whether queued gold should be taken when a job starts instead of when it is queued.
- Building art is placeholder boxes.
