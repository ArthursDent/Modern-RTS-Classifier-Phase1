# Combat playtest against a scripted commander

Requested by the user on 2026-11-26.

## Agreed

- Ground: the central capture area of the two-site map (two 15 m hills and open plains; since the 2026-11-26 map edit, 4 of the old woods plus the drawn woods and large mountains to the north and south).
- Forces: both sides get 2 of each of 21 combat types (no Bulldozer, Cargo Truck or Miner): 42 formations a side.
- Enemy: a new small scripted commander, same plan every run, with reactions to what it sees.
- Defensive test: the player (Blue) holds prepared walls, minefields, trenches and bunkers; Red attacks.
- Offensive test: Blue attacks; Red holds in the open with no works.

## Built choices (not interviewed)

- Run with `PlayDefenseTest.cmd` or `PlayOffenseTest.cmd`. No economy; restart by closing and reopening.
- Defence: Red attacks in three waves at 1:30, 3:30 and 5:30.
- Offence: Red units answer Blue seen within 700 m of their post, then go back.
- Blue gets a level 3 UAV Factory behind its lines, which launching requires. Each side starts with 20 UAVs of each type.
- No airfields on either side, so each F/A-18 and Apache fights with one load of ammunition.
- Save and load do not restore the scripted commander.

## Acceptance

`tests/test_combat_playtest.gd`: both tests start with 42 formations a side, works exist only in the
defensive test, Red advances in the defensive test and holds its posts in the offensive test.
