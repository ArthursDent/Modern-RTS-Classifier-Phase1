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

## 2. Micro-intensive logistics (separate project)

- Roads get more use: route planning inside the base speeds up logistics, and economic expansion becomes a deliberate choice.
- Build roads to speed up plans; pipes block movement; player-planned routes can beat the automatic ones.

### Agreed (2026-11-27)

- **Scope:** Full design for Project 2 inside the main RTS (stays in the backlog behind Fire and Maneuver and the active playtest batch).
- **Road & off-road speeds:** Cargo Trucks and Miners move **+50% faster** (`1.5x`) on built roads and **20% slower** (`0.8x`) off-road. Bulldozers keep their current speed off-road (`1.0x`) and move **+50% faster** (`1.5x`) on built roads.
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
