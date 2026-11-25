"""Player cargo truck (CT), 2026-11-25, for rail slice 5 (Vehicle Factory product; Technical speed/fuel; carries
a mixed two-boxcar-equivalent load between sites and stations). Fresh Blender file after model_kit.py.

Distinct from the import/export delivery truck (cab-over, closed khaki box): a bonneted 6x6 tactical truck with
an open dropside bed and camouflaged body. Metres, nose -Y, ground Z=0, origin at the vehicle centre.
Pivots: CT_Hull; CT_WheelL0..2 / R0..2 (front 0, then the rear tandem) with a one-second `wheel-roll` loop;
CT_Cargo (mixed load on the bed floor) so the world can hide it when the truck is empty.
"""
import math
from mathutils import Vector
kit_begin('CargoTruck', 'CT')
mat('Body', (.20, .22, .15, 1))          # camo base
mat('Steel', (.28, .29, .26, 1))
mat('Trim', (.035, .04, .035, 1))
mat('Lamp', (.8, .73, .5, 1))
mat('TailLamp', (.36, .025, .015, 1))
mat('Canvas', (.24, .22, .15, 1))
mat('Crate', (.30, .24, .14, 1))
mat('Olive', (.14, .16, .09, 1))
mat('Drum', (.09, .14, .08, 1))
mat('Cap', (.45, .07, .03, 1))
mat('Case', (.45, .46, .44, 1))
mat('Stencil', (.62, .48, .08, 1))
hull = empty('CT_Hull', (0, 0, 0))
WR = 0.55                                   # Wheel radius.
AXLES = (-2.75, 1.25, 2.65)

# Ladder frame, bumper, winch.
for side in (-1, 1):
    box(f'CT_FrameRail{side}', (.14, 7.9, .26), (side * .55, 0, .86), 'Trim', hull)
box('CT_Bumper', (2.4, .22, .3), (0, -4.05, .82), 'Steel', hull)
box('CT_Winch', (.9, .3, .3), (0, -3.95, 1.1), 'Trim', hull)
for side in (-1, 1):
    box(f'CT_TowHook{side}', (.08, .18, .16), (side * .7, -4.2, .8), 'Trim', hull)
# Bonnet: sloped nose ahead of the cab, grille and lamps; flat military front wings over the front wheels.
hood = [(-3.95, .95), (-3.95, 1.7), (-3.6, 1.86), (-2.25, 1.9), (-2.25, .95)]
prism_x('CT_Hood', hood, -.92, .92, 'Body', hull)
box('CT_Grille', (1.5, .04, .6), (0, -3.97, 1.35), 'Trim', hull)
for side in (-1, 1):
    cyl(f'CT_Headlight{side}', .11, .06, (side * .98, -3.98, 1.45), 'Y', 'Lamp', hull, segs=10)
    box(f'CT_Wing{side}', (.62, 1.55, .06), (side * .95, -2.85, 1.42), 'Body', hull)
    box(f'CT_WingSide{side}', (.04, 1.55, .5), (side * 1.25, -2.85, 1.19), 'Body', hull)
    box(f'CT_Mirror{side}', (.06, .12, .3), (side * 1.42, -2.2, 2.35), 'Trim', hull)
    box(f'CT_MirrorArm{side}', (.3, .04, .04), (side * 1.27, -2.2, 2.3), 'Trim', hull)
# Cab with two-pane windscreen, doors and a roof hatch ring.
CAB0, CAB1, CABTOP = -2.25, -.55, 2.85
box('CT_Cab', (2.4, CAB1 - CAB0, CABTOP - 1.05), (0, (CAB0 + CAB1) / 2, (1.05 + CABTOP) / 2), 'Body', hull)
box('CT_CabRoof', (2.46, CAB1 - CAB0 + .06, .08), (0, (CAB0 + CAB1) / 2, CABTOP + .03), 'Body', hull)
for x in (-.55, .55):
    box(f'CT_Windscreen{x}', (1.0, .04, .7), (x, CAB0 - .02, 2.35), 'Glass', hull, rot=(.12, 0, 0))
for side in (-1, 1):
    box(f'CT_SideWin{side}', (.04, .9, .6), (side * 1.215, CAB0 + .55, 2.35), 'Glass', hull)
    box(f'CT_DoorSeam{side}', (.045, .04, 1.5), (side * 1.215, CAB1 - .2, 1.85), 'Trim', hull)
    box(f'CT_Step{side}', (.4, .5, .05), (side * 1.25, CAB0 + .8, .78), 'Steel', hull)
    box(f'CT_StepBracket{side}', (.62, .08, .2), (side * .93, CAB0 + .8, .86), 'Trim', hull)
    box(f'CT_FuelTank{side}', (.45, 1.0, .5), (side * 1.0, .15, .82), 'Steel', hull)
cyl('CT_HatchRing', .38, .1, (.35, (CAB0 + CAB1) / 2 + .1, CABTOP + .1), 'Z', 'Trim', hull, segs=14)
tube('CT_Exhaust', (1.0, CAB1 + .12, 1.1), (1.0, CAB1 + .12, 3.05), [(0, .06), (1, .06)], 'Trim', hull, n=8)
# Spare tyre upright behind the cab.
cyl('CT_Spare', WR, .3, (-.45, CAB1 + .35, 2.0), 'Y', 'Track', hull, segs=16)
cyl('CT_SpareRim', .32, .32, (-.45, CAB1 + .35, 2.0), 'Y', 'Steel', hull, segs=10)

# Dropside bed: floor, sides, high headboard with a guard, tailgate.
BED0, BED1, FLOOR, SIDE_H = -.1, 3.95, 1.35, .55
box('CT_BedFloor', (2.45, BED1 - BED0, .12), (0, (BED0 + BED1) / 2, FLOOR - .06), 'Steel', hull)
for side in (-1, 1):
    box(f'CT_Dropside{side}', (.06, BED1 - BED0, SIDE_H), (side * 1.2, (BED0 + BED1) / 2, FLOOR + SIDE_H / 2), 'Body',
        hull)
    for k in range(4):
        box(f'CT_SideRib{side}{k}', (.08, .06, SIDE_H), (side * 1.23, BED0 + .4 + k * 1.1, FLOOR + SIDE_H / 2), 'Body',
            hull)
box('CT_Headboard', (2.45, .08, 1.05), (0, BED0 + .04, FLOOR + .52), 'Body', hull)
for k in range(5):
    box(f'CT_GuardBar{k}', (.05, .05, .7), (-.9 + k * .45, BED0 + .04, FLOOR + 1.4), 'Trim', hull)
box('CT_GuardTop', (2.0, .06, .06), (0, BED0 + .04, FLOOR + 1.75), 'Trim', hull)
box('CT_Tailgate', (2.45, .06, SIDE_H), (0, BED1 - .03, FLOOR + SIDE_H / 2), 'Body', hull)
for side in (-1, 1):
    box(f'CT_TailLamp{side}', (.22, .06, .14), (side * .95, BED1 + .02, 1.05), 'TailLamp', hull)

# Mixed load on the bed (separate pivot so it can be hidden when empty): crates, drums, steel bundle, chip case.
cargo = empty('CT_Cargo', (0, (BED0 + BED1) / 2, FLOOR), parent=hull)
for k, (x, y) in enumerate(((-.58, -1.35), (.58, -1.35))):          # Palletised crates at the front of the bed.
    box(f'CT_Pallet{k}', (1.05, 1.05, .12), (x, y, .06), 'Crate', cargo)
    box(f'CT_CrateLow{k}', (1.0, 1.0, .55), (x, y, .4), 'Crate', cargo)
    box(f'CT_CrateHigh{k}', (.9, .9, .45), (x, y, .9), 'Olive', cargo)
    box(f'CT_CrateMark{k}', (.4, .02, .18), (x, y - .51, .45), 'Stencil', cargo)
for k in range(4):                                                    # Fuel drums.
    x, y = (-.72 + (k % 2) * .62, .1 + (k // 2) * .62)
    cyl(f'CT_Drum{k}', .29, .88, (x, y, .44), 'Z', 'Drum', cargo, segs=12)
    cyl(f'CT_DrumCap{k}', .05, .03, (x + .12, y, .895), 'Z', 'Cap', cargo, segs=6)
    for z in (.25, .63):
        cyl(f'CT_DrumHoop{k}{z}', .3, .03, (x, y, z), 'Z', 'Drum', cargo, segs=12)
for k in range(6):                                                    # Steel bar bundle, strapped.
    box(f'CT_SteelBar{k}', (.12, 1.9, .12), (.38 + (k % 3) * .14, .95, .07 + (k // 3) * .13), 'Steel', cargo)
for y in (.3, 1.6):
    box(f'CT_SteelStrap{y}', (.46, .04, .3), (.52, y, .14), 'Trim', cargo)
box('CT_ChipCase', (.7, .5, .35), (-.55, 1.66, .175), 'Case', cargo)
box('CT_ChipStripe', (.71, .51, .06), (-.55, 1.66, .3), 'Stencil', cargo)
for k in range(2):                                                    # Ammunition boxes (munitions), stacked.
    box(f'CT_AmmoBox{k}', (.55, .28, .28), (-.6, 1.17, .14 + k * .28), 'Olive', cargo)

# Three axles of single wide tyres; each side/axle is one pivot with a one-second wheel-roll loop.
for side in (-1, 1):
    for index, y in enumerate(AXLES):
        tag = ('L' if side < 0 else 'R') + str(index)
        pivot = empty('CT_Wheel' + tag, (side * 1.0, y, WR), parent=hull)
        cyl(f'CT_Tyre{tag}', WR, .38, (0, 0, 0), 'X', 'Track', pivot, segs=20)
        outer = side * .2
        cyl('CT_Rim' + tag, .33, .025, (outer, 0, 0), 'X', 'Steel', pivot, segs=12)
        cyl('CT_Hub' + tag, .12, .06, (outer + side * .03, 0, 0), 'X', 'Dark', pivot, segs=10)
        for i in range(14):
            a = i * math.tau / 14
            box(f'CT_Tread{tag}_{i}', (.38, .1, .04), (0, (WR - .012) * math.sin(a), (WR - .012) * math.cos(a)),
                'Track', pivot, rot=(-a, 0, 0))
        for frame, angle in ((1, 0), (25, math.tau)):
            pivot.rotation_euler.x = angle
            pivot.keyframe_insert('rotation_euler', index=0, frame=frame)
        action = pivot.animation_data.action
        action.name = 'CT_Roll_' + tag
        for layer in action.layers:
            for strip in layer.strips:
                for channelbag in strip.channelbags:
                    for curve in channelbag.fcurves:
                        for key in curve.keyframe_points:
                            key.interpolation = 'LINEAR'
        track = pivot.animation_data.nla_tracks.new()
        track.name = 'wheel-roll'
        track.strips.new('wheel-roll', 1, action)
        pivot.animation_data.action = None
        if index > 0:  # Rear tandem mudguards.
            box('CT_Mudguard' + tag, (.45, 1.0, .05), (side * 1.0, y, WR * 2 + .12), 'Body', hull)
bpy.context.scene.frame_start = 1
bpy.context.scene.frame_end = 25
bpy.context.scene.render.fps = 24
bpy.context.scene.frame_set(1)
bpy.context.view_layer.update()
points = [o.matrix_world @ Vector(c) for o in KIT['col'].all_objects if o.type == 'MESH' for c in o.bound_box]
assert all(abs(p.x) < 1.6 and abs(p.y) < 4.3 and -.035 <= p.z < 3.3 for p in points), 'Unexpected cargo-truck bounds'
result = stats()
assert result['tris'] < 5000, result
