# Fiber-optic FPV (FO) build, 2026-11-25, for the pending `fpv_drone` product. Distinct from small_attack
# (7-inch radio FPV): a 10-inch quad steered over an unspooling optical fibre, so it carries a bare fibre spool on
# its back and has no radio antenna. Tandem shaped-charge warhead under the frame. Front -Y, ground Z=0
# (warhead and spool feet rest on the ground). Run in a fresh file after model_kit.py.
import math
kit_begin("FiberFPV", "FO")
mat("Body", (0.11, 0.12, 0.06, 1))       # olive warhead and battery wrap
mat("Carbon", (0.02, 0.02, 0.022, 1))
mat("Spool", (0.20, 0.21, 0.19, 1))      # grey canister
mat("Fibre", (0.40, 0.38, 0.31, 1))      # pale wound fibre, the tell at range (brighter bakes near white)
Z = 0.13                                  # frame plate height
for k, a in enumerate((math.pi / 4, -math.pi / 4)):
    box(f"FO_Arm{k}", (0.54, 0.04, 0.01), (0, 0, Z), "Carbon", rot=(0, 0, a))
box("FO_Stack", (0.08, 0.12, 0.04), (0, 0, Z + 0.025), "Carbon")
box("FO_TopPlate", (0.10, 0.17, 0.006), (0, 0, Z + 0.048), "Carbon")
box("FO_Battery", (0.055, 0.13, 0.04), (0, -0.035, Z + 0.071), "Body")
box("FO_Strap", (0.06, 0.016, 0.046), (0, -0.035, Z + 0.071), "Carbon")
box("FO_Camera", (0.03, 0.028, 0.03), (0, -0.085, Z + 0.028), "Carbon", rot=(-0.35, 0, 0))
cyl("FO_CamLens", 0.01, 0.01, (0, -0.101, Z + 0.033), "Y", "Glass", segs=8)
# Bare spool across the rear of the top plate: pale wound fibre between dark rims (the tell at range).
cyl("FO_SpoolWinding", 0.06, 0.11, (0, 0.06, Z + 0.112), "X", "Fibre", segs=16)
for x in (-0.059, 0.059):
    cyl(f"FO_SpoolRim{x}", 0.068, 0.008, (x, 0.06, Z + 0.112), "X", "Spool", segs=16)
    box(f"FO_SpoolMount{x}", (0.008, 0.03, 0.06), (x, 0.06, Z + 0.075), "Carbon")
box("FO_SpoolStrap", (0.02, 0.10, 0.006), (0, 0.06, Z + 0.174), "Carbon")
tube("FO_FibreGuide", (0, 0.12, Z + 0.10), (0, 0.19, Z + 0.07), [(0, 0.008), (1, 0.005)], "Carbon", n=6)
# A short trailing stub of fibre (kept short so it does not inflate the display span); the world can draw
# the long line back to the operator.
tube("FO_FibreTail", (0, 0.19, Z + 0.07), (0, 0.31, Z + 0.045), [(0, 0.0025), (1, 0.0025)], "Fibre", n=4,
     smooth=None)
for i, (sx, sy) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))):
    c = (sx * 0.18, sy * 0.18)
    cyl(f"FO_Motor{i + 1}", 0.021, 0.024, (c[0], c[1], Z + 0.017), "Z", "Carbon", segs=10)
    pv = empty(f"FO_Rotor{i + 1}", (c[0], c[1], Z + 0.036))
    rotor(f"FO_Rotor{i + 1}", pv, 3, 0.125, 0.028, root_r=0.012, thick=0.005, tip_chord=0.016, key="Carbon")
    spin(pv, turns=3.0 * (1 if (sx * sy) > 0 else -1))
# Tandem warhead: precursor probe, main charge, tail with fins; zip-tie bands to the frame.
Y0 = -0.36
tube("FO_Probe", (0, Y0, 0.055), (0, Y0 + 0.09, 0.055), [(0, 0.012), (1, 0.014)], "Carbon", n=8)
tube("FO_Warhead", (0, Y0 + 0.09, 0.055), (0, 0.06, 0.055), [(0, 0.02), (0.12, 0.05), (0.25, 0.054), (1, 0.054)],
     "Body", n=12)
tube("FO_Tail", (0, 0.06, 0.055), (0, 0.17, 0.055), [(0, 0.02), (1, 0.02)], "Carbon", n=8)
for k in range(4):
    a = math.pi / 4 + k * math.pi / 2
    box(f"FO_Fin{k}", (0.045, 0.055, 0.003), (math.cos(a) * 0.04, 0.15, 0.055 + math.sin(a) * 0.04), "Carbon",
        rot=(0, -a, 0))
for k, y in enumerate((-0.06, 0.03)):
    tube(f"FO_Band{k}", (0, y - 0.007, 0.055), (0, y + 0.007, 0.055), [(0, 0.057), (1, 0.057)], "Carbon", n=12)
for x in (-0.03, 0.03):
    box(f"FO_Standoff{x}", (0.012, 0.012, Z - 0.11), (x, -0.015, 0.11 + (Z - 0.11) / 2), "Carbon")
result = stats()
