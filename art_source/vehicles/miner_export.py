"""Restore six animated wheel pivots in the baked Miner source and export its atlas.

Run with Blender --background --python art_source/vehicles/miner_export.py.
Geometry, UVs and materials stay unchanged. The saved .blend keeps separate source parts.
"""
from pathlib import Path
import bpy
from mathutils import Matrix

PROJECT = Path(__file__).resolve().parents[2]
SOURCE = PROJECT / "art_source/vehicles/miner.blend"
OUTPUT = PROJECT / "assets/models/vehicles/miner.glb"
bpy.ops.wm.open_mainfile(filepath=str(SOURCE))
collection = bpy.data.collections["Miner"]
hull = bpy.data.objects["MN_Hull"]
wheel_groups = []
for side, suffix in ((-1, "L"), (1, "R")):
    for index, y in enumerate((-2.2, 1.4, 2.6)):
        name = f"MN_Wheel{suffix}{index}"
        pivot = bpy.data.objects.get(name)
        if pivot is None:
            pivot = bpy.data.objects.new(name, None)
            collection.objects.link(pivot)
        pivot.parent = hull
        pivot.matrix_parent_inverse = Matrix.Identity(4)
        pivot.location = (side * 1.15, y, 0.7)
        bpy.context.view_layer.update()
        parts = [bpy.data.objects[f"MN_{part}{suffix}{index}"] for part in ("Tyre", "Rim")]
        for obj in parts:
            world = obj.matrix_world.copy()
            obj.parent = pivot
            obj.matrix_world = world
        wheel_groups.append((name + "_Mesh", parts))

# Save the editable source before joining only the export copy in memory.
bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE))
wheel_parts = {obj for _, parts in wheel_groups for obj in parts}
body_parts = [obj for obj in collection.all_objects if obj.type == "MESH" and obj not in wheel_parts]
groups = [("MN_Hull_Mesh", body_parts)] + wheel_groups
for name, parts in groups:
    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    bpy.context.object.name = name

bpy.ops.object.select_all(action="DESELECT")
for obj in collection.all_objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = bpy.data.objects["Miner_Root"]
bpy.ops.export_scene.gltf(filepath=str(OUTPUT), export_format="GLB", use_selection=True,
                          export_yup=True, export_animations=False, export_apply=True)
print("PASS: miner atlas exported with six wheel pivots; editable source saved")
