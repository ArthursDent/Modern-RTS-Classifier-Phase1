# F/A-18 (FA) build, art pass 2026-11-21. Run in Blender after model_kit.py on a fresh f18.blend.
# Proportions follow world/aircraft_models.gd `_f18` (Godot -Z front == Blender -Y). Grey, no camo.
import math
kit_begin("F18", "FA")
mat("Body", (0.16, 0.18, 0.21, 1))

loft("FA_Fuselage", [(-7.6, 0.06, 1.42, 1.52, 2), (-7.0, 0.3, 1.2, 1.75, 2), (-5.8, 0.55, 1.05, 2.05, 2.2),
                     (-4.4, 0.7, 1.0, 2.25, 2.4), (-2.6, 0.8, 0.95, 2.3, 2.6), (-1.0, 1.05, 0.9, 2.15, 3),
                     (1.5, 1.15, 0.9, 2.05, 3), (4.0, 1.1, 0.95, 1.95, 3), (5.4, 0.95, 1.0, 1.85, 3),
                     (5.9, 0.9, 1.05, 1.8, 3)], "Body")
loft("FA_Canopy", [(-5.0, 0.05, 2.0, 2.1, 2), (-4.4, 0.42, 1.95, 2.6, 2), (-3.0, 0.45, 1.95, 2.65, 2),
                   (-1.8, 0.12, 2.0, 2.3, 2)], "Glass", n=16)
for side in (-1, 1):
    s = "LR"[side > 0]
    # Side intakes under the leading-edge extensions, dark mouths.
    loft(f"FA_Intake{s}", [(-2.2, 0.32, 0.75, 1.35, 4), (0.5, 0.38, 0.72, 1.4, 4), (2.5, 0.3, 0.85, 1.3, 4)],
         "Body", n=16, cx=side * 1.05)
    box(f"FA_IntakeMouth{s}", (0.5, 0.06, 0.48), (side * 1.05, -2.23, 1.05), "Dark")
    # Leading-edge extension blending the nose into the wing root.
    lex = [(0.65, -4.6, 1.6), (1.55, -0.4, 1.55), (1.55, 1.2, 1.55), (0.8, 1.2, 1.6)]
    plate(f"FA_LEX{s}", lex if side > 0 else mirror_x(lex), 0.1)
    # Swept trapezoid wing with a wingtip missile rail.
    wing = [(1.0, 0.0, 1.45), (5.6, 2.5, 1.38), (5.6, 3.5, 1.38), (1.0, 4.0, 1.45)]
    plate(f"FA_Wing{s}", wing if side > 0 else mirror_x(wing), 0.14)
    cyl(f"FA_Missile{s}", 0.075, 2.4, (side * 5.7, 2.4, 1.38), "Y", "Dark", segs=8)
    # Twin fins canted outward 20 degrees.
    c = math.radians(20)
    fin = [(4.6 - 1.6, 1.95), (4.6, 3.75), (5.4, 3.75), (5.65, 1.95)]
    fin3 = [(side * (1.0 + (z - 1.95) * math.sin(c)), y, 1.95 + (z - 1.95) * math.cos(c)) for y, z in fin]
    plate(f"FA_Fin{s}", fin3, 0.1)
    # All-moving stabilators.
    stab = [(0.9, 4.5, 1.35), (3.3, 5.5, 1.3), (3.3, 6.1, 1.3), (0.9, 6.2, 1.35)]
    plate(f"FA_Stab{s}", stab if side > 0 else mirror_x(stab), 0.1)
    cyl(f"FA_Exhaust{s}", 0.36, 0.7, (side * 0.5, 5.95, 1.42), "Y", "Dark", radius2=0.32, segs=14)
    # Main gear.
    cyl(f"FA_WheelM{s}", 0.36, 0.26, (side * 1.35, 1.6, 0.36), "X", "Track", segs=12)
    box(f"FA_StrutM{s}", (0.12, 0.12, 0.6), (side * 1.3, 1.6, 0.78), "Dark")
# Nose gear and a centreline drop tank.
cyl("FA_WheelN", 0.25, 0.18, (0, -5.2, 0.25), "X", "Track", segs=12)
box("FA_StrutN", (0.1, 0.1, 0.75), (0, -5.2, 0.62), "Dark")
loft("FA_Tank", [(-1.4, 0.05, 0.48, 0.58, 2), (-0.9, 0.3, 0.23, 0.83, 2), (1.2, 0.3, 0.23, 0.83, 2),
                 (2.0, 0.05, 0.5, 0.56, 2)], "Body", n=12)
box("FA_TankPylon", (0.08, 1.2, 0.2), (0, 0.2, 0.9), "Body")
result = stats()
