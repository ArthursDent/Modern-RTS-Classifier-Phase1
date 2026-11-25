# Chinook (CH) build, art pass 2026-11-21. Run in Blender after model_kit.py on a fresh chinook.blend.
# Proportions follow the placeholder in world/aircraft_models.gd `_chinook` (Godot -Z front == Blender -Y here).
import math
kit_begin("Chinook", "CH")

HULL = [(-8.0, 0.35, 1.85, 2.45, 2.5), (-7.75, 1.05, 1.25, 2.95, 2.8), (-7.3, 1.5, 0.98, 3.3, 3.2),
        (-6.6, 1.75, 0.85, 3.5), (-5.6, 1.82, 0.8, 3.6), (3.9, 1.82, 0.8, 3.6), (4.5, 1.82, 0.95, 3.6),
        (6.7, 1.72, 2.05, 3.6), (6.85, 1.6, 2.2, 3.55)]
loft("CH_Hull", HULL, "Body")
# Windscreen (upper nose arc) and cockpit side windows, 3 cm proud of the hull.
loft("CH_Windscreen", HULL[1:3], "Glass", segs=set(range(6, 18)), off=0.03, smooth=None)
loft("CH_CockpitSide", HULL[2:4], "Glass", segs={6, 7, 8, 15, 16, 17}, off=0.03, smooth=None)
for side in (-1, 1):
    for i, y in enumerate((-4.8, -2.6, -0.4, 1.8)):
        box(f"CH_Window{'LR'[side > 0]}{i}", (0.05, 0.5, 0.45), (side * 1.83, y, 2.6), "Glass")

# Forward rotor pylon over the cockpit, drive-shaft spine, tall aft pylon.
loft("CH_FwdPylon", [(-7.0, 0.35, 3.2, 3.45, 2.5), (-6.4, 0.75, 3.3, 4.15, 3), (-4.4, 0.8, 3.35, 4.25, 3),
                     (-3.6, 0.45, 3.4, 3.85, 3)], "Body")
loft("CH_Spine", [(-3.9, 0.45, 3.45, 3.9, 3), (3.0, 0.45, 3.45, 3.9, 3)], "Body", n=16)
loft("CH_AftPylon", [(2.5, 0.45, 3.5, 3.85, 3), (3.7, 0.9, 3.45, 5.2, 3.2), (5.3, 1.0, 3.45, 6.0, 3.5),
                     (6.5, 0.95, 3.3, 6.0, 3.5), (7.15, 0.55, 3.4, 5.5, 3)], "Body")
cyl("CH_FwdMast", 0.22, 0.6, (0, -5.2, 4.45), "Z", "Dark")
cyl("CH_AftMast", 0.25, 0.55, (0, 5.8, 6.18), "Z", "Dark")

# Engine pods on the aft pylon sides, with struts and exhaust cans.
for side in (-1, 1):
    s = "LR"[side > 0]
    loft(f"CH_Engine{s}", [(2.85, 0.38, 4.02, 4.78, 2), (3.3, 0.5, 3.9, 4.9, 2), (5.9, 0.5, 3.9, 4.9, 2),
                           (6.55, 0.36, 4.04, 4.76, 2)], "Body", n=16, cx=side * 1.55)
    box(f"CH_EngineStrut{s}", (0.8, 1.6, 0.3), (side * 1.05, 4.6, 4.45), "Body")
    cyl(f"CH_Exhaust{s}", 0.3, 0.16, (side * 1.55, 6.62, 4.4), "Y", "Dark")
    # Side fuel sponsons along the lower fuselage.
    loft(f"CH_Sponson{s}", [(-4.4, 0.25, 0.95, 1.7, 3), (-3.8, 0.42, 0.85, 2.0, 3.5), (3.5, 0.42, 0.85, 2.0, 3.5),
                            (4.0, 0.25, 0.95, 1.75, 3)], "Body", n=16, cx=side * 1.85)
    # Landing gear: twin front wheels under the sponsons, single rear wheels.
    for k, x in enumerate((1.65, 1.95)):
        cyl(f"CH_WheelF{s}{k}", 0.42, 0.25, (side * x, -3.9, 0.42), "X", "Track", segs=14)
    box(f"CH_StrutF{s}", (0.16, 0.16, 0.5), (side * 1.8, -3.9, 0.72), "Dark")
    cyl(f"CH_WheelR{s}", 0.42, 0.28, (side * 1.8, 4.3, 0.42), "X", "Track", segs=14)
    box(f"CH_StrutR{s}", (0.16, 0.16, 0.5), (side * 1.8, 4.3, 0.72), "Dark")
    box(f"CH_GearArmR{s}", (0.5, 0.3, 0.18), (side * 1.6, 4.3, 0.95), "Dark")

# Rotors: pivots spin about Z; front and rear turn in opposite directions.
front = empty("CH_FrontRotor", (0, -5.2, 4.8))
rear = empty("CH_RearRotor", (0, 5.8, 6.5))
for piv, turns in ((front, -1.0), (rear, 1.0)):
    n = piv.name
    rotor(n, piv, 3, 6.8, 0.62, tip_chord=0.55, droop=0.12)
    cyl(n + "_Hub", 0.38, 0.3, (0, 0, 0), "Z", "Dark", parent=piv)
    spin(piv, turns)
result = stats()
