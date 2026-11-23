# Two-site theatre: layout and implementation plan

Planning deliverable, 2026-11-23. Gameplay is unchanged. Approved rules are recorded at the top of [M1.md](M1.md); this document proposes how to build them. Dimensions, feature positions and implementation choices below are provisional unless identified as approved. Do not silently turn unresolved choices into gameplay defaults.

Acceptance for this planning pass: a scaled layout proposal, source-grounded dependencies, a normal-world acceptance check per implementation slice, and explicit gates for measurements and design decisions.

## Layout proposal

Use one continuous terrain and routing frame. Keep the existing conversion of 4000/960 metres per simulation unit; enlarging the map must not rescale weapon ranges, building footprints or 5 m works.

Let **v** be the measured current Technical open-ground speed in metres per simulation second, loaded through the normal world and balance workbook. Let **D = 120 × 0.8 × v** metres. The 2026-11-23 baseline measured **v ≈ 36.46 m/s** for both factions, giving **D ≈ 3,500 m** and proposed map dimensions **8,030 × 5,900 m**. These are measured-speed calculations, not final terrain dimensions. Measure a clear centre-to-centre drive after the slowdown and adjust the placement for arrival tolerance; do not use road speed, a formation cap, empty fuel or a speed-up setting. The approved target remains 120 seconds one way across open ground.

Propose a 2,830 m east/west separation between opposing centres, within the approved approximately 2.8 km target. The present commander objectives `(212,321)` and `(890,290)` are about 2,828 m apart; these are objective positions, not both actual Construction Center positions. Measure the rebuilt Construction Centers themselves.

Use a new planning frame in metres, with north at the top, x eastward and y southward:

| Feature | Centre or extent in metres | Status/purpose |
| --- | --- | --- |
| Blue north / south Centers | `(0,0)` / `(0,D)` | Proposed anchors |
| Red north / south Centers | `(2830,0)` / `(2830,D)` | Proposed anchors |
| Each starting build area | 1,000 × 1,000, centred on its Center | Proposed larger usable area; verify full production-chain fit |
| Outer map extent | x `-2600..5430`; y `-1200..D+1200` | Provisional 8.03 km width, D+2.4 km height |
| Blue rear reserve | x `-2600..-700` | Undeveloped space, not extra starting sites |
| Red rear reserve | x `3530..5430` | Same reserve on the east |
| Western neutral resource pocket | `(-600,D/2)` | Proposed gold and iron opportunity |
| Central neutral pocket | `(1415,D/2)` | Proposed capture objective and resource opportunity |
| Eastern neutral resource pocket | `(3430,D/2)` | Match western opportunity |
| Intermediate capture objectives | `(1415,D/3)` and `(1415,2D/3)` | Proposed alternatives to one central battle |

```text
                     NORTH
 undeveloped    BLUE NORTH       RED NORTH    undeveloped
 rear reserve       |                |        rear reserve
                    |    objective   |
              pocket    central    pocket
                    |    objective   |
 undeveloped    BLUE SOUTH       RED SOUTH    undeveloped
 rear reserve                                rear reserve
                     SOUTH
```

The sketch is topological; the coordinate table sets scale. Horizontal gaps remain the same at both site pairs. Keep unobstructed open routes along each team's north/south centre line so the drive target is attainable without a forced corridor. Provide additional parallel and diagonal routes through countryside; gentle hills, woods and deposits may shape choices but must not form a continuous barrier across those routes. Existing roads may provide alternatives; no starting rail is approved.

Copy each team's southern starting-site template to its northern anchor by translation, including local terrain, deposits and amounts, ownership, buildings, units and starting resources. Preserve differences already intended between teams. Do not mirror the northern copy or duplicate globally indexed resource IDs. Generate stable site-prefixed IDs. Larger buildable clearings surround the copied starting content. Audit deposits outside the clearing too: an entire site template must fit without overlap or clipping, and a north-site oil cluster must not connect accidentally to the southern site's network.

The 1 km clearing, outer margins, neutral pocket contents/counts and capture rewards are proposals. If measured D leaves too little countryside between the clearings, revise clearing dimensions or placement with the user; do not change the 120-second target to make the drawing fit. Do not assign the neutral countryside to a site merely because it is geographically nearest.

For a straight rail route of length D, nominal speed is **D/30 m/s**. A routed track is longer: decide whether the 30-second target is calibrated to the reference straight connection or the actual proposed starting-site route before freezing train speed. Do not make every custom route take exactly 30 seconds. The approved reference round trip is 30+10+10+30+10+10 = **100 seconds**, including loading/unloading at both ends.

## Measurement gate before fixing dimensions

Current architecture evidence:

- `shared/world.gd` bounds are 4 km × 6.75 km. It stitches three 960×540 districts and routes their seams through x=120. `campaign/battlefield.gd` separately has single-district bounds and a 20-unit coarse grid. Replace these assumptions together; changing one rectangle is insufficient.
- `campaign/forces.gd::_advance` combines live per-terrain speed, movement scale, suppression, formation caps and fuel state. Workbook sheet units divide by 4, while rendering converts map units by 4000/960. Reading a movement cell alone does not establish real travel speed.
- `world/world.gd` sizes fog from the full world bounds. Terrain baking, scenery, camera limits, minimap, picking, district lookups and seeded/headless scenarios also need a bounds audit.
- Historical `outputs/visibility-paired.log`: headless normal-world stress fixture, 82 friendly units, 40 enemies, 31 buildings; filtered median 72.68 ms, p95 83.519 ms. It used instrumented output scripts and an earlier working state. This is neither a fresh baseline nor rendered FPS and does not predict enlarged-map performance.

First implementation work is a reproducible measurement harness through the main world scene:

1. Record revision/dirty state, Godot version, renderer, viewport, hardware and power conditions. Use normal game speed, workbook-loaded values and sufficient fuel. Keep player saves and active playtest windows untouched.
2. Spawn a Technical through `add_product`, issue a normal world move over verified open terrain, and measure displacement and arrival simulation time at fixed ticks. Record the effective speed and raw loaded settings. Repeat for both factions. After the approved slowdown, verify 0.8× baseline and a 120-second reference drive. Choose tolerances from movement step/arrival tolerance and report them.
3. Measure current-map new-game and developed-battle scenes. Record median/p95 physics update and rendered frame times, load time, memory, path-request cost and fog cost. Include close battle, whole map and camera-away cases. Use the same deterministic fixture for comparisons.
4. Prototype only terrain/bounds/routing on the candidate extent, then repeat with two and four total starting sites and with a developed force. Separate map-area cost from simulation-population cost. Never infer four-site performance by multiplying FPS.
5. Inspect route freedom across former seams and both rear reserves. Check terrain sampling/fog texture limits before baking final art. If performance regresses materially, profile and address the dominant cost before accepting final dimensions. User performance expectations remain unset; report results rather than claim an FPS guarantee.

The initial documentation pass made no measurements. The subsequent 2026-11-23 baseline is recorded in [the measurement report](theatre-baseline-2026-11-23.md); reproduce it with [the harness instructions](../tools/theatre-baseline.md). Current-map measurements do not close the candidate-terrain, four-site, active-combat or post-slowdown drive gates. Resource coordinates and rendered-performance acceptance remain provisional.

## State and ownership proposal

Introduce a site registry with stable IDs `blue_south`, `blue_north`, `red_south`, `red_north`, faction, Center anchor, fixed territory definition and local simulation services. Keep simulation coordinates global. The selected UI site is a view onto the registry, never the owner of world state.

Move site-local economy, production, research, trade and resource processing behind explicit site lookup. Audit population, training, fuel, oil/pipelines, drone stock, supply/rearm/repair and commander building prerequisites: locality for fields beyond the approved gold/materials/production/research rules must be decided explicitly. Keep the calendar global and advance every site once each world tick; selecting a site must not advance or suspend it.

Propose explicit `home_site_id` on mobile units/builders and `credited_site_id` on assets, works and stations. Construction is paid from the builder's approved home site; capture credits the capturing element's site. Geographic territory and asset economic credit are distinct. A remote station's inventory is separate from all site spendable stock. Define capture attribution for mixed-site groups and carried Commanders before implementation. Do not automatically reassign a unit crossing a boundary.

Use one global rail graph and world movement system. Keep station inventory, train cargo and cargo-truck cargo explicit. Record transfers as conserved transactions: debit once on pickup, credit once on unloading, never expose loaded or station goods as construction funds. A train stores the departure site's ID for fuel charging; remote-station site credit supplies that ID. Keep existing import/export delivery trucks distinct from the new player cargo truck.

Save all site IDs, inventories, local research, queues, home assignments, routes, manifests, handling timers and cargo passengers. Reconstruct transient route reservations deterministically on load or persist them with validation; choose one policy before the rail slice. Follow the existing development-save policy: bump version whenever schema changes, reject older saves, no migration. Current version is 50; allocate actual new versions when slices land.

## Implementation slices and acceptance

Work solo, one playable slice at a time. Each slice includes rules, normal world UI/input/rendering, applicable balance-workbook data, save state and focused tests. The table is ordered by dependency; the large economy and rail changes may need further subdivision after the baseline.

| Slice | Work and source touchpoints | Observable acceptance through normal entry point |
| --- | --- | --- |
| 0. Baseline and layout feasibility | Measurement gate above; output harness, existing main scene, movement/path/fog profiling | Measured Technical speed and current/candidate cost table; reproducible fixture; candidate route map and final sizing recommendation |
| 1. Approved combat/mobility/fuel rebalance | `campaign/production_data.gd`, balance loader/workbook, forces/combat/fuel, aircraft/drone/building/defence health paths, projectile presentation | Both factions get specified speed/range/damage/health/fuel changes once; exclusions hold; F6 reload does not compound multipliers; representative normal-world combat, travel, destruction and save/load pass |
| 2. Continuous map and four starting sites | `shared/world.gd`, atlas/landforms, battlefield routing, terrain bake, world initialization, camera/minimap/fog/scenery | Four unique site starts match their same-team templates; enlarged build areas fit; 120-second open drive, ~2.83 km opposing Centers; arbitrary cross-seam and rear-area moves work; no starting rail; terrain/picking/fog agree; saved map state restores |
| 3. Local economies, ownership and Tab | Site registry; economy/production/diplomacy/mining/fuel/training; production view/world HUD; commander observations/orders; world save | Spend/research at one site leaves the other unchanged; both run while viewed elsewhere; a home-assigned dozer pays correctly away from home; capture credit is explicit; Tab focuses the destination Center and shows its stock; all four sites save/load |
| 4. Station and track construction | New rail graph/build rules; dozer orders, placement preview, world visuals/picking; workbook and save | Start with no rail; build a station anywhere suitable for 250g; free-route legal track costs 15g+1 steel per 25 m; remote builds debit builder home; illegal slope/water/mountain cuts fail without spending; damage separates graph connectivity; station goods cannot fund production |
| 5. Cargo truck and manual goods transfer | Vehicle Factory product, unit visual/input; cargo capacity and transfer transactions; station/site pickup UI; fuel and save | 100g+2 steel and 30 s yields truck; Technical speed/fuel rules hold; mixed two-boxcar-equivalent capacity enforced; manual pickup/delivery works both ways; no unit cargo; no goods duplication on cancellation, destruction or mid-transfer load |
| 6. Train purchase and manual shipment | Completed-station purchase, 20-car capacity, embark/disembark, graph movement and damage; fuel accounting; world controls and save | 200g+20 steel purchase; mixed goods/eligible units load; one selectable ground element costs two cars; aircraft rejected; 10 s load/unload; reference trip ~30 s; departure site pays 5× current Technical fuel; train destruction/derailment loses all cargo/passengers |
| 7. Automatic routes and shared track | Per-direction manifests for train/truck, route editing/stopping; reservations/junctions; AI integration; saved automation | Default train shuttle works with independent directional manifests and partial available loads after 10 s; truck auto route works; conflicting trains wait without overlap/deadlock in accepted junction layouts; broken track does not cause automatic damage braking; player stop can prevent derailment; load resumes without duplicate cargo or reservations |
| 8. Integrated acceptance | Both-site commander play, performance comparison, full regression, independent playtest when appropriate | Player builds factory/truck/rail, transfers supplies and a ground element, spends delivered stock at the other site, fights across the countryside and restores mid-route save; opponent uses site-local state; full suite passes and measured performance/remaining limits are reported |

Slice 2 establishes site identities/templates; slice 3 makes their economic behaviour complete. They form one feature boundary: do not present the four-site mode as finished while it still pools stock or research. Keep intermediate development work isolated until slice 3 passes. Slice 1 may proceed after baseline measurements without waiting for rail decisions.

For slice 1, enumerate catalogue entries and exceptions by product/capability, not broad simulation kind: Technical-based anti-air vehicles must keep excluded ranges/damage, and utility vehicles still slow down. Double maximum and initial health consistently for every relevant entity; decide repair/construction health-progress treatment. Include drone health and clarify whether the aircraft slowdown includes drones. The projectile trial must halve visual flight speed while keeping authoritative impact timing, accuracy and damage; account for visual rounds still in flight after damage resolves. Record this deliberate presentation timing difference for playtest review.

## Decisions needed before dependent work

| Decision | Proposed direction, not approved | Needed by |
| --- | --- | --- |
| Exact terrain and territory boundaries | Translate site templates; draw fixed territory overlays; neutral centre stays neutral | Slices 2–3 |
| Capture/remote station attribution | Builder home site on construction; capturing element home site on capture, with explicit mixed-group tie handling | Slice 3 |
| Site locality beyond named resources | Audit personnel/population, unlocks, supply, oil and trade delivery endpoints before splitting services | Slice 3 |
| Center destroyed / Tab | Focus saved anchor and retain site economy access; decide site defeat separately | Slice 3 |
| Rail geometry and build details | Explicit maximum slope/curve rules; charge by built length; decide rounding, partial last section, build time, health and repair | Slice 4 |
| Cargo arithmetic and pickup endpoints | Shared fractional-capacity accounting; exact integer resource quantities; selectable physical site handoff point | Slice 5 |
| Truck handling times | No value chosen; specify loading/unloading and cancellation semantics | Slice 5 |
| Resource scope | Name transferable goods; decide raw ore, personnel and any other stock; research transfer stays prohibited | Slice 5 |
| Train unit identity and commands | Preserve units, survivors, home site and embedded cargo/Commander; decide who may board and what happens to old orders | Slice 6 |
| Train fuel failure | Decide stop/stranding and recovery, insufficient departure fuel and whether a stopped engine burns fuel | Slice 6 |
| Train speed calibration | Use measured reference track length/30; decide acceleration and whether included in the 30 s | Slice 6 |
| Junctions and reservations | Reserve conflict blocks, release behind train; decide reversing, siding needs and broken-section detection at the leading axle | Slice 7 |
| Drones and unspecified fuel rates | Clarify aircraft slowdown scope; retain unspecified rates until selected | Slice 1 |

Do not block baseline work on these decisions. Resolve each before its dependent rule is implemented. Keep approved costs/capacities, destruction losses, damage-braking rule and local spending constraints unchanged.

## Next action

The [bunker-membership optimization](bunker-performance-2026-11-23.md), [nearest-target range rejection](target-performance-2026-11-23.md), [conditional sight lookup](sight-performance-2026-11-23.md), [observer shortlist](observer-performance-2026-11-23.md) and [building-sight setup](building-sight-performance-2026-11-23.md) pass parity/regression checks; corrected paired physics is now ~9.96 ms/tick, with rendered stress simulation 0.92× close / ~1.00× map/away. Next, profile the rendered close-view visual stages with controls and state parity to identify the largest remaining visual CPU/render cost before enlarging terrain. The travel/current-world harness and calculated dimensions are recorded in [the measurement report](theatre-baseline-2026-11-23.md); candidate bounds/routing, two/four-site comparisons, active combat, the 120-second slowed drive and resource/territory approval still remain in slice 0. The previous session's full regression and commit remain outstanding.
