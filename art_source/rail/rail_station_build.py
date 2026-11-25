"""Freight rail station (RS), 2026-11-25. Fresh file; exec model_kit.py, rail_common.py, then this.

Origin: the through track's centreline at the station centre, Z=0 track origin. The track itself is NOT part of
this model: the rail graph passes along Y (x=0) and is drawn with rail_track_5m modules. Footprint x -10..24,
y -32..32 (34 x 64 m). Platform face 2.2 m from the track centre at dock height (car floor level).
"""
import math
kit_begin('RailStation', 'RS')
for key, color in {'Concrete': (.34, .33, .31, 1), 'Paving': (.20, .20, .19, 1), 'Stripe': (.62, .45, .04, 1),
                   'Cladding': (.24, .27, .22, 1), 'Roof': (.15, .16, .15, 1), 'Door': (.30, .31, .28, 1),
                   'Office': (.40, .36, .29, 1), 'Glass': (.02, .03, .035, 1), 'Crane': (.58, .42, .05, 1),
                   'Dark': (.03, .03, .028, 1), 'Tank': (.46, .46, .44, 1), 'Lamp': (.9, .85, .6, 1)}.items():
    mat(key, color)
DOCK = RAIL_TOP + 1.12            # Platform top level with box-car floors (1.66).
EDGE = 2.2                        # Platform face from the track centreline.

# Yard paving either side of the track corridor.
box('RS_YardEast', (21.8, 64, 0.08), (EDGE + 10.9, 0, 0.04), 'Paving')
box('RS_YardWest', (7.8, 64, 0.08), (-EDGE - 3.9, 0, 0.04), 'Paving')
# Freight platform with a coping stripe and a truck ramp at the north end.
box('RS_Platform', (9.0, 58, DOCK), (EDGE + 4.5, 0, DOCK / 2), 'Concrete')
box('RS_Coping', (0.4, 58, 0.04), (EDGE + 0.2, 0, DOCK + 0.02), 'Stripe')
poly('RS_Ramp', [(EDGE + 3.0, 29, DOCK), (EDGE + 9.0, 29, DOCK), (EDGE + 9.0, 29, 0.08), (EDGE + 3.0, 29, 0.08),
                 (EDGE + 3.0, 31.8, 0.08), (EDGE + 9.0, 31.8, 0.08)],
     [(0, 1, 2, 3), (3, 2, 5, 4), (0, 3, 4), (1, 5, 2), (0, 4, 5, 1)], 'Concrete')
for k in range(10):  # Rubber dock bumpers on the face.
    box(f'RS_Bumper{k}', (0.12, 0.4, 0.3), (EDGE - 0.05, -27 + k * 6, DOCK - 0.25), 'Dark')

# Warehouse on the platform: clad walls, low-pitch roof, three roll-up doors facing the track.
W0, W1, WY0, WY1, WH = EDGE + 2.0, EDGE + 14.0, -20.0, 8.0, 7.0
box('RS_Shed', (W1 - W0, WY1 - WY0, WH), ((W0 + W1) / 2, (WY0 + WY1) / 2, DOCK + WH / 2), 'Cladding')
prism = [(W0 - 0.3, WY0 - 0.3, DOCK + WH), (W1 + 0.3, WY0 - 0.3, DOCK + WH), ((W0 + W1) / 2, WY0 - 0.3, DOCK + WH + 1.6),
         (W0 - 0.3, WY1 + 0.3, DOCK + WH), (W1 + 0.3, WY1 + 0.3, DOCK + WH), ((W0 + W1) / 2, WY1 + 0.3, DOCK + WH + 1.6)]
poly('RS_ShedRoof', prism, [(0, 1, 2), (3, 5, 4), (0, 2, 5, 3), (1, 4, 5, 2), (0, 3, 4, 1)], 'Roof')
for k in range(3):
    y = WY0 + 5 + k * 9
    box(f'RS_RollDoor{k}', (0.1, 4.5, 4.8), (W0 - 0.05, y, DOCK + 2.4), 'Door')
    box(f'RS_DoorHood{k}', (0.5, 4.9, 0.5), (W0 - 0.25, y, DOCK + 5.05), 'Dark')
for k in range(8):  # Cladding ribs on the long walls.
    y = WY0 + 1.5 + k * 3.5
    for x in (W0 - 0.04, W1 + 0.04):
        if x < W0 and any(abs(y - (WY0 + 5 + d * 9)) < 2.6 for d in range(3)):
            continue
        box(f'RS_Rib{k}{x:.0f}', (0.08, 0.15, WH), (x, y, DOCK + WH / 2), 'Roof')
for k in range(4):
    cyl(f'RS_RoofVent{k}', 0.35, 0.6, ((W0 + W1) / 2, WY0 + 4 + k * 6.5, DOCK + WH + 1.7), 'Z', 'Dark', segs=10)

# Office: two storeys at the north end, beside the ramp.
O0, O1, OY0, OY1, OH = EDGE + 11.0, EDGE + 20.0, 14.0, 26.0, 7.2
box('RS_Office', (O1 - O0, OY1 - OY0, OH), ((O0 + O1) / 2, (OY0 + OY1) / 2, OH / 2 + 0.08), 'Office')
box('RS_OfficeRoof', (O1 - O0 + 0.4, OY1 - OY0 + 0.4, 0.3), ((O0 + O1) / 2, (OY0 + OY1) / 2, OH + 0.23), 'Roof')
for floor in range(2):
    z = 1.9 + floor * 3.3
    for k in range(4):
        box(f'RS_OfficeWinW{floor}{k}', (0.06, 1.6, 1.3), (O0 - 0.03, OY0 + 1.8 + k * 2.8, z), 'Glass')
        box(f'RS_OfficeWinE{floor}{k}', (0.06, 1.6, 1.3), (O1 + 0.03, OY0 + 1.8 + k * 2.8, z), 'Glass')
    for k in range(3):
        box(f'RS_OfficeWinS{floor}{k}', (1.6, 0.06, 1.3), (O0 + 1.8 + k * 2.8, OY0 - 0.03, z), 'Glass')
box('RS_OfficeDoor', (1.4, 0.08, 2.3), (O0 + 7.2, OY0 - 0.04, 1.23), 'Door')
box('RS_OfficeCanopy', (2.4, 1.2, 0.12), (O0 + 7.2, OY0 - 0.6, 2.6), 'Roof')
tube('RS_Mast', (O1 - 1.0, OY1 - 1.0, OH + 0.4), (O1 - 1.0, OY1 - 1.0, OH + 6.0), [(0, .06), (1, .03)], 'Dark', n=6)
box('RS_SignBoard', (0.12, 6.0, 1.0), (O0 - 0.1, (OY0 + OY1) / 2, OH - 0.6), 'Stripe')

# Overhead loading gantry across the track and platform edge (clear height 7.5 m over the rails).
GY, GTOP = -26.0, RAIL_TOP + 8.0
for x in (-5.5, EDGE + 7.5):
    for dy in (-1.2, 1.2):
        base = DOCK if x > 0 else 0.08
        box(f'RS_GantryLeg{x:.0f}{dy}', (0.45, 0.45, GTOP - base), (x, GY + dy, (GTOP + base) / 2), 'Crane')
    box(f'RS_GantryBrace{x:.0f}', (0.3, 2.4, 0.3), (x, GY, (GTOP + (DOCK if x > 0 else 0)) / 2), 'Crane')
for dy in (-1.2, 1.2):
    box(f'RS_GantryBeam{dy}', (EDGE + 13.5, 0.5, 0.8), ((EDGE + 7.5 - 5.5) / 2, GY + dy, GTOP + 0.4), 'Crane')
box('RS_Trolley', (1.6, 3.0, 1.0), (0, GY, GTOP - 0.2), 'Dark')
for dx in (-.3, .3):
    box(f'RS_HoistCable{dx}', (0.03, 0.03, 2.6), (dx, GY, GTOP - 2.0), 'Dark')
box('RS_Spreader', (1.2, 2.6, 0.25), (0, GY, GTOP - 3.4), 'Crane')

# Fuel: storage tank west of the track and a swing-arm filling column for tank cars.
cyl('RS_FuelTank', 2.2, 5.0, (-7.0, 16.0, 2.6), 'Z', 'Tank', segs=18)
cyl('RS_FuelTankRoof', 2.3, 0.2, (-7.0, 16.0, 5.2), 'Z', 'Dark', segs=18)
box('RS_TankBund', (6.0, 6.0, 0.5), (-7.0, 16.0, 0.3), 'Concrete')
for k in range(6):
    box(f'RS_TankLadder{k}', (0.05, 0.45, 0.035), (-4.75, 16.0, 0.8 + k * 0.75), 'Dark', rot=(0, 0, 0))
tube('RS_FuelPipe', (-4.8, 16.0, 0.5), (-3.2, 16.0, 0.5), [(0, .12), (1, .12)], 'Dark', n=8)
box('RS_FillColumn', (0.45, 0.45, 6.2), (-3.2, 16.0, 3.1), 'Crane')
tube('RS_FillArm', (-3.2, 16.0, 6.0), (0.2, 16.0, 6.0), [(0, .12), (1, .1)], 'Dark', n=8)
tube('RS_FillSpout', (0.2, 16.0, 6.0), (0.2, 16.0, 5.0), [(0, .1), (1, .08)], 'Dark', n=8)

# Platform lights.
for k in range(5):
    y = -24 + k * 12
    tube(f'RS_LampPost{k}', (EDGE + 0.9, y, DOCK), (EDGE + 0.9, y, DOCK + 6.0), [(0, .08), (1, .05)], 'Dark', n=6)
    box(f'RS_LampHead{k}', (0.9, 0.35, 0.18), (EDGE + 0.55, y, DOCK + 6.05), 'Dark')
    box(f'RS_LampLens{k}', (0.7, 0.25, 0.02), (EDGE + 0.55, y, DOCK + 5.95), 'Lamp')
result = stats()
