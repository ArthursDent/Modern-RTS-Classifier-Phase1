# Population (design interview, 2026-11-19)

Agreed with the user in chat. Placeholders live in the balance workbook (Game Placeholders) for later tuning.

- **Pool:** each side has an uncommitted population pool. It starts at **300** (raised from 150 by the user on 2026-11-19 so the cap bites less early) and grows at a fixed **+20 per minute**.
- **Recruiting:** queuing a unit consumes its listed Personnel (infantry 24, BMP/Abrams 12, Technical 8, Miner/Bulldozer 4, ...) from the war share of the pool. A queue that lacks it is refused with "Needs N population", like a gold shortage. Cancelling a queued unit refunds its Personnel. Casualties are lost for good; living units are not counted again.
- **War/Economy split:** one slider sets the share of the *whole* uncommitted pool working in the economy (default **25%**). It is re-assignable at any time: moving it back returns workers to the recruit (war) share immediately. Recruiting can draw only on the war share.
- **Economy effect:** workers boost every resource output by **+1% per 10 workers, capped at +50%**: Gold (Miner loads and mine baseline), Iron to Steel, Rare Earth to Chips and Fuel refining.
- **Red:** the same rules apply to red in commander matches and duels, with a fixed default split. No new commander order (no commander integration this step); the commander sees refusals as "Needs N population".
- Save version bump, no migration.
