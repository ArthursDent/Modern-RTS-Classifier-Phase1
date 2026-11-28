# Three projects (user brief, 2026-11-27)

Recorded from the brief; order agreed. Fire and maneuver is closed (2026-11-27): all seven rules built; the user accepted rule 5.

## Fire and maneuver rules agreed (2026-11-27, numbers are placeholders)

1. Flank damage: front 90 degrees normal, either side 1.5x, rear 90 degrees 2x. **Built.**
2. A unit being suppressed turns slowly to face a new attacker. **Built.**
3. Infantry and vehicles on both sides, direct fire only; artillery, drones, aircraft, buildings and bunker occupants left out; trenches included. **Built.**
4. Retrograde drill: the selected group splits into two halves; one suppresses while the other falls back toward a clicked point, then they swap until both arrive or get another order. **Built** (cover is aimed fire; area fire only for an enemy out of sight).
5. Test: two scripted commanders with equal forces, frontal against suppress-and-flank; the flanker should clearly lose less.
6. A stationary infantry squad in woods gets 30% cover against hits and suppression, always used, after 3/2/1 s still by rank; moving squads get none. **Built** (vehicles get no woods cover; settle times in the workbook).
7. Direct-fire accuracy is full to a quarter of weapon range and falls to half at maximum range, to reward closing. **Built** (infantry and vehicle aimed and area fire; buildings as targets are unaffected).

## Agreed (2026-11-27)

- Order: fire and maneuver, then the new map playable by one person, then logistics on that map, then networking.
- Multiplayer is over the internet, up to 2 players per side (1 v 1, 1 v 2 or 2 v 2). Nobody runs an unoccupied slot; players rotate through slots and decide for it.
- On this map all resources are pooled by side. The enemy can capture forward sites. A side wins by taking both of the enemy's forward sites.
- Flank damage applies to infantry and vehicles and depends on which way the target is facing.
- Pipes block vehicles; roads can cross over them.

## 1. Multi-player mode on a modified two-site map

- The map extends farther to the left and right edges so each side gets a logistics hub 2 minutes' Technical drive from each of its two forward sites.
- Forward sites: for now only defensive works can be built there. Each gives +10% gold per minute and +10 population per minute.
- Starting army at each forward site: 2 infantry squads, 2 Technicals, 1 Engineer, 1 engineer Technical.
- Rear base: Barracks, Logistics Center, Construction Center with 1 Bulldozer, Gold Mine with 1 Miner, Vehicle Factory, 1 Oil Well with Refinery and pipeline.
- Roads connect the hub to each front in a V. Reinforcements move along them; infantry can ride in Cargo Trucks; railroads are faster.
- Players can cycle control between a side's 3 slots; an occupied slot needs its player's permission to take over.

### Agreed for the one-player version (design interview, 2026-11-27)

- **Who plays:** one human controls their side's rear logistics hub and both of its forward sites. One AI controls the enemy hub and both enemy forward sites. No slot cycling yet.
- **Map extension:** the map grows on both the left and right; the current sites, capture points and terrain stay where they are. Each hub sits about 3,030 m behind the midpoint of its two forward sites (Blue about x -3,030, Red about x 5,860, y 1,750 in map metres), which is 3.5 km (120 s at 29.2 m/s) from each. That makes the map about 10 km wide.
- **Terrain in the added strips:** woodline covers at least 50% of each added strip. Roads run from the hub to each forward site in a V. A clear corridor beside each road arm is kept free of woods for a later railroad.
- **Slice order:** (1) the wider map, the hubs, the V roads and the starting armies placed; (2) forward-site income and build rules, plus the rear base; (3) the win when both enemy forward sites are taken, plus the AI side.
- **Moving between locations:** Tab moves the player between their hub and their two forward sites. All economy is shared by the side.
- **Forward-site income (user, 2026-11-27):** each held forward site adds the larger of 10 gold a minute and 10% of the side's current gold rate per minute (read as max(10, 10%); two sites add twice that, not compounded, confirmed) and +10 population per minute. **Changed 2026-11-28 (user): a flat 10 gold a minute per held site for now; the 10% rule is shelved.**
- **Shared economy start (user, 2026-11-27):** the side's one economy starts with one site's gold and stock.
- **Forward sites become outposts:** the current forward bases are replaced by a 50 m trench with a bunker at each end and a Logistics Center. Game change: all rearmament can happen at a Logistics Center.
- **Taking a forward site (user, 2026-11-28):** like a capture point: enemy infantry inside the outpost (50 m) for 30 s with no defending infantry or ground combat vehicles present takes it. A taken outpost flips to the taker: its income and Tab access, its Logistics Center and works change side, and the loser can retake it the same way. You win holding both Red outposts and lose when Red holds both of yours; a victory or defeat banner pauses the game.
- **Red side (user, 2026-11-28):** slice 3a mirrors Red's side (hub, outposts, starting armies, shared economy) with the take and win rules, Red defending only; slice 3b adds a scripted Red commander that builds, reinforces and attacks.
- **Red commander for the fronts start (user, 2026-11-28, slice 3b):** port the existing scripted commander's personalities to the fronts map rather than write a new AI. Personalities: infantry + Technical, balanced, air power, armor, and turtle. The starting armies skirmish too, in a way that depends on the personality. Only the turtle keeps armies back; every other personality sends its forces forward instead of holding them at the rear. Red knows only what Red sees (fog of war), apart from where Blue's outposts are.
- **Iron at the hubs (user, 2026-11-28, slice 3c):** each hub gets one free iron deposit, mirrored, so either side can build the Iron Mine, Steel Mill and Helo Factory chain; this is what lets Red play the air personality.
- **Two-minute rule:** each hub is 3.5 km from each of its forward sites in a straight line; driving the road may take longer.

## 2. Micro-intensive logistics (separate project)

- Roads get more use: route planning inside the base speeds up logistics, and economic expansion becomes a deliberate choice.
- Build roads to speed up plans; pipes block movement; player-planned routes can beat the automatic ones.

### Agreed (2026-11-27)

- **Scope:** Full design for Project 2 inside the main RTS (stays in the backlog behind Fire and Maneuver and the active playtest batch).
- **Road & off-road speeds:** Cargo Trucks and Miners move **+50% faster** (`1.5x`) on built roads and **20% slower** (`0.8x`) off-road. Bulldozers keep their current speed off-road (`1.0x`) and move **+50% faster** (`1.5x`) on built roads. **Changed 2026-11-28 (user): Miners keep full speed off-road; only Cargo Trucks are slowed.**
- **Traffic & congestion (lightweight):** Each 5 m road piece handles **1 truck cleanly** at full road speed; when **2+ trucks** share the same 5 m cell (or queue at a single building's loading bay), speed drops sharply. Solved by loops, bypasses, twin lanes, rail offloading, and bay spacing rather than one-way/signal rules.
- **Load & route planning:** Reward full/planned loads, bypass routes, and direct/dedicated hauling over congested single-stem paths so logistics throughput directly fuels battlefield tempo (UAVs, munitions, armor/air readiness).
- **Specialization & upgrades:** Individual building upgrades based on resource allocation for now (city-wide doctrines not used yet).
- **World Market:** Postponed for now (keep current Embassy / Export Hub trade until the road/traffic/upgrade loop is in place).

## 3. Fire and maneuver (separate project)

- Test suppression with two scripted commanders choosing to suppress and flank.
- Add extra damage to an enemy's flank.
- Retrograde drill: one element suppresses while another falls back, then they swap.

## Starting point in the code (checked 2026-11-27)

- No networking code.
- Same-side sites are 3.5 km apart (2 minutes at 29.2 m/s); the map is 6 x 6 km.
- Roads exist; a road-preferring route is used by trade trucks.
- Suppression and scripted flank formations existed; no flank damage rule (since built) or retrograde drill.
- Infantry ride APCs and Chinooks; Cargo Truck riding was not found. Pipes blocking movement was not found.
