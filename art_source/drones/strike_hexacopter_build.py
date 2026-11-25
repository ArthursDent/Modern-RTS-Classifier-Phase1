# Short-range strike hexacopter (SH) build, 2026-11-25, for the pending `short_range_drone` product.
# A heavy multirotor bomber (1.2 m motor span, six folding 2-blade props) that carries four finned bomblets on
# a drop rack under the belly, a thermal ball in front, skid gear and a GPS mast. Distinct from small_isr (0.8 m
# camera quad) and the fixed-wing UAS-team airframes. Front -Y, ground Z=0 on the skids.
# Run in a fresh file after model_kit.py.
import math
kit_begin("StrikeHexacopter", "SH")
mat("Body", (0.13, 0.14, 0.11, 1))        # olive-grey airframe
mat("Carbon", (0.02, 0.02, 0.022, 1))
mat("Bomb", (0.15, 0.16, 0.09, 1))        # olive munitions
mat("Band", (0.55, 0.45, 0.20, 1))        # pale nose bands, readable from above
ZB = 0.42                                  # body centre height
loft("SH_Hull", [(-0.20, 0.05, ZB - 0.05, ZB + 0.03), (-0.16, 0.13, ZB - 0.07, ZB + 0.06),
                 (0.10, 0.15, ZB - 0.07, ZB + 0.07), (0.20, 0.11, ZB - 0.06, ZB + 0.05),
                 (0.23, 0.06, ZB - 0.04, ZB + 0.03)], "Body", n=16)
box("SH_Battery", (0.15, 0.24, 0.07), (0, 0.03, ZB + 0.10), "Body")
box("SH_BatteryStrap", (0.17, 0.025, 0.08), (0, 0.03, ZB + 0.10), "Carbon")
tube("SH_GPSMast", (0, 0.13, ZB + 0.07), (0, 0.13, ZB + 0.25), [(0, 0.008), (1, 0.008)], "Carbon", n=6)
cyl("SH_GPSPuck", 0.045, 0.02, (0, 0.13, ZB + 0.26), "Z", "Body", segs=14)
for x in (-0.07, 0.07):
    tube(f"SH_RadioWhip{x}", (x, 0.18, ZB - 0.02), (x * 1.6, 0.30, ZB - 0.22), [(0, 0.006), (1, 0.004)], "Carbon", n=5)
# Thermal ball under the nose.
blob("SH_GimbalBall", (0, -0.20, ZB - 0.10), (0.05, 0.05, 0.05), "Body", segs=12, rings=8)
cyl("SH_GimbalLens", 0.022, 0.012, (0, -0.25, ZB - 0.10), "Y", "Glass", segs=10)
box("SH_GimbalYoke", (0.02, 0.03, 0.06), (0, -0.20, ZB - 0.05), "Carbon")
# Six arms with motors and folding props; two arms either side of the nose.
R = 0.60
for i in range(6):
    a = math.radians(-150 + 60 * i)               # arms at +-30 deg flank the nose; none over the camera
    dx, dy = math.sin(a), -math.cos(a)
    tip = (dx * R, dy * R, ZB + 0.04)
    tube(f"SH_Arm{i}", (dx * 0.12, dy * 0.12, ZB + 0.03), tip, [(0, 0.022), (1, 0.018)], "Carbon", n=8)
    box(f"SH_ArmFold{i}", (0.06, 0.06, 0.05), (dx * 0.2, dy * 0.2, ZB + 0.03), "Body", rot=(0, 0, a))
    cyl(f"SH_Motor{i + 1}", 0.04, 0.05, (tip[0], tip[1], ZB + 0.075), "Z", "Carbon", segs=12)
    pv = empty(f"SH_Rotor{i + 1}", (tip[0], tip[1], ZB + 0.11))
    rotor(f"SH_Rotor{i + 1}", pv, 2, 0.30, 0.055, root_r=0.03, thick=0.008, tip_chord=0.03, key="Carbon")
    spin(pv, turns=2.0 * (1 if i % 2 == 0 else -1))
# Skid gear: two splayed legs per side down to a skid tube.
for sx in (-1, 1):
    for y in (-0.14, 0.14):
        tube(f"SH_Leg{sx}{y}", (sx * 0.10, y, ZB - 0.06), (sx * 0.27, y * 1.25, 0.02), [(0, 0.012), (1, 0.012)],
             "Carbon", n=6)
    tube(f"SH_Skid{sx}", (sx * 0.27, -0.30, 0.018), (sx * 0.27, 0.30, 0.018), [(0, 0.016), (1, 0.016)], "Carbon",
         n=8)
# Drop rack with four bomblets (nose -Z, finned tail up, hanging from release hooks).
box("SH_Rack", (0.30, 0.20, 0.02), (0, 0, ZB - 0.10), "Carbon")
for k, (x, y) in enumerate(((-0.09, -0.06), (0.09, -0.06), (-0.09, 0.06), (0.09, 0.06))):
    box(f"SH_Hook{k}", (0.012, 0.012, 0.03), (x, y, ZB - 0.12), "Carbon")
    top, bottom = ZB - 0.135, ZB - 0.36  # Noses clear the ground (skids rest at Z=0).
    tube(f"SH_Bomb{k}", (x, y, bottom), (x, y, top - 0.05),
         [(0, 0.004), (0.2, 0.032), (0.45, 0.04), (0.8, 0.036), (1, 0.018)], "Bomb", n=10)
    tube(f"SH_BombBand{k}", (x, y, bottom + 0.055), (x, y, bottom + 0.075), [(0, 0.036), (1, 0.036)], "Band", n=10)
    tube(f"SH_BombTail{k}", (x, y, top - 0.05), (x, y, top), [(0, 0.012), (1, 0.012)], "Carbon", n=6)
    for f in range(4):
        b = math.pi / 4 + f * math.pi / 2
        box(f"SH_BombFin{k}_{f}", (0.003, 0.04, 0.045), (x + math.cos(b) * 0.022, y + math.sin(b) * 0.022, top - 0.03),
            "Carbon", rot=(0, 0, b + math.pi / 2))
result = stats()
