# Local service audit (2026-11-25, save 57)

Source audit of the two-site pair start (`--template=prepared_pair`). "Home" means the permanent home site. No game code changed. Gold/materials, production, research and population being local was approved earlier; population itself is not implemented yet.

## Already local to the home site

| Service | Current behaviour | Source |
| --- | --- | --- |
| Payment, queues, prerequisites, munitions chain, UAV Factory level | Own site's buildings and stock only | `campaign/production.gd` (`has_operational`, `queue_error`, `_step_munitions`) |
| Fuel | Burned from and runs out at home, wherever the unit is | `campaign/forces.gd` (`_burn_fuel`, `out_of_fuel`) |
| Drone stock | Launch draws home stock anywhere; a returned drone refunds home | `campaign/forces.gd` (`_bank`, `launch_drone`, `_land`) |
| Oil | Pipes and reservoirs are shared; flow only between one site's own wells and refineries | `campaign/oil_network.gd` (`components`) |
| Miners | Deliver to their own site's mines | `world/world.gd` (`_step_site`), `campaign/mining.gd` (`step`) |
| Trade | Own agreements, orders, standing orders, 4 trucks, own Center | `campaign/diplomacy.gd` |
| Advisors | Hired per site at its Embassy | `campaign/diplomacy.gd` (`hire_advisors`) |
| Barracks retraining, Javelin, SA-7 on existing squads | Only a **home** Barracks counts; standing at the other site's Barracks is refused | `campaign/training.gd`, `campaign/production.gd` (`_nearest_javelin_barracks`) |
| Building repair and construction help | Only a Bulldozer of the building's own site | `world/production_view.gd` (`send_repair`), `world/world.gd` (`builder_workers`) |

## Shared or inconsistent

| Service | Current behaviour |
| --- | --- |
| Aircraft pads (rearm, repair; both free) | Any same-team site's pad (`forces._own_buildings` reads the merged buildings). Unlike Barracks services |
| Barracks upgrade kill gate | Team-wide `player_kills`; level and payment are per site |
| Formation unlocks | Advisors and Training Complex of whichever site is **active** (selection or Tab), so available formations change with the view; Commander kills are team-wide |
| Bunkers, transports, Commander embedding, deposits | Usable by either site's units; no stock involved (not examined further) |

## Defect found (now fixed): exports never paid on the two-site map

`two_site_start.gd` translates delivery trucks with the site, so their home points land **inside** the new map (Blue x=152, Red x=1095 of 0..1440). `diplomacy.step` pays an export only once the truck leaves `World.BOUNDS`. A throwaway probe through the main scene (Blue and Red pairs, 600 s) showed the 10 Steel loaded and removed from stock, the order still open and the truck never paid. Imports also dispatch from that inland point rather than a map edge. Single-site development starts use the same translation (not probed). Legacy starts are unaffected by this translation.

## Related gap

`diplomacy._dispatch` sends nothing while a site has no operational Center. The approved rule is that deliveries use the saved Center point until a replacement completes (`two-site-theatre.md`, approved decisions). **Implemented for paired sites (2026-11-25):** `tests/test_world_two_site_center_loss.gd`.

## Decisions (user, 2026-11-25)

1. **Trade entry: each site's own rear edge.** Blue sites use the west edge level with their own Center, Red the east edge. Each site keeps its own 4 trucks, orders and stock. The map has no off-map ground, so trucks wait just inside the edge and an export pays when the truck returns there. **Implemented (save 58).**
2. **Supplier agreements, export agreements and military advisors are team-wide.** Meet or train once per team. Orders, trucks, stock and payment stay per site. **Implemented (save 59):** the pair's diplomacy records share one `team` record (`campaign/diplomacy.gd`, linked in `world/site_registry.gd` `attach`); export price choices stay per site.
3. **Physical services accept any friendly facility.** Barracks rearm/retrain, aircraft pads and Bulldozer repair or construction help work at either site. The unit's home pays and supplies materials; a visiting Bulldozer's home pays for its repair. The facility's level applies. **Implemented (2026-11-25):** see `tests/test_world_two_site_services.gd`; the building panel offers Send Bulldozer on unattended construction sites. Red-controlled players lack Barracks retrain/rearm entirely (pre-existing roster gap).
4. **Unlock gates are team-wide.** Kills count for the team, and formations use the team's best Training Complex and advisors. Building upgrades are still bought per site. **Implemented (2026-11-25):** `team_complex_level`, either site's upgraded Complex for trained layouts; kills were already team-wide. See `tests/test_world_two_site_unlocks.gd`.
5. **Ordering from any Embassy (user, 2026-11-25).** A pair's Embassy panel switches which site it orders for; orders, trucks, stock and gold are the chosen site's. **Implemented:** `tests/test_world_two_site_embassy.gd`.
