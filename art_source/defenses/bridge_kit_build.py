# Military bridge kit (BG), 2026-11-26: a 5 m deck module and a bank-end ramp. Length runs along X (Godot X),
# width along Y, ground Z=0, deck top 0.65 m. Girders and piles carry on below ground so a deck held level over a
# dipping bed or bank shows structure instead of a gap. Run after model_kit.py in a fresh file, with MODULE set to
# "deck" or "ramp" (one module per file: bridge_deck.blend, bridge_ramp.blend).
DECK = 0.65
LOW = 0.07  # Ramp foot.


def run(unit, prefix, height):
    """height(x) -> deck-top height at x. Builds one module into its own collection."""
    kit_begin(unit, prefix)
    mat("Plate", (0.23, 0.24, 0.17, 1))
    mat("Steel", (0.13, 0.135, 0.125, 1))
    mat("Kerb", (0.36, 0.34, 0.20, 1))
    x0, x1 = -2.52, 2.52  # 2 cm over length so chained modules never show a slit.

    def beam(name, y, width, top, thick, key, a=x0, b=x1):
        """Box following the deck slope: `top` is its upper face relative to the deck."""
        za, zb = height(a) + top, height(b) + top
        verts = [(x, y + s * width / 2, z + d) for x, z in ((a, za), (b, zb)) for s in (-1, 1) for d in (-thick, 0)]
        poly(name, verts, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (1, 5, 7, 3), (0, 2, 6, 4)], key)

    n = unit
    for side in (-1, 1):
        s = "LR"[side > 0]
        beam(f"{n}_Tread{s}", side * 1.1, 1.5, 0.0, 0.14, "Plate")
        beam(f"{n}_Kerb{s}", side * 2.0, 0.2, 0.28, 0.34, "Kerb")
        beam(f"{n}_Girder{s}", side * 1.75, 0.16, -0.14, 0.55, "Steel")
        beam(f"{n}_Inner{s}", side * 0.45, 0.14, -0.14, 0.4, "Steel")
        for j in range(8):
            x = -2.19 + j * 0.625
            beam(f"{n}_Grip{s}{j}", side * 1.1, 1.36, 0.035, 0.035, "Steel", x - 0.06, x + 0.06)
    beam(f"{n}_Centre", 0.0, 0.7, -0.07, 0.08, "Steel")
    for k, x in enumerate((-1.7, 0.0, 1.7)):
        beam(f"{n}_Bearer{k}", 0.0, 3.6, -0.3, 0.22, "Steel", x - 0.1, x + 0.1)
    # One trestle per module: two piles and a cap, reaching well below ground.
    top = height(0.0) - 0.5
    for side in (-1, 1):
        box(f"{n}_Pile{'LR'[side > 0]}", (0.24, 0.24, top + 3.0), (0, side * 1.55, (top - 3.0) / 2), "Steel")


if MODULE == "deck":
    run("BridgeDeck", "BG", lambda x: DECK)
else:  # Falls toward +X, the bank.
    run("BridgeRamp", "BQ", lambda x: DECK + (LOW - DECK) * (x + 2.52) / 5.04)
result = stats()
