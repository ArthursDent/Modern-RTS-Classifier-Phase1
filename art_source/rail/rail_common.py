"""Shared railway dimensions and running-gear helpers (2026-11-25). Exec after model_kit.py, before a rail builder.

Convention for every rail asset: metres, track runs along Blender Y (front -Y = Godot +Z), and Z=0 is the TRACK
ORIGIN (subgrade under the ballast). Rolling stock is authored on that origin, so its wheels sit on the rail top at
RAIL_TOP: place a car at the track centreline point and it rides correctly. Standard gauge.
"""
import math

GAUGE = 1.435                    # Between rail inner faces.
RAIL_HEAD_W = 0.07
RAIL_X = GAUGE / 2 + RAIL_HEAD_W / 2   # Rail centreline offset (0.7525).
BALLAST_TOP = 0.30
SLEEPER_TOP = 0.38
RAIL_TOP = 0.54                  # Wheel tread contact height above the track origin.
WHEEL_R = 0.46
AXLE_Z = RAIL_TOP + WHEEL_R      # 1.00


def wheelset(prefix, index, y, parent, wheel_key="Dark", axle_key="Dark"):
    """A pivot `<prefix>_Axle<index>` at the axle centre (spins about its local X) with two wheels and an axle."""
    pv = empty(f"{prefix}_Axle{index}", (0, y, AXLE_Z), parent=parent)
    pv.empty_display_size = 0.5
    # 14-sided wheels: size the polygon so its FLATS (apothem) sit at the true radius, so a wheel never floats
    # above the rail (a vertex then dips about 1 cm into the rail head, hidden).
    fit = 1.0 / math.cos(math.pi / 14)
    for side in (-1, 1):
        cyl(f"{prefix}_Wheel{index}{'LR'[side > 0]}", WHEEL_R * fit, 0.13, (side * RAIL_X, 0, 0), "X", wheel_key, pv,
            segs=14)
        cyl(f"{prefix}_Flange{index}{'LR'[side > 0]}", (WHEEL_R + 0.03) * fit, 0.025, (side * (RAIL_X - 0.075), 0, 0),
            "X", wheel_key, pv, segs=14)
    cyl(f"{prefix}_AxleBar{index}", 0.08, 2 * RAIL_X, (0, 0, 0), "X", axle_key, pv, segs=8)
    return pv


def bogie(prefix, name, y, axles, spacing, parent, frame_key="Dark"):
    """A pivot `<prefix>_Bogie<name>` at the bogie centre on track height (yaws about Z for curves), side frames,
    a bolster and `axles` wheelsets `spacing` apart. Returns (pivot, [axle pivots]). Axle indices continue across
    bogies via the module counter."""
    pv = empty(f"{prefix}_Bogie{name}", (0, y, 0), parent=parent)
    pv.empty_display_size = 1.0
    length = spacing * (axles - 1) + 1.2
    for side in (-1, 1):
        box(f"{prefix}_SideFrame{name}{'LR'[side > 0]}", (0.16, length, 0.42), (side * (RAIL_X + 0.16), 0, AXLE_Z),
            frame_key, pv)
        for a in range(axles):
            ay = (a - (axles - 1) / 2) * spacing
            box(f"{prefix}_AxleBox{name}{a}{'LR'[side > 0]}", (0.22, 0.34, 0.30), (side * (RAIL_X + 0.24), ay, AXLE_Z),
                frame_key, pv)
            cyl(f"{prefix}_Spring{name}{a}{'LR'[side > 0]}", 0.07, 0.22, (side * (RAIL_X + 0.16), ay, AXLE_Z + 0.32),
                "Z", frame_key, pv, segs=8)
    box(f"{prefix}_Bolster{name}", (2 * RAIL_X + 0.5, 0.45, 0.30), (0, 0, AXLE_Z + 0.25), frame_key, pv)
    axle_pivots = []
    for a in range(axles):
        ay = (a - (axles - 1) / 2) * spacing
        index = KIT.setdefault("axle_count", 0)
        KIT["axle_count"] = index + 1
        axle_pivots.append(wheelset(prefix, index, ay, pv))
    return pv, axle_pivots


def coupler(prefix, end, y, z, parent, key="Dark"):
    """Knuckle coupler at a car end (end -1 = front/-Y, +1 = rear); the coupling face is at y."""
    box(f"{prefix}_CouplerShank{end}", (0.22, 0.55, 0.2), (0, y - end * 0.3, z), key, parent)
    box(f"{prefix}_CouplerHead{end}", (0.36, 0.18, 0.3), (0, y - end * 0.09, z), key, parent)  # Outer face on y.
