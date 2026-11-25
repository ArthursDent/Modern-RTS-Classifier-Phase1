# Oil well (OW) build, art pass 2 2026-11-21. Placeholder: world/building_details.gd `_oil_well` on a 14x12x14 m box
# (#4d4a44): a 16 m four-leg derrick on its roof (top ~28 m) and a pumpjack beam at the front-right of the roof.
# Run after model_kit.py + building_kit.py. Front (+Y) = bay side; placeholder x offsets negated.
# Drilling rig on a well pad instead of a box: substructure, drill floor, tapered lattice derrick to ~29 m with crown
# block, travelling block and drill string, doghouse, catwalk ramp, pipe rack; pumpjack and tanks on the pad.
import math
kit_begin("OilWell", "OW")
building_mats("#4d4a44")
mat("Derrick", hexc("#2f2b26"))
mat("Beam", hexc("#8a6a2a"))
mat("Tank", hexc("#b9b6aa"))
S = 14.0
box("OW_Pad", (S, S, 0.4), (0, 0, 0.2), "Plinth")
box("OW_PadEdge", (S + 0.3, S + 0.3, 0.2), (0, 0, 0.1), "Trim")
cx, cy, fz = 0.0, -1.5, 6.0                     # derrick centre and drill-floor height
# Substructure: corner legs, side panels (wall colour), drill floor.
for sx in (-1, 1):
    for sy in (-1, 1):
        box(f"OW_SubLeg{'NP'[sx > 0]}{'NP'[sy > 0]}", (0.6, 0.6, fz), (cx + sx * 3.8, cy + sy * 3.8, fz / 2), "Derrick")
    box(f"OW_SubPanel{'NP'[sx > 0]}", (0.3, 7.0, fz - 1.5), (cx + sx * 3.8, cy, (fz - 1.5) / 2 + 0.4), "Body")
box("OW_SubBack", (7.0, 0.3, fz - 1.5), (cx, cy - 3.8, (fz - 1.5) / 2 + 0.4), "Body")
box("OW_Floor", (9.0, 9.0, 0.4), (cx, cy, fz + 0.2), "Steel")
# Derrick: four tapered legs, girts at five levels, X bracing on the side faces.
base, tip, zt = 3.3, 0.8, 28.5
lvl = [fz + 0.4 + (zt - fz - 0.4) * f for f in (0.18, 0.36, 0.54, 0.72, 0.9)]
for sx in (-1, 1):
    for sy in (-1, 1):
        tube(f"OW_Leg{'NP'[sx > 0]}{'NP'[sy > 0]}", (cx + sx * base, cy + sy * base, fz + 0.4),
             (cx + sx * tip, cy + sy * tip, zt), [(0, 0.22), (1, 0.16)], "Derrick", n=4, smooth=None)
for k, z in enumerate(lvl):
    w = base + (tip - base) * (z - fz - 0.4) / (zt - fz - 0.4)
    for s in (-1, 1):
        box(f"OW_GirtX{k}{'NP'[s > 0]}", (2 * w, 0.18, 0.18), (cx, cy + s * w, z), "Derrick")
        box(f"OW_GirtY{k}{'NP'[s > 0]}", (0.18, 2 * w, 0.18), (cx + s * w, cy, z), "Derrick")
zs = [fz + 0.4] + lvl
for k in range(len(zs) - 1):
    w0 = base + (tip - base) * (zs[k] - fz - 0.4) / (zt - fz - 0.4)
    w1 = base + (tip - base) * (zs[k + 1] - fz - 0.4) / (zt - fz - 0.4)
    for s in (-1, 1):
        tube(f"OW_Brace{k}{'NP'[s > 0]}", (cx + s * w0, cy - w0, zs[k]), (cx + s * w1, cy + w1, zs[k + 1]),
             [(0, 0.08), (1, 0.08)], "Derrick", n=4, smooth=None)
box("OW_Crown", (2.4, 2.4, 1.0), (cx, cy, zt + 0.5), "Steel")
cyl("OW_CrownSheave", 0.6, 0.3, (cx, cy, zt + 1.2), "X", "Dark", segs=10)
cyl("OW_TravelBlock", 0.5, 1.6, (cx, cy, 19.0), "Z", "Hazard", segs=8)
cyl("OW_Lines", 0.05, zt - 19.8, (cx, cy, (zt + 19.8) / 2), "Z", "Dark", segs=4)
cyl("OW_DrillPipe", 0.12, 19.0 - fz - 1.2, (cx, cy, (19.0 + fz) / 2 - 0.2), "Z", "Steel", segs=6)
# Doghouse on the drill floor, catwalk ramp to the V-door at the front, pipe rack on the pad.
box("OW_Doghouse", (3.0, 3.6, 2.6), (cx - 2.8, cy - 2.4, fz + 1.7), "Body")
box("OW_DoghouseRoof", (3.3, 3.9, 0.2), (cx - 2.8, cy - 2.4, fz + 3.1), "Dark")
prism_x("OW_Catwalk", [(S / 2 - 0.3, 0.4), (cy + 4.4, fz + 0.4), (cy + 4.4, fz), (S / 2 - 0.3, 0.0)], -0.9, 0.9, "Steel")
for k in range(5):
    cyl(f"OW_RackPipe{k}", 0.2, 5.0, (4.6 + (k % 3) * 0.42, 4.2 + (k // 3) * 0.2, 0.62 + (k // 3) * 0.38), "Y",
        "Steel", segs=6)
# Pumpjack at the front-right of the pad (placeholder beam spot, x negated): base, samson post, walking beam,
# horse head, crank with counterweights.
px, py = -2.1 - 2.5, 3.6
box("OW_PJBase", (1.2, 5.6, 0.5), (px, py, 0.65), "Derrick")
for s in (-1, 1):
    tube(f"OW_Samson{'NP'[s > 0]}", (px + s * 0.6, py, 0.9), (px, py, 3.6), [(0, 0.12), (1, 0.1)], "Derrick", n=4,
         smooth=None)
box("OW_Beam", (0.5, 5.0, 0.6), (px, py, 3.8), "Beam", rot=(0.08, 0, 0))
prism_x("OW_HorseHead", [(py + 2.4, 3.2), (py + 3.4, 3.6), (py + 3.2, 4.6), (py + 2.4, 4.4)], px - 0.3, px + 0.3, "Beam")
cyl("OW_Polished", 0.04, 2.8, (px, py + 3.35, 1.8), "Z", "Steel", segs=4)
cyl("OW_Wellhead", 0.3, 0.8, (px, py + 3.35, 0.8), "Z", "Hazard", segs=8)
for s in (-1, 1):
    cyl(f"OW_Crank{'NP'[s > 0]}", 0.9, 0.25, (px + s * 0.45, py - 2.2, 1.8), "X", "Dark", segs=10)
box("OW_Gearbox", (1.0, 1.0, 0.9), (px, py - 2.2, 1.3), "Derrick")
# Storage tanks at the back left of the pad.
for k, y in enumerate((-5.0, -1.6)):
    cyl(f"OW_Tank{k}", 1.5, 3.4, (S / 2 - 1.8, y, 2.1), "Z", "Tank", segs=14)
    cyl(f"OW_TankTop{k}", 1.5, 0.4, (S / 2 - 1.8, y, 4.0), "Z", "Tank", segs=14, radius2=0.8)
result = stats()
