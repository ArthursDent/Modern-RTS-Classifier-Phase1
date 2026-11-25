# Population (design interview, 2026-11-24)

Agreed with the user in chat (supersedes the 2026-11-19 population spec; design only, not yet implemented). Placeholders and tuning constants live in the balance workbook (`Game Placeholders` and unit sheets) for later tuning.

## Pools and growth

- **Per-site pools:** Each site has its own independent **Total Population** and **Working-Age Population** pools (no cross-site transfer of personnel or workers).
- **Starting values:** Each site starts at **300** Total Population and **150** Working-Age Population. Starting buildings (e.g., the starting Construction Center) begin pre-staffed without deducting from the starting 150 working-age pool.
- **Growth:** Total Population grows on a flat timer of **+20/min** (baseline). **50%** of population growth enters the Working-Age pool (**+10/min** baseline). Growth rate scales from Total Population, not Working-Age.
- **No worker output bonus:** Remove the former War/Economy slider and the `+1% per 10 workers` resource output multiplier (`output_factor`).

## Building staffing and military recruitment

- **All buildings require staff:** Constructing any building commits **20** people from that site's **Working-Age** pool.
  - **Build cards / placement preview:** Tooltips must state the working-age workers required (`20`).
  - **Constructed buildings:** Building tooltips and panels must display current staffing (workers present out of 20 and resulting speed, e.g., `16/20 workers · 80% speed`).
  - **Cancelling / demolishing / enemy destruction:** Cancelling construction before completion returns committed workers to Working-Age. If a player destroys/decommissions their own building to reclaim manpower, its present staffed workers return to Working-Age. If an **enemy destroys** a building, all workers currently staffed inside it **die** (lost permanently).
- **Recruiting military units:** Units deduct their listed `Personnel` from that site's **Working-Age** pool when queued (cancelling a queued unit refunds it).
- **Recruiting past 0 Working-Age (factory drain):**
  - If Working-Age reaches **0** (or is less than the unit's `Personnel`), a player/commander may still recruit by drawing the shortfall evenly across all staffed buildings at that site (cannot build a *new* building this way without freeing/growing Working-Age first).
  - Each missing worker below 20 slows that building's production/refining/work speed by **5%** (so `0/20` workers = **0% speed / stalled**).
  - If Working-Age is **0** and **every** building at the site is already at `0/20` workers (total available = Working-Age + staffed building workers < unit `Personnel`), recruitment is refused with `"Needs N population"`.
- **Auto-refill:** New Working-Age growth, demobilized personnel, and returned workers from demolished/cancelled buildings **automatically refill understaffed buildings back up to 20** before spare Working-Age surplus accumulates.

## Demobilization

- Surviving units can be **demobilized anywhere** (no return to base required).
- Demobilization refunds **Personnel only** (no Gold/Steel/materials), **proportional to remaining HP** (`Personnel * remaining_hp / max_hp`), straight back into the home site's **Working-Age** pool (auto-refilling understaffed buildings first).

## Subsidize Birthrate (Construction Center & Red Commander)

- Add a **Subsidize Birthrate** faction/site decision button in the **Construction Center** (`200g`, doubles that site's population growth rate to **+40/min** total / **+20/min** working-age for **3 minutes**).
- Blocks re-use at that site until the 3-minute duration expires.
- **Red Commander:** Red AI/LLM commanders gain the ability to choose whether to trigger **Subsidize Birthrate** using the same cost, cooldown, and per-site rules.

## Unit Personnel costs

- Cut `infantry` and `engineer` Personnel from **24 → 12** (pacing valve for early/mid-game that still discourages human-wave attrition).
- **Provisional vehicle scale-down (to tune in workbook):** Because Infantry is now `12`, scale down vehicle/aircraft Personnel as well so mechanized and drone forces stay more manpower-efficient than infantry waves. Proposed starting targets (provisional, not final balance):
  - `drone_infantry` / heavy armor & transports (`abrams`, `bradley`, `bmp2`, `apc`, `chinook`, `artillery_155`): **6–8** (down from `12`)
  - Light/support vehicles & helos (`technical`, `anti_armor`, `engineer_technical`, `artillery_105`, `ew_vehicle`, `s300`, `apache`): **4–6** (down from `8`)
  - `uas_team_medium` / `uas_team_large`: **4** (down from `6`)
  - `miner` / `bulldozer` / `f18`: **2–3** (down from `4`)
  - `commander`: **1** (unchanged)

## Save and open implementation notes

- Development-only save policy applies: bump save version when implemented (no migration from old saves).
- **Open tuning / implementation details to confirm before coding:**
  1. Finalize exact scaled-down integer `Personnel` values for each vehicle/aircraft/drone team in `balance/RTS Buildout.xlsx` (and whether any non-factory works like `antiair_battery` or future rail stations are exempt from the 20-worker rule; currently approved as **all buildings**).
  2. Decide whether building 20-worker deduction triggers on placement vs. construction completion (note: if deducted on placement, cancelling refunds it).
  3. Add a player building-demolish/decommission action if one does not yet exist, so commanders have the intended choice between destroying a building vs. recruiting out of active buildings.

## Implementation Decisions & Status (Save 61)

Agreed resolution of the three design choices:
1. **Building worker deduction on placement:** Deduct `20` Working-Age workers immediately when placing a building (`Production.place`); cancelling an unfinished site refunds all `20` workers (`Production.cancel_site`).
2. **Decommission:** Operational buildings other than Construction Centers can be decommissioned (`Production.decommission`), returning their currently staffed workers to Working-Age (refilling understaffed buildings first) with no Gold refund.
3. **Scaled Personnel values:** Both `balance/RTS Buildout.xlsx` and `campaign/production_data.gd` `DEFAULT_PRODUCTS` use `12` (`infantry`, `engineer`), `8` (`drone_infantry`, `abrams`, `bradley`, `bmp2`, `apc`, `chinook`, `artillery_155`), `4` (`technical`, `anti_armor`, `engineer_technical`, `artillery_105`, `ew_vehicle`, `s300`, `apache`, `uas_team_medium`, `uas_team_large`), `2` (`miner`, `bulldozer`, `f18`), and `1` (`commander`).

Status: implemented across workbook (`balance/RTS Buildout.xlsx`), campaign rules (`economy.gd`, `production.gd`, `forces.gd`, `mining.gd`, `fuel.gd`, `training.gd`), Commander (`orders.gd`, `match.gd`, `scripted_commander.gd`, `live_commander.gd`, `blue_defender.gd`), World UI/save (`world.gd`, `production_view.gd`, `site_registry.gd`, `two_site_start.gd`, `world_save.gd` v61), and focused tests (`tests/test_population.gd`).
