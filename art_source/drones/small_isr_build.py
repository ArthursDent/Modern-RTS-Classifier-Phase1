# Small ISR UAV (SI) build, art pass 2 2026-11-21. Placeholder: assets/third_party/quadcopter/quadcopter.glb
# (0.83 x 0.46 x 0.57 m, `rotor-spin`), drawn by prototype3d/drone_visual.gd for every drone today.
# Folding camera quad: dark grey body, four 2-blade props (alternate spin), nose gimbal camera, landing legs.
# Front -Y, ground Z=0. Bake with body_mats=[] (no camo).
import math
kit_begin("SmallISR", "SI")
mat("Body", (0.045, 0.047, 0.05, 1))
mat("Grey", (0.16, 0.17, 0.18, 1))
loft("SI_Body", [(-0.21, 0.04, 0.09, 0.14, 2.5), (-0.15, 0.085, 0.07, 0.175, 2.6), (0.08, 0.095, 0.07, 0.18, 2.8),
                 (0.2, 0.065, 0.085, 0.16, 2.4), (0.23, 0.03, 0.1, 0.14, 2)], "Body", n=14)
box("SI_Battery", (0.11, 0.17, 0.03), (0, 0.04, 0.188), "Grey")
cyl("SI_GPS", 0.032, 0.014, (0, 0.13, 0.205), "Z", "Grey", segs=10)
for i, (sx, sy) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))):
    c = (sx * 0.31, sy * 0.27)
    tube(f"SI_Arm{i + 1}", (sx * 0.07, sy * 0.07, 0.14), (c[0], c[1], 0.165), [(0, 0.017), (1, 0.013)], "Body", n=6,
         squash=0.6)
    cyl(f"SI_Motor{i + 1}", 0.026, 0.05, (c[0], c[1], 0.175), "Z", "Grey", segs=10)
    tube(f"SI_Leg{i + 1}", (c[0] * 0.9, c[1] * 0.9, 0.16), (c[0] * 0.95, c[1] * 0.95, 0.0), [(0, 0.009), (1, 0.007)],
         "Body", n=5)
    pv = empty(f"SI_Rotor{i + 1}", (c[0], c[1], 0.205))
    rotor(f"SI_Rotor{i + 1}", pv, 2, 0.17, 0.036, root_r=0.016, thick=0.006, tip_chord=0.02, key="Grey")
    cyl(f"SI_Rotor{i + 1}_Hub", 0.014, 0.016, (0, 0, 0), "Z", "Grey", pv, segs=8)
    spin(pv, turns=2.0 * (1 if (sx * sy) > 0 else -1))
# Gimbal camera under the nose.
box("SI_Yoke", (0.07, 0.03, 0.05), (0, -0.185, 0.07), "Body")
blob("SI_Camera", (0, -0.2, 0.045), (0.038, 0.036, 0.032), "Grey", segs=10, rings=6)
cyl("SI_Lens", 0.017, 0.012, (0, -0.235, 0.045), "Y", "Glass", segs=10)
result = stats()
