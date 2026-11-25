# Mine family build, art pass 2 2026-11-21. Set KIND before exec (after model_kit.py + building_kit.py):
#   gold_mine (GM), iron_mine (IM), rare_earth_mine (RM). Placeholder: world/building_details.gd `_mine` on the
#   20x8x16 m body: A-frame headframe (two slanted legs, sheave wheel at ~21 m) over a dark shaft mouth at the front,
#   ore bin with a gold pile on the roof. Placeholder piles are gold for every mine; here the ore colour follows the
#   resource so the three read apart. Front (+Y) = bay side; placeholder x offsets negated.
import math
SPEC = {"gold_mine": ("GoldMine", "GM", "#74705f", "#e0b830"),
        "iron_mine": ("IronMine", "IM", "#6d6a68", "#4a2a1c"),
        "rare_earth_mine": ("RareEarthMine", "RM", "#6f6478", "#9b86b4")}
UNIT, P, WALL, ORE = SPEC[KIND]
kit_begin(UNIT, P)
building_mats(WALL)
mat("Frame", hexc("#2f2517"))
mat("Ore", hexc(ORE))
mat("Bin", hexc("#6b6a62"))
SX, SY, H = 20.0, 16.0, 8.0
top = shell(P, SX, SY, H)
# Headframe: A-frame legs in the X-Z plane plus a back brace, two sheave wheels at the crown.
hx, hy, hz = 3.0, -1.6, 21.4
for s in (-1, 1):
    tube(f"{P}_Leg{'NP'[s > 0]}", (hx + s * 3.4, hy, top), (hx + s * 0.6, hy, hz - 0.6), [(0, 0.45), (1, 0.35)], "Frame", n=4)
    tube(f"{P}_Brace{'NP'[s > 0]}", (hx + s * 2.6, hy - 4.2, top), (hx + s * 0.5, hy, hz - 1.5), [(0, 0.3), (1, 0.25)],
         "Frame", n=4)
for k, z in enumerate((top + 4.5, top + 9.0)):
    w = 3.4 - 2.8 * (z - top) / (hz - 0.6 - top)
    box(f"{P}_Strut{k}", (2 * w, 0.4, 0.4), (hx, hy, z), "Frame")
box(f"{P}_Crown", (2.4, 1.6, 0.7), (hx, hy, hz - 0.4), "Frame")
for s in (-1, 1):
    cyl(f"{P}_Sheave{'NP'[s > 0]}", 2.0, 0.4, (hx + s * 0.7, hy, hz + 0.6), "X", "Steel", segs=16)
    tube(f"{P}_Cable{'NP'[s > 0]}", (hx + s * 0.7, hy - 1.9, hz + 0.6), (hx + s * 0.7, -SY / 2 + 2.0, top + 2.0),
         [(0, 0.05), (1, 0.05)], "Dark", n=4)
box(f"{P}_HoistHouse", (5.0, 3.5, 3.0), (hx, -SY / 2 + 2.0, top + 1.5), "Body")
box(f"{P}_HoistRoof", (5.4, 3.9, 0.3), (hx, -SY / 2 + 2.0, top + 3.15), "Dark")
# Shaft mouth at the front with a timber frame, cart rails and an ore cart.
box(f"{P}_Shaft", (6.0, 0.4, 4.4), (hx, SY / 2 + 0.12, 2.5), "Dark")
for s in (-1, 1):
    box(f"{P}_Post{'NP'[s > 0]}", (0.5, 0.6, 4.9), (hx + s * 3.2, SY / 2 + 0.3, 2.45), "Frame")
    box(f"{P}_Rail{'NP'[s > 0]}", (0.12, 7.0, 0.15), (hx + s * 0.6, SY / 2 + 3.5, 0.1), "Steel")
box(f"{P}_Lintel", (7.0, 0.6, 0.6), (hx, SY / 2 + 0.3, 5.0), "Frame")
for k in range(6):
    box(f"{P}_Sleeper{k}", (1.8, 0.3, 0.08), (hx, SY / 2 + 0.8 + k * 1.2, 0.04), "Frame")
box(f"{P}_Cart", (1.4, 2.0, 1.0), (hx, SY / 2 + 4.5, 0.75), "Bin", taper=(0.9, 1.0))
blob(f"{P}_CartLoad", (hx, SY / 2 + 4.5, 1.25), (0.6, 0.9, 0.45), "Ore", segs=8, rings=5, zcut=0.0)
# Ore bin on the roof (placeholder spot) with its pile, fed by an inclined conveyor from the yard.
bx, by = -6.0, 1.6
frustum(f"{P}_Bin", [(bx + 2.5, by - 2.5), (bx + 2.5, by + 2.5), (bx - 2.5, by + 2.5), (bx - 2.5, by - 2.5)], top,
        top + 3.0, "Bin", top_scale=1.1)
blob(f"{P}_Pile", (bx, by, top + 3.0), (2.6, 2.6, 2.0), "Ore", segs=12, rings=6, zcut=0.0)
tube(f"{P}_Conveyor", (bx, SY / 2 + 8.0, 0.6), (bx, by + 2.8, top + 3.2), [(0, 0.5), (1, 0.5)], "Steel", n=4, squash=0.4,
     smooth=None)
for k, t in enumerate((0.3, 0.65)):
    y = SY / 2 + 8.0 + t * (by + 2.8 - SY / 2 - 8.0)
    z = 0.6 + t * (top + 3.2 - 0.6)
    tube(f"{P}_ConvLeg{k}", (bx, y, 0), (bx, y, z), [(0, 0.15), (1, 0.15)], "Frame", n=4)
blob(f"{P}_YardPile", (bx, SY / 2 + 8.5, 0), (2.2, 1.8, 1.2), "Ore", segs=10, rings=5, zcut=0.0)
side_windows(P, SX, SY, 4.0)
result = stats()
