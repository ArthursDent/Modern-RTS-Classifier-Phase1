"""Write the project 1 rear-hub map edit (2026-11-27) into the planning sources.

Each side gets a logistics hub 3.5 km in a straight line from both of its forward sites, on a new 2 km strip
added to its rear edge. Roads run from the hub to each forward site in a V, with a rail corridor beside each arm;
at least half of each new strip is woods. Blue's strip is drawn and mirrored about the map's middle for Red.
Run, then `python tools/build_two_site_map.py` to repackage shared/two_site_map.json.
"""
import json
import math
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SITES = {"blue": [(0, 0), (0, 3500)], "red": [(2830, 0), (2830, 3500)]}
MIRROR_X = 2830  # x' = MIRROR_X - x maps Blue's side onto Red's.
STRIP = 2000  # Metres added to each side.
OLD_X = (-1585, 4415)
Y = (-1250, 4750)
BUILD_HALF = 300  # Half of the 600 m build clearings, the hub's too.
ROAD_CLEAR = 25  # Woods-free half width round a road arm.
RAIL_OFFSET = 60  # Rail corridor centre, towards the inside of the V.
RAIL_CLEAR = 20
EXPORT_CLEAR = 40  # Round the existing Export Hub links that run to the map edge.
DRIVE_M = 3500
# The old base deposit set round each hub (playtest 2026-11-28 #3), metres from the hub centre, Blue's side. The hub's
# starting gold, iron and oil well are one each of the set. Gold and oil keep Blue South's old offsets; the rare earth
# outcrops move north and south of the hub, because the old ones lay farther back than a hub's 550 m rear.
HUB_GOLD = [(367, -429), (-133, -138)]
HUB_OIL = [(-189, -679), (48, -544), (184, -629), (-155, 675), (-265, 818)]
HUB_RARE_EARTH = [(-200, -1100), (-200, 1100)]  # Entrances on the east face (Blue) of a 250 m square outcrop.


def hub(side):
    (ax, ay), (bx, by) = SITES[side]
    mid = ((ax + bx) / 2, (ay + by) / 2)
    back = math.sqrt(DRIVE_M ** 2 - (by - ay) ** 2 / 4)
    return (round(mid[0] - back if side == "blue" else mid[0] + back), mid[1])


def leave_square(a, b, centre, half):
    """Fraction along a->b where the segment leaves the square round `centre` (a inside)."""
    lo, hi = 0.0, 1.0
    for _ in range(60):
        t = (lo + hi) / 2
        p = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
        if abs(p[0] - centre[0]) <= half and abs(p[1] - centre[1]) <= half:
            lo = t
        else:
            hi = t
    return hi


def arm(h, site):
    t0 = leave_square(h, site, h, BUILD_HALF)
    t1 = 1.0 - leave_square(site, h, site, BUILD_HALF)
    lerp = lambda t: [round(h[0] + (site[0] - h[0]) * t, 1), round(h[1] + (site[1] - h[1]) * t, 1)]
    return [lerp(t0), lerp(t1)]


def offset(line, toward_y):
    (ax, ay), (bx, by) = line
    length = math.hypot(bx - ax, by - ay)
    nx, ny = -(by - ay) / length, (bx - ax) / length
    if (ny > 0) != (toward_y > ay):
        nx, ny = -nx, -ny
    return [[round(ax + nx * RAIL_OFFSET, 1), round(ay + ny * RAIL_OFFSET, 1)],
            [round(bx + nx * RAIL_OFFSET, 1), round(by + ny * RAIL_OFFSET, 1)]]


def blue_woods(seed=20261127):
    rng = random.Random(seed)
    cell = 400
    x0, x1 = OLD_X[0] - STRIP, OLD_X[0]
    woods = []
    for row in range(int((Y[1] - Y[0]) / cell)):
        for col in range(int(STRIP / cell)):
            if rng.random() < 0.3:
                continue  # A glade.
            cx = x0 + (col + 0.5) * cell + rng.uniform(-60, 60)
            cy = Y[0] + (row + 0.5) * cell + rng.uniform(-60, 60)
            base = rng.uniform(230, 290)
            outline = []
            for i in range(14):
                angle = math.tau * i / 14
                r = base * rng.uniform(0.75, 1.15)
                outline.append([round(min(max(cx + math.cos(angle) * r, x0), x1), 1),
                                round(min(max(cy + math.sin(angle) * r, Y[0]), Y[1]), 1)])
            woods.append(outline)
    return woods


def inside(p, polygon):
    x, y = p
    hit = False
    for i in range(len(polygon)):
        (ax, ay), (bx, by) = polygon[i], polygon[i - 1]
        if (ay > y) != (by > y) and x < ax + (bx - ax) * (y - ay) / (by - ay):
            hit = not hit
    return hit


def segment_distance(p, a, b):
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dy) / (dx * dx + dy * dy)))
    return math.hypot(p[0] - a[0] - dx * t, p[1] - a[1] - dy * t)


def cleared(p, edit, side):
    h = next(x for x in edit["hubs"] if x["side"] == side)
    if abs(p[0] - h["center"][0]) <= BUILD_HALF and abs(p[1] - h["center"][1]) <= BUILD_HALF:
        return True
    return any(segment_distance(p, *c["line_m"]) <= c["clear_m"] for c in edit["clear_lines"] if c["side"] == side)


def coverage(edit, side):
    x0 = OLD_X[0] - STRIP if side == "blue" else OLD_X[1]
    woods, total = 0, 0
    shapes = [w for w in edit["woods_m"] if (w[0][0] < OLD_X[0] + 1) == (side == "blue")]
    for i in range(80):
        for j in range(240):
            p = (x0 + (i + 0.5) * STRIP / 80, Y[0] + (j + 0.5) * (Y[1] - Y[0]) / 240)
            if cleared(p, edit, side):
                continue
            total += 1
            woods += any(inside(p, w) for w in shapes)
    return woods / total


def hub_resources(side, h):
    def place(dx, dy):
        x = hub("blue")[0] + dx
        return [x if side == "blue" else MIRROR_X - x, h[1] + dy]

    result = []
    for kind, short, offsets in (("gold", "GOLD", HUB_GOLD), ("oil", "OIL", HUB_OIL), ("rare_earth", "REE", HUB_RARE_EARTH)):
        for number, (dx, dy) in enumerate(offsets, 1):
            node = {"id": "%s_hub:%s-%d" % (side, short, number), "side": side, "kind": kind, "position_m": place(dx, dy)}
            if kind == "rare_earth":
                west, east = sorted((place(dx - 255, dy)[0], place(dx - 5, dy)[0]))
                node["proposed_mountain_extent_m"] = [west, h[1] + dy - 125, east, h[1] + dy + 125]
                node["open_approach_m"] = place(dx + 15, dy)
            result.append(node)
    return result


def build():
    edit = {"source": "Project 1 rear hubs (user, 2026-11-27); tools/build_two_site_hubs.py",
            "hubs": [], "resources": [], "roads_m": [], "rail_corridors_m": [], "clear_lines": [], "woods_m": []}
    for side in ("blue", "red"):
        h = hub(side)
        edit["hubs"].append({"id": side + "_hub", "side": side, "center": list(h), "clearing_side": BUILD_HALF * 2})
        edit["resources"] += hub_resources(side, h)
        for site, name in zip(SITES[side], ("north", "south")):
            road = arm(h, site)
            rail = offset(road, h[1])
            edit["roads_m"].append({"side": side, "site": side + "_" + name, "line_m": road})
            edit["rail_corridors_m"].append({"side": side, "site": side + "_" + name, "line_m": rail})
            edit["clear_lines"].append({"side": side, "line_m": road, "clear_m": ROAD_CLEAR})
            edit["clear_lines"].append({"side": side, "line_m": rail, "clear_m": RAIL_CLEAR})
            # The Export Hub link (track and its road 16 m south) runs level with the site to the new edge.
            edge = OLD_X[0] - STRIP if side == "blue" else OLD_X[1] + STRIP
            edit["clear_lines"].append({"side": side, "line_m": [[edge, site[1] + 8], [OLD_X[0] if side == "blue" else OLD_X[1], site[1] + 8]], "clear_m": EXPORT_CLEAR})
    blue = blue_woods()
    edit["woods_m"] = blue + [[[round(MIRROR_X - x, 1), y] for x, y in reversed(w)] for w in blue]
    return edit


if __name__ == "__main__":
    edit = build()
    for side in ("blue", "red"):
        print(side, "woods cover %.1f%% of the new strip outside roads, rail and hub" % (100 * coverage(edit, side)))
    path = ROOT / "planning" / "two-site-placement-draft.json"
    placement = json.loads(path.read_text(encoding="utf-8"))
    placement["map_edit_20261127"] = edit
    path.write_text(json.dumps(placement, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    path = ROOT / "planning" / "two-site-layout.json"
    layout = json.loads(path.read_text(encoding="utf-8"))
    layout["bounds"] = {"x_min": OLD_X[0] - STRIP, "x_max": OLD_X[1] + STRIP, "y_min": Y[0], "y_max": Y[1]}
    path.write_text(json.dumps(layout, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
