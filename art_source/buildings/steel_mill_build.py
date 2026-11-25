# Steel mill (SM) build, art pass 2 2026-11-21. Placeholder: world/building_details.gd `_steel_mill` on the
# 26x12x20 m body (#5f6872): two 11 m furnace stacks with steel rings at the back, two rust sheds (6x3.8x6) at the
# front of the roof, a wide dark opening and seven hazard bollards. Run after model_kit.py + building_kit.py.
# Front (+Y) = bay side. Blast furnaces with conical tops, platforms and downcomers; cast house sheds; bustle pipe.
import math
kit_begin("SteelMill", "SM")
building_mats("#5f6872")
mat("Furnace", hexc("#4c5050"))
mat("Rust", hexc("#8d7360"))
mat("Glow", hexc("#e07a2a"))
SX, SY, H = 26.0, 20.0, 12.0
top = shell("SM", SX, SY, H)
fy = -SY * 0.2
for s in (-1, 1):
    x = s * SX * 0.26
    t = "NP"[s > 0]
    cyl(f"SM_Furnace{t}", 1.8, 2.0, (x, fy, top + 1.0), "Z", "Furnace", segs=14, radius2=1.5)
    cyl(f"SM_Stack{t}", 1.4, 9.0, (x, fy, top + 6.5), "Z", "Furnace", segs=14)
    cyl(f"SM_Ring{t}", 1.8, 0.65, (x, fy, top + 10.0), "Z", "Steel", segs=14)
    cyl(f"SM_Top{t}", 1.4, 1.6, (x, fy, top + 11.8), "Z", "Furnace", segs=14, radius2=0.5)
    cyl(f"SM_Vent{t}", 0.35, 2.0, (x, fy, top + 13.4), "Z", "Dark", segs=8)
    cyl(f"SM_Platform{t}", 2.6, 0.2, (x, fy, top + 6.0), "Z", "Steel", segs=14)
    tube(f"SM_Downcomer{t}", (x, fy - 1.2, top + 11.0), (x + s * 3.5, fy - 4.5, top + 2.0), [(0, 0.45), (1, 0.45)],
         "Rust", n=8)
    box(f"SM_DustCatcher{t}", (2.4, 2.4, 3.0), (x + s * 3.5, fy - 4.5, top + 1.5), "Furnace")
    # Cast house shed at the front of the roof (placeholder rust box), with a glowing tap opening.
    box(f"SM_CastHouse{t}", (6.0, 6.0, 3.8), (s * SX * 0.24, SY * 0.18, top + 1.9), "Rust")
    box(f"SM_CastRoof{t}", (6.6, 6.6, 0.3), (s * SX * 0.24, SY * 0.18, top + 3.95), "Dark")
    box(f"SM_Tap{t}", (1.6, 0.2, 1.2), (s * SX * 0.24, SY * 0.18 + 3.05, top + 0.9), "Glow")
# Hot-blast main between the furnaces and stoves (three tall cylinders) on the back edge.
box("SM_BlastMain", (SX * 0.52, 0.7, 0.7), (0, fy, top + 8.0), "Rust")
for k in range(3):
    cyl(f"SM_Stove{k}", 1.0, 8.5, ((k - 1) * 2.4, -SY / 2 + 1.6, top + 4.25), "Z", "Furnace", segs=12)
    cyl(f"SM_StoveCap{k}", 1.0, 0.6, ((k - 1) * 2.4, -SY / 2 + 1.6, top + 8.8), "Z", "Steel", segs=12, radius2=0.4)
# Front: wide opening (placeholder 0.65 * SX x 4.8 m), slag ladle car on rails, seven hazard bollards.
box("SM_Opening", (SX * 0.65, 0.4, 4.8), (0, SY / 2 + 0.2, 2.4), "Dark")
box("SM_OpeningLintel", (SX * 0.65 + 0.8, 0.6, 0.6), (0, SY / 2 + 0.3, 5.1), "Hazard")
for i in range(7):
    box(f"SM_Bollard{i}", (1.1, 0.45, 0.45), ((i - 3) * SX * 0.09, SY / 2 + 0.4, 0.3), "Hazard")
for s in (-1, 1):
    box(f"SM_Rail{'NP'[s > 0]}", (0.15, 8.0, 0.15), (s * 0.8 + 4.0, SY / 2 + 4.0, 0.08), "Steel")
cyl("SM_Ladle", 1.0, 1.6, (4.0, SY / 2 + 5.0, 1.6), "Z", "Furnace", segs=12, radius2=1.3)
box("SM_LadleCar", (2.4, 2.8, 0.6), (4.0, SY / 2 + 5.0, 0.5), "Dark")
blob("SM_Slag", (4.0, SY / 2 + 5.0, 2.4), (1.15, 1.15, 0.25), "Glow", segs=10, rings=4, zcut=0.0)
side_windows("SM", SX, SY, H * 0.55)
result = stats()
