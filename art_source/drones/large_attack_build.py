# Large attack UAV (LA) build, art pass 2 2026-11-21. Placeholder: quadcopter.glb (shared by every drone today).
# Armed MALE UAV: 6.7 m fuselage, 12 m wing, twin tail booms with an inverted-V tail, pusher prop between the booms,
# four small guided munitions on underwing pylons, EO ball, tricycle gear. Front -Y, ground Z=0.
import math
kit_begin("LargeAttack", "LA")
mat("Body", (0.2, 0.21, 0.22, 1))
loft("LA_Fuselage", [(-3.05, 0.1, 1.05, 1.28, 2), (-2.6, 0.4, 0.82, 1.56, 2.3), (-1.5, 0.45, 0.8, 1.62, 2.5),
                     (0.8, 0.4, 0.9, 1.56, 2.5), (1.65, 0.2, 1.05, 1.4, 2)], "Body", n=16)
for side in (-1, 1):
    s = "RL"[side > 0]
    plate(f"LA_Wing{s}", [(side * 0.3, -1.0, 1.56), (side * 6.0, -0.6, 1.7), (side * 6.0, -0.15, 1.7),
                          (side * 0.3, 0.2, 1.56)], 0.11)
    tube(f"LA_Boom{s}", (side * 1.6, -0.85, 1.5), (side * 1.6, 3.7, 1.5), [(0, 0.06), (0.15, 0.09), (1, 0.06)], "Body",
         n=8)
    plate(f"LA_Tail{s}", [(side * 1.6, 3.0, 1.5), (side * 2.35, 3.3, 0.85), (side * 2.35, 3.75, 0.85),
                          (side * 1.6, 3.75, 1.5)], 0.05)
    for k, x in enumerate((2.3, 3.5)):
        box(f"LA_Pylon{s}{k}", (0.06, 0.4, 0.18), (side * x, -0.35, 1.44), "Body")
        tube(f"LA_Munition{s}{k}", (side * x, -1.05, 1.26), (side * x, 0.35, 1.26),
             [(0, 0.01), (0.12, 0.065), (0.85, 0.065), (1, 0.04)], "Dark", n=8)
        for f in range(4):
            a = math.pi / 4 + f * math.pi / 2
            box(f"LA_MunFin{s}{k}{f}", (0.09, 0.12, 0.01),
                (side * x + math.cos(a) * 0.09, 0.28, 1.26 + math.sin(a) * 0.09), "Dark", rot=(0, -a, 0))
    tube(f"LA_MainLeg{s}", (side * 0.35, -0.2, 0.92), (side * 1.0, -0.2, 0.24), [(0, 0.05), (1, 0.04)], "Dark", n=6)
    cyl(f"LA_MainWheel{s}", 0.23, 0.13, (side * 1.05, -0.2, 0.23), "X", "Track", segs=12)
pv = empty("LA_Prop", (0, 1.75, 1.22), rot=(math.pi / 2, 0, 0))
rotor("LA_Prop", pv, 2, 0.8, 0.14, root_r=0.09, thick=0.035, tip_chord=0.07)
cyl("LA_Spinner", 0.11, 0.22, (0, 0, 0), "Z", "Dark", pv, segs=10, radius2=0.03)
spin(pv, turns=2.0)
blob("LA_EOBall", (0, -2.3, 0.66), (0.2, 0.2, 0.2), "Dark", segs=12, rings=7)
cyl("LA_Lens", 0.07, 0.03, (0, -2.49, 0.62), "Y", "Glass", segs=10)
tube("LA_NoseLeg", (0, -2.5, 0.88), (0, -2.5, 0.2), [(0, 0.04), (1, 0.035)], "Dark", n=6)
cyl("LA_NoseWheel", 0.18, 0.09, (0, -2.5, 0.18), "X", "Track", segs=12)
tube("LA_Whip", (0, -1.2, 1.6), (0, -1.05, 1.95), [(0, 0.02), (1, 0.01)], "Dark", n=4)
result = stats()
