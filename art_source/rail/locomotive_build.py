"""Diesel freight locomotive (LO), 2026-11-25: generic six-axle road-switcher, not a specific real class.
Fresh file; exec model_kit.py, rail_common.py, then this. Front (cab end) -Y; Z=0 track origin; wheels on RAIL_TOP.
20.0 m over coupler faces (y -10..10). Pivots: LO_BogieF/R (yaw for curves), LO_Axle0..5 (spin about local X).
"""
import math
kit_begin('Locomotive', 'LO')
for key, color in {'Body': (.05, .10, .065, 1), 'Stripe': (.62, .45, .04, 1), 'Dark': (.03, .03, .028, 1),
                   'Roof': (.16, .17, .16, 1), 'Grille': (.015, .015, .014, 1), 'Lamp': (.9, .85, .6, 1),
                   'Glass': (.02, .03, .035, 1)}.items():
    mat(key, color)
root = KIT['root']
DECK = RAIL_TOP + 1.22            # Walkway deck height (1.76).
CPL_Z = RAIL_TOP + 0.87           # Coupler centre height.
HALF = 10.0

# Underframe, sill stripe, deck and end platforms.
box('LO_Frame', (2.9, 18.4, 0.36), (0, 0, DECK - 0.2), 'Dark')
box('LO_Deck', (3.05, 18.6, 0.06), (0, 0, DECK), 'Roof')
for side in (-1, 1):
    box(f'LO_Sill{side}', (0.03, 18.4, 0.16), (side * 1.465, 0, DECK - 0.12), 'Stripe')
for end in (-1, 1):
    box(f'LO_EndBeam{end}', (3.0, 0.3, 0.5), (0, end * 9.35, DECK - 0.25), 'Stripe')
    box(f'LO_Pilot{end}', (2.6, 0.45, 0.62), (0, end * 9.55, RAIL_TOP + 0.55), 'Dark', taper=(1, .55) if end > 0 else None)
    coupler('LO', end, end * HALF, CPL_Z, root)
    for side in (-1, 1):
        for s in range(3):
            box(f'LO_Step{end}{side}{s}', (0.5, 0.22, 0.04), (side * 1.25, end * 9.2, DECK - 0.45 - s * 0.32), 'Stripe')
# Fuel tank between the bogies.
tube('LO_FuelTank', (0, -3.4, 1.18), (0, 3.4, 1.18), [(0, .25), (.04, .5), (.96, .5), (1, .25)], 'Dark', n=12,
     squash=0.6)
for side in (-1, 1):
    box(f'LO_AirTank{side}', (0.4, 3.0, 0.4), (side * 1.0, 4.9, 1.3), 'Dark')

# Short (nose) hood ahead of the cab, cab, long hood behind.
box('LO_ShortHood', (1.85, 2.0, 1.75), (0, -8.2, DECK + 0.87), 'Body')
box('LO_ShortHoodTop', (1.65, 1.9, 0.12), (0, -8.2, DECK + 1.8), 'Body')
for x in (-.45, .45):
    cyl(f'LO_Headlight{x}', 0.09, 0.05, (x, -9.22, DECK + 1.45), 'Y', 'Lamp', segs=10)
box('LO_NumberBoard', (0.9, 0.04, 0.25), (0, -9.22, DECK + 1.1), 'Stripe')
CAB_Y0, CAB_Y1, CAB_TOP = -7.2, -4.5, RAIL_TOP + 4.45
box('LO_Cab', (3.0, CAB_Y1 - CAB_Y0, CAB_TOP - DECK), (0, (CAB_Y0 + CAB_Y1) / 2, (DECK + CAB_TOP) / 2), 'Body')
box('LO_CabRoof', (3.1, CAB_Y1 - CAB_Y0 + 0.2, 0.14), (0, (CAB_Y0 + CAB_Y1) / 2, CAB_TOP + 0.05), 'Roof')
for x in (-.75, .75):  # Two front windows, two rear windows.
    box(f'LO_FrontWin{x}', (1.15, 0.04, 0.85), (x, CAB_Y0 - 0.02, CAB_TOP - 0.75), 'Glass')
    box(f'LO_RearWin{x}', (0.8, 0.04, 0.7), (x, CAB_Y1 + 0.02, CAB_TOP - 0.75), 'Glass')
for side in (-1, 1):
    box(f'LO_SideWin{side}', (0.04, 1.5, 0.8), (side * 1.51, CAB_Y0 + 0.95, CAB_TOP - 0.8), 'Glass')
    box(f'LO_CabDoor{side}', (0.04, 0.7, 1.9), (side * 1.51, CAB_Y1 - 0.5, DECK + 1.05), 'Dark')
    box(f'LO_CabStripe{side}', (0.04, CAB_Y1 - CAB_Y0, 0.12), (side * 1.51, (CAB_Y0 + CAB_Y1) / 2, DECK + 0.4), 'Stripe')
box('LO_FrontStripe', (3.0, 0.04, 0.12), (0, CAB_Y0 - 0.02, DECK + 0.4), 'Stripe')
cyl('LO_Horn', 0.06, 0.5, (0.4, -5.8, CAB_TOP + 0.25), 'Y', 'Dark', segs=8)
LH_Y0, LH_Y1, LH_TOP = -4.3, 9.0, RAIL_TOP + 4.25
box('LO_LongHood', (1.95, LH_Y1 - LH_Y0, LH_TOP - DECK - 0.1), (0, (LH_Y0 + LH_Y1) / 2, (DECK + LH_TOP - 0.1) / 2),
    'Body')
box('LO_LongHoodTop', (1.75, LH_Y1 - LH_Y0, 0.12), (0, (LH_Y0 + LH_Y1) / 2, LH_TOP - 0.05), 'Body')
for side in (-1, 1):
    for k in range(6):  # Engine-room doors along the hood sides.
        box(f'LO_HoodDoor{side}{k}', (0.03, 1.3, 1.6), (side * 0.99, -3.3 + k * 1.55, DECK + 1.15), 'Body')
        box(f'LO_DoorGap{side}{k}', (0.035, 0.05, 1.6), (side * 0.99, -3.3 + k * 1.55 + 0.7, DECK + 1.15), 'Dark')
    box(f'LO_Radiator{side}', (0.04, 2.6, 1.0), (side * 0.99, 7.3, DECK + 1.6), 'Grille')
    for k in range(9):  # Handrail stanchions and rail along the walkway.
        y = -9.0 + k * 2.2
        if CAB_Y0 - 0.1 < y < CAB_Y1 + 0.1:
            continue
        box(f'LO_Stanchion{side}{k}', (0.04, 0.04, 1.0), (side * 1.45, y, DECK + 0.5), 'Stripe')
    for (y0, y1) in ((-9.2, CAB_Y0 - 0.1), (CAB_Y1 + 0.1, 9.2)):
        box(f'LO_Handrail{side}{y0}', (0.045, y1 - y0, 0.045), (side * 1.45, (y0 + y1) / 2, DECK + 1.0), 'Stripe')
# Roof: dynamic-brake blister, three radiator fans, exhaust stack.
box('LO_BrakeBlister', (1.6, 2.2, 0.35), (0, -2.6, LH_TOP + 0.15), 'Roof')
for k, y in enumerate((5.9, 7.1, 8.3)):
    cyl(f'LO_Fan{k}', 0.5, 0.12, (0, y, LH_TOP + 0.06), 'Z', 'Grille', segs=14)
    cyl(f'LO_FanRing{k}', 0.56, 0.06, (0, y, LH_TOP + 0.04), 'Z', 'Roof', segs=14)
box('LO_Stack', (0.5, 0.25, 0.3), (0, 1.6, LH_TOP + 0.15), 'Dark')
box('LO_AirIntake', (1.4, 0.8, 0.25), (0, 3.6, LH_TOP + 0.1), 'Grille')

# Running gear: two three-axle bogies.
bogie('LO', 'F', -6.3, 3, 1.9, root)
bogie('LO', 'R', 6.3, 3, 1.9, root)
result = stats()
