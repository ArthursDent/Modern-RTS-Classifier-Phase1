# Barracks (BK) build, art pass 2 2026-11-21. Placeholder: world/building_details.gd `_barracks` on the 26x9x16 m
# body (production_data colour #7b8a63). Run after model_kit.py + building_kit.py. Front (+Y) = production bay side.
# Two-storey block: gable roof with the ridge front-to-back (as the placeholder prism), ridge cap, two window rows,
# door with canopy on posts and steps, sandbag wall, side windows, roof vents on the slopes, flagpole, AC units.
kit_begin("Barracks", "BK")
building_mats("#7b8a63")
mat("Roof", hexc("#4f5b3f"))
mat("Flag", hexc("#8f2b2b"))
mat("Sand", hexc("#8c7f5c"))
SX, SY, H = 26.0, 16.0, 9.0
shell("BK", SX, SY, H, parapet=False)
gable("BK_Roof", SX, SY, H, 3.2, "Roof")
box("BK_RidgeCap", (0.5, SY + 1.4, 0.3), (0, 0, H + 3.2), "Dark")
for s in (-1, 1):
    box(f"BK_Gutter{'NP'[s > 0]}", (0.25, SY + 1.2, 0.25), (s * (SX / 2 + 0.6), 0, H - 0.05), "Dark")
    for e in (-1, 1):
        box(f"BK_Downpipe{'NP'[s > 0]}{'NP'[e > 0]}", (0.18, 0.18, H), (s * (SX / 2 + 0.55), e * (SY / 2 + 0.3), H / 2), "Dark")
windows("BK", SX, SY, 5, 5.6, 2.0, 1.8)
windows("BK", SX, SY, 4, 2.3, 2.0, 1.6, span=0.9, tag="L")
windows("BK", SX, SY, 5, 5.6, 2.0, 1.8, face=-1, tag="B")
side_windows("BK", SX, SY, 5.4)
# Entrance: door, canopy on two posts, steps, sandbag blast wall either side.
box("BK_Door", (2.6, 0.4, 3.6), (0, SY / 2 + 0.1, 1.9), "Dark")
box("BK_Canopy", (5.2, 2.6, 0.4), (0, SY / 2 + 1.2, 4.2), "Roof")
for x in (-2.3, 2.3):
    cyl(f"BK_Post{'NP'[x > 0]}", 0.12, 4.0, (x, SY / 2 + 2.3, 2.0), "Z", "Steel", segs=8)
box("BK_Steps", (4.0, 1.2, 0.3), (0, SY / 2 + 0.8, 0.15), "Trim")
for x in (-1, 1):
    for k in range(3):
        box(f"BK_Sandbag{'NP'[x > 0]}{k}", (2.6, 0.7, 0.42), (x * 4.6, SY / 2 + 2.9, 0.21 + k * 0.4), "Sand")
# Roof vents on the slopes and an antenna, flagpole with flag (placeholder spot, x negated).
for x in (-6.5, 6.5):
    roof_vent("BK", (x, 0, H + 2.0), (2.3, 2.0, 1.0), tag=f"Vent{'NP'[x > 0]}")
cyl("BK_Antenna", 0.08, 4.0, (5.0, -4.0, H + 3.5), "Z", "Steel", segs=6)
cyl("BK_Flagpole", 0.12, 7.0, (-11.5, 6.5, H + 3.5), "Z", "Steel", segs=8)
box("BK_Flag", (2.2, 0.1, 1.3), (-12.6, 6.5, H + 6.3), "Flag")
for k, y in enumerate((-3.0, 3.0)):
    box(f"BK_AC{k}", (0.9, 1.6, 1.1), (SX / 2 + 0.75, y, 1.6), "Steel")
result = stats()
