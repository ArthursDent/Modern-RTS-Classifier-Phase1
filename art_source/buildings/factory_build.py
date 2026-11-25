# Factory family build, art pass 2 2026-11-21. Set KIND before exec (after model_kit.py + building_kit.py):
#   vehicle_factory (VF, placeholder world/factory_visual.gd Kenney shell), artillery_factory (AF), munitions_foundry
#   (MF) -> world/building_details.gd `_factory` (sawtooth roof, two bays, chimney, hazard trim);
#   helo_factory (HF), air_factory (AR) -> `_factory` + `_landing_pad` (helipad / runway strip).
# Footprints and wall colours from campaign/production_data.gd. Front (+Y) = production bay side.
# The placeholder pads/runway sit at roof height (top + 0.12 above the body centre); here they are on the ground.
import math
SPEC = {"vehicle_factory": ("VehicleFactory", "VF", 32, 20, 10, "#8a7d5f"),
        "artillery_factory": ("ArtilleryFactory", "AF", 32, 20, 10, "#8a7d5f"),
        "munitions_foundry": ("MunitionsFoundry", "MF", 26, 20, 12, "#786750"),
        "helo_factory": ("HeloFactory", "HF", 34, 26, 10, "#76806a"),
        "air_factory": ("AirFactory", "AR", 38, 26, 10, "#6e7683")}
UNIT, P, SX, SY, H, WALL = SPEC[KIND]
kit_begin(UNIT, P)
building_mats(WALL)
mat("Roof", hexc("#5d5845"))
mat("Pad", hexc("#4a4d48"))
mat("Paint", hexc("#d8d2c0"))
mat("Earth", hexc("#5f5438"))
HANGAR = KIND in ("helo_factory", "air_factory")
top = shell(P, SX, SY, H, parapet=not HANGAR)

if HANGAR:
    # Arched hangar vault across the width, gable ends filled, big sliding doors on the front.
    prism_y(f"{P}_Vault", arch(0, SX / 2 + 0.4, H, 4.5, 12) + [(SX / 2 + 0.4, H - 0.2), (-SX / 2 - 0.4, H - 0.2)],
            -SY / 2 - 0.4, SY / 2 + 0.4, "Roof")
    for k in range(5):
        x = -SX / 2 + SX * (k + 0.5) / 5
        z = H + 4.5 * math.sin(math.acos(max(-1, min(1, x / (SX / 2 + 0.4)))))
        box(f"{P}_Skylight{k}", (1.2, SY * 0.8, 0.15), (x, 0, z + 0.05), "Glass")
    dw = SX * 0.7
    for k, x in enumerate((-dw / 4, dw / 4)):
        bay_door(P, x, SY, dw / 2 - 0.2, H * 0.75, ribs=0, tag=f"Door{k}", sill=False)
        for j in range(5):
            box(f"{P}_Door{k}Mullion{j}", (0.12, 0.12, H * 0.75), (x - dw / 4 + 0.6 + j * (dw / 2 - 1.2) / 4, SY / 2 + 0.36,
                                                                   H * 0.375 + 0.3), "Steel")
    box(f"{P}_DoorRail", (dw + 1.0, 0.5, 0.4), (0, SY / 2 + 0.25, H * 0.75 + 0.5), "Hazard")
else:
    # Sawtooth roof: four teeth across the width (ridges front-to-back), each with a glazed vertical face.
    tw = SX / 4
    for i in range(4):
        x0 = -SX / 2 + i * tw + 0.15
        x1 = x0 + tw - 0.3
        prism_y(f"{P}_Tooth{i}", [(x0, top), (x1, top), (x0, top + 2.4)], -SY / 2 + 0.5, SY / 2 - 0.5, "Roof")
        box(f"{P}_ToothGlass{i}", (0.12, SY - 1.4, 1.9), (x0 - 0.02, 0, top + 1.1), "Glass")
    for k, x in enumerate((-SX * 0.22, SX * 0.22)):
        bay_door(P, x, SY, SX * 0.34, H * 0.65, ribs=5, tag=f"Bay{k}")
    box(f"{P}_HazardBand", (SX * 0.5, 0.3, 0.5), (0, SY / 2 + 0.1, H - 0.4), "Hazard")
    windows(P, SX, SY, 3, H * 0.82, 2.0, 1.0, span=0.5, tag="W")
    # Chimney at the placeholder spot (x negated), on a plinth.
    cyl(f"{P}_Chimney", 0.9, 6.0, (SX / 2 - 3.0, -SY * 0.25, top + 3.0), "Z", "Dark", segs=12)
    cyl(f"{P}_ChimneyCap", 1.1, 0.4, (SX / 2 - 3.0, -SY * 0.25, top + 6.0), "Z", "Steel", segs=12)
side_windows(P, SX, SY, H * 0.45)
box(f"{P}_Door", (1.4, 0.4, 2.4), (SX * 0.44, SY / 2 + 0.1, 1.2), "Dark")
box(f"{P}_Apron", (SX * 0.85, 5.0, 0.1), (0, SY / 2 + 2.6, 0.05), "Pad")
for k, y in enumerate((-SY * 0.25, SY * 0.2)):   # plant units on the side wall (sawtooth/vault leave no flat roof)
    box(f"{P}_SideUnit{k}", (1.0, 2.2, 1.6), (SX / 2 + 0.8, y, 0.8), "Steel")
    box(f"{P}_SideGrille{k}", (0.1, 1.8, 1.0), (SX / 2 + 1.32, y, 0.9), "Dark")

if KIND == "artillery_factory":
    # Gantry crane straddling the right half of the roof, hook over the yard; a rack of gun tubes by the bays.
    for y in (-SY / 2 + 1, SY / 2 - 1):
        box(f"{P}_CraneRail{'NP'[y > 0]}", (SX * 0.5, 0.5, 0.5), (-SX * 0.25, y, top + 3.2), "Hazard")
        for x in (-SX * 0.03, -SX * 0.47):
            box(f"{P}_CraneLeg{'NP'[y > 0]}{'NP'[x > -SX * 0.25]}", (0.5, 0.5, 3.0), (x, y, top + 1.5), "Hazard")
    box(f"{P}_CraneBridge", (0.8, SY + 3.5, 0.8), (-SX * 0.3, 1.7, top + 3.7), "Hazard")
    box(f"{P}_CraneTrolley", (1.4, 1.4, 0.8), (-SX * 0.3, SY / 2 + 2.2, top + 3.0), "Dark")
    cyl(f"{P}_CraneCable", 0.05, top + 2.4, (-SX * 0.3, SY / 2 + 2.2, (top + 2.6) / 2 + 0.2), "Z", "Dark", segs=4)
    for k in range(3):
        cyl(f"{P}_GunTube{k}", 0.18, 6.0, (SX / 2 - 4.0, SY / 2 + 1.4 + k * 0.45, 0.45 + (k % 2) * 0.35), "X", "Dark",
            segs=8)
    for x in (SX / 2 - 6.2, SX / 2 - 1.8):
        box(f"{P}_Rack{'NP'[x > SX / 2 - 4]}", (0.3, 2.0, 1.0), (x, SY / 2 + 1.85, 0.5), "Steel")
elif KIND == "munitions_foundry":
    # Earth blast berms along both sides, lightning-rod masts, a second stack, hazard placards.
    for s in (-1, 1):
        prism_y(f"{P}_Berm{'NP'[s > 0]}", [(s * (SX / 2 + 0.3), 0), (s * (SX / 2 + 4.0), 0), (s * (SX / 2 + 0.3), H * 0.55)],
                -SY / 2 - 0.5, SY / 2 + 0.5, "Earth")
        for e in (-1, 1):
            cyl(f"{P}_Rod{'NP'[s > 0]}{'NP'[e > 0]}", 0.08, 5.0, (s * (SX / 2 - 0.3), e * (SY / 2 - 0.3), top + 2.5),
                "Z", "Steel", segs=6)
    cyl(f"{P}_Chimney2", 0.7, 5.0, (SX / 2 - 5.5, -SY * 0.25, top + 2.5), "Z", "Dark", segs=12)
    for k, x in enumerate((-SX * 0.22, SX * 0.22)):
        box(f"{P}_Placard{k}", (1.2, 0.1, 1.2), (x, SY / 2 + 0.45, H * 0.65 + 1.0), "Hazard", rot=(0, math.pi / 4, 0))
elif KIND == "vehicle_factory":
    # Lane markings on the apron and a rack of fuel drums by the side door.
    for k in range(4):
        cyl(f"{P}_Drum{k}", 0.35, 1.0, (SX * 0.44 - 1.8 + (k % 2) * 0.75, SY / 2 + 1.0 + (k // 2) * 0.75, 0.5), "Z", "Hazard",
            segs=8)
    for k in range(6):
        box(f"{P}_Lane{k}", (0.3, 2.5, 0.05), (-SX * 0.35 + k * SX * 0.14, SY / 2 + 2.6, 0.13), "Paint")
elif KIND == "helo_factory":
    # Helipad on the ground in front: dark disc, circled H (placeholder spot, which floats at roof height).
    cy = SY / 2 + 6.0
    cyl(f"{P}_Pad", 5.0, 0.12, (0, cy, 0.06), "Z", "Pad", segs=24)
    cyl(f"{P}_PadRing", 4.4, 0.04, (0, cy, 0.13), "Z", "Paint", segs=24)
    cyl(f"{P}_PadInner", 4.0, 0.06, (0, cy, 0.14), "Z", "Pad", segs=24)
    for x in (-1.4, 1.4):
        box(f"{P}_H{'NP'[x > 0]}", (0.6, 4.0, 0.06), (x, cy, 0.19), "Paint")
    box(f"{P}_HBar", (3.0, 0.6, 0.06), (0, cy, 0.19), "Paint")
    cyl(f"{P}_Windsock", 0.08, 5.0, (SX / 2 - 1.0, SY / 2 + 2.0, 2.5), "Z", "Steel", segs=6)
    cyl(f"{P}_Sock", 0.35, 1.6, (SX / 2 - 1.0, SY / 2 + 2.8, 4.7), "Y", "Hazard", segs=8, radius2=0.15)
else:  # air_factory
    # Runway strip beside the hangar (placeholder side +x game = Blender -X), dashed centreline, small tower.
    rx = -(SX / 2 + 6.0)
    box(f"{P}_Runway", (7.0, SY + 14.0, 0.12), (rx, 0, 0.06), "Pad")
    for k, y in enumerate(range(-int(SY / 2), int(SY / 2) + 1, 6)):
        box(f"{P}_Dash{k}", (0.5, 2.5, 0.05), (rx, y, 0.14), "Paint")
    for e in (-1, 1):
        for j in range(4):
            box(f"{P}_Thresh{'NP'[e > 0]}{j}", (0.5, 2.0, 0.05), (rx - 2.4 + j * 1.6, e * (SY / 2 + 5.5), 0.14), "Paint")
    tx, ty = SX * 0.08, -SY / 2 + 3.0     # control cab on the vault crown, toward the back
    box(f"{P}_Tower", (3.0, 3.0, 3.5), (tx, ty, H + 5.75), "Body")
    box(f"{P}_TowerCab", (3.6, 3.6, 1.6), (tx, ty, H + 8.3), "Glass")
    box(f"{P}_TowerRoof", (4.0, 4.0, 0.3), (tx, ty, H + 9.25), "Dark")
    cyl(f"{P}_TowerMast", 0.08, 3.0, (tx, ty, H + 10.9), "Z", "Steel", segs=6)
result = stats()
