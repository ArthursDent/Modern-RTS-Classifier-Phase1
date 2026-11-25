# UAV factory (UF) build, art pass 2 2026-11-21. Placeholder: world/building_details.gd `_uav` on the 20x7x14 m body
# (#5f7f8a): radome, mast with crossbar, pale roof launch pad at the front, hangar door with ribs, windows, vent.
# Run after model_kit.py + building_kit.py. Front (+Y) = bay side; placeholder x offsets negated.
import math
from mathutils import Euler
kit_begin("UAVFactory", "UF")
building_mats("#5f7f8a")
mat("Radome", hexc("#dfe6e8"))
mat("Deck", hexc("#c9d3d6"))
mat("Paint", hexc("#d8d2c0"))
SX, SY, H = 20.0, 14.0, 7.0
top = shell("UF", SX, SY, H)
# Radome on a drum (placeholder spot: game x -0.2*SX -> Blender +4).
cyl("UF_RadomeDrum", 2.6, 1.2, (4.0, -1.4, top + 0.6), "Z", "Steel", segs=16)
blob("UF_Radome", (4.0, -1.4, top + 1.2), (3.0, 3.0, 3.0), "Radome", segs=18, rings=10, zcut=0.0)
# Mast with crossbar antennas (game x +0.3*SX -> Blender -6).
tube("UF_Mast", (-6.0, -2.8, top), (-6.0, -2.8, top + 9.0), [(0, 0.22), (1, 0.12)], "Steel", n=6)
for k, z in enumerate((top + 7.5, top + 5.8)):
    box(f"UF_Crossbar{k}", (3.0 - k, 0.15, 0.15), (-6.0, -2.8, z), "Steel")
for x in (-7.3, -4.7):
    box(f"UF_Panel{'NP'[x > -6]}", (0.15, 0.6, 1.2), (x, -2.8, top + 7.5), "Dark")
for e in range(3):
    a = 2 * math.pi * e / 3
    tube(f"UF_Guy{e}", (-6.0, -2.8, top + 6.0), (-6.0 + 3.0 * math.cos(a), -2.8 + 2.4 * math.sin(a), top),
         [(0, 0.03), (1, 0.03)], "Dark", n=4)
# Roof launch deck at the front (placeholder pad) with a catapult rail and markings.
box("UF_Deck", (SX * 0.55, SY * 0.35, 0.12), (0, SY * 0.28, top + 0.26), "Deck")   # clear of the roof membrane (top + 0.16)
box("UF_Catapult", (0.6, SY * 0.3, 0.5), (-2.5, SY * 0.28, top + 0.6), "Dark", rot=(-0.12, 0, 0))
box("UF_CatapultCarriage", (1.2, 0.8, 0.3), (-2.5, SY * 0.17, top + 0.75), "Steel")
for x in (1.5, 4.0):
    box(f"UF_Mark{'NP'[x > 2.5]}", (1.6, 0.25, 0.04), (x, SY * 0.28, top + 0.34), "Paint", rot=(0, 0, 0.785))
    box(f"UF_MarkX{'NP'[x > 2.5]}", (1.6, 0.25, 0.04), (x, SY * 0.28, top + 0.34), "Paint", rot=(0, 0, -0.785))
# Hangar door with ribs, framed approach light, windows, side windows, vent, satellite dish.
bay_door("UF", 0, SY, SX * 0.5, 4.0, ribs=4, tag="Hangar", sill=False)
box("UF_DoorFrame", (SX * 0.5 + 0.6, 0.5, 0.4), (0, SY / 2 + 0.2, 4.5), "Steel")
cyl("UF_Beacon", 0.2, 0.3, (SX * 0.27, SY / 2 + 0.35, 4.7), "Y", "Hazard", segs=8)
windows("UF", SX, SY, 3, 5.4, 1.8, 1.0, span=0.95, tag="W")
side_windows("UF", SX, SY, 3.5)
roof_vent("UF", (-1.0, -4.5, top + 0.7), (2.4, 2.0, 1.4))
cyl("UF_DishPost", 0.12, 1.2, (7.5, -5.2, top + 0.6), "Z", "Steel", segs=6)
cyl("UF_Dish", 1.0, 0.25, (7.5, -5.2, top + 1.4), "Z", "Radome", segs=14, radius2=0.4)
c = Vector((7.5, -5.2, top + 1.4))   # tilt the dish about its own centre (kit meshes keep the origin at 0)
bpy.data.objects["UF_Dish"].data.transform(Matrix.Translation(c) @ Euler((0.6, 0, 0.8)).to_matrix().to_4x4()
                                           @ Matrix.Translation(-c))
result = stats()
