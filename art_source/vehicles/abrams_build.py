# Abrams (AB) build, art pass 2026-11-21. Run in Blender after model_kit.py on a fresh abrams.blend.
# Placeholder: world/vehicle_models.gd `_tank`. Godot (x, y, z) == Blender (-x, z, y): the game's right is Blender -X.
kit_begin("Abrams", "AB")
hull = empty("AB_Hull", (0, 0, 0))
turret = empty("AB_Turret", (0, 0.4, 1.85), parent=hull)
barrel = empty("AB_Barrel", (0, -2.15, 0.5), parent=turret)
empty("AB_Muzzle", (0, -5.35, 0), parent=barrel)

# Hull: long shallow glacis, overhanging upper hull, narrower belly between the tracks.
prism_x("AB_UpperHull", [(-3.95, 1.15), (-3.75, 1.35), (-2.1, 1.85), (3.55, 1.88), (3.9, 1.75), (3.9, 1.15)],
        -1.82, 1.82, "Body", hull)
prism_x("AB_LowerHull", [(-3.95, 1.15), (-3.4, 0.45), (3.3, 0.45), (3.9, 1.15)], -1.12, 1.12, "Body", hull)
box("AB_Grille", (2.6, 0.06, 0.45), (0, 3.92, 1.45), "Dark", hull)
for side in (-1, 1):
    s = "LR"[side > 0]
    prism_x(f"AB_Track{s}", [(-3.95, 0.82), (-3.65, 1.12), (3.65, 1.12), (3.95, 0.86), (3.75, 0.48), (3.25, 0.06),
                             (-3.25, 0.06), (-3.75, 0.5)], side * 1.1, side * 1.8, "Track", hull)
    for i in range(7):
        cyl(f"AB_Wheel{s}{i}", 0.34, 0.74, (side * 1.45, -2.75 + i * 0.92, 0.4), "X", "Dark", hull, segs=12)
    # Side skirt, raked at the front.
    prism_x(f"AB_Skirt{s}", [(-3.85, 1.15), (-3.45, 0.7), (3.35, 0.7), (3.35, 1.2)], side * 1.82, side * 1.9,
            "Body", hull)

# Turret: wide flat wedge-faced turret with sloped sides, mantlet, bustle rack.
frustum("AB_TurretBody", [(0.62, -2.05), (1.72, -0.95), (1.78, 1.6), (1.35, 2.0), (-1.35, 2.0), (-1.78, 1.6),
                          (-1.72, -0.95), (-0.62, -2.05)], 0.0, 0.95, "Body", turret, top_scale=0.93,
        top_shift=(0, 0.05))
box("AB_Mantlet", (0.95, 0.45, 0.62), (0, -2.15, 0.5), "Body", turret)
for k, x in ((0, -1.3), (1, 1.3)):
    box(f"AB_BustleSide{k}", (0.06, 1.0, 0.5), (x, 2.5, 0.55), "Dark", turret)
box("AB_BustleBack", (2.66, 0.06, 0.5), (0, 3.0, 0.55), "Dark", turret)
box("AB_BustleFloor", (2.6, 1.0, 0.06), (0, 2.5, 0.33), "Dark", turret)
box("AB_BustleLoad", (2.2, 0.8, 0.3), (0, 2.45, 0.5), "Track", turret)      # stowed bags/tarps
# Roof: commander's cupola + MG (game right == Blender -X), loader's hatch, gunner's sight, CITV, antennas.
cyl("AB_Cupola", 0.42, 0.34, (-0.85, 0.55, 1.1), "Z", "Body", turret, segs=10)
cyl("AB_CupolaMG", 0.045, 1.1, (-0.85, 0.0, 1.38), "Y", "Dark", turret, segs=6)
cyl("AB_LoaderHatch", 0.36, 0.1, (0.75, 0.45, 0.98), "Z", "Body", turret, segs=10)
box("AB_GPS", (0.55, 0.5, 0.38), (-0.75, -1.2, 1.1), "Body", turret)
box("AB_GPSGlass", (0.4, 0.04, 0.22), (-0.75, -1.46, 1.12), "Glass", turret)
cyl("AB_CITV", 0.2, 0.45, (0.6, -0.5, 1.15), "Z", "Dark", turret, segs=8)
cyl("AB_Antenna0", 0.025, 1.6, (1.2, 1.7, 1.75), "Z", "Dark", turret, segs=5)
cyl("AB_Antenna1", 0.025, 1.3, (-1.2, 1.7, 1.6), "Z", "Dark", turret, segs=5)
for side in (-1, 1):
    box(f"AB_Smoke{'LR'[side > 0]}", (0.3, 0.45, 0.22), (side * 1.6, -0.75, 0.75), "Dark", turret)

# Gun: barrel along -Y from the mantlet, with the bore-evacuator bulge and muzzle reference sensor.
cyl("AB_Gun", 0.13, 5.2, (0, -2.6, 0), "Y", "Dark", barrel, segs=12)
cyl("AB_Evacuator", 0.19, 0.6, (0, -2.6, 0), "Y", "Dark", barrel, segs=12)
cyl("AB_Breech", 0.22, 0.5, (0, -0.2, 0), "Y", "Dark", barrel, segs=12)
result = stats()
