# EW vehicle (EW) build, art pass 2026-11-21. Placeholder: world/vehicle_models.gd `_ew_vehicle`: 4x4, low
# equipment rack at the front half with the signal mast + dish, taller box at the rear. Here: cab-over 4x4 truck,
# equipment rack behind the cab carrying the mast (placeholder spot), shelter at the rear.
# Godot (x, y, z) == Blender (-x, z, y).
import math
kit_begin("EWVehicle", "EW")
mat("Tan", (0.48, 0.53, 0.5, 1))   # light dish / jammer pod (placeholder #b8c2bb)
hull = empty("EW_Hull", (0, 0, 0))

prism_x("EW_Frame", [(-2.6, 0.62), (-2.6, 1.2), (2.6, 1.2), (2.6, 0.62)], -0.95, 0.95, "Body", hull)
box("EW_Bed", (2.2, 3.2, 0.1), (0, 0.9, 1.25), "Body", hull)
# Cab-over cab with a raked windscreen.
prism_x("EW_Cab", [(-2.62, 1.2), (-2.62, 1.95), (-2.4, 2.45), (-1.55, 2.45), (-1.55, 1.2)], -1.1, 1.1, "Body", hull)
box("EW_Windscreen", (1.9, 0.05, 0.42), (0, -2.52, 2.2), "Glass", hull, rot=(-0.4, 0, 0))
for side in (-1, 1):
    s = "LR"[side > 0]
    box(f"EW_CabWindow{s}", (0.05, 0.55, 0.4), (side * 1.11, -2.1, 2.05), "Glass", hull)
    for i, y in enumerate((-1.6, 1.7)):
        cyl(f"EW_Tyre{s}{i}", 0.48, 0.38, (side * 1.15, y, 0.48), "X", "Track", hull, segs=14)
        cyl(f"EW_Hub{s}{i}", 0.2, 0.06, (side * 1.35, y, 0.48), "X", "Dark", hull, segs=8)
    box(f"EW_Fender{s}{0}", (0.45, 1.2, 0.08), (side * 1.15, -1.6, 1.05), "Body", hull)
    box(f"EW_Fender{s}{1}", (0.45, 1.2, 0.08), (side * 1.15, 1.7, 1.05), "Body", hull)
# Equipment rack behind the cab: cabinets and a generator.
box("EW_Rack", (1.7, 1.6, 0.7), (0, -0.7, 1.65), "Body", hull)
box("EW_RackGrille", (0.05, 1.3, 0.45), (0.86, -0.7, 1.65), "Dark", hull)
box("EW_Cabinet", (0.6, 0.6, 0.5), (-0.5, -0.6, 2.25), "Dark", hull)
# Shelter at the rear with a door and roof whips.
box("EW_Shelter", (2.1, 2.1, 1.4), (0, 1.5, 1.98), "Body", hull)
box("EW_ShelterDoor", (0.05, 0.8, 1.0), (-1.06, 1.6, 1.95), "Body", hull)
cyl("EW_Whip0", 0.02, 1.5, (0.8, 2.3, 3.4), "Z", "Dark", hull, segs=5)
cyl("EW_Whip1", 0.02, 1.2, (-0.8, 2.3, 3.25), "Z", "Dark", hull, segs=5)
# Signal mast on the rack (placeholder spot: game-left == Blender +X), dish, log-periodic array, second mast.
cyl("EW_Mast", 0.08, 2.0, (0.45, -1.15, 2.95), "Z", "Dark", hull, segs=8)
cyl("EW_Dish", 0.45, 0.1, (0.45, -1.15, 3.85), "Z", "Tan", hull, segs=14, radius2=0.3)
for k in range(5):
    w = 1.3 - k * 0.2
    box(f"EW_LPDA{k}", (w, 0.05, 0.05), (0.45, -1.35 + 0.1 * k, 3.35), "Dark", hull)
cyl("EW_Mast2", 0.07, 0.9, (-0.35, -1.15, 2.4), "Z", "Dark", hull, segs=8)
box("EW_Jammer", (0.5, 0.25, 0.35), (-0.35, -1.15, 2.95), "Tan", hull)
result = stats()
