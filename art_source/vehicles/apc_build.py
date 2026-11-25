# APC (AP) build, art pass 2026-11-21. Placeholder: world/vehicle_models.gd `_apc` (which is tracked); the brief
# asks for a wheeled APC, so this is an 8x8 with the placeholder's slab hull, ramp, roof hatches and MG turret.
# Godot (x, y, z) == Blender (-x, z, y).
kit_begin("APC", "AP")
hull = empty("AP_Hull", (0, 0, 0))
turret = empty("AP_Turret", (-0.6, -0.9, 2.42), parent=hull)
barrel = empty("AP_Barrel", (0, -0.5, 0.36), parent=turret)
empty("AP_Muzzle", (0, -1.65, 0), parent=barrel)

prism_x("AP_UpperHull", [(-3.65, 1.0), (-3.3, 1.85), (-2.6, 2.42), (3.0, 2.42), (3.05, 2.35), (3.05, 0.95)],
        -1.45, 1.45, "Body", hull)
prism_x("AP_LowerHull", [(-3.65, 1.0), (-3.2, 0.5), (2.8, 0.5), (3.05, 0.95)], -0.95, 0.95, "Body", hull)
box("AP_Roof", (2.5, 3.4, 0.08), (0, 0.9, 2.46), "Body", hull)
box("AP_HatchL", (0.85, 0.85, 0.08), (0.8, 1.7, 2.53), "Body", hull)
box("AP_HatchR", (0.85, 0.85, 0.08), (-0.8, 1.7, 2.53), "Body", hull)
cyl("AP_DriverHatch", 0.3, 0.1, (0.75, -2.3, 2.45), "Z", "Body", hull, segs=10)
box("AP_Vision", (0.9, 0.05, 0.14), (0.75, -2.67, 2.385), "Glass", hull, rot=(-0.89, 0, 0))
box("AP_Ramp", (2.1, 0.08, 1.45), (0, 3.09, 1.55), "Body", hull)
box("AP_RampHinge", (2.1, 0.12, 0.1), (0, 3.1, 0.85), "Dark", hull)
box("AP_Exhaust", (0.05, 0.6, 0.4), (-1.47, -1.6, 1.95), "Dark", hull)
for side in (-1, 1):
    s = "LR"[side > 0]
    for i, y in enumerate((-2.35, -1.05, 0.95, 2.2)):
        cyl(f"AP_Tyre{s}{i}", 0.55, 0.45, (side * 1.2, y, 0.55), "X", "Track", hull, segs=14)
        cyl(f"AP_Hub{s}{i}", 0.24, 0.06, (side * 1.43, y, 0.55), "X", "Dark", hull, segs=8)
    box(f"AP_Stowage{s}", (0.25, 1.4, 0.45), (side * 1.55, 0.2, 2.05), "Body", hull)
    box(f"AP_Light{s}", (0.25, 0.06, 0.15), (side * 1.1, -3.5, 1.45), "Glass", hull)
cyl("AP_Antenna", 0.02, 1.4, (1.2, 2.7, 3.1), "Z", "Dark", hull, segs=5)

# Remote weapon station: small box mount with an MG and ammo can.
frustum("AP_TurretBody", [(0.45, -0.5), (0.45, 0.5), (-0.45, 0.5), (-0.45, -0.5)], 0.0, 0.5, "Body", turret,
        top_scale=0.85)
box("AP_Ammo", (0.22, 0.4, 0.3), (0.42, 0.0, 0.35), "Dark", turret)
box("AP_Sight", (0.25, 0.3, 0.22), (-0.3, -0.2, 0.6), "Body", turret)
box("AP_SightGlass", (0.2, 0.04, 0.15), (-0.3, -0.36, 0.6), "Glass", turret)
cyl("AP_Gun", 0.045, 1.5, (0, -0.75, 0), "Y", "Dark", barrel, segs=8)
box("AP_GunBody", (0.16, 0.5, 0.18), (0, -0.1, 0), "Dark", barrel)
result = stats()
