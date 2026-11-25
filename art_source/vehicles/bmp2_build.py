# BMP-2 (BM) build, art pass 2026-11-21. Placeholder: world/vehicle_models.gd `_ifv(boxy=false)`; also the
# enemy armored raider. Godot (x, y, z) == Blender (-x, z, y).
import math
kit_begin("BMP2", "BM")
hull = empty("BM_Hull", (0, 0, 0))
turret = empty("BM_Turret", (0.3, 0.3, 1.74), parent=hull)
barrel = empty("BM_Barrel", (0, -0.78, 0.34), parent=turret)
empty("BM_Muzzle", (0, -3.2, 0), parent=barrel)

# Low hull with a sharp boat nose and a long shallow ribbed glacis.
prism_x("BM_UpperHull", [(-3.4, 0.92), (-1.9, 1.72), (2.95, 1.76), (3.3, 1.62), (3.3, 0.92)], -1.55, 1.55,
        "Body", hull)
prism_x("BM_LowerHull", [(-3.4, 0.92), (-2.75, 0.42), (3.0, 0.42), (3.3, 0.92)], -1.0, 1.0, "Body", hull)
ang = math.atan2(0.8, 1.5)
for i, t in enumerate((0.25, 0.5, 0.75)):
    y, z = -3.4 + 1.5 * t, 0.92 + 0.8 * t
    box(f"BM_Rib{i}", (2.7, 0.1, 0.06), (0, y, z + 0.035), "Body", hull)
for k, (x, y) in enumerate(((0.55, 1.45), (-0.55, 1.45), (0.55, 2.45), (-0.55, 2.45))):
    box(f"BM_Hatch{k}", (0.65, 0.85, 0.06), (x, y, 1.77), "Body", hull)
box("BM_RearDoors", (1.9, 0.05, 0.6), (0, 3.31, 1.25), "Body", hull)
for side in (-1, 1):
    s = "LR"[side > 0]
    prism_x(f"BM_Track{s}", [(-3.2, 0.82), (-2.95, 1.0), (3.05, 1.0), (3.25, 0.82), (3.1, 0.45), (2.7, 0.06),
                             (-2.7, 0.06), (-3.1, 0.45)], side * 1.0, side * 1.52, "Track", hull)
    for i in range(6):
        cyl(f"BM_Wheel{s}{i}", 0.33, 0.54, (side * 1.28, -2.3 + i * 0.95, 0.38), "X", "Dark", hull, segs=10)
    box(f"BM_Fender{s}", (0.08, 6.0, 0.12), (side * 1.58, 0.0, 0.98), "Body", hull)

# Small conical turret, 30 mm gun, Konkurs ATGM tube on the roof (game-right == Blender -X).
oct8 = [(0.95 * math.cos(a), 0.95 * math.sin(a)) for a in [math.pi / 8 + k * math.pi / 4 for k in range(8)]]
frustum("BM_TurretBody", oct8, 0.0, 0.55, "Body", turret, top_scale=0.72, top_shift=(0, 0.05))
box("BM_Mantlet", (0.42, 0.35, 0.3), (0, -0.82, 0.34), "Body", turret)
cyl("BM_CmdrHatch", 0.28, 0.1, (0.35, 0.25, 0.58), "Z", "Body", turret, segs=8)
box("BM_Sight", (0.3, 0.35, 0.25), (-0.3, -0.2, 0.65), "Body", turret)
cyl("BM_ATGM", 0.1, 1.3, (-0.6, -0.1, 0.82), "Y", "Dark", turret, segs=8)
box("BM_ATGMRail", (0.12, 0.6, 0.2), (-0.6, -0.1, 0.65), "Dark", turret)
for side in (-1, 1):
    box(f"BM_Smoke{'LR'[side > 0]}", (0.18, 0.5, 0.16), (side * 0.84, 0.35, 0.3), "Dark", turret)
cyl("BM_Antenna", 0.02, 1.2, (0.6, 0.55, 1.1), "Z", "Dark", turret, segs=5)

cyl("BM_Gun", 0.055, 2.9, (0, -1.6, 0), "Y", "Dark", barrel, segs=8)
cyl("BM_GunSleeve", 0.09, 0.6, (0, -0.3, 0), "Y", "Dark", barrel, segs=8)
result = stats()
