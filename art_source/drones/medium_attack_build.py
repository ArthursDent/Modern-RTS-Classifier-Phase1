# Medium attack UAV (MA) build, art pass 2 2026-11-21. Placeholder: quadcopter.glb (shared by every drone today).
# Loitering munition: 1.65 m cylindrical body, two sets of X wings (fore and aft), seeker window in the nose,
# small pusher prop. Front -Y, ground Z=0 (lowest wing tips just clear it).
import math
kit_begin("MediumAttack", "MA")
mat("Body", (0.11, 0.12, 0.095, 1))
Z = 0.42
tube("MA_Body", (0, -0.82, Z), (0, 0.8, Z), [(0, 0.035), (0.06, 0.08), (0.16, 0.1), (0.85, 0.095), (1, 0.05)], "Body",
     n=12)
blob("MA_Seeker", (0, -0.815, Z), (0.032, 0.02, 0.032), "Glass", segs=10, rings=5)
for set_name, y, span, chord in (("Fwd", -0.22, 0.45, 0.2), ("Aft", 0.52, 0.38, 0.16)):
    for k in range(4):
        a = math.pi / 4 + k * math.pi / 2
        r = 0.08 + span / 2
        box(f"MA_{set_name}Wing{k}", (span, chord, 0.012), (math.cos(a) * r, y, Z + math.sin(a) * r), "Body",
            rot=(0, -a, 0))
box("MA_Hatch", (0.08, 0.3, 0.01), (0, -0.1, Z + 0.1), "Dark")
pv = empty("MA_Prop", (0, 0.83, Z), rot=(math.pi / 2, 0, 0))
rotor("MA_Prop", pv, 2, 0.14, 0.03, root_r=0.02, thick=0.008, tip_chord=0.018)
cyl("MA_Spinner", 0.025, 0.05, (0, 0, 0), "Z", "Dark", pv, segs=8, radius2=0.008)
spin(pv, turns=2.0)
result = stats()
