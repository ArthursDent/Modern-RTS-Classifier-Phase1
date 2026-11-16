# Modern Drone RTS

A real-time strategy prototype in Godot 4.7.2 (GDScript, GL Compatibility renderer). One continuous 3D theatre where you build a base, produce company-scale units and fight town garrisons and raids. The camera zooms from individual soldiers to the whole map.

## Play

Double-click **Play.cmd**, or run `godot --path .` from this folder. To edit, import `project.godot` in the Godot 4.7.2 project manager. In VS Code, **Ctrl+Shift+B** plays the world ([VS Code guide](planning/VSCODE.md)).

**Watch two commanders:** double-click **PlayModelDuel.cmd**. This starts two local mock helpers and the normal visible world in spectator mode, with no API calls or charges. Both mocks produce infantry and issue attacks; they are plumbing opponents, not AI models. Close the game to stop the helpers. The launch fails clearly if its ports (8765/8766) are already in use.

The spectator HUD identifies both helpers, decision counts, request/error state and reported cost. Use **Space / Pause**, the **0.5x–4x** selector, WASD / middle-drag / wheel, Ctrl+middle-drag and the minimap. Army input is disabled. **Restart test** retains the two endpoints. Save/load preserves both commanders (development save version 22; older saves are rejected).

For separately configured external helpers, run `godot --path . -- --model-duel --blue-port=8766 --red-port=8765`, or use **Model duel** in the world. That button connects to existing helpers; it does not start or configure them. Real-model use still requires verified model IDs, provider configuration and an agreed budget. The initial theatre/bases and some faction combat behavior are asymmetric; asynchronous model latency also affects play, so a single match is not a controlled model benchmark.

Helpers accept `--backend openrouter --model <verified-model-id> --port <port>`, or `--backend anthropic --model <verified-model-id> --port <port>`. Explicit backends disable cross-provider fallback for comparisons; `auto` retains the older fallback behavior. Keys stay in environment variables. No hard spending cap is enforced yet; add that safeguard before the paid comparison.

### Controls

| Action | Input |
| --- | --- |
| Select a unit or building | Left-click |
| Move the selected unit | Right-click ground (works across district seams, at any zoom) |
| Zoom toward the cursor | Mouse wheel |
| Pan | Middle-drag or WASD |
| Tilt | Ctrl+middle-drag |
| Whole map | **Whole theatre** |
| Build | Select a Bulldozer, pick a card, click valid ground; Ctrl+click queues more |
| Unit orders | M Move / T Attack / F Suppress / C Capture, then click a target |
| Rally point | Select a building, right-click ground |
| Cancel placement/targeting | Right-click or Esc |
| Save / load | **Save (F5)** / **Load (F9)** |
| Test the defenses | **Test raid** |
| Fog of war | **Fog** toggle |
| Reload balance numbers | **F6** after saving `balance/RTS Buildout.xlsx` |

### How it plays

- **Base:** start with 500g, 100 Fuel, one Construction Center, Infantry and a Bulldozer. The command bar follows the selection. Operational buildings offer recruitment and a five-order queue; click a queued order to cancel and refund it.
- **Units:** Barracks train infantry variants and Javelin Infantry. Vehicle Factory makes vehicles and EW; Artillery Facility makes both artillery types. Construction Center makes Bulldozers; resource mines include and recruit Miners. UAV Factory upgrades unlock Medium and Long Range teams and UAV stock progression.
- **Training:** 5/15 player kills unlock Barracks upgrades. Choose longer recruitment for accuracy, damage and range bonuses; stopped squads can pay to retrain near a suitable Barracks.
- **EW:** two separated, stopped EW vehicles estimate an observed UAV's launch area. Purple uncertainty rings preserve the pilot's fog and targeting rules; Small-UAV interception remains automatic.
- **Construction:** a stopped Bulldozer works only on its assigned project, one at a time. Ctrl+click queues sites. Repair explicitly assigns one damaged building. Cancelled sites refund their cost.
- **Engineer works:** Engineer Infantry and Engineer Technicals build walls, bunkers and minefields in Stonecross. Dug-in infantry show trenches; Bulldozers build mountain roads.
- **Combat:** sheet-driven weapons use armor, penetration, accuracy, cover, suppression and experience. Enemies show while observed, with last-seen markers. UAV controllers offer launch, recall and Go to UAV controls.
- **Economy:** Gold mining and passive income fund construction. Local chains produce Steel, Chips, Fuel and Advanced Munitions; Embassy imports supply stock. Vehicles consume Fuel while moving and idling. [Current production rules](planning/production.md) list numbers and prerequisites.

Values come from the design sheets in [planning/production.md](planning/production.md). Art is placeholder or free CC0 trial art.

## Develop

- [Current handoff, open issues and backlog](planning/M1.md). Start here.
- [Current production and economy rules](planning/production.md)
- [External assets, licenses and budget](planning/assets.md)
- [Team workflow](AGENTS.md) and [specialist assignment template](planning/assignment.md)
- [Historical world handoffs](planning/archive/world-handoffs-20261115.md), [production decisions](planning/archive/production-history.md), and [completed merge plan](planning/merge.md)

### Layout

| Folder | Contents |
| --- | --- |
| `world/` | Main scene, camera, HUD, command bar, save, baked Terrain3D data |
| `campaign/` | Simulation rules: forces and combat, production, economy, supplier, obstacle field |
| `shared/` | World frame and district atlas (terrain lookup, routes, towns) |
| `prototype3d/` | Render-only visuals used by the world: soldiers, vehicles, drones, buildings, fog, projectiles |
| `tools/` | Bake scripts for the theatre map image and Terrain3D regions (run deliberately; they overwrite) |
| `tests/` | Headless checks |
| `assets/third_party/` | External assets, each with `SOURCE.md` and license |

### Checks

Each test prints `PASS:` on success. Tests with a render mode accept `-- render` (without `--headless`) to save screenshots to `planning/media`.

```powershell
godot --headless --path . --script res://tests/test_world_theatre.gd
```

| Area | Tests |
| --- | --- |
| World | `test_world_frame`, `test_world_theatre`, `test_world_terrain`, `test_world_combat`, `test_projectile_visuals` |
| Production and save | `test_production`, `test_world_save`, `test_world_relaunch` |
| Simulation rules | `test_forces`, `test_battlefield`, `test_movement`, `test_woodline`, `test_landforms`, `test_campaign_atlas`, `test_economy`, `test_trade`, `test_defense`, `test_engineers`, `test_fire_support` |

The table lists entry points; all suites are in `tests/test_*.gd`. Economy/UAV checks include `test_fuel`, `test_mining`, `test_iron_steel`, `test_rare_earth`, `test_uas_progression`, `test_uas_teams` and `test_review_fixes`. Commander entry points include `test_commander_live`, `test_commander_async` and `test_commander_duel`; external tests start free local mocks. See the handoff for the laptop Godot path and current regression status. The balance harness overwrites user-owned `planning/balance-data.md`, so run it only for an intentional balance task.
