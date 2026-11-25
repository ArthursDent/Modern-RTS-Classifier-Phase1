# Large ISR UAV (LI) build, art pass 2 2026-11-21. Placeholder: quadcopter.glb (shared by every drone today).
# MALE reconnaissance UAV: 8 m fuselage with a satcom bulge in the nose, 14.8 m straight high-aspect wing,
# upward V-tail plus ventral fin, pusher prop, EO ball under the nose, tricycle gear. Front -Y, ground Z=0.
import math
kit_begin("LargeISR", "LI")
mat("Body", (0.2, 0.21, 0.22, 1))
loft("LI_Fuselage", [(-4.1, 0.12, 1.05, 1.3, 2), (-3.7, 0.44, 0.82, 1.68, 2.2), (-2.6, 0.5, 0.82, 1.74, 2.5),
                     (-1.0, 0.45, 0.92, 1.58, 2.5), (1.5, 0.37, 1.0, 1.46, 2.5), (3.4, 0.2, 1.1, 1.36, 2),
                     (3.95, 0.1, 1.16, 1.28, 2)], "Body", n=16)
for side in (-1, 1):
    s = "RL"[side > 0]
    plate(f"LI_Wing{s}", [(side * 0.3, -1.05, 1.52), (side * 7.4, -0.7, 1.68), (side * 7.4, -0.25, 1.68),
                          (side * 0.3, 0.05, 1.52)], 0.12)
    plate(f"LI_VTail{s}", [(side * 0.05, 2.85, 1.35), (side * 1.5, 3.45, 2.45), (side * 1.5, 3.85, 2.45),
                           (side * 0.05, 3.85, 1.35)], 0.06)
    tube(f"LI_MainLeg{s}", (side * 0.3, -0.45, 0.95), (side * 1.2, -0.4, 0.26), [(0, 0.05), (1, 0.04)], "Dark", n=6)
    cyl(f"LI_MainWheel{s}", 0.25, 0.14, (side * 1.25, -0.4, 0.25), "X", "Track", segs=12)
plate("LI_Ventral", [(0, 3.1, 1.1), (0, 3.6, 0.55), (0, 3.9, 0.55), (0, 3.9, 1.15)], 0.05)
pv = empty("LI_Prop", (0, 4.05, 1.22), rot=(math.pi / 2, 0, 0))
rotor("LI_Prop", pv, 2, 0.9, 0.16, root_r=0.1, thick=0.04, tip_chord=0.08)
cyl("LI_Spinner", 0.12, 0.25, (0, 0, 0), "Z", "Dark", pv, segs=10, radius2=0.03)
spin(pv, turns=2.0)
blob("LI_EOBall", (0, -3.0, 0.66), (0.22, 0.22, 0.22), "Dark", segs=12, rings=7)
cyl("LI_Lens", 0.08, 0.03, (0, -3.21, 0.62), "Y", "Glass", segs=10)
tube("LI_NoseLeg", (0, -3.35, 0.9), (0, -3.35, 0.22), [(0, 0.04), (1, 0.035)], "Dark", n=6)
cyl("LI_NoseWheel", 0.2, 0.1, (0, -3.35, 0.2), "X", "Track", segs=12)
for k, (x, y, h) in enumerate(((0, -1.6, 0.4), (0, 1.0, 0.35), (0.25, -2.2, 0.3))):
    tube(f"LI_Whip{k}", (x, y, 1.55), (x, y + 0.15, 1.55 + h), [(0, 0.02), (1, 0.01)], "Dark", n=4)
result = stats()
