# Small attack UAV (SA) build, art pass 2 2026-11-21. Placeholder: quadcopter.glb (shared by every drone today).
# 7-inch FPV racing quad: carbon X frame, battery on top, tilted FPV camera, 3-blade props, and an RPG-style
# warhead strapped underneath, nose forward. Front -Y, ground Z=0 (warhead rests on the ground).
import math
kit_begin("SmallAttack", "SA")
mat("Body", (0.11, 0.12, 0.06, 1))      # olive warhead + battery tape
mat("Carbon", (0.02, 0.02, 0.022, 1))
Z = 0.1                                   # frame plate height
for k, a in enumerate((math.pi / 4, -math.pi / 4)):
    box(f"SA_Arm{k}", (0.4, 0.032, 0.008), (0, 0, Z), "Carbon", rot=(0, 0, a))
box("SA_Stack", (0.07, 0.1, 0.035), (0, 0, Z + 0.022), "Carbon")
box("SA_TopPlate", (0.08, 0.13, 0.006), (0, 0, Z + 0.042), "Carbon")
box("SA_Battery", (0.045, 0.12, 0.035), (0, 0.01, Z + 0.063), "Body")
box("SA_Strap", (0.05, 0.015, 0.04), (0, 0.01, Z + 0.063), "Carbon")
box("SA_Camera", (0.024, 0.022, 0.024), (0, -0.065, Z + 0.025), "Carbon", rot=(-0.4, 0, 0))
cyl("SA_CamLens", 0.008, 0.008, (0, -0.078, Z + 0.03), "Y", "Glass", segs=8)
tube("SA_Antenna", (0, 0.06, Z + 0.04), (0, 0.13, Z + 0.1), [(0, 0.004), (1, 0.003)], "Carbon", n=4)
for i, (sx, sy) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))):
    c = (sx * 0.135, sy * 0.135)
    cyl(f"SA_Motor{i + 1}", 0.016, 0.02, (c[0], c[1], Z + 0.014), "Z", "Carbon", segs=10)
    pv = empty(f"SA_Rotor{i + 1}", (c[0], c[1], Z + 0.03))
    rotor(f"SA_Rotor{i + 1}", pv, 3, 0.09, 0.022, root_r=0.01, thick=0.004, tip_chord=0.014, key="Carbon")
    spin(pv, turns=3.0 * (1 if (sx * sy) > 0 else -1))
# Warhead under the frame: ogive nose, body, tail tube with fins; two zip-tie bands.
tube("SA_Warhead", (0, -0.33, 0.045), (0, 0.06, 0.045), [(0, 0.004), (0.18, 0.03), (0.32, 0.043), (1, 0.043)], "Body",
     n=10)
tube("SA_Tail", (0, 0.06, 0.045), (0, 0.17, 0.045), [(0, 0.016), (1, 0.016)], "Carbon", n=8)
for k in range(4):
    a = math.pi / 4 + k * math.pi / 2
    box(f"SA_Fin{k}", (0.04, 0.05, 0.003), (math.cos(a) * 0.033, 0.15, 0.045 + math.sin(a) * 0.033), "Carbon",
        rot=(0, -a, 0))
for k, y in enumerate((-0.05, 0.03)):
    tube(f"SA_Band{k}", (0, y - 0.006, 0.045), (0, y + 0.006, 0.045), [(0, 0.046), (1, 0.046)], "Carbon", n=10)
result = stats()
