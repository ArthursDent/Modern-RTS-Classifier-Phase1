# Towed howitzer build (light HW / heavy HH), art pass 2026-11-21. Set HEAVY before exec. Placeholder:
# world/vehicle_models.gd `_howitzer`. The whole gun yaws in game, so no turret: the barrel tilts on the
# `<P>_Elevation` trunnion (placeholder 22 deg up) and recoils on `<P>_Barrel`. Godot (x, y, z) == Blender (-x, z, y).
# Placeholder trail legs angle inward (rotation sign); here they splay outward to the placeholder's spade spots.
import math
P_ = "HH" if HEAVY else "HW"
UNIT = "HeavyHowitzer" if HEAVY else "Howitzer"
kit_begin(UNIT, P_)
k = 1.15 if HEAVY else 1.0                      # carriage / shield scale
L = 6.2 if HEAVY else 4.4                       # barrel length
R = 0.2 if HEAVY else 0.15                      # barrel radius
hull = empty(f"{P_}_Hull", (0, 0, 0))
elev = empty(f"{P_}_Elevation", (0, -0.4, 1.6), parent=hull, rot=(-math.radians(22), 0, 0))
barrel = empty(f"{P_}_Barrel", (0, -0.9, 0), parent=elev)
empty(f"{P_}_Muzzle", (0, -(L + 0.15), 0), parent=barrel)

# Carriage, axle, wheels.
frustum(f"{P_}_Carriage", [(1.0 * k, -1.1), (1.0 * k, 1.4), (-1.0 * k, 1.4), (-1.0 * k, -1.1)], 0.65, 1.15,
        "Body", hull, top_scale=0.85)
cyl(f"{P_}_Axle", 0.1, 2.9 * k + (0.85 if HEAVY else 0), (0, 0.3, 0.65), "X", "Dark", hull, segs=8)
for side in (-1, 1):
    s = "LR"[side > 0]
    cyl(f"{P_}_Tyre{s}", 0.65, 0.38, (side * 1.4 * k, 0.3, 0.65), "X", "Track", hull, segs=16)
    if HEAVY:   # twin tyres on the heavy gun
        cyl(f"{P_}_Tyre2{s}", 0.65, 0.38, (side * (1.4 * k + 0.42), 0.3, 0.65), "X", "Track", hull, segs=16)
    cyl(f"{P_}_Hub{s}", 0.3, 0.08, (side * (1.4 * k + (0.62 if HEAVY else 0.2)), 0.3, 0.65), "X", "Dark", hull, segs=8)
    # Split trail: tapered box from the carriage hinge to the spade, splayed outward.
    hx, hy = side * 0.45, 1.3
    sx, sy = side * (1.9 if HEAVY else 1.6), (5.5 if HEAVY else 4.7)
    ln = math.hypot(sx - hx, sy - hy)
    ang = math.atan2(sx - hx, sy - hy)
    box(f"{P_}_Trail{s}", (0.34 * k, ln, 0.3 * k), ((hx + sx) / 2, (hy + sy) / 2, 0.55), "Body", hull,
        rot=(-0.1, 0, -ang), taper=(0.75, 0.7))
    box(f"{P_}_Spade{s}", (0.65, 0.22, 0.55), (sx, sy + 0.05, 0.3), "Dark", hull, rot=(0, 0, -ang))
# Shield: lower apron plus two raked side panels leaving a slot for the barrel.
ty = -0.7
box(f"{P_}_ShieldLow", (2.6 * k, 0.1, 0.45), (0, ty, 1.3), "Body", hull, rot=(0.12, 0, 0))
for side in (-1, 1):
    box(f"{P_}_Shield{'LR'[side > 0]}", (1.0 * k, 0.1, 1.15), (side * (0.3 + 0.5 * k), ty + 0.06, 2.05), "Body",
        hull, rot=(0.12, 0, 0))
box(f"{P_}_ShieldTop", (0.7, 0.1, 0.3), (0, ty + 0.11, 2.5), "Body", hull, rot=(0.12, 0, 0))

# Cradle with recoil cylinders (tilts with elevation).
box(f"{P_}_Cradle", (0.7 * k, 1.9 * k, 0.55 * k), (0, 0.25, 0), "Body", elev)
for side in (-1, 1):
    cyl(f"{P_}_Recoil{'LR'[side > 0]}", 0.1 * k, 1.8 * k, (side * 0.2 * k, -0.1, 0.36 * k), "Y", "Dark", elev, segs=8)
box(f"{P_}_Breech", (0.5 * k, 0.6, 0.5 * k), (0, 1.35, 0), "Dark", elev)

# Barrel with a double-baffle muzzle brake.
cyl(f"{P_}_Tube", R, L, (0, -L / 2, 0), "Y", "Dark", barrel, segs=12)
cyl(f"{P_}_TubeRoot", R * 1.45, 2.4, (0, 0.2, 0), "Y", "Dark", barrel, segs=12)
box(f"{P_}_Brake", (R * 3.0, 0.5, R * 2.2), (0, -(L - 0.2), 0), "Dark", barrel)
result = stats()
