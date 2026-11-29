# Playtest feedback, second batch (2026-11-28)

From hand-checking `PlayFronts.cmd`. Notes in brackets are what the code or a screenshot showed when the batch was taken.

1. **Pause button** for single player. [Only the model duel has one (`duel_paused`, `world.gd`).]
2. **Starting hub-to-front roads should be the new size.** [Fresh start: they are drawn straight at 24 m. A mountain near the front end sits over the road. Meaning to confirm.]
3. **Remove the Export Hubs west of the fronts; only behind the logistics hub.** [The forward Export Hub outline, track and road are scenery from `two_site_view._build_references` / `_build_hub_links`, still drawn on the fronts start.]
4. **A built road stair-steps instead of running diagonally.**
5. **Move the deposits from the two hubs back to the logistics hub.**
6. **Lag on Save (F5).**
7. **Route around woods** if possible.
8. **Infantry have to be at a Barracks to train** for Javelin or other weapons. [Today a Barracks or any Logistics Center within the radius (`Production.REARM_KINDS`, slice 2c).]
9. **Indicator for anything slowed or waiting:** mine slowed by too many miners; imports/exports delayed; factory short of material or manpower; mill or refinery full; unit producer short.
10. **Ctrl+clicking rail track:** on release the selection jumps back to the last selected unit instead of staying on the Bulldozer.
11. **Drone infantry cannot board the Chinook.**
12. **Export Hub gets no road until the player builds it.**
13. **Chinook 30% faster.**
14. **Upgrade tooltip lists the benefit.**

## Decisions and status

User answers (2026-11-28):

- **#2:** the pre-built roads show as thin lines and should look like 24 m roads. [Screenshots: zoomed out, the ribbon breaks into faint dashes under the terrain and the grey rail-corridor line reads as the road.]
- **#5:** remove the deposits and rock outcrops round the forward outposts; keep each rear hub's set.
- **#3, #12:** an Export Hub behind the logistics hub starts built, with no road to it until the player builds one.
- **#8:** training is at a Barracks only.

Order: map and roads (#2-5, #12), then the small items (#1, #8, #10, #11, #13, #14), then #6, #7, #9.

Built (2026-11-28, save 96, fronts start only):

- **#2:** the camera's near plane now rises with altitude (every world), so the roads stay solid zoomed out; the grey rail-corridor line is no longer drawn.
- **#3, #12:** forward Export Hub outlines, tracks and roads are gone. Blue has a built Export Hub 80 map units behind its logistics hub (position is my choice). The old rear export road is gone, so the trade trucks have no road either. Exports now load at this hub, so with auto-haul on they need Cargo Trucks. Red got no Export Hub (my choice: it would change how its commander exports).
- **#5:** deposits, wells and rock outcrops round all four forward sites are gone (this also removes an outcrop that sat over the north road). The middle-map deposits stay (my reading).

Built later the same day (save still 96):

- **#4:** built diagonal roads (and walls and trenches) draw straight. The build progress bar was erasing each piece's angle (`action_bars._works` used `Forces._new_site`, which cleared it).
- **#1:** Pause button and Space in single player; orders can be given while paused.
- **#8:** kits train at a Barracks only. Fall Back smoke still refills at a Logistics Center.
- **#11:** Drone Infantry boards a Chinook (or any transport that takes infantry) once its UAVs are home.
- **#13:** Chinook 70 to 91 (workbook and data).
- **#14:** building upgrade tooltips list the benefit, also when unaffordable. `test_playtest_batch2`.
- **#6 (partly):** saving takes about 5 ms; the lag is the game itself, measured on a copy of the user's 17:44 save. Fixed: tree shadows (31 to 6.7 million triangles a frame) and the road-preferring search that every Miner order ran (250-500 ms; no longer for the wide roads alone, and with player-built roads about 420 ms the first time in an area and 70 ms after). Still slow in that battle (about 12-14 fps): the simulation takes about 14 ms of each 60 Hz tick and the per-frame view update about 38 ms.
- **#10:** set aside at the user's request.

- **#6 second pass:** simulation about 9.7 to 7.1 ms a tick and the battle about 12-14 to 17-20 fps on the same save copy, with unit, economy, capture and deposit state identical over 3600 ticks. Deposit labels update with the HUD, not per site per tick; map terrain lookups are cached; capture points and gold capture skip needless unit scans. Full regression 219/219.

Not started: #7 and #9. #6 stays open.
