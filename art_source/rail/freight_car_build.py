"""Freight cars, 2026-11-25. Set CAR = 'boxcar' | 'tank' | 'flat'; fresh file; exec model_kit.py, rail_common.py,
then this. Front -Y; Z=0 track origin; wheels on RAIL_TOP; two 2-axle bogies (pivots <P>_BogieF/R, <P>_Axle0..3).

  boxcar (BX) 15.2 m over couplers: goods (gold, steel, chips, munitions); sliding door each side.
  tank   (TK) 14.0 m: fuel; barrel, dome and walkway, hazard placards.
  flat   (FL) 15.2 m: vehicles / a ground element (two cars per group); deck top at FLAT_DECK_TOP for loads.
"""
import math
FLAT_DECK_TOP = RAIL_TOP + 1.25   # 1.79 above the track origin.
SPEC = {'boxcar': ('BoxCar', 'BX', 7.6), 'tank': ('TankCar', 'TK', 7.0), 'flat': ('FlatCar', 'FL', 7.6)}
unit, P, HALF = SPEC[CAR]
kit_begin(unit, P)
colors = {'Dark': (.03, .03, .028, 1), 'Stencil': (.6, .58, .52, 1), 'Stripe': (.62, .45, .04, 1)}
colors['Body'] = {'boxcar': (.20, .065, .035, 1), 'tank': (.09, .09, .085, 1), 'flat': (.10, .11, .09, 1)}[CAR]
if CAR == 'tank':
    colors['Placard'] = (.70, .30, .03, 1)
if CAR == 'flat':
    colors['Wood'] = (.16, .11, .065, 1)
for key, color in colors.items():
    mat(key, color)
root = KIT['root']
CPL_Z = RAIL_TOP + 0.87
FLOOR = RAIL_TOP + 1.12          # Underframe top on box and tank cars.

# Common underframe: centre sill, bolsters over the bogies, end sills, couplers, steps and brake wheel.
box(f'{P}_CentreSill', (0.6, 2 * HALF - 0.8, 0.5), (0, 0, FLOOR - 0.3), 'Dark')
for end in (-1, 1):
    box(f'{P}_EndSill{end}', (3.0, 0.25, 0.3), (0, end * (HALF - 0.45), FLOOR - 0.12), 'Dark')
    box(f'{P}_EndPlatform{end}', (2.6, 0.5, 0.05), (0, end * (HALF - 0.55), FLOOR - 0.28), 'Dark')
    coupler(P, end, end * HALF, CPL_Z, root)
    for side in (-1, 1):
        box(f'{P}_Step{end}{side}', (0.45, 0.2, 0.04), (side * 1.35, end * (HALF - 0.7), RAIL_TOP + 0.55), 'Stripe')
        box(f'{P}_StepHanger{end}{side}', (0.04, 0.04, 0.55), (side * 1.35, end * (HALF - 0.7), RAIL_TOP + 0.83), 'Dark')
# Brake wheel: high on the car end for box/tank cars; low on the end sill below deck level for the flatcar.
cyl(f'{P}_BrakeWheel', 0.28, 0.05, (0.6, HALF - 0.35, FLOOR + 1.6) if CAR != 'flat' else (1.1, HALF - 0.3, RAIL_TOP + 0.95),
    'Y', 'Dark', segs=12)
bogie_y = HALF - 2.6
bogie(P, 'F', -bogie_y, 2, 1.75, root)
bogie(P, 'R', bogie_y, 2, 1.75, root)

if CAR == 'boxcar':
    TOP = RAIL_TOP + 4.4
    L = 2 * HALF - 0.6
    box('BX_Body', (3.05, L, TOP - FLOOR), (0, 0, (FLOOR + TOP) / 2), 'Body')
    box('BX_Roof', (3.15, L + 0.1, 0.12), (0, 0, TOP + 0.02), 'Body')
    for k in range(14):  # Vertical side posts, skipping the door opening.
        y = -L / 2 + 0.4 + k * (L - 0.8) / 13
        if abs(y) < 1.7:
            continue
        for side in (-1, 1):
            box(f'BX_Post{k}{side}', (0.06, 0.12, TOP - FLOOR - 0.1), (side * 1.545, y, (FLOOR + TOP) / 2), 'Body')
    for side in (-1, 1):
        box(f'BX_Door{side}', (0.08, 3.0, TOP - FLOOR - 0.35), (side * 1.57, 0.3, (FLOOR + TOP) / 2 - 0.05), 'Body')
        for z in (FLOOR + 0.1, TOP - 0.15):
            box(f'BX_DoorTrack{side}{z:.1f}', (0.06, 6.2, 0.08), (side * 1.6, 0, z), 'Dark')
        box(f'BX_DoorHandle{side}', (0.05, 0.08, 1.2), (side * 1.62, -1.0, FLOOR + 1.6), 'Dark')
        box(f'BX_Stencil{side}', (0.03, 1.6, 0.5), (side * 1.535, -4.6, TOP - 0.8), 'Stencil')
        for end in (-1, 1):  # Corner ladders.
            for r in range(6):
                box(f'BX_Rung{side}{end}{r}', (0.04, 0.45, 0.035), (side * 1.58, end * (L / 2 - 0.35), FLOOR + 0.4 + r * 0.5),
                    'Dark')
    for end in (-1, 1):
        for k in range(4):  # Corrugated ends.
            box(f'BX_EndRib{end}{k}', (2.9, 0.06, 0.18), (0, end * (L / 2 + 0.03), FLOOR + 0.6 + k * 0.8), 'Body')

elif CAR == 'tank':
    CZ, R = RAIL_TOP + 2.35, 1.42
    L = 2 * HALF - 1.6
    tube('TK_Barrel', (0, -L / 2, CZ), (0, L / 2, CZ),
         [(0, .35), (.015, .95), (.04, R), (.96, R), (.985, .95), (1, .35)], 'Body', n=18)
    for k, y in enumerate((-L / 2 + 0.9, -L / 4, L / 4, L / 2 - 0.9)):
        tube(f'TK_Band{k}', (0, y - 0.05, CZ), (0, y + 0.05, CZ), [(0, R + .02), (1, R + .02)], 'Dark', n=18)
    for end in (-1, 1):  # Saddles on the bolsters.
        box(f'TK_Saddle{end}', (2.4, 0.5, 0.7), (0, end * bogie_y, FLOOR + 0.2), 'Dark')
    cyl('TK_Dome', 0.42, 0.45, (0, 0, CZ + R + 0.12), 'Z', 'Body', segs=14)
    cyl('TK_DomeLid', 0.32, 0.08, (0, 0, CZ + R + 0.38), 'Z', 'Dark', segs=14)
    box('TK_Walkway', (1.7, 2.2, 0.05), (0, 0, CZ + R - 0.02), 'Dark')
    for side in (-1, 1):
        for y in (-1.0, 1.0):
            box(f'TK_RailPost{side}{y}', (0.04, 0.04, 0.9), (side * 0.85, y, CZ + R + 0.42), 'Stripe')
        box(f'TK_Rail{side}', (0.04, 2.1, 0.04), (side * 0.85, 0, CZ + R + 0.86), 'Stripe')
        for r in range(7):  # Side ladder to the walkway.
            box(f'TK_Rung{side}{r}', (0.04, 0.45, 0.035), (side * (R - 0.15 + r * 0.03), 1.4, FLOOR + 0.3 + r * 0.42),
                'Dark')
        box(f'TK_Placard{side}', (0.03, 0.55, 0.55), (side * (R + 0.01), -4.2, CZ), 'Placard', rot=(math.pi / 4, 0, 0))
        box(f'TK_Stencil{side}', (0.03, 2.0, 0.35), (side * (R + 0.01), 3.2, CZ + 0.3), 'Stencil')
    cyl('TK_Outlet', 0.12, 0.5, (0, 0, CZ - R - 0.15), 'Z', 'Dark', segs=10)

elif CAR == 'flat':
    L = 2 * HALF - 0.5
    box('FL_Deck', (3.0, L, 0.12), (0, 0, FLAT_DECK_TOP - 0.06), 'Wood')
    for k in range(12):  # Deck plank seams.
        box(f'FL_Seam{k}', (3.0, 0.03, 0.125), (0, -L / 2 + (k + 1) * L / 13, FLAT_DECK_TOP - 0.06), 'Dark')
    for side in (-1, 1):
        # Fish-belly side sill: deeper at mid-span.
        poly(f'FL_SideSill{side}', [(side * 1.5, -L / 2, FLAT_DECK_TOP - 0.12), (side * 1.5, L / 2, FLAT_DECK_TOP - 0.12),
                                     (side * 1.5, L / 2, FLAT_DECK_TOP - 0.45), (side * 1.5, L / 4, FLAT_DECK_TOP - 0.85),
                                     (side * 1.5, -L / 4, FLAT_DECK_TOP - 0.85), (side * 1.5, -L / 2, FLAT_DECK_TOP - 0.45),
                                     (side * 1.42, -L / 2, FLAT_DECK_TOP - 0.12), (side * 1.42, L / 2, FLAT_DECK_TOP - 0.12),
                                     (side * 1.42, L / 2, FLAT_DECK_TOP - 0.45), (side * 1.42, L / 4, FLAT_DECK_TOP - 0.85),
                                     (side * 1.42, -L / 4, FLAT_DECK_TOP - 0.85), (side * 1.42, -L / 2, FLAT_DECK_TOP - 0.45)],
             [(0, 1, 2, 3, 4, 5), (6, 11, 10, 9, 8, 7), (0, 6, 7, 1), (1, 7, 8, 2), (2, 8, 9, 3), (3, 9, 10, 4),
              (4, 10, 11, 5), (5, 11, 6, 0)], 'Body')
        for k in range(8):  # Stake pockets and tie-down rings.
            y = -L / 2 + 0.9 + k * (L - 1.8) / 7
            box(f'FL_Pocket{side}{k}', (0.1, 0.14, 0.2), (side * 1.55, y, FLAT_DECK_TOP - 0.2), 'Body')
            box(f'FL_TieDown{side}{k}', (0.08, 0.08, 0.03), (side * 1.38, y, FLAT_DECK_TOP + 0.015), 'Stripe')
    for end in (-1, 1):
        box(f'FL_EndRail{end}', (3.0, 0.2, 0.25), (0, end * (L / 2 + 0.05), FLAT_DECK_TOP - 0.1), 'Stripe')
result = stats()
