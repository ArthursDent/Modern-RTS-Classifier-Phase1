# Medium ISR UAV (MI) build, art pass 2 2026-11-21. Placeholder: quadcopter.glb (shared by every drone today).
# Catapult-launched fixed-wing: pod fuselage, high straight wing with dihedral, pusher prop behind the pod,
# single tail boom to a conventional tail, EO ball under the nose. ~3 m span, 2.7 m long. Front -Y, ground Z=0.
import math
kit_begin("MediumISR", "MI")
mat("Body", (0.17, 0.19, 0.19, 1))
loft("MI_Pod", [(-0.95, 0.03, 0.17, 0.23, 2), (-0.8, 0.1, 0.09, 0.3, 2.2), (-0.45, 0.125, 0.07, 0.33, 2.5),
                (0.25, 0.12, 0.08, 0.32, 2.5), (0.5, 0.06, 0.15, 0.27, 2)], "Body", n=14)
for side in (-1, 1):
    plate(f"MI_Wing{'RL'[side > 0]}", [(side * 0.1, -0.32, 0.335), (side * 1.5, -0.28, 0.39), (side * 1.5, -0.06, 0.39),
                                       (side * 0.1, -0.02, 0.335)], 0.035)
    box(f"MI_WingTip{'RL'[side > 0]}", (0.02, 0.2, 0.06), (side * 1.51, -0.17, 0.4), "Dark")
tube("MI_Boom", (0, 0.35, 0.29), (0, 1.75, 0.3), [(0, 0.03), (1, 0.022)], "Body", n=8)
plate("MI_Stab", [(-0.42, 1.55, 0.3), (0.42, 1.55, 0.3), (0.42, 1.75, 0.3), (-0.42, 1.75, 0.3)], 0.02)
plate("MI_Fin", [(0, 1.52, 0.31), (0, 1.66, 0.58), (0, 1.78, 0.58), (0, 1.78, 0.31)], 0.02)
pv = empty("MI_Prop", (0, 0.56, 0.21), rot=(math.pi / 2, 0, 0))
rotor("MI_Prop", pv, 2, 0.24, 0.045, root_r=0.03, thick=0.012, tip_chord=0.025)
cyl("MI_Spinner", 0.035, 0.07, (0, 0, 0), "Z", "Dark", pv, segs=10, radius2=0.012)
spin(pv, turns=2.0)
blob("MI_EOBall", (0, -0.55, 0.06), (0.055, 0.055, 0.055), "Dark", segs=10, rings=6)
cyl("MI_Lens", 0.022, 0.01, (0, -0.605, 0.06), "Y", "Glass", segs=8)
tube("MI_Whip", (0, -0.2, 0.32), (0, -0.1, 0.5), [(0, 0.005), (1, 0.003)], "Dark", n=4)
result = stats()
