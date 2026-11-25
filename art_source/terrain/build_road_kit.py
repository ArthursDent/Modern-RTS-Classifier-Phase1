"""Mountain-road edge props, 2026-11-25. Fresh Blender file after model_kit.py; then the atlas pipeline
(see planning/road-kit-art.md). Each prop is its own root, placed by the world at its own sampled terrain height,
so props follow the slope where a rigid 5 m piece could not. The road side is Blender -Y (Godot +Z).

  RK_Post_Root   delineator post, origin at ground; reflector faces the road.
  RK_Kerb_Root   three flat-topped kerb stones along X (about 1.9 m), origin at ground, tops 0.30 m up, sunk below.
  RK_Gabion_Root 2.5 m stone-filled wire gabion retaining the downhill edge: origin at the TOP inner edge midpoint
                 (road level); the basket runs X -1.25..1.25, outward +Y 0..1.0 and down Z -1.0..0.05.
"""
import bmesh, math, random
from mathutils import Vector, Matrix, Euler

kit_begin('RoadKit', 'RK')
for key, color in {'Pale': (.62, .60, .55, 1), 'Dark': (.025, .025, .022, 1), 'Red': (.55, .07, .02, 1),
                   'Concrete': (.30, .29, .27, 1), 'Stone': (.26, .25, .22, 1), 'StoneDark': (.13, .125, .11, 1),
                   'StoneWarm': (.27, .24, .19, 1), 'Wire': (.20, .21, .20, 1)}.items():
    mat(key, color)
rng = random.Random(1125)


def rock(name, loc, size, key, parent, subdiv=1, rot=(0, 0, 0), jitter=0.18, flat_top=None):
    """Faceted stone: jittered icosphere scaled to `size` (full extents), flat shaded. (bmesh subdivisions=1 is the
    20-face icosahedron.) flat_top: clamp the unit shape's z to this value, giving a set kerb stone's flat top."""
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0)
    for v in bm.verts:
        v.co *= 1.0 + rng.uniform(-jitter, jitter)
        if flat_top is not None:
            v.co.z = min(v.co.z, flat_top)
        v.co = Vector((v.co.x * size[0] / 2, v.co.y * size[1] / 2, v.co.z * size[2] / 2))
    bmesh.ops.transform(bm, matrix=Matrix.Translation(loc) @ Euler(rot, 'XYZ').to_matrix().to_4x4(), verts=bm.verts)
    return _obj(name, bm, key, parent)


post = empty('RK_Post_Root', (0, 0, 0))
kerb = empty('RK_Kerb_Root', (3, 0, 0))
gabion = empty('RK_Gabion_Root', (7, 0, 0))

# --- Delineator post -----------------------------------------------------------------------------
box('RK_PostShaft', (.10, .10, 1.35), (0, 0, .375), 'Pale', post)       # 0.3 m buried for slopes
box('RK_PostBand', (.104, .104, .20), (0, 0, .90), 'Dark', post)
box('RK_PostCap', (.11, .11, .03), (0, 0, 1.065), 'Dark', post)
box('RK_PostReflector', (.06, .012, .12), (0, -.056, .90), 'Red', post)  # road side
box('RK_PostReflectorBack', (.05, .012, .05), (0, .056, .90), 'Pale', post)
box('RK_PostFooting', (.22, .22, .10), (0, 0, .02), 'Concrete', post)

# --- Kerb boulders -------------------------------------------------------------------------------
# Long, low, flat-topped blocks; the unit shape spans z -1..0.55, so the top sits 0.55*s/2 above the centre.
for i, (x, s) in enumerate(((-.60, (.62, .40, .62)), (.04, (.68, .44, .70)), (.68, (.52, .38, .58)))):
    rock(f'RK_Kerb{i}', (x, rng.uniform(-.03, .03), .30 - .55 * s[2] / 2), s, ('Stone', 'StoneWarm', 'Stone')[i],
         kerb, subdiv=2, jitter=.22, flat_top=.55, rot=(0, 0, rng.uniform(-.15, .15)))

# --- Gabion retaining basket -----------------------------------------------------------------------
L, D, H = 2.5, 1.0, 1.0
box('RK_GabionCore', (L - .06, D - .06, H - .03), (0, D / 2, -H / 2 + .01), 'StoneDark', gabion)
# Face stones on the outer face (+Y), top and both ends; chunky icosahedra in loose courses.
for row in range(4):
    z = -H + .14 + row * .24
    x = -L / 2 + .12 + (row % 2) * .1
    while x < L / 2 - .08:
        w = rng.uniform(.16, .26)
        rock(f'RK_FaceStone{row}_{x:.2f}', (x, D - .02, z), (w, .12, rng.uniform(.17, .23)),
             rng.choice(('Stone', 'StoneWarm', 'Stone')), gabion, subdiv=0)
        x += w * .95
for row in range(3):
    y = .17 + row * .31
    x = -L / 2 + .12
    while x < L / 2 - .08:
        w = rng.uniform(.18, .28)
        rock(f'RK_TopStone{row}_{x:.2f}', (x, y, -.03), (w, rng.uniform(.20, .28), .10),
             rng.choice(('Stone', 'StoneWarm', 'Stone')), gabion, subdiv=0)
        x += w * .95
for side in (-1, 1):
    for row in range(4):
        for col in range(3):
            rock(f'RK_EndStone{side}_{row}_{col}', (side * (L / 2 - .02), .17 + col * .31, -H + .14 + row * .24),
                 (.12, rng.uniform(.22, .28), rng.uniform(.17, .23)), rng.choice(('Stone', 'StoneWarm')), gabion,
                 subdiv=0)
# Galvanised wire grid (0.25 m mesh) on the outer face, top and ends.
W = .010  # Thin, dull wire so the stones, not the grid, read from the camera.
for k in range(5):
    z = -H + k * .25 + .02
    box(f'RK_WireH{k}', (L, W, W), (0, D + .045, z), 'Wire', gabion)
for k in range(11):
    x = -L / 2 + k * .25
    box(f'RK_WireV{k}', (W, W, H), (x, D + .045, -H / 2 + .02), 'Wire', gabion)
    box(f'RK_WireTopY{k}', (W, D, W), (x, D / 2, .045), 'Wire', gabion)
for k in range(5):
    box(f'RK_WireTopX{k}', (L, W, W), (0, k * .25, .045), 'Wire', gabion)
for side in (-1, 1):
    for k in range(5):
        box(f'RK_WireEndH{side}{k}', (W, D, W), (side * (L / 2 + .02), D / 2, -H + k * .25 + .02), 'Wire', gabion)
        box(f'RK_WireEndV{side}{k}', (W, W, H), (side * (L / 2 + .02), k * .25, -H / 2 + .02), 'Wire', gabion)

empty('RK_PostGround', (0, 0, 0), parent=post)
empty('RK_KerbGround', (0, 0, 0), parent=kerb)
empty('RK_GabionTopInnerEdge', (0, 0, 0), parent=gabion)
result = stats()
assert result['tris'] < 6000, result
