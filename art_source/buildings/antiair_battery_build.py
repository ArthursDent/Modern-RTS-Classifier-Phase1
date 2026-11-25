# Anti-air battery (AA) build, art pass 2 2026-11-21. Placeholder: world/building_details.gd `decorate` case
# "antiair_battery": 22x8x22 body (#657165), four 12 m canisters (r 1.5, #879774) at (+/-4, +/-4) tilted 0.15 rad
# toward the front, plus a 4x2x3 dark cabin. Run after model_kit.py + building_kit.py. Front (+Y) = bay side.
# Hardened launch site: sloped concrete revetment to deck height, ramp, turntable with four canisters in a frame,
# radar cabin with a tilted phased-array face, perimeter rail, sandbag corners. Static (the placeholder does not yaw).
import math
kit_begin("AntiAirBattery", "AA")
building_mats("#657165")
mat("Tube", hexc("#879774"))
mat("Cabin", hexc("#333d33"))
mat("Sand", hexc("#8c7f5c"))
S, H = 22.0, 8.0
half = S / 2
frustum("AA_Revetment", [(half, -half), (half, half), (-half, half), (-half, -half)], 0.0, H - 0.3, "Body",
        top_scale=0.86)
box("AA_Deck", (S * 0.86 - 0.4, S * 0.86 - 0.4, 0.3), (0, 0, H - 0.15), "Dark")
box("AA_Coping", (S * 0.86, S * 0.86, 0.4), (0, 0, H - 0.5), "Trim")
# Service ramp up the front face and a door into the magazine.
prism_x("AA_Ramp", [(half + 6.0, 0.0), (half - 1.0, H - 0.6), (half - 1.0, 0.0)], -2.0, 2.0, "Plinth")
box("AA_Magazine", (3.0, 0.4, 2.6), (6.0, half - 0.5, 1.3), "Dark", rot=(-0.35, 0, 0))
for s in (-1, 1):
    for e in (-1, 1):
        for k in range(3):
            box(f"AA_Sandbag{'NP'[s > 0]}{'NP'[e > 0]}{k}", (2.4, 0.8, 0.45),
                (s * (half - 2.5), e * (half - 2.5), H + 0.22 + k * 0.42), "Sand", rot=(0, 0, math.pi / 4 * s * e))
# Rail around the deck edge.
for s in (-1, 1):
    box(f"AA_RailY{'NP'[s > 0]}", (S * 0.8, 0.1, 0.1), (0, s * (S * 0.42), H + 1.0), "Steel")
    box(f"AA_RailX{'NP'[s > 0]}", (0.1, S * 0.8, 0.1), (s * (S * 0.42), 0, H + 1.0), "Steel")
# Turntable and launcher frame; canisters lean 0.15 rad toward the front (+Y) as the placeholder's.
cyl("AA_Turntable", 6.4, 0.6, (0, 0, H + 0.3), "Z", "Steel", segs=20)
box("AA_Cradle", (11.0, 3.0, 1.4), (0, -1.0, H + 1.3), "Cabin")
for x in (-4.0, 4.0):
    for y in (-4.0, 4.0):
        c = (x, y + math.sin(0.15) * 6.0 - 0.3, H + 0.6 + math.cos(0.15) * 6.0)
        cyl(f"AA_Canister{'NP'[x > 0]}{'NP'[y > 0]}", 1.5, 12.0, c, "Z", "Tube", segs=14)
        o = bpy.data.objects[f"AA_Canister{'NP'[x > 0]}{'NP'[y > 0]}"]
        o.data.transform(Matrix.Translation(Vector(c)) @ Matrix.Rotation(-0.15, 4, 'X') @ Matrix.Translation(-Vector(c)))
        cap = (c[0], c[1] + math.sin(0.15) * 6.05, c[2] + math.cos(0.15) * 6.05)
        cyl(f"AA_Cap{'NP'[x > 0]}{'NP'[y > 0]}", 1.35, 0.15, cap, "Z", "Cabin", segs=14)
        bpy.data.objects[f"AA_Cap{'NP'[x > 0]}{'NP'[y > 0]}"].data.transform(
            Matrix.Translation(Vector(cap)) @ Matrix.Rotation(-0.15, 4, 'X') @ Matrix.Translation(-Vector(cap)))
for y in (-4.0, 4.0):   # bands tying each pair of canisters to the frame
    box(f"AA_Band{'NP'[y > 0]}", (11.2, 0.5, 0.5), (0, y + 0.45, H + 4.0), "Cabin")
# Radar cabin (placeholder's dark box) at the rear with a tilted array face and a mast.
box("AA_RadarCabin", (4.0, 3.0, 2.0), (0, -8.0, H + 1.0), "Cabin")
box("AA_Array", (3.4, 0.3, 3.0), (0, -9.4, H + 3.2), "Dark", rot=(0.45, 0, 0))
cyl("AA_Mast", 0.1, 3.5, (1.6, -7.2, H + 3.75), "Z", "Steel", segs=6)
result = stats()
