# Miner (MN) build, art pass 2026-11-21. Placeholder: world/vehicle_models.gd `_miner`: 3-axle tipper with an
# orange cab/bed and a gold load. Brief: no camo (bake with body_mats=[]); kept the placeholder orange, not yellow,
# so the gold reads against it. Godot (x, y, z) == Blender (-x, z, y).
# After baking/saving the editable source, export with miner_export.py to retain six animated wheel pivots.
import math
kit_begin("Miner", "MN")
mat("Body", (0.69, 0.19, 0.015, 1))   # placeholder orange #d97a21, so the gold load reads
mat("Frame", (0.03, 0.032, 0.028, 1))
mat("Gold", (0.745, 0.479, 0.03, 1))   # placeholder GOLD #e0b830
hull = empty("MN_Hull", (0, 0, 0))

prism_x("MN_Chassis", [(-3.3, 0.75), (-3.3, 1.3), (3.3, 1.3), (3.3, 0.75)], -0.85, 0.85, "Frame", hull)
box("MN_Bumper", (2.3, 0.2, 0.35), (0, -3.38, 0.95), "Frame", hull)
for side in (-1, 1):
    s = "LR"[side > 0]
    for i, y in enumerate((-2.2, 1.4, 2.6)):
        cyl(f"MN_Tyre{s}{i}", 0.7, 0.6, (side * 1.15, y, 0.7), "X", "Track", hull, segs=16)
        cyl(f"MN_Rim{s}{i}", 0.36, 0.06, (side * 1.46, y, 0.7), "X", "Body", hull, segs=10)
    box(f"MN_Fender{s}", (0.7, 1.7, 0.1), (side * 1.15, -2.2, 1.48), "Body", hull)
    box(f"MN_Mirror{s}", (0.06, 0.25, 0.35), (side * 1.3, -3.3, 2.75), "Frame", hull)
    box(f"MN_Light{s}", (0.3, 0.05, 0.18), (side * 0.75, -3.46, 1.55), "Glass", hull)
# Cab with raked windscreen and side windows.
prism_x("MN_Cab", [(-3.45, 1.3), (-3.45, 2.2), (-3.2, 3.15), (-1.6, 3.15), (-1.6, 1.3)], -1.15, 1.15, "Body", hull)
box("MN_Windscreen", (2.0, 0.05, 0.75), (0, -3.34, 2.65), "Glass", hull, rot=(-0.26, 0, 0))
for side in (-1, 1):
    box(f"MN_SideWindow{'LR'[side > 0]}", (0.05, 1.1, 0.6), (side * 1.16, -2.5, 2.65), "Glass", hull)
cyl("MN_Exhaust", 0.1, 1.2, (-1.0, -1.45, 2.9), "Z", "Frame", hull, segs=8)
# Tipper bed: sloped floor rising to the front, cab-protector lip over the rear of the cab.
prism_x("MN_Bed", [(-0.7, 1.55), (-0.7, 2.95), (3.25, 2.65), (3.25, 1.4), (2.9, 1.35)], -1.35, 1.35, "Body", hull)
box("MN_Canopy", (2.6, 1.5, 0.12), (0, -1.4, 3.32), "Body", hull)
box("MN_BedFront", (2.7, 0.12, 0.55), (0, -0.7, 3.08), "Body", hull)
for side in (-1, 1):
    box(f"MN_BedRib{'LR'[side > 0]}", (0.08, 3.6, 0.15), (side * 1.38, 1.3, 2.2), "Body", hull)
# Gold load: an elongated mound plus a few chunky nuggets.
loft("MN_Load", [(-0.55, 0.2, 2.8, 2.95, 2), (0.0, 1.05, 2.7, 3.45, 2.2), (1.4, 1.2, 2.6, 3.7, 2.2),
                 (2.6, 1.05, 2.5, 3.3, 2.2), (3.1, 0.3, 2.55, 2.75, 2)], "Gold", hull, n=14)
for i, (x, y, z, r) in enumerate(((0.5, 0.6, 3.55, 0.3), (-0.6, 1.9, 3.45, 0.5), (0.2, 2.4, 3.2, 0.9),
                                  (-0.3, 0.2, 3.3, 1.2))):
    box(f"MN_Nugget{i}", (0.45, 0.4, 0.35), (x, y, z), "Gold", hull, rot=(0.3, r, 0.5))
result = stats()
