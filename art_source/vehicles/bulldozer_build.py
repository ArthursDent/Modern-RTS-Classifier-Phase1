# Bulldozer (BD) build, art pass 2026-11-21. Placeholder: world/vehicle_models.gd `_bulldozer`. No camo:
# construction yellow body (bake with body_mats=[]), steel blade. Godot (x, y, z) == Blender (-x, z, y).
kit_begin("Bulldozer", "BD")
mat("Body", (0.70, 0.38, 0.02, 1))
mat("Steel", (0.26, 0.27, 0.29, 1))
hull = empty("BD_Hull", (0, 0, 0))

# Tracks with the high-drive rear sprocket (triangular track loop).
for side in (-1, 1):
    s = "LR"[side > 0]
    prism_x(f"BD_Track{s}", [(-2.55, 0.45), (-2.35, 0.82), (1.1, 0.82), (1.75, 1.6), (2.25, 1.55), (2.45, 1.15),
                             (2.25, 0.45), (1.9, 0.06), (-2.15, 0.06)], side * 1.03, side * 1.97, "Track", hull)
    cyl(f"BD_Sprocket{s}", 0.42, 0.3, (side * 1.5, 1.95, 1.3), "X", "Dark", hull, segs=10)
    grousers(f"BD_Shoes{s}", side * 1.05, side * 1.95, -2.25, 1.05, 0.845, pitch=0.28, parent=hull)  # exposed top run
    cyl(f"BD_Idler{s}", 0.3, 0.2, (side * 2.0, -2.25, 0.48), "X", "Dark", hull, segs=10)
    box(f"BD_TrackFrame{s}", (0.2, 3.6, 0.35), (side * 2.0, -0.4, 0.45), "Body", hull)
    # Push arm from the track frame to the blade.
    box(f"BD_PushArm{s}", (0.22, 2.4, 0.32), (side * 1.62, -2.35, 0.7), "Body", hull, rot=(0.12, 0, 0))
    cyl(f"BD_Lift{s}", 0.09, 1.0, (side * 0.75, -2.75, 1.7), "Y", "Steel", hull, segs=8)
prism_x("BD_Frame", [(-2.3, 0.7), (-2.3, 1.35), (2.3, 1.35), (2.3, 0.7)], -1.03, 1.03, "Body", hull)
# Engine hood, sloping to the front, with a dark grille.
frustum("BD_Hood", [(0.9, -2.45), (0.9, -0.3), (-0.9, -0.3), (-0.9, -2.45)], 1.35, 2.2, "Body", hull,
        top_scale=0.9, top_shift=(0, 0.08))
box("BD_Grille", (1.5, 0.05, 0.6), (0, -2.47, 1.75), "Dark", hull)
cyl("BD_Exhaust", 0.09, 1.0, (-0.55, -1.7, 2.6), "Z", "Dark", hull, segs=8)
cyl("BD_Precleaner", 0.14, 0.35, (0.5, -1.5, 2.35), "Z", "Dark", hull, segs=8)
# Cab: deck, glass box, corner pillars, dark roof.
box("BD_CabDeck", (2.3, 2.3, 0.4), (0, 0.85, 1.55), "Body", hull)
box("BD_CabGlass", (1.7, 1.75, 1.25), (0, 0.8, 2.4), "Glass", hull)
for sx in (-1, 1):
    for sy in (-1, 1):
        box(f"BD_Pillar{'LR'[sx > 0]}{'FB'[sy > 0]}", (0.12, 0.12, 1.3), (sx * 0.86, 0.8 + sy * 0.88, 2.4), "Body",
            hull)
box("BD_Roof", (2.0, 2.1, 0.15), (0, 0.8, 3.1), "Dark", hull)
box("BD_Tank", (1.9, 0.6, 0.7), (0, 2.1, 1.65), "Body", hull)
# Rear ripper.
box("BD_RipperBeam", (1.9, 0.3, 0.3), (0, 2.65, 1.05), "Steel", hull)
for k, x in enumerate((-0.6, 0.6)):
    box(f"BD_RipperArm{k}", (0.18, 0.8, 0.18), (x, 2.35, 1.15), "Steel", hull, rot=(0.3, 0, 0))
box("BD_Shank", (0.16, 0.25, 1.05), (0, 2.75, 0.5), "Dark", hull, rot=(-0.2, 0, 0))
# Curved blade (moldboard concave to the front) with a dark cutting edge.
prism_x("BD_Blade", [(-3.4, 0.08), (-3.25, 0.5), (-3.2, 0.9), (-3.26, 1.3), (-3.45, 1.72), (-3.32, 1.75),
                     (-3.08, 1.3), (-3.03, 0.9), (-3.08, 0.5), (-3.2, 0.08)], -1.95, 1.95, "Steel", hull)
box("BD_Edge", (3.9, 0.22, 0.1), (0, -3.3, 0.08), "Dark", hull)
for side in (-1, 1):
    box(f"BD_BladeEnd{'LR'[side > 0]}", (0.06, 0.45, 1.6), (side * 1.97, -3.2, 0.9), "Steel", hull)
result = stats()
