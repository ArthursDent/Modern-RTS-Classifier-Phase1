# Combat Rules: Overhead Cover, Trench Warfare & Suppression

Design agreed in interview on 2026-11-26. **Implemented and verified on 2026-11-26** (save version `70`).

## Agreed

### 1. Overhead Cover & Woods
- **Tree density (+100%):** Double tree count/density on both maps (`TREE_SPACING` from `11.3` m to `~8.0` m in `world/world.gd`; `64` to `128` trees per woodland patch in `world/two_site_view.gd`). Keep woods thick all the way out to the edge (no rim taper).
- **Airborne detection:** All airborne assets (`large_drone`, attached squad drones, FPV/UAS strike drones, `apache`, `f18`, `chinook`) cannot detect foot infantry (`kind == "rifle"`) inside `"Woods"` on their own. Vehicles and armor in woods remain detectable.
- **Ground spotting (25 m edge depth):** Ground observers outside `"Woods"` within sight range can spot infantry inside `"Woods"` only if the infantry is within `25 m` of the woods edge. Inside `"Woods"`, standard detection rules apply.
- **Firing reveals shooter:** Infantry firing from deep inside `"Woods"` reveals itself (`3.0 s` window) to both ground observers and airborne assets within sight range.
- **Calling for fire:** Airborne assets (jets, Apaches, drones) can strike infantry in woods once a friendly ground unit spots them.

### 2. Trench Warfare & Bunkers
- **Ground direct fire:** Keep existing `Combat.COVER` (`50%` Trench, `75%` Bunker). Bunkers keep `BUNKER_ARMOR = 0.5` (Medium Armor) and `+100` sheet-unit range (`BUNKER_RANGE_SHEET`). Technicals use the same trench/bunker rules as infantry.
- **Air & drones vs trenches/bunkers:**
  - **Drones (FPV / UAS strike):** `80%` hit chance; a miss expends the drone for `0` damage (and no blast damage). Hits deal `50%` damage.
  - **Apache:** `30mm` chain gun uses `40%` hit chance (replacing `60%` open-ground accuracy); Hellfire missiles (if applicable) use `80%` hit chance. Hits deal `50%` damage.
  - **F/A-18 Jet:** Bombs always hit (`100%`) and deal `50%` damage to trench/bunker occupants.
- **Trench & bunker suppression:**
  - **Trench:** Shooters **outside** the trench inflict `50%` of the standard suppression rate (`Combat.COVER.Trench = 0.5`). Shooters **inside the connected trench** inflict `100%` (standard rate, bypassing trench cover).
  - **Bunker:** Shooters outside inflict `25%` suppression rate (`Combat.COVER.Bunker = 0.75`).
  - **Air & drone suppression:** Drone strikes, jet bombs, and Apache `30mm` bursts (`0.8 s`) add suppression equal to `2` Abrams shots (weight `6.0`), reduced normally by target cover.

### 3. Suppression & Combat Experience
- **Build rates:** `10.0/s` (Level 1), `5.0/s` (Level 2), `3.0/s` (Level 3).
- **Cover interaction:** Units using cover receive these new build rates multiplied by normal cover reduction (`1 - Combat.COVER[cover]`).

### 4. Balance Workbook
- Annotate all changed and newly added rules/settings in `balance/RTS Buildout.xlsx` (`Game Placeholders` / relevant tabs and `campaign/balance.gd`).

## Assumed (confirm or adjust before implementing)
- **Reveal window:** `3.0 s` reveal duration after firing from deep inside `"Woods"`.
- **Calls for fire:** Uses normal shared faction spotting (`_visible` / `red_sees`) automatically when a friendly ground unit spots the target.
- **Non-XP baseline:** Garrisons and raiders without an XP bar (`Combat.BASELINE`) match Level 1 at `10.0/s` build rate (with existing `50.0` cap and `5.0/s` recovery; Level 2/3 caps `37.5 / 30.0` and recovery `7.5 / 10.0` unchanged).
- **Apache Hellfires vs Bunker:** If a Hellfire targets a unit in a bunker, apply `80%` hit chance and `50%` damage reduction after armor.

## Implemented & Verified
- `world/world.gd`, `world/two_site_view.gd`: `TREE_SPACING` halved area (`11.3 -> 8.0` m, no rim taper) and two-site woodland patch count doubled (`64 -> 128`, `0.98` radius); visually checked via `outputs/woods-dense-edge.png` (`42,323` trees) and `outputs/two-site-map/view-central-terrain.png`.
- `campaign/combat.gd`, `campaign/forces.gd`, `tools/theatre_physics_forces.gd`:
  - Overhead cover in `"Woods"` hides non-firing `rifle` infantry from all airborne observers and attached squad drones (`_can_see`, `_observed_by`), restricts outside ground sight to `25 m` (`woods_edge_sight_m`) from the woods edge (standard sight inside woods), blocks auto-engagement from outside until spotted or revealed, and reveals firing woods infantry for `3.0 s` (`woods_fire_reveal_seconds`) to both ground and airborne observers.
  - Trenches & Bunkers keep `50%` / `75%` direct-fire cover (Bunkers keep `0.5` armor and `+100` sheet-unit range); trench suppression applies `50%` rate from outside and `100%` from inside the connected trench (`_same_trench`). Drones (`80%` hit, miss expends for `0`), Apache `30mm` (`40%` hit replacing `60%`), Apache Hellfire (`80%` hit), and F/A-18 bombs (`100%` hit) deal `50%` damage against trenches/bunkers and inflict suppression weight `6.0` (multiplied by target cover).
  - Suppression build rates set to `10.0/s` (Lv1 & non-XP baseline), `5.0/s` (Lv2), `3.0/s` (Lv3), scaled by cover (`1 - COVER`).
- `balance/RTS Buildout.xlsx` (`Global Settings`), `campaign/balance.gd`, `campaign/production_data.gd`, `world/world_save.gd` (save version `70`).
- Verification after final edit: `9/9` focused combat/sight/balance/defense suites PASS (`test_combat_rules`, `test_combat_accuracy`, `test_combat_upgrades`, `test_balance_sheet`, `test_defense`, `test_woodline`, `test_visibility_range`, `test_sight_lookup`, `test_observer_shortlist`) and `20/20` `--smoke` suites PASS. Earlier full regression ran `182/183` before the final oblique-edge & upgrade-test fix (only `test_combat_upgrades`, `test_defense`, and the 3 sandbox-blocked local-helper suites `test_commander_async`/`budget`/`duel` failed).
