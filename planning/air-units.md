# Manned aircraft: Chinook, Apache, F-18 (design interview, 2026-11-18)

Agreed with the user. Not yet implemented. Build order suggested at the end.

## Buildings
- **Helo Factory** (Chinook, Apache): 600g. **Air Factory** (F-18): 800g. Both match the workbook's placeholder rows.
- Both need an operational Vehicle Factory, Oil Refinery and Steel Mill. Aircraft also consume Steel like other heavy vehicles (exact input per aircraft to be set in the workbook).

## Aircraft
| | Chinook (cargo) | Apache (attack) | F-18 (strike) |
|---|---|---|---|
| Cost / time | 300g / 45s | 450g / 60s | 600g / 75s |
| Health / armor | 150 / light | 150 / medium | 100 / unarmored |
| Speed (Technical = 70 open) | 1x | 1.5x | 3x |
| Fuel burn while moving (vehicle = 1x) | 3x | 4x | 6x |
| Weapons | none | Chain gun 10 @1.25/s, range 600. Hellfire 50 AP @0.25/s, range 1000, 8 missiles per sortie; sight 1000; accuracy 60 | 6 bombs, attack 150, 50 m blast, range 1000; cannon 8 @4/s unlimited |
| Targets | - | ground only | ground + UAVs + helicopters |
| Carries | 24 infantry members (two standard companies), infantry only, same boarding/unload/spill rules as the APC | - | - |

## Rules agreed
- **Persistent aircraft**: selectable formations flying over any terrain at their own speed. Helicopters hover or land; the jet circles/passes. They land at their own factory to rearm and repair; the Chinook lands to board and unload.
- **Fuel** burn per the table; grounded at zero Fuel. **Limited ammo** (Apache missiles, F-18 bombs) restored by landing at the factory.
- **Counters**: S300 and Anti-Air Batteries hit all aircraft; **SA-7 hits helicopters only** (not the jet). EW stays Small-UAV only. Ground weapons cannot hit aircraft.
- Both factions use the same rules (commander support is a later slice).
- Costs, times and stats are placeholders until a workbook row is added.

## Visuals (external assets)
- User asked me to **find free-licensed models**. Do not download anything until the user approves a shortlist with licence (CC0 / CC-BY), polygon count, file format (glTF/GLB preferred) and attribution. Wire loading with scale, rotor spin nodes and a procedural fallback; keep a credits file.

## Open details to settle during implementation
- Altitude/draw height, collision with terrain, and whether aircraft are visible to fog like UAVs.
- Exact Steel input, Helo/Air Factory size/health and footprints, landing pad positions.
- How strategic zoom shows aircraft (symbol only, as for UAVs).
- Whether Apache/F-18 targets are chosen automatically only, or accept the right-click TARGET order (recommended: yes).

## Suggested slices
1. Air unit core: flying movement, Fuel, ammo, return-to-factory, save/load, procedural placeholder models, Helo and Air Factory buildings and products.
2. Weapons: Apache gun + Hellfire, F-18 bombs/cannon, S300/Battery/SA-7 targeting changes.
3. Chinook lift, reusing APC cargo code.
4. Asset shortlist, approval, import and credits.
5. Workbook rows, commander support.

## Asset shortlist (2026-11-18, nothing downloaded; awaiting user approval)
Sketchfab models under **CC BY 4.0** (credit the author; commercial use allowed). Licence, author and triangle count for the three recommended picks were confirmed on their pages; the alternates are from search snippets only. Sketchfab downloads need the user's own login (choose the glTF option).
- **Chinook (recommended):** Artjomka81, "CH-47-Chinook", 29.5k tris - https://sketchfab.com/3d-models/ch-47-chinook-a2816e4437f64892af66cac9ba194f48. Alternate: MartusMartus7878, 15.4k tris (licence unconfirmed on page) - https://sketchfab.com/3d-models/boeing-ch-47-chinook-2f6963b9fe8148d3a73db5f4af002315.
- **Apache (recommended):** Araon, "AH-64 Apache" (low poly), 2.2k tris - https://sketchfab.com/3d-models/ah-64-apache-df0993ee21e74a759cd0519f6fc51cf8. Alternate: A Certain Duck, 3.9k tris - https://sketchfab.com/3d-models/ah-64-apache-attack-helicopter-low-poly-34986214decd4b3db90e91f12e624d78.
- **F-18 (recommended):** Carlos.Maciel, "McDonnell Douglas F/A-18 Hornet", 1.4k tris - https://sketchfab.com/3d-models/mcdonnell-douglas-fa-18-hornet-ec4a032f83ad48868efa2d4ed35a7e17. Alternates: cs09736 6.9k tris (CC BY-SA, share-alike, avoid); mudroljub 24.5k tris (CC BY).
- Avoid: Jonathan Geoffroy F-18 (CC BY-NC); paid CGTrader/RenderHub listings.
- Caveats: the Apache and F-18 are very low poly (rotor and gear nodes may be merged, so separate spinning rotors may need splitting in Blender); the Chinook is heavier and should be checked for rotor nodes. Keep a credits file with author, URL and licence.
