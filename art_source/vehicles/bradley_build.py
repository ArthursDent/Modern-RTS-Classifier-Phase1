# Bradley (BR) build, art pass 2026-11-21. Placeholder: world/vehicle_models.gd `_ifv(boxy=true)`.
# Godot (x, y, z) == Blender (-x, z, y). Turret offset to game-left as in the placeholder (Blender +X).
import math
kit_begin("Bradley", "BR")
hull = empty("BR_Hull", (0, 0, 0))
turret = empty("BR_Turret", (0.3, 0.3, 2.05), parent=hull)
barrel = empty("BR_Barrel", (0, -1.25, 0.42), parent=turret)
empty("BR_Muzzle", (0, -2.75, 0), parent=barrel)

prism_x("BR_UpperHull", [(-3.25, 0.95), (-3.05, 1.45), (-2.1, 2.05), (3.15, 2.05), (3.28, 1.95), (3.28, 0.95)],
        -1.6, 1.6, "Body", hull)
prism_x("BR_LowerHull", [(-3.25, 0.95), (-2.9, 0.45), (2.9, 0.45), (3.28, 0.95)], -1.0, 1.0, "Body", hull)
box("BR_Ramp", (1.9, 0.06, 0.95), (0, 3.3, 1.4), "Body", hull)
ang = math.atan2(0.6, 0.95)
box("BR_TrimVane", (2.6, 0.85, 0.06), (0, -2.59, 1.762), "Body", hull, rot=(ang, 0, 0))
for side in (-1, 1):
    s = "LR"[side > 0]
    prism_x(f"BR_Track{s}", [(-3.25, 0.85), (-3.0, 1.05), (3.05, 1.05), (3.25, 0.85), (3.1, 0.45), (2.7, 0.06),
                             (-2.7, 0.06), (-3.1, 0.45)], side * 1.0, side * 1.55, "Track", hull)
    for i in range(6):
        cyl(f"BR_Wheel{s}{i}", 0.3, 0.56, (side * 1.28, -2.35 + i * 0.94, 0.36), "X", "Dark", hull, segs=10)
    prism_x(f"BR_Skirt{s}", [(-3.0, 1.25), (-2.7, 0.72), (2.95, 0.72), (2.95, 1.3)], side * 1.6, side * 1.67,
            "Body", hull)
    box(f"BR_Stowage{s}", (0.3, 1.2, 0.45), (side * 1.45, 2.4, 2.25), "Body", hull)

# Turret: boxy with sloped front faces; TOW box on the game-right side (Blender -X).
frustum("BR_TurretBody", [(0.75, -1.25), (1.0, -0.7), (1.0, 1.1), (0.8, 1.3), (-0.8, 1.3), (-1.0, 1.1),
                          (-1.0, -0.7), (-0.75, -1.25)], 0.0, 0.75, "Body", turret, top_scale=0.88)
box("BR_Mantlet", (0.5, 0.3, 0.38), (0, -1.3, 0.42), "Body", turret)
box("BR_TOW", (0.55, 1.25, 0.6), (-1.32, 0.0, 0.5), "Body", turret)
box("BR_TOWFace", (0.45, 0.04, 0.5), (-1.32, -0.64, 0.5), "Dark", turret)
box("BR_TOWArm", (0.35, 0.4, 0.2), (-1.05, 0.0, 0.4), "Dark", turret)
cyl("BR_CmdrHatch", 0.32, 0.14, (-0.4, 0.45, 0.8), "Z", "Body", turret, segs=10)
box("BR_Sight", (0.45, 0.5, 0.32), (0.45, -0.55, 0.9), "Body", turret)
box("BR_SightGlass", (0.35, 0.04, 0.2), (0.45, -0.81, 0.92), "Glass", turret)
for side in (-1, 1):
    box(f"BR_Smoke{'LR'[side > 0]}", (0.22, 0.3, 0.2), (side * 0.95, -1.0, 0.55), "Dark", turret)
cyl("BR_Antenna0", 0.02, 1.3, (0.75, 1.15, 1.4), "Z", "Dark", turret, segs=5)
cyl("BR_Antenna1", 0.02, 1.1, (-0.75, 1.15, 1.3), "Z", "Dark", turret, segs=5)

# 25 mm chain gun.
cyl("BR_Gun", 0.06, 2.6, (0, -1.3, 0), "Y", "Dark", barrel, segs=8)
cyl("BR_Brake", 0.085, 0.25, (0, -2.55, 0), "Y", "Dark", barrel, segs=8)
result = stats()
