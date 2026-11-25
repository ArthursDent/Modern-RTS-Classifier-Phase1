# Oil refinery (RE) build, art pass 2 2026-11-21. Placeholder: world/building_details.gd `_refinery` on the
# 26x12x20 m body (#6b6152): two storage tanks (r 3.4, h 5, #b9b6aa) on the roof at (+/-0.25 SX, -0.15 SZ) and a 14 m
# flare stack (r 0.7) with an orange flame at game (0.38 SX, 0.3 SZ). Run after model_kit.py + building_kit.py.
# Front (+Y) = bay side; placeholder x offsets negated. Prefix RE because RF is the rifle.
# Process hall with two tanks, two distillation columns with platforms, a pipe rack, heater stack and flare.
import math
kit_begin("Refinery", "RE")
building_mats("#6b6152")
mat("Tank", hexc("#b9b6aa"))
mat("Column", hexc("#8e949a"))
mat("Flare", hexc("#3a3f45"))
mat("Flame", hexc("#e0742a"))
SX, SY, H = 26.0, 20.0, 12.0
top = shell("RE", SX, SY, H)
for s in (-1, 1):
    t = "NP"[s > 0]
    x, y = s * SX * 0.25, -SY * 0.15
    cyl(f"RE_Tank{t}", 3.4, 5.0, (x, y, top + 2.5), "Z", "Tank", segs=20)
    cyl(f"RE_TankRoof{t}", 3.45, 0.6, (x, y, top + 5.3), "Z", "Tank", segs=20, radius2=2.2)
    cyl(f"RE_TankRing{t}", 3.5, 0.25, (x, y, top + 2.5), "Z", "Steel", segs=20)   # wind girder
# Two distillation columns at the front-left of the roof (game right), with ring platforms and ladders.
for k, (x, h, r) in enumerate(((5.0, 13.0, 1.1), (8.0, 10.0, 0.85))):
    y = SY * 0.22
    cyl(f"RE_Column{k}", r, h, (x, y, top + h / 2), "Z", "Column", segs=14)
    cyl(f"RE_ColumnCap{k}", r, 0.8, (x, y, top + h + 0.4), "Z", "Column", segs=14, radius2=0.3)
    for j, f in enumerate((0.35, 0.7, 1.0)):
        cyl(f"RE_Platform{k}{j}", r + 0.6, 0.15, (x, y, top + h * f - 0.1), "Z", "Steel", segs=14)
    box(f"RE_Ladder{k}", (0.5, 0.1, h), (x, y + r + 0.15, top + h / 2), "Dark")
# Pipe rack across the roof linking tanks and columns.
for k in range(3):
    cyl(f"RE_RackPipe{k}", 0.25, SX * 0.6, (0, 1.0 + k * 0.6, top + 2.6), "X", "Steel", segs=8)
for x in (-6.0, 0.0, 6.0):
    box(f"RE_RackBent{'NP'[x > 0] if x else 'C'}", (0.3, 2.2, 2.6), (x, 1.6, top + 1.3), "Dark")
# Heater with its stack at the back, flare stack (placeholder spot) with flame.
box("RE_Heater", (4.0, 3.0, 4.0), (-1.0, -SY / 2 + 2.2, top + 2.0), "Body")
cyl("RE_HeaterStack", 0.6, 7.0, (-1.0, -SY / 2 + 2.2, top + 7.5), "Z", "Flare", segs=10)
fx, fy = -SX * 0.38, SY * 0.3
cyl("RE_Flare", 0.7, 14.0, (fx, fy, top + 7.0), "Z", "Flare", segs=10)
cyl("RE_FlareTip", 0.9, 0.8, (fx, fy, top + 14.4), "Z", "Steel", segs=10)
cyl("RE_Flame", 0.7, 2.2, (fx, fy, top + 15.9), "Z", "Flame", segs=8, radius2=0.05)
for e in range(3):
    a = 2 * math.pi * e / 3 + 0.4
    tube(f"RE_FlareGuy{e}", (fx, fy, top + 10.0), (fx + 2.6 * math.cos(a), fy + 2.6 * math.sin(a), top),
         [(0, 0.04), (1, 0.04)], "Dark", n=4)
# Front: loading bay with a tanker gantry, windows, side windows.
bay_door("RE", -2.0, SY, 8.0, 5.0, ribs=4, tag="Bay")
box("RE_Gantry", (9.0, 0.5, 0.5), (-2.0, SY / 2 + 3.5, 5.6), "Hazard")
for x in (-6.2, 2.2):
    box(f"RE_GantryLeg{'NP'[x > 0]}", (0.4, 0.4, 5.6), (x, SY / 2 + 3.5, 2.8), "Hazard")
windows("RE", SX, SY, 2, 8.5, 2.0, 1.2, span=0.5, tag="W")
side_windows("RE", SX, SY, 6.0)
result = stats()
