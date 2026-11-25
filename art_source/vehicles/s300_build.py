# S-300 (S3) build, art pass 2026-11-21. Placeholder: world/vehicle_models.gd `_s300`: an 8x8 truck with four
# near-vertical tubes (tilted 0.25 rad, tops toward the rear). Nothing yaws in the placeholder; S3_Turret is the
# erector hinge holding the tube pack (tilt about X) so integration can find it. Godot (x, y, z) == Blender (-x, z, y).
kit_begin("S300", "S3")
mat("Tube", (0.20, 0.25, 0.15, 1))
hull = empty("S3_Hull", (0, 0, 0))
turret = empty("S3_Turret", (0, 0.4, 1.6), parent=hull, rot=(-0.25, 0, 0))

prism_x("S3_Frame", [(-3.7, 0.85), (-3.7, 1.45), (3.7, 1.45), (3.7, 0.85)], -1.0, 1.0, "Body", hull)
box("S3_Deck", (2.7, 5.3, 0.12), (0, 1.05, 1.52), "Body", hull)
box("S3_Generator", (2.4, 1.0, 1.1), (0, -1.1, 2.05), "Body", hull)
box("S3_Hood", (0.7, 1.6, 0.9), (0, -2.9, 1.9), "Body", hull)
box("S3_Grille", (0.6, 0.05, 0.6), (0, -3.72, 1.9), "Dark", hull)
for side in (-1, 1):
    s = "LR"[side > 0]
    # Split cabs either side of the engine, as on the MAZ-543 carrier.
    cab = [(0.35, -3.75), (1.3, -3.75), (1.3, -1.75), (0.35, -1.75)]
    frustum(f"S3_Cab{s}", cab if side > 0 else [(-x, y) for x, y in reversed(cab)], 1.45, 2.95, "Body", hull,
            top_scale=0.92, top_shift=(0, 0.06))
    box(f"S3_Windscreen{s}", (0.72, 0.05, 0.55), (side * 0.82, -3.73, 2.4), "Glass", hull)
    box(f"S3_SideWindow{s}", (0.05, 0.7, 0.48), (side * 1.29, -3.1, 2.4), "Glass", hull)
    for i, y in enumerate((-2.5, -1.2, 1.4, 2.7)):
        cyl(f"S3_Tyre{s}{i}", 0.65, 0.45, (side * 1.4, y, 0.65), "X", "Track", hull, segs=14)
        cyl(f"S3_Hub{s}{i}", 0.28, 0.06, (side * 1.64, y, 0.65), "X", "Dark", hull, segs=8)
    box(f"S3_FenderF{s}", (0.55, 1.95, 0.1), (side * 1.4, -1.85, 1.42), "Body", hull)
    box(f"S3_FenderR{s}", (0.55, 1.95, 0.1), (side * 1.4, 2.05, 1.42), "Body", hull)
    box(f"S3_Jack{s}", (0.22, 0.22, 1.3), (side * 1.15, 3.55, 0.7), "Dark", hull)
    box(f"S3_JackPad{s}", (0.5, 0.5, 0.08), (side * 1.15, 3.55, 0.04), "Dark", hull)

# Erected launcher: four tubes in a 2x2 pack on an erector frame (pivot-local, tubes along local +Z).
for i, (x, y) in enumerate(((0.55, 0.0), (-0.55, 0.0), (0.55, 1.1), (-0.55, 1.1))):
    cyl(f"S3_Tube{i}", 0.46, 4.5, (x, y, 2.3), "Z", "Tube", turret, segs=12)
    cyl(f"S3_TubeCapT{i}", 0.48, 0.14, (x, y, 4.5), "Z", "Dark", turret, segs=12)
    cyl(f"S3_TubeRing{i}", 0.48, 0.14, (x, y, 0.35), "Z", "Dark", turret, segs=12)
for side in (-1, 1):
    box(f"S3_Erector{'LR'[side > 0]}", (0.14, 0.14, 4.6), (side * 1.1, 0.55, 2.3), "Dark", turret)
for k, z in enumerate((1.2, 3.6)):
    box(f"S3_Cross{k}", (2.36, 0.14, 0.14), (0, 1.75, z), "Dark", turret)
box("S3_Hinge", (2.4, 1.6, 0.3), (0, 0.55, 0.0), "Dark", turret)
result = stats()
