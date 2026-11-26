# Breaching Vehicle (BV) build, 2026-11-26. Camouflaged tracked engineer vehicle on the Bulldozer's footprint:
# V mine plough, folded scissor bridge, line-charge boxes. Godot (x, y, z) == Blender (-x, z, y).
# Run after model_kit.py in a fresh file.
kit_begin("Breacher", "BV")
mat("Body", (0.10, 0.13, 0.07, 1))
mat("Steel", (0.17, 0.18, 0.17, 1))
mat("Bridge", (0.20, 0.21, 0.15, 1))
mat("Hazard", (0.72, 0.45, 0.02, 1))
hull = empty("BV_Hull", (0, 0, 0))

# Tracks, road wheels and skirts.
for side in (-1, 1):
    s = "LR"[side > 0]
    prism_x(f"BV_Track{s}", [(-2.35, 0.5), (-2.05, 0.95), (2.35, 0.95), (2.65, 0.55), (2.2, 0.05), (-1.9, 0.05)],
            side * 1.05, side * 1.8, "Track", hull)
    for k, y in enumerate((-1.75, -0.7, 0.35, 1.4, 2.15)):
        cyl(f"BV_Wheel{s}{k}", 0.34, 0.1, (side * 1.83, y, 0.42), "X", "Dark", hull, segs=10)
    box(f"BV_Skirt{s}", (0.08, 4.5, 0.4), (side * 1.88, 0.1, 0.92), "Body", hull)

# Armoured hull with a sloped glacis, and a low crew cupola ahead of the bridge.
prism_x("BV_Lower", [(-2.45, 0.75), (-1.7, 1.6), (2.55, 1.6), (2.55, 0.6), (-2.1, 0.45)], -1.05, 1.05, "Body", hull)
prism_x("BV_Deck", [(-1.9, 1.15), (-1.45, 1.8), (2.5, 1.8), (2.5, 1.15)], -1.82, 1.82, "Body", hull)
frustum("BV_Cupola", [(0.25, -2.0), (1.35, -2.0), (1.35, -0.85), (0.25, -0.85)], 1.35, 2.3, "Body", hull,
        top_scale=0.78)
box("BV_VisionFront", (0.7, 0.06, 0.16), (0.8, -1.9, 2.08), "Glass", hull)
box("BV_VisionSide", (0.06, 0.6, 0.16), (1.26, -1.42, 2.08), "Glass", hull)
cyl("BV_Hatch", 0.28, 0.08, (0.8, -1.42, 2.32), "Z", "Dark", hull, segs=10)
cyl("BV_Exhaust", 0.12, 0.7, (-1.55, -1.1, 2.05), "Z", "Dark", hull, segs=8)
box("BV_Engine", (1.3, 0.9, 0.45), (-0.9, -1.15, 1.9), "Body", hull)

# Folded scissor bridge: two stacked treadway layers on cradles, hinged at the rear.
for k, z in enumerate((2.42, 2.9)):
    for side in (-1, 1):
        s = f"{'LR'[side > 0]}{k}"
        box(f"BV_Tread{s}", (1.15, 5.3, 0.12), (side * 0.9, 0.75, z + 0.14), "Bridge", hull)
        for edge in (-1, 1):
            box(f"BV_Girder{s}{'io'[edge > 0]}", (0.1, 5.3, 0.3), (side * 0.9 + side * edge * 0.55, 0.75, z), "Bridge",
                hull)
        for j in range(8):
            box(f"BV_Rung{s}{j}", (1.05, 0.12, 0.05), (side * 0.9, -1.65 + j * 0.69, z + 0.22), "Steel", hull)
for side in (-1, 1):
    s = "LR"[side > 0]
    cyl(f"BV_Hinge{s}", 0.3, 1.2, (side * 0.9, 3.42, 2.66), "X", "Steel", hull, segs=10)
    box(f"BV_CradleRear{s}", (0.22, 0.3, 0.75), (side * 0.9, 2.2, 2.05), "Steel", hull)
    box(f"BV_CradleFront{s}", (0.22, 0.3, 0.75), (side * 1.55, -0.55, 2.05), "Steel", hull)
    cyl(f"BV_Ram{s}", 0.09, 1.2, (side * 0.25, 2.45, 2.1), "Z", "Steel", hull, segs=8)
    # Mine-clearing line charge boxes on the rear sponsons.
    box(f"BV_Charge{s}", (0.42, 1.5, 0.45), (side * 1.62, 1.6, 2.03), "Body", hull)
    box(f"BV_ChargeBand{s}", (0.44, 0.14, 0.47), (side * 1.62, 1.15, 2.03), "Hazard", hull)

# Full-width V mine plough with tines, on two push arms.
for side in (-1, 1):
    s = "LR"[side > 0]
    plate(f"BV_Plough{s}", [(0, -3.75, 0.25), (side * 1.97, -3.0, 0.25), (side * 1.97, -2.85, 1.15),
                           (0, -3.55, 1.15)] if side < 0 else
          [(0, -3.55, 1.15), (side * 1.97, -2.85, 1.15), (side * 1.97, -3.0, 0.25), (0, -3.75, 0.25)],
          0.14, "Steel", hull)
    for j in range(5):
        t = (j + 0.5) / 5
        box(f"BV_Tine{s}{j}", (0.12, 0.16, 0.5), (side * 1.97 * t, -3.82 + 0.75 * t, 0.22), "Dark", hull,
            rot=(-0.45, 0, side * 0.36))
    box(f"BV_Arm{s}", (0.24, 1.35, 0.26), (side * 0.95, -2.8, 0.7), "Dark", hull, rot=(0.06, 0, 0))
    box(f"BV_PloughEnd{s}", (0.16, 0.3, 1.0), (side * 1.97, -2.92, 0.7), "Hazard", hull)
result = stats()
