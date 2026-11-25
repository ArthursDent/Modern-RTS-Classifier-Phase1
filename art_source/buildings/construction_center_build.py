# Construction center (CC) build, art pass 2 2026-11-21. Placeholder: world/building_details.gd `_center` on the
# 30x21x30 m body (#8a7a4a): hazard tower crane on the roof (mast at game (-0.3 SX, -0.2 SZ), jib toward +x game,
# counterweight, hook line), a big dark gate at the front, window rows, side windows, steel band, roof vent, canopy.
# Run after model_kit.py + building_kit.py. Front (+Y) = bay side; placeholder x offsets negated.
import math
kit_begin("ConstructionCenter", "CC")
building_mats("#8a7a4a")
mat("Weight", hexc("#6e6e68"))
mat("Panel", hexc("#9a9a8e"))
SX, SY, H = 30.0, 30.0, 21.0
top = shell("CC", SX, SY, H, ribs=4)
box("CC_Band", (SX + 0.2, SY + 0.2, 0.4), (0, 0, H * 0.6), "Steel")
# Front: assembly gate with ribs and hazard frame, canopy, office window rows.
gx = -SX * 0.1
bay_door("CC", gx, SY, SX * 0.5, 10.0, ribs=6, tag="Gate")
box("CC_GateFrame", (SX * 0.5 + 1.0, 0.6, 0.6), (gx, SY / 2 + 0.3, 10.6), "Hazard")
for s in (-1, 1):
    box(f"CC_GatePost{'NP'[s > 0]}", (0.6, 0.6, 10.6), (gx + s * (SX * 0.25 + 0.5), SY / 2 + 0.3, 5.3), "Hazard")
box("CC_Canopy", (SX * 0.55, 3.0, 0.6), (gx, SY / 2 + 1.5, 11.6), "Dark")
windows("CC", SX, SY, 4, 16.8, 2.0, 1.4)
windows("CC", SX, SY, 4, 13.8, 2.0, 1.4, tag="M")
box("CC_OfficeDoor", (1.6, 0.4, 2.6), (SX * 0.36, SY / 2 + 0.1, 1.3), "Dark")
side_windows("CC", SX, SY, 16.8)
side_windows("CC", SX, SY, 9.9, tag="T")
roof_vent("CC", (-SX * 0.25, SY * 0.15, top + 1.0), (5.0, 3.5, 2.0))
cyl("CC_CommsMast", 0.12, 6.0, (-SX * 0.38, -SY * 0.38, top + 3.0), "Z", "Steel", segs=6)
# Tower crane (placeholder spot, x negated): lattice mast, slewing unit, cab, jib toward game +x (Blender -X),
# counter-jib with counterweight, cat-head with tie lines, trolley, hook line and block.
mx, my = SX * 0.3, -SY * 0.2
m0, m1 = top, top + 13.0
for sx in (-1, 1):
    for sy in (-1, 1):
        box(f"CC_MastLeg{'NP'[sx > 0]}{'NP'[sy > 0]}", (0.25, 0.25, m1 - m0), (mx + sx * 0.55, my + sy * 0.55, (m0 + m1) / 2),
            "Hazard")
for k in range(6):
    z0 = m0 + k * (m1 - m0) / 6
    z1 = z0 + (m1 - m0) / 6
    for s in (-1, 1):
        tube(f"CC_MastBraceX{k}{'NP'[s > 0]}", (mx - 0.55, my + s * 0.55, z0), (mx + 0.55, my + s * 0.55, z1),
             [(0, 0.06), (1, 0.06)], "Hazard", n=4, smooth=None)
        tube(f"CC_MastBraceY{k}{'NP'[s > 0]}", (mx + s * 0.55, my - 0.55, z0), (mx + s * 0.55, my + 0.55, z1),
             [(0, 0.06), (1, 0.06)], "Hazard", n=4, smooth=None)
box("CC_MastFoot", (2.6, 2.6, 0.6), (mx, my, top + 0.3), "Weight")
box("CC_Slew", (1.8, 1.8, 0.8), (mx, my, m1 + 0.4), "Dark")
box("CC_Cab", (1.4, 1.6, 1.4), (mx - 1.4, my + 0.6, m1 + 0.1), "Glass")
jz = m1 + 1.2
prism_y("CC_Jib", [(mx - 16.0, jz - 0.45), (mx - 0.9, jz - 0.45), (mx - 0.9, jz + 0.5), (mx - 16.0, jz + 0.1)],
        my - 0.45, my + 0.45, "Hazard")
box("CC_CounterJib", (6.0, 1.2, 0.7), (mx + 3.6, my, jz), "Hazard")
box("CC_Counterweight", (2.6, 1.8, 1.8), (mx + 5.6, my, jz - 1.0), "Weight")
tube("CC_CatHead", (mx, my, jz + 0.4), (mx, my, jz + 4.0), [(0, 0.35), (1, 0.15)], "Hazard", n=4, smooth=None)
tube("CC_TieJib", (mx, my, jz + 4.0), (mx - 11.0, my, jz + 0.5), [(0, 0.05), (1, 0.05)], "Dark", n=4)
tube("CC_TieCounter", (mx, my, jz + 4.0), (mx + 6.0, my, jz + 0.4), [(0, 0.05), (1, 0.05)], "Dark", n=4)
hx = mx - 9.0
box("CC_Trolley", (1.2, 1.2, 0.5), (hx, my, jz - 0.7), "Dark")
cyl("CC_HookLine", 0.05, 6.0, (hx, my, jz - 3.95), "Z", "Dark", segs=4)
box("CC_HookBlock", (0.7, 0.5, 0.9), (hx, my, jz - 7.4), "Hazard")
# Prefab panel stack and containers in the front yard by the office door.
for k in range(3):
    box(f"CC_Panel{k}", (4.0, 2.2, 0.3), (SX * 0.36, SY / 2 + 3.5, 0.2 + k * 0.32), "Panel")
box("CC_Container", (2.4, 6.0, 2.6), (-SX * 0.42, SY / 2 + 3.6, 1.3), "Hazard")
result = stats()
