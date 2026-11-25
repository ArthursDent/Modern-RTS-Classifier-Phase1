# Embassy (EM) build, art pass 2 2026-11-21. Placeholder: world/building_details.gd `_embassy` on the 20x8x16 m body
# (#827b67): overhanging roof slab (#615b4d), five front columns, three windows, flagpole with a teal flag at the back
# right of the roof (game). Run after model_kit.py + building_kit.py. Front (+Y) = bay side; placeholder x negated.
# Two-storey chancery: cornice slab, portico of four columns on a stepped podium with a pediment and emblem,
# two window rows, flag on the roof at the placeholder spot, satellite dish, bollards along the front.
import math
kit_begin("Embassy", "EM")
building_mats("#827b67")
mat("Roof", hexc("#615b4d"))
mat("Stone", hexc("#cfc8b4"))
mat("Flag", hexc("#3f8f84"))
SX, SY, H = 20.0, 16.0, 8.0
shell("EM", SX, SY, H, parapet=False)
box("EM_Cornice", (SX + 1.0, SY + 1.0, 1.0), (0, 0, H + 0.5), "Roof")
box("EM_Attic", (SX - 3.0, SY - 3.0, 0.8), (0, 0, H + 1.4), "Roof")
windows("EM", SX, SY, 6, 2.4, 1.3, 1.6, span=0.9, tag="L")
windows("EM", SX, SY, 6, 5.8, 1.3, 1.6, span=0.9, tag="U")
windows("EM", SX, SY, 6, 4.2, 1.3, 1.8, span=0.9, face=-1, tag="B")
side_windows("EM", SX, SY, 4.2)
# Portico: stepped podium, four columns with bases and capitals, entablature, pediment, emblem, double door.
py = SY / 2
for k in range(3):
    box(f"EM_Step{k}", (11.0 + 1.2 * (2 - k), 4.0 + 0.8 * (2 - k), 0.3), (0, py + 1.6 + 0.4 * (2 - k), 0.15 + 0.3 * k),
        "Stone")
for k, x in enumerate((-4.5, -1.5, 1.5, 4.5)):
    cyl(f"EM_Column{k}", 0.35, 6.0, (x, py + 2.6, 0.9 + 3.0), "Z", "Stone", segs=10)
    box(f"EM_ColBase{k}", (0.9, 0.9, 0.3), (x, py + 2.6, 1.05), "Stone")
    box(f"EM_ColCap{k}", (0.9, 0.9, 0.3), (x, py + 2.6, 7.05), "Stone")
box("EM_Entablature", (11.0, 3.6, 0.8), (0, py + 1.8, 7.6), "Stone")
gable("EM_Pediment", 11.0, 3.6, 8.0, 1.8, "Stone", overhang=0.2, cy=py + 1.8)
cyl("EM_Emblem", 0.6, 0.12, (0, py + 3.82, 8.6), "Y", "Flag", segs=12)
box("EM_Door", (2.4, 0.3, 3.2), (0, py + 0.12, 2.5), "Dark")
# Flag on the roof (placeholder spot) and a satellite dish.
cyl("EM_Flagpole", 0.1, 6.0, (-7.2, -4.48, H + 4.0), "Z", "Steel", segs=6)
box("EM_Flag", (2.0, 0.08, 1.2), (-8.2, -4.48, H + 6.2), "Flag")
cyl("EM_DishPost", 0.1, 1.0, (6.0, -4.5, H + 2.3), "Z", "Steel", segs=6)
cyl("EM_Dish", 0.9, 0.2, (6.0, -4.5, H + 3.0), "Z", "Stone", segs=12, radius2=0.35)
c = Vector((6.0, -4.5, H + 3.0))
bpy.data.objects["EM_Dish"].data.transform(Matrix.Translation(c) @ Matrix.Rotation(0.7, 4, 'X') @ Matrix.Translation(-c))
for k in range(6):
    cyl(f"EM_Bollard{k}", 0.25, 0.9, ((k - 2.5) * 3.6, py + 5.0, 0.45), "Z", "Stone", segs=8)
result = stats()
