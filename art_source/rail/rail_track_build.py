"""Railway track kit (RW), 2026-11-25. Fresh file; exec model_kit.py, rail_common.py, then this.

Two 5 m modules along Y (y -2.5..2.5), origin at the track origin (subgrade), standard gauge:
  RW_Straight_Root  ballast shoulder, 8 concrete sleepers (0.625 m pitch), two rails (top at RAIL_TOP).
  RW_Broken_Root    the same section after a strike: rails severed and bent up, sleepers displaced and burnt,
                    scorched ballast with a shallow crater and debris (for damaged track / derailment).
Free-routed curves are drawn by chaining 5 m modules along the route (each yawed to its chord); at the game's
gentle rail curvature the chord gap at the outer rail is a few millimetres.
"""
import math, random
rng = random.Random(2511)
kit_begin('RailTrack', 'RW')
for key, color in {'Ballast': (.20, .19, .17, 1), 'Sleeper': (.32, .31, .29, 1), 'Rust': (.16, .085, .045, 1),
                   'Steel': (.42, .42, .41, 1), 'Soot': (.03, .028, .025, 1), 'Dirt': (.13, .10, .07, 1)}.items():
    mat(key, color)
L = 5.0


def ballast(name, parent, y0=-L / 2, y1=L / 2):
    # Trapezoid shoulder: 4.2 m at the base, 3.0 m on top, BALLAST_TOP high.
    w0, w1 = 2.1, 1.5
    v = [(-w0, y0, 0), (w0, y0, 0), (w1, y0, BALLAST_TOP), (-w1, y0, BALLAST_TOP),
         (-w0, y1, 0), (w0, y1, 0), (w1, y1, BALLAST_TOP), (-w1, y1, BALLAST_TOP)]
    f = [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
    return poly(name, v, f, 'Ballast', parent)


def rail(name, x, y0, y1, parent, rot=(0, 0, 0), pivot=None):
    """Flat-bottom rail profile as three boxes (foot, web, head) from y0 to y1."""
    length, cy = y1 - y0, (y0 + y1) / 2
    zf = SLEEPER_TOP
    parts = [box(f'{name}Foot', (0.14, length, 0.02), (x, cy, zf + 0.01), 'Rust', parent, rot=rot),
             box(f'{name}Web', (0.02, length, 0.10), (x, cy, zf + 0.07), 'Rust', parent, rot=rot),
             box(f'{name}Head', (RAIL_HEAD_W, length, 0.04), (x, cy, RAIL_TOP - 0.02), 'Steel', parent, rot=rot)]
    return parts


straight = empty('RW_Straight_Root', (0, 0, 0))
ballast('RW_SBallast', straight)
for k in range(8):
    y = -L / 2 + 0.3125 + k * 0.625
    box(f'RW_SSleeper{k}', (2.6, 0.24, 0.16), (0, y, SLEEPER_TOP - 0.08), 'Sleeper', straight)
for side in (-1, 1):
    rail(f'RW_SRail{"LR"[side > 0]}', side * RAIL_X, -L / 2, L / 2, straight)

broken = empty('RW_Broken_Root', (8, 0, 0))
ballast('RW_BBallast', broken)
# Scorch and crater: dark irregular disc on the ballast top, a dirt rim, a dip where the charge went in.
n = 12
outline = [(math.cos(2 * math.pi * k / n) * 1.55 * rng.uniform(.75, 1.0),
            0.3 + math.sin(2 * math.pi * k / n) * 1.9 * rng.uniform(.75, 1.0)) for k in range(n)]
poly('RW_BScorch', [(x, y, BALLAST_TOP + .005) for x, y in outline], [tuple(range(n))], 'Soot', broken)
blob('RW_BCraterRim', (0.2, 0.3, BALLAST_TOP - .05), (1.0, 1.15, 0.16), 'Dirt', broken, segs=12, rings=5, zcut=0)
for k in range(8):
    y = -L / 2 + 0.3125 + k * 0.625
    if k == 4:
        continue                                            # Blown out.
    shift = (rng.uniform(-.15, .15), rng.uniform(-.06, .06), 0) if 2 <= k <= 5 else (0, 0, 0)
    key = 'Soot' if k in (3, 5) else 'Sleeper'
    box(f'RW_BSleeper{k}', (2.6, 0.24, 0.16), (shift[0], y + shift[1], SLEEPER_TOP - 0.08), key, broken,
        rot=(0, 0, rng.uniform(-.18, .18) if 2 <= k <= 5 else 0))
# Rails: intact ends, then severed with the torn ends bent up and out.
for side in (-1, 1):
    x = side * RAIL_X
    rail(f'RW_BRailA{"LR"[side > 0]}', x, -L / 2, -0.25, broken)
    rail(f'RW_BRailB{"LR"[side > 0]}', x, 0.85, L / 2, broken)
    # Bent stubs: short rail pieces tilted upward from each cut.
    for end, y0, tilt in ((0, -0.25, 0.55), (1, 0.85, -0.65)):
        stub_len = 0.9
        cy = y0 + (stub_len / 2 if end == 0 else -stub_len / 2) * math.cos(abs(tilt))
        dz = stub_len / 2 * math.sin(abs(tilt))
        box(f'RW_BStub{end}{"LR"[side > 0]}', (0.07, stub_len, 0.16), (x + side * 0.12 * end, cy, RAIL_TOP - 0.08 + dz),
            'Rust', broken, rot=(tilt, 0, side * 0.25))
for k in range(9):
    rock_y = rng.uniform(-1.4, 1.9)
    box(f'RW_BDebris{k}', (rng.uniform(.12, .3), rng.uniform(.1, .25), rng.uniform(.06, .14)),
        (rng.uniform(-1.8, 1.8), rock_y, BALLAST_TOP + .04), rng.choice(('Sleeper', 'Soot', 'Ballast')), broken,
        rot=(rng.uniform(-.4, .4), rng.uniform(-.4, .4), rng.uniform(0, 3)))
result = stats()
