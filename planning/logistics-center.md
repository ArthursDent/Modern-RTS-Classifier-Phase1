# Logistics Center

Requested and agreed with the user on 2026-11-26, from playthrough feedback. Not built.

## Agreed

- **Logistics Center:** 350g, 30 s, a large building. The centre point for loading and unloading Cargo Trucks and rail goods. Its storage has no limit.
- **Trucks:** arrives with 2 free Cargo Trucks; builds and sells more.
- **Hauling:** automatic, with player-set priorities. Trucks collect from the Steel Mill, Chip Factory, Munitions Foundry, UAV Factory and Embassy, and supply the factories.
- **Factory stores:** a factory holds at most 10 of each material it uses and stops when it runs out.
- **Producer output:** Steel Mill, Chip Factory and Munitions Foundry hold 20 uncollected, then pause. The UAV Factory holds 10 of each UAV type, then pauses.
- **Foundry inputs** are hauled to it like any factory's.
- **Other uses** (rail track, Anti-Air Batteries, rearming, drone launches) draw from the Center's stock.
- **No Center** (not built or destroyed): factories can use only what they already hold.
- **Rail:** trains still load at Rail Stations. Center trucks ferry goods between the Center and a station, set per material.
- **Embassy:** delivery trucks drive to and from the Embassy. Cargo Trucks collect imports there and bring export goods to it.

## Assumed (change before building if wrong)

- Gold and Fuel stay instant and site-wide.
- One Center per site, placed by a Bulldozer, no prerequisite, 1,200 HP, about 50 x 40 m, placeholder art.
- Extra trucks keep today's price and time (100g + 2 Steel, 30 s). The Vehicle Factory stops making them.
- Any building whose products use materials counts as a factory, including Barracks (SA-7) and UAV Factory team upgrades.
- The enemy commander keeps today's instant stock until slice 8, so the two sides' rules differ until then.

## Open before building

1. **Starting position:** does a start include a completed Center? Without one, nothing can lay track or launch drones until it is built, and today's starting stock needs a home.
2. **UAV freight size:** UAVs have no boxcar size yet. Proposal: 10 UAVs of any type per boxcar.
3. **Truck capacity:** a Cargo Truck carries 2 boxcars, which is only 4 Steel (or 20 chips, or 10 munitions). Keep, or enlarge?

## Build order

1. The building, its stock, its trucks and truck purchase; trains and trucks use it as an endpoint. Factories unchanged.
2. Producer limits, factory stores, automatic hauling and priorities.
3. Embassy pickup and drop-off, station ferrying and UAVs.

Each step finishes with world input and display, workbook values, save version and focused tests.
