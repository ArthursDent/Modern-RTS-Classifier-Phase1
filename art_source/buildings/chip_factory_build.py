# Chip factory (CF) build, art pass 2 2026-11-21. Placeholder: world/building_details.gd `_chip_factory` on the
# 26x10x20 m body (#5d6f6a): two 6x2.2x7 roof air handlers set back, a pale-cyan band across the front, five windows,
# side windows, a glass entrance. Run after model_kit.py + building_kit.py. Front (+Y) = bay side.
# Cleanroom fab: air handlers with exhaust fans, glazed curtain-wall band, entrance canopy, bulk-gas tanks, scrubber.
kit_begin("ChipFactory", "CF")
building_mats("#5d6f6a")
mat("Band", hexc("#90b6bc"))
mat("Tank", hexc("#d9dcd8"))
SX, SY, H = 26.0, 20.0, 10.0
top = shell("CF", SX, SY, H)
for s in (-1, 1):
    x = s * SX * 0.25
    t = "NP"[s > 0]
    roof_vent("CF", (x, -SY * 0.12, top + 1.1), (6.0, 7.0, 2.2), tag=f"AHU{t}")
    for k in range(2):
        cyl(f"CF_Fan{t}{k}", 1.0, 0.5, (x + (k - 0.5) * 2.8, -SY * 0.12 - 2.4, top + 2.45), "Z", "Dark", segs=12)
    box(f"CF_Plenum{t}", (3.0, 1.2, 1.4), (x, -SY * 0.12 + 4.1, top + 0.7), "Steel")   # duct drop into the roof
# Front: glazed band (placeholder cyan strip), window row, glass entrance with canopy.
box("CF_Band", (SX * 0.85, 0.4, 0.5), (0, SY / 2 + 0.2, 7.0), "Band")
box("CF_Curtain", (SX * 0.85, 0.3, 1.6), (0, SY / 2 + 0.15, 8.2), "Glass")
for i in range(9):
    box(f"CF_Mullion{i}", (0.15, 0.4, 1.7), (-SX * 0.425 + i * SX * 0.85 / 8, SY / 2 + 0.3, 8.2), "Steel")
windows("CF", SX, SY, 5, 5.0, 2.3, 1.6)
box("CF_Entrance", (3.2, 0.4, 3.6), (0, SY / 2 + 0.3, 1.8), "Glass")
box("CF_EntranceFrame", (3.8, 0.5, 0.3), (0, SY / 2 + 0.3, 3.75), "Steel")
box("CF_Canopy", (6.0, 2.6, 0.3), (0, SY / 2 + 1.3, 4.1), "Band")
side_windows("CF", SX, SY, 5.0)
# Bulk gas yard on the left side: two vertical tanks on saddles, a scrubber stack on the roof back edge.
for k, y in enumerate((-7.8, 7.6)):   # clear of the side windows at y = 0, +/-4.8
    cyl(f"CF_GasTank{k}", 1.4, 6.0, (SX / 2 + 2.2, y, 3.6), "Z", "Tank", segs=14)
    cyl(f"CF_GasCap{k}", 1.4, 0.6, (SX / 2 + 2.2, y, 6.9), "Z", "Tank", segs=14, radius2=0.6)
    box(f"CF_GasLegs{k}", (2.2, 2.2, 0.6), (SX / 2 + 2.2, y, 0.3), "Steel")
cyl("CF_Scrubber", 0.9, 5.0, (-SX * 0.35, -SY / 2 + 2.0, top + 2.5), "Z", "Tank", segs=12)
cyl("CF_ScrubberStack", 0.35, 3.0, (-SX * 0.35, -SY / 2 + 2.0, top + 6.5), "Z", "Steel", segs=8)
result = stats()
