# Modern Drone RTS

A real-time strategy prototype in Godot 4.7.2 (GDScript, GL Compatibility renderer). One continuous 3D theatre where you build a base, produce company-scale units and fight town garrisons and raids. The camera zooms from individual soldiers to the whole map.

## Play

Double-click **Play.cmd**, or run `godot --path .` from this folder. To edit, import `project.godot` in the Godot 4.7.2 project manager. In VS Code, **Ctrl+Shift+B** plays the world ([VS Code guide](planning/VSCODE.md)).

### Controls

| Action | Input |
| --- | --- |
| Select a unit or building | Left-click |
| Move the selected unit | Right-click ground (works across district seams, at any zoom) |
| Zoom toward the cursor | Mouse wheel |
| Pan | Middle-drag or WASD |
| Whole map | **Whole theatre** |
| Build | **Build** menu, then left-click open ground (right-click or Esc cancels) |
| Save / load | **Save (F5)** / **Load (F9)** |
| Test the defenses | **Test raid** |
| Fog of war | **Fog** toggle |

### How it plays

- **Base:** the outpost starts with a Barracks, a Vehicle Factory and a Construction Center. Click a building to open its panel. It lists products with cost and time, and a five-order queue with progress and ✕ to cancel (full refund).
- **Units:** Infantry, Engineer Infantry and Drone Infantry come from the Barracks. Technicals and Anti-Armor Technicals come from the Vehicle Factory. The Construction Bulldozer comes from the Construction Center, and the Miner Vehicle comes from the Mining Facility. The UAV Factory unlocks Drone Infantry.
- **Building:** every new building needs a Bulldozer. Placing a site sends the nearest one, and construction only advances while it is there.
- **Combat:** units fire at enemies in range in 0.8 s volleys. Damage is per surviving member. Enemies show only while observed, and their last-seen spot is marked.
- **Economy:** gold income grows every two minutes. The **Build** menu also offers the home gold mine.

Values come from the design sheets in [planning/production.md](planning/production.md). Art is placeholder or free CC0 trial art.

## Develop

- [Current handoff, open issues and backlog](planning/M1.md). Start here.
- [Merge plan: world frame, camera, terrain, combat, save](planning/merge.md)
- [Production buildings and unit sheets](planning/production.md)
- [External assets, licenses and budget](planning/assets.md)
- [Team workflow](AGENTS.md) and [specialist assignment template](planning/assignment.md)
- [History before the merged world](planning/archive/M1-history.md)

### Layout

| Folder | Contents |
| --- | --- |
| `world/` | Main scene, camera, HUD, production panel, save, baked Terrain3D data |
| `campaign/` | Simulation rules: forces and combat, production, economy, supplier, obstacle field |
| `shared/` | World frame and district atlas (terrain lookup, routes, towns) |
| `prototype3d/` | Render-only visuals used by the world: soldiers, vehicles, drones, buildings, fog, projectiles |
| `tools/` | Bake scripts for the theatre map image and Terrain3D regions (run deliberately; they overwrite) |
| `tests/` | Headless checks |
| `assets/third_party/` | External assets, each with `SOURCE.md` and license |

### Checks

Each test prints `PASS:` on success. World tests also accept `-- render` (without `--headless`) to save screenshots to `planning/media`.

```powershell
godot --headless --path . --script res://tests/test_world_theatre.gd
```

| Area | Tests |
| --- | --- |
| World | `test_world_frame`, `test_world_theatre`, `test_world_terrain`, `test_world_combat`, `test_projectile_visuals` |
| Production and save | `test_production`, `test_world_save`, `test_world_relaunch` |
| Simulation rules | `test_forces`, `test_battlefield`, `test_movement`, `test_woodline`, `test_landforms`, `test_campaign_atlas`, `test_economy`, `test_trade`, `test_defense`, `test_engineers`, `test_fire_support` |
