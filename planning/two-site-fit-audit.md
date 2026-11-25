# Two-site map: starting-layout and resource fit audit

Rechecked 2026-11-25 against all three repeated capture-area terrain layouts (six hills / twenty-four woodland patches); candidate node/outcrop clearances still pass. Live source values remain from the 2026-11-24 audit.

Planning deliverable, 2026-11-24. **No game code, workbook, terrain or save changes.** Source values were loaded from the live workbook and normal main scene; the prepared match was opened through `start_commander_test` with recording disabled. The 6 km map does not yet exist in gameplay. Source audit PASS and geometric placement checks PASS do **not** constitute normal-world placement/routing acceptance on the future terrain.

[Capacity drawing](media/two-site-capacity-check.png) · [Placement draft](two-site-placement-draft.json) · [Agreed map](two-site-theatre.md). Compact Red Refinery and rear starting Rare-Earth relocation are approved. All Rare Earth must have edge access without a constructed road; individual resource coordinates and mountain-edge placements are approved (2026-11-25); live terrain access remains unverified.

## Existing starts and clearings

Preserve scenario modes instead of treating a prepared test base as the normal starting loadout. The normal Blue start has one Construction Center, one Infantry formation, one Bulldozer, 500 gold and 100 fuel. The scripted Commander test prepares eight buildings and 600 gold on each side, with five Blue / four Red mobile formations; delivery trucks are counted separately. Northern sites must copy the selected mode’s same-team southern template, including stock, health, upgrades, knowledge and resource ownership; never grant the capacity example as a starting base.

| Current template | Buildings / mobile formations | Building body extent relative to its Center (m) | Within 600 m clearing? |
| --- | --- | --- | --- |
| Normal Blue | 1 / 2 | x -15.0..15.0; y -15.0..15.0 | Yes |
| Prepared Blue | 8 / 5 | x -265.3..272.5; y -207.0..101.7 | Yes |
| Prepared Red | 8 / 4 | x -215.3..15.0; y -216.3..447.5 | Refinery outside |

Some initial Infantry/Technical/UAV-team positions lie just outside the 600 m **building** clearing, but remain inside the 1 km site territory. That is not a placement failure: the clearing is not a hard unit or construction boundary. All current building bodies also fit within the 1 km territory.

**Prepared Red compact option:** the Refinery center is currently `(0,+437.5)` m relative to its Center; its body reaches +447.5 m. Moving that same Refinery to `(-208.333,+125)` puts all eight building bodies inside the clearing and retains the existing minimum center spacing. Retain building count/type/HP/stock and re-establish the prepared well-to-refinery pipe connection. This compact layout adjustment is now approved; the old placement was not an illegal existing building.

## Capacity for development

Using the live catalogue’s body dimensions, **one of every 15 non-extraction building kinds** fits in a 600 × 600 m clearing with the current **58.333 m minimum center spacing**, clear producer bay/rally pads and a proposed **150 × 150 m future terminal lot**. The largest current footprint is the Military Training Complex, 70 × 60 m. The coordinate example includes Barracks, vehicle/UAV/artillery/helo/air factories, Training Complex, Gold Mine, Embassy, Anti-Air Battery, Refinery, Steel Mill, Chip Factory, Munitions Foundry and Construction Center.

This demonstrates spatial capacity in an example layout. It does not prove every building can be added around all unchanged legacy positions, supply staffing/resources to operate it, approve a station footprint, or account for future art/runway growth. Iron/Rare-Earth Mines and Oil Wells follow their resource locations and are not forced onto flat clearing tiles. Actual lanes, placement prerequisites, pipelines and unit exit paths remain normal-world checks once the terrain/site systems are implemented.

## Existing resource values

[Mining rules](../campaign/mining.gd), [fuel rules](../campaign/fuel.gd), [oil network](../campaign/oil_network.gd), [building placement](../campaign/production.gd) and the live workbook were consulted. These are base rates before the currently implemented worker-output multiplier or the future staffing redesign.

| Item | Current loaded value |
| --- | --- |
| Mineral deposit footprint | 28 × 22 m |
| Mineral / oil exhaustion | No finite depletion model currently implemented; retain existing behavior |
| Gold / ore loading | 1.25 gold/s; 1.25 raw Iron or Rare Earth/s |
| Miner capacity | 50 units/trip; travel and crowding still apply |
| Gold Mine baseline | 15 gold/min |
| Steel / Chip recipes | 5 Iron → 1 Steel / 10 s; 5 Rare Earth → 1 Chip / 10 s |
| Oil / Fuel | 0.5 crude/s/well; 5 crude → 1 Fuel / 10 s/refinery; connected supply/capacity limits apply |
| Pipeline/coarse terrain cells | 83.333333 m; fine road pieces remain 5 m |

The approved **one oil reservoir per neutral bundle** overrides the old map generator’s three-reservoir-per-basin pattern for these six new areas. Preserve the existing starting-site clusters separately. Do not silently create three reservoirs in each neutral bundle. Oil requires an accessible, discovered Open reservoir and a paid pipe route to an operational Refinery. Iron/Rare Earth need the matching free deposit; The new-map decision now requires all Rare Earth at accessible mountain edges with no constructed road. The current generator’s deeper placement is superseded for the rebuild. Gold ownership/capture and mine hauling are separate from the new central objective’s income and 30-second capture rule.

## Approved neutral node placement

All six approved areas contain exactly one of each resource, with unique stable IDs. The table uses the agreed metre frame. Mineral marker extents and the larger proposed Rare-Earth outcrops clear the map bounds, starting territories, central hills, agreed woodland patches, 50 m objective area and both 300 m friendly corridors. Outer areas mirror both axes; central north/south node sets rotate 180° to preserve whole-map team symmetry while keeping oil/Rare-Earth nodes on the existing grid. Central point anchors remain as approved.

A proposed engine translation of `(+1585,+1250)` m moves the map to 0..6000 m. Oil/Rare-Earth positions align to the current coarse cell centers after that translation. Central oil/Rare-Earth nodes sit ±41.667 m off the exact symmetry axis because a 6 km square has 72 current grid cells; the two central bundles reverse the offset. Validate route-based fairness, not merely straight-line symmetry.

| Resource area | Gold (m) | Iron (m) | Rare Earth (m) | Oil (m) |
| --- | --- | --- | --- | --- |
| west north | `(-600.000,950.000)` | `(-600.000,1150.000)` | `(-376.667,1541.667)` | `(-626.667,1375.000)` |
| west south | `(-600.000,2550.000)` | `(-600.000,2350.000)` | `(-376.667,1958.333)` | `(-626.667,2125.000)` |
| center north | `(1415.000,1000.000)` | `(1415.000,1167.000)` | `(1456.667,708.333)` | `(1456.667,1458.333)` |
| center south | `(1415.000,2500.000)` | `(1415.000,2333.000)` | `(1373.333,2791.667)` | `(1373.333,2041.667)` |
| east north | `(3430.000,950.000)` | `(3430.000,1150.000)` | `(3206.667,1541.667)` | `(3456.667,1375.000)` |
| east south | `(3430.000,2550.000)` | `(3430.000,2350.000)` | `(3206.667,1958.333)` | `(3456.667,2125.000)` |

All **six neutral and eight starting Rare-Earth deposits** now have an approved mountain-edge position, at most 5 m inside the mountain, an adjacent Open approach and no player-built road requirement. Proposed outcrop bodies extend away from the approach and are roughly 250 m square. Fine-cell-aligned edges and the existing free mine pad provide a source-derived continuous Open/pad path in the geometric check. This replaces the earlier two-deep/road-spur design; the current `Mining.rare_earth_cells` generator is a required implementation change, not an exception to the approved access rule. Live new-map Miner trips with zero road construction remain mandatory acceptance.

## Starting resource relocation issue

The prepared setup identifies three Gold deposits, two Iron deposits, two Rare-Earth deposits and a three-reservoir oil cluster near each side, with mode-specific ownership/knowledge. Copy counts/yields and same-team templates, not the entire legacy world’s unrelated district deposits.

Literal terrain/resource translation has a conflict: Blue REE-B1 is at `(+75,-1262.5)` m relative to its Center. At the new northern start this clips the top edge (y=-1250) even before allowing for the mine/outcrop. At the southern copy it lands inside the friendly north/south corridor. Keeping that exact old location would contradict approved bounds/open travel.

**Approved relocation concept:** move each starting Rare-Earth pair to rear positions near Blue offsets `-710.000,-375.000` and `-1126.667,375.000` m; mirror x for Red, and translate the same-team template north/south by 3,500 m. Counts, yields and initial ownership/knowledge stay unchanged. These snapped centers and approximate outcrop envelopes fit the map and avoid friendly corridors. Preserve the other starter resources wherever legal; their final mine/well/pipe access still needs terrain checks. Every Rare-Earth mine uses the edge-access rule, with the outcrop mass behind the deposit and the approach facing Open ground.

## Implementation dependencies and acceptance

The current world/district bounds, coarse/fine road grids, fixed global `Production.OUTPOST`/build-radius check, mine candidate search and `OilNetwork.BASINS` must become compatible with the continuous map/site registry. Do not use a 1 km economic territory as a new construction boundary or reassign builders geographically. Retain approved remote construction/home-site payment behavior when removing old global-anchor assumptions.

Normal-world acceptance after map/site implementation: open each site, confirm copied mode-specific stock/units/buildings/knowledge, place each production-chain building and extract all four resources, drive Miner return trips, commission oil pipes/refining, verify direct Rare-Earth edge access with no road orders or road spending and the 120-second friendly drive, compare both teams’ access, and restore mid-haul/mid-capture saves without duplicate resources or ownership. Keep map/site/capture economy integration together before presenting the mode as complete.

**Actually run:** isolated Godot source audit through the live main scene, normal start and `start_commander_test` (PASS); Python geometry/capacity/grid/symmetry checks (PASS); capacity drawing visually inspected. Reproduce with `powershell -NoProfile -ExecutionPolicy Bypass -File outputs/layout-fit/run.ps1`, then bundled Python running `outputs/layout-fit/plan.py` and `report.py`. Raw reports: `outputs/layout-fit/{source-audit,verification}.json`; workbook SHA-256 is in the placement draft. **Not run:** future-terrain placement/routing, new-map gameplay, new FPS benchmarks or a full regression for this documentation pass. Save version remains 55; the prior 154/154 regression remains the latest integrated game result.

**One next action:** Define the first bounded continuous-map/site-template implementation slice with observable normal-world acceptance for mode-specific starting state, placement/routing, no-road Rare-Earth loading/hauling and save/load. Individual resource positions and mountain-edge placements are approved as shown; preserve starting counts/yields/ownership. Capacity examples and the proposed terminal lot remain illustrative. Planning only: game/workbook/save unchanged; save 55 and the prior 154/154 regression remain the latest game verification.
