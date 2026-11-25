> Archived 2026-11-15. Chronological design decisions; later entries supersede earlier values. Current rules: [production.md](../production.md).

# Production buildings and queues

Agreed with the user on 2026-11-13. Replaces the single Produce menu in the merged world (`world/world.gd`).

## Decisions

- **Buildings produce units through a queue.** The player selects a Bulldozer, picks a building card from the command bar, sees its cost, then clicks a free open spot near the outpost on the terrain. It appears as a construction site and becomes operational after its build time. Each operational building has a menu listing the units it can produce with their costs and times, and a production queue.
- **Gold and imported materials.** Gold is charged when a building is placed or a unit is queued. Steel, Advanced Munitions and Semiconductor Chips are charged from stock when a production building lists them as inputs; one unit of each is consumed per order. Personnel and Rare Earth are not charged yet. Canceling an order or failing to deploy a finished unit refunds its materials.
- **The old Produce menu is replaced.** Rifle squads and technicals come from buildings. The gold mine becomes a buildable. Starting units remain.
- **Unit rows are pending.** The user will send the full table (unit names, per-unit gold and time). Until then only the building rows below are fixed.

## Buildings (from the user's table; image text was truncated at the edges)

| Building | Cost | Build time | Health | Units produced (names truncated in the image) | Inputs |
|---|---|---|---|---|---|
| Vehicle Factory | 500g | 60 s | 500 | Unarmored vehicle, Anti-Armo(r…) | Gold, Personnel, Steel |
| Barracks | 200g | 30 s | 300 | Infantry, Drone Infa(ntry…), Engineer | Gold, Personnel |
| UAV Factory | 250g | 30 s | 250 | FPV, Short Ran(ge…) | Gold, Rare Earth, Advanced Munitions |
| Embassy | 250g | 30 s | 300 | Diplomacy and imports | Gold; requires an operational Gold Mine |

## Units (from the user's sheets, 2026-11-13)

| Unit | Building | Gold | Time | Members | Formation HP | Needs | Simulation mapping |
|---|---|---|---|---|---|---|---|
| Technical | Vehicle Factory | 100 | 30 s | 4 | 100 | — | `technical` |
| Anti-Armor Technical | Vehicle Factory | 150 | 40 s | 4 | 100 | — | `technical` with `anti_armor` flag |
| Infantry | Barracks | 50 | 20 s | 12 | 150 | — | `rifle` |
| Drone Infantry | Barracks | 75 | 40 s | 4 | 80 | UAV Factory | `rifle` with an attached drone |
| Engineer Infantry | Barracks | 50 | 20 s | 6 | 100 | — | `rifle` with the engineer ability |

Each unit's sheet columns are stored in `campaign/production_data.gd`. Modelled: damage (members × attack × shots per second, scaled by remaining HP), range and observation (4 sheet units per map unit). Not modelled: armor, armor penetration, target types, movement and personnel. Support buildings include the Construction Center (500g/60 s/1000 HP), Gold Mine (250g/60 s/300 HP), and Embassy (250g/30 s/300 HP). The Bulldozer (150g/30 s/250 HP) and Miner Vehicle (75g/30 s/150 HP) need an operational Vehicle Factory. UAS factory production, upgrades and imports are described below.

## Built (2026-11-13)

- **Rules:** `campaign/production.gd` owns buildings, construction, queues, requirements and refunds; `campaign/production_data.gd` holds the sheet values; `Forces.add_product` spawns units with the sheet's members and health.
- **Controls (command bar, 2026-11-13):** `world/production_view.gd` draws a horizontal bar along the bottom of the screen, above the status footer. It shows the selection's name and state on the left, then icon cards. Selecting a **Bulldozer** shows building cards (Barracks, Vehicle Factory, UAV Factory, Gold Mine, Embassy, Construction Center) with cost and time; cards gold cannot buy or whose prerequisites are unmet are locked. Clicking a card "picks up" a greyed-out copy of the building (real size, name and cost label) that follows the cursor at once, over a footprint that is green on valid ground and red where it cannot go; left-click places, right-click or Esc cancels, and the selected Bulldozer drives to the site. Selecting a **building** shows its recruitment cards (cost, time, locked reasons, sheet tooltip) and a five-slot queue on the right: unit icon, time left, a progress bar on the running order, and click a slot to cancel it with a full refund. Sites rise as they build and show their percentage. The bar is hidden when nothing relevant is selected. Building icons are procedural (`world/product_icons.gd`).
- **Rules as built:** gold is charged when a building is placed or a unit is queued; cancelling refunds in full; five orders per queue, one running at a time; units appear just south of their building. Buildings go within 220 map units (about 900 m) of the outpost on open ground, 14 units apart. The outpost starts with an operational Barracks, Vehicle Factory and Construction Center so the 300 starting gold buys units. New buildings need a Construction Bulldozer at the site (see below).
- **Verification:** `tests/test_production.gd`: sheet values, placement rules, exact queue timing, refunds, requirements and the world controls through the viewport. Headless and rendered (placement (historical image removed during cleanup), queue panel (historical image removed during cleanup)). Full headless regression 40/40, no errors or warnings. The rendered run used the AMD integrated GPU, not the GTX 1650.

## Armored vehicles and artillery (2026-11-13)

From the user's sheets, all built at the Vehicle Factory (4 members each):

| Unit | Cost / time | HP | Armor | Weapon | Range (map units) | AP |
| --- | --- | --- | --- | --- | --- | --- |
| BMP-2 | 200g / 40 s | 125 | light | machine cannon, 20 x 1/s | 200 | 50% |
| Bradley Fighting Vehicle | 225g / 40 s | 150 | medium | rocket, 25 x 1/s | 200 | 50% |
| Abrams Tank | 350g / 40 s | 250 | heavy | rocket 50 x 1/s, plus machine gun 25 x 1/s vs infantry to 150 | 250 | 50% |
| 105 mm Artillery | 100g / 30 s | 100 | none | HE 4 x 50 per salvo, 0.15/s; smoke | 900 (3.6 km) | 0% |
| 155 mm Artillery | 150g / 45 s | 150 | none | HE 4 x 75 per salvo, 0.2/s; smoke | 1125 (4.5 km) | 20% |

Rules agreed with the user:

- **Armor:** light blocks 25%, medium 50% and heavy 75% of incoming damage. Penetration ignores that share of the armor, so damage is multiplied by `1 - armor x (1 - AP)`. Enemy rifles have no AP, so an Abrams takes a quarter of their damage. The Anti-Armor Technical, Bulldozer and Miner now carry their sheet armor too. Imported armored cars (from supplier contracts) keep their old immunity.
- **Artillery:** fires HE by itself at the nearest *observed* enemy in range while stationary. It holds fire if a friendly unit is inside the blast ("danger close"). Smoke is a manual mission: select the battery, press **Fire smoke**, right-click a point (Esc cancels). Smoke shares the reload, lasts 8 s, is 60 m wide and blocks sight and direct fire. Blasts are 25 m for 105 mm and 35 m for 155 mm, with damage falling to 40% at the edge. HE hits friendly units too.
- **Target types (user rule):** a weapon has 100% effect against its listed target types and 50% against anything else, multiplied with armor. Infantry (0% AP) against an Abrams does 50% x 25% = 12.5%. Classes: infantry, unarmored (soft vehicles and guns) and armored (any vehicle with armor). Sheet lists parse as follows. "Infantry, unarmored" and "Infantry, soft" mean infantry and unarmored. "Armored vehicles" means armored, and "All types" means everything. The BMP-2 cell is cut off at "Armored V..." and read as armored only. Enemy rifles use the infantry sheet's "Infantry, unarmored". The Abrams' machine gun is infantry only. Target type changes damage, not target choice.
- **Targeting (user rule):** units shoot the nearest enemy, or the enemy the player chose. Right-click an observed enemy with units selected to choose it. The choice holds while the unit can engage it (in range, clear line, not behind smoke) and falls back to the nearest enemy otherwise. It lapses when the target dies or the unit gets a move order. Artillery shells a chosen target if it is observed, in range and not danger close. Check: `tests/test_world_targeting.gd`.
- **Group selection:** left-click and drag draws a box that selects every friendly unit inside it; a drag under 6 px is a plain click. The first unit is the lead (status line, route, smoke button). Right-click ground sends the group to a grid around the point, 12 map units (50 m) apart; right-click an enemy targets it with every armed unit. Check: `tests/test_world_selection.gd`.
- Not modelled: sheet movement (180/180/10, Abrams 180/140/10, artillery 100/100/10), a deploy delay for "Must position", and shell flight time (HE lands instantly). Armored vehicles use the pickup model and artillery a placeholder gun.
- Check: `tests/test_world_armor_artillery.gd`, headless and rendered (artillery and smoke (historical image removed during cleanup)).

## Balance workbook (2026-11-13)

- **Source of numbers:** `balance/RTS Buildout.xlsx` (copied from the user's `Documents\RTS Buildout.xlsx`; edit the project copy). The game reads it at startup and on **F6** (`campaign/balance.gd`, reader `campaign/xlsx_reader.gd`: an .xlsx is a zip of XML, read with Godot's ZIPReader and XMLParser). `campaign/production_data.gd` keeps the built-in values (`DEFAULT_*`) as the fallback for anything missing or unreadable.
- **Layout understood:** a tab with a "Build Time" header is the buildings tab (Cost, Build Time, Health per row; "Dug in Bunkers" and "Mine field" rows set the engineer works). Other tabs hold unit blocks: title row, header row starting "Health for entire unit", values row. Columns are found by header name. Text with units is fine ("60s", "1.25 per second", "1,100"); armor penetration may be "0.5" or "50%". Target lists: "with upgrades" items do not count yet; "Armor" means armored; buildings and stationary targets have no class yet.
- **Applied:** formation health, members, attack, attack speed, armor, range, observation, production cost, population, time, armor penetration, target list, the Abrams' second weapon; building cost, time and health; works cost and time. **Recorded only:** weapon and damage text, movement speeds, firing conditions, required facility, mining speed, artillery smoke. Which building makes what stays in code.
- **Reports:** each load prints a summary, every change from the built-in values, every unusable cell (tab and cell, e.g. `Infantry!G6`), and rows the game lacks. The notice line shows the summary.
- **Diplomacy data:** an Embassy row in Buildings, supplier fees and per-unit prices on the Diplomacy tab, and delivery-truck count/health in Game Placeholders. Workbook values override the built-in fallback.
- **Loading the current workbook changes:** Bunker 75g/20s -> 25g/10s, Minefield 50g/15s -> 10g/12s, and artillery targets infantry only ("Infantry, Stationary Targets"; vehicles take 50%). Warnings: Drone Infantry attack speed "1 in air at a time" (kept 1/s); no Wall row (placeholder kept). Not in the game yet: the factory and barracks upgrades, Trenches, Special Operations Infantry and the four sheet-defined UAV teams. UAV Factory level upgrades and Small/Medium/Large ISR/Attack stock progression are implemented separately in code.
- **Tests** keep the built-in values (the world skips the workbook under a test script), so balance edits never break them. `tests/test_balance_sheet.gd` checks the parsing rules on a generated workbook, loads the real one without pinning its numbers, and checks F6.

## Engineer works (2026-11-13)

- **Engineer Technical** (sheet): Vehicle Factory, 100g, 30s, 4 members, 100 HP, machine gun 4 x 1/s, range 600, observation 800, unarmored, targets infantry and unarmored, 0% AP. Cut-off cells: movement ("200 units p..."), firing ("Fire while...") and "Builds Eng..." (read as engineer works). Engineer Infantry build the same works for now.
- **Works** (user agreed: existing rules, placeholder stats until a sheet): Wall 25g/10s, Bunker 75g/20s, Minefield 50g/15s. Each fills one field cell (20 map units, about 83 m) of the **Stonecross (central) district only**, because the field grid only covers that district. Walls block movement, fire and sight; one infantry squad in a bunker takes 25% of enemy fire; a minefield hits the first enemy to enter for 75 and is spent.
- **Building them:** select an engineer, click a card in the command bar, carry the grey work (snapped to its cell, green or red footprint), click ground. Gold is charged when the site is placed. The engineers drive to just outside the cell, and the site advances only while an engineer stands within 16 map units and is not moving, like a Bulldozer at a building. Ordering the same work on an unfinished site resumes it for free. A finished wall waits until nobody stands inside its cell; walls may not seal the raid lane. Buildings and works may not overlap. Sites are saved (world save version 3).
- **Visuals:** placeholder models: barrier blocks around the wall cell, a concrete bunker with firing slits on a sandbag base, and a minefield of stakes, red tape, warning signs and mines. Sites are grey and rise with progress, labelled with percent or "waiting for an engineer". Finished works (including the Stonecross garrison bunker) are now drawn; before, structures were invisible.
- Check: `tests/test_world_engineer_works.gd`, headless and rendered (works (historical image removed during cleanup)).

## Diplomacy imports (2026-11-14)

- The Embassy appears in the Bulldozer build bar and is placeable only after a Gold Mine is operational.
- The Steel Supplier costs 300g to meet; steel is 1g/ton. The Munitions Supplier costs 500g; Advanced Munitions are 1g each. The Chip Supplier costs 1000g; Semiconductor Chips are 1g each. Each fee is paid once.
- Imports are quantity-based and paid up front. Four reusable neutral delivery trucks (25 HP each) stage off-map on the west-edge primary-road extension, enter at `(0,303)`, and travel to the Construction Center at Technical speed; they return along the same road. Up to four deliveries run at once and later orders wait in the queue. Drones and other armed forces can target the trucks. Destroyed trucks lose their paid cargo; stock is credited only on arrival.
- The Vehicle Factory consumes one Steel per queued order. Materials are refunded when a queued order is canceled or a finished unit cannot deploy. Advanced Munitions and chips will be charged by future facilities when they list those inputs.
- Check: `tests/test_diplomacy.gd`, `tests/test_world_targeting.gd`, `tests/test_world_save.gd`, and `tests/test_balance_sheet.gd`.

## UAS progression and Electronic Warfare (2026-11-14)

- The Embassy can negotiate a UAS Supplier agreement for 500g. Imports are paid up front and credited to the matching stockpile when a delivery truck arrives: Small ISR 20g, Small Attack 15g, Medium ISR 40g, Medium Attack 30g, Large ISR 80g and Large Attack 60g. Medium imports require UAV Factory level 2; Large imports require level 3.
- An operational UAV Factory automatically produces 5 Small ISR and 15 Small Attack UAVs per minute. Its three levels are Small, Medium and Large: two timed upgrades unlock the next sizes (500g/60s, then 1000g/90s). Factory upgrades do not change the Small-UAV production rate. Imported or factory-produced stock is consumed when a Drone Infantry squad launches a UAV; an intact UAV returning to its squad replenishes stock, while one shot down or expended on a strike is lost. Medium/Large performance values are provisional.
- The Vehicle Factory makes the Electronic Warfare Vehicle for 100g/30s. The workbook row specifies 100 total HP, four members, 600 range, 800 observation, UAV-only targets and 0% armor penetration. Its "Constant Emission" value is represented as an automatic shootdown effect rather than ordinary weapon damage: it targets the nearest observed Small UAV within range, with a one-second engagement cooldown. Medium/Large UAVs are not countered yet; this is reserved for later EW progression.
- The EW vehicle has a dedicated procedural vehicle model and product icon. Its stock, factory upgrade timers/levels, and fractional production progress round-trip through development saves (save version 13; older saves are rejected).
- Checks: `tests/test_uas_progression.gd`, `tests/test_diplomacy.gd`, `tests/test_drones.gd`, `tests/test_production.gd`, `tests/test_balance_sheet.gd`, `tests/test_world_armor_artillery.gd`, `tests/test_vehicle_models.gd`, and `tests/test_world_save.gd`. Headless checks pass; in-game hand-check remains open.

## Building armor and vision (2026-11-14)

- Production buildings are medium-armored (50% damage reduction without penetration) and can be damaged by direct fire, artillery HE and FPV strikes. Friendly units may target observed buildings; enemy fire can target reachable buildings. Destroyed buildings are removed from simulation and presentation, and the world reports their destruction.
- Buildings reveal 200 map units to both simulation contacts and fog. Only the starting Barracks, Vehicle Factory and Construction Center are clustered; the 14-unit placement spacing for later buildings is unchanged.
- Building health and armor are included in world saves (version 8).
- Check: `tests/test_world_targeting.gd`, `tests/test_world_armor_artillery.gd`, `tests/test_drones.gd`, `tests/test_world_combat.gd`, `tests/test_world_save.gd`.

## Open items

- Engineer works sheet (costs, times, HP, other works such as trenches or tank traps). Works outside the Stonecross district need the field grid extended to the whole theatre. Breaching and dig-in still have no world controls.

- Armored enemies. Until they exist, anti-armor units (BMP-2, Anti-Armor Technical) do half damage to every enemy. Sheet movement speeds (a group moves at each unit's own speed, not together).
- Miner Vehicles do not mine yet (sheet: 5g per second; needs ore deposits).
- Personnel and Rare Earth remain uncharged; Advanced Munitions and Semiconductor Chips have stockpiles but no active production facility consumes them yet.
- Stats for the legacy FPV and Short-range drone products; the Small/Medium/Large ISR/Attack progression has provisional Medium/Large performance values.
- Hand-check building destruction, 200-unit vision, the clustered starting base, and the west-edge delivery route in-game.
- The gold mine is still an economy-only item (no building on the terrain).
- Whether queued gold should be taken when a job starts instead of when it is queued.
- Building art is placeholder boxes.

## Economy redesign interview — 2026-11-14 (agreed; not implemented)

The user completed an economy-design interview. This section records the target design; it does not describe the current implementation.

### Starting force and first implementation slice

- Start with a Construction Center, one Bulldozer, one Infantry squad and 500g. The starting assets are provided with the full 500g available.
- The first playable slice is the revised start, mountain-road access and Iron → Steel, implemented for both commanders. Fuel follows; Rare Earth → Semiconductor Chips follows Fuel.
- Bulldozers can place resource mines at remote deposits anywhere they can reach. This is a resource-mine placement exception, not a general exception for all buildings.
- Bulldozers build connected road cells outward from the existing network. Each completed road cell makes its mountain tile passable to vehicles.

### Mining and Iron → Steel

- Iron Ore and Rare Earth deposits vary by seeded placement and are infinite for now. A separate mine is built on each deposit to claim and extract it.
- Use one universal Miner Vehicle for Gold, Iron Ore and Rare Earth. Each resource mine includes one Miner; producing additional Miners requires a Vehicle Factory.
- Miners deliver raw materials directly to their matching processor. The Steel Mill automatically refines Iron Ore, is unlocked by an operational Iron Mine, and adds Steel to the existing shared Steel stockpile used by imports and production.
- The Steel Mill does not consume Fuel.

### Approved first-pass tuning

| Item | Proposed value |
|---|---:|
| Starting Gold | 500g |
| Gold Mine passive income | 0.5g/s (down from 1g/s) |
| Active Gold collection | 2.5g/s (down from 5g/s) |
| Universal Miner capacity | 50 units for every resource (down from 100) |
| Iron Ore and Rare Earth collection | 1.25 units/s each; 50% below the initial 2.5-unit/s proposal |
| Iron Mine | 250g, 45s, 300 HP; includes one Miner |
| Steel Mill | 300g, 45s, 400 HP; requires an operational Iron Mine |
| Iron Ore conversion | 25 Ore → 1 Steel |
| Steel Mill throughput | Up to 1 Steel per 10s |
| Road cell | 5g and 5s per 20 map units |
| Additional Miner | 75g, 30s at a Vehicle Factory |

### Fuel and microchips (later slices)

- Seeded Oil deposits feed Oil Wells → Oil Refinery → a shared Fuel stockpile. Fuel imports use a new Embassy supplier agreement with the existing one-time meeting-fee pattern; imported Fuel costs twice its normal Diplomacy unit price. Orders are manual, with an optional recurring schedule.
- Show Fuel beside Gold with total stock and production/consumption rates. Fuel consumption is fleet-wide and distance-based; vehicles do not return or refuel individually. When shared Fuel is exhausted, vehicle movement slows. Vehicles consume Fuel; the Steel Mill does not.
- Rare Earth mines unlock the Chip Factory, and Rare Earth remains an ongoing production input. Local Semiconductor Chips share the existing stockpile with imports and are reserved for future advanced units/buildings; no current consumer is selected.

### Remaining decisions for those follow-up slices

- Set the Oil Well, Refinery and Fuel-import balance values; define recurring-order timing and the exact movement slowdown at zero Fuel.
- Set the Rare Earth-to-chip recipe and output rate, and choose the first advanced unit/building that consumes chips.
- Confirm resource-deposit ownership details and whether later Fuel and chip systems should apply to both commanders as the first slice does.

### Decisions 2026-11-15 (user)

- **Rare Earth → Chips (built):** Rare Earth deposits are seeded in mountains, two per side near each base, two cells deep. A Rare Earth Mine (250g, 45 s, 300 HP, includes a Miner) paves its own cell as a road pad; one Bulldozer road cell links it to open ground. Miners load 1.25/s. The Chip Factory (300g, 45 s, 400 HP, needs a Rare Earth Mine) makes 1 Semiconductor Chip from 5 Rare Earth, up to 1 per 10 s. Chips still have no consumer.
- **Fuel (built):** Oil Wells (200g, 30 s, 250 HP) go on any open ground with no deposit and no outpost radius. Crude flows by automatic pipeline (2.5/s per Well, only while a Refinery runs; tank 100 per Refinery). The Oil Refinery (300g, 45 s, 400 HP, needs a Well) makes 1 Fuel from 5 crude per 2 s (30 Fuel/min with one Well). Vehicles burn 1 Fuel per 100 map units driven, fleet-wide; at zero Fuel they drive at 50%. Infantry and drones use none. Fuel Supplier at the Embassy: 50g meeting, 2g per Fuel (twice the normal price), manual orders plus a standing order in 5-Fuel/min steps (10g/min each). The Embassy shows +5 / −5 and the Fuel/min and gold/min total only after the agreement. The first scheduled delivery is immediate, then every 60 s; an unaffordable minute is skipped. Start with 100 Fuel (user confirmed in the continuation).
- **Medium and Long Range UAS Teams (built):** one combined team per size (recon and attack together), made at the UAV Factory, needing UAV Factory Level 2 (Medium) or Level 3 (Long Range) and an operational Vehicle Factory. Cost = recon + attack: Medium 150g / 40 s, Long Range 275g / 50 s. Sheet stats: Medium 4 members, 80 HP (20 each), unarmored, range 3600, movement matching a Technical (80 / 70 / 10), observation 1000, attack 125 explosive, 50% armor pen; Long Range 4 members, 120 HP (30 each), range 3240 (810 map units, half the map length), movement matching a Technical (80 / 70 / 10), observation 2000, attack 200, 50% armor pen. Personnel 6. They launch drones of their size (Medium / Large ISR and Attack) from the shared stockpiles, one ISR and one Attack drone per team at a time, with the team's range as the flight leash. Team drones use the current Drone Infantry speed for the same role. Each team order consumes one Advanced Munitions (user confirmed). Long Range attack blast radius is 50 sheet units / 12.5 map units.

The original interview made no code or workbook edits. These slices are now implemented; the continuation decisions above are applied to code and the workbook, focused-tested, and awaiting a new-game hand-check. Movement follows the Technical dynamically even if its workbook values change. Half the map is interpreted as half its 1620-unit length; Medium keeps its existing 900-unit leash.

## Hand-check changes (2026-11-15, after d5bf3ad)

- Fuel is time-based per blue vehicle formation: 1/min while actually moving, 0.1/min stopped. Infantry and UAVs consume none; empty-stock speed penalty stays.
- Halve Gold: passive income 25/min, Gold Mine baseline 0.25g/s, Miner Gold loading 1.25g/s. Ore loading stays 1.25 units/s. Miner Vehicle costs 100g.
- A stopped Bulldozer must be assigned to its construction or repair project; one project per worker at a time. Nearby queued sites do not build together. Repair explicitly replaces its construction queue.
- Artillery Facility copies Vehicle Factory cost/time/health/size/inputs, and exclusively produces 105mm and 155mm artillery. Vehicle Factory retains its other products.
- UAV Factory upgrade control wraps within the info column; both timed upgrades are exercised through the world button. UAV infantry and Medium/Long Range teams gain separate Go to ISR / Attack UAV buttons, which select and centre the active drone.
- Thin concrete wall, marked buried minefield, and timber/sandbag trench models replace the defensive visuals. Trenches appear on dug-in infantry; bunker unchanged.
- Advanced Munitions Foundry: 300g/60s, 400HP; requires operational Iron Mine + Steel Mill, Rare Earth Mine + Chip Factory, Oil Well + Refinery. Operational supply chains are the unlock; production consumes actual stock. Recipe approved by user: 1 Steel + 1 Semiconductor Chip + 1 Fuel yields 1 Advanced Munitions in 30s; pauses without inputs. Recipe and time are workbook-backed.
- Save version 16; reject older development saves. No commit without asking.

## Javelin Infantry upgrade (2026-11-15)

- Standard Infantry keeps its rifle and gains one Javelin launcher as a secondary weapon. Engineer and Drone Infantry cannot equip it.
- The launcher is 150 damage at 0.2 shots/s (30 DPS), range 400 sheet units, observation 700, targets Armor and Buildings, and has 100% armor penetration. The user confirmed 100% AP overrides the sheet's 0%; off-list targets take the normal 50% damage.
- Barracks can train Infantry + Javelin for 100g and 50s total (50g/30s for the add-on, in addition to normal Infantry). No extra material is charged.
- Existing standard Infantry may rearm for 50g/30s while stopped within 100 map units of an operational Barracks. Training pauses if the squad moves, leaves range, or loses the Barracks. Only one launcher is equipped per squad.
- Save version 15 stores equipped weapons and field-rearm progress; older development saves are rejected.
- Checks: `tests/test_javelin.gd`, `tests/test_world_combat.gd`, and `tests/test_world_save.gd` pass. The broader `tests/test_production.gd` currently exits 1 on early command-bar layout/card assertions, before its Javelin UI checks; follow up separately.
