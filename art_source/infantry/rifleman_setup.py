# Rebuild rifleman.blend + export (art pass 2, 2026-11-21). Three separate MCP calls, because read_homefile and
# revert_mainfile clear the screen context for the rest of a call:
#   1. bpy.ops.wm.read_homefile(use_empty=True); bpy.ops.wm.save_as_mainfile(filepath=B + "art_source/infantry/rifleman.blend")
#   2. exec(open(B + "art_source/infantry/rifleman_setup.py").read())          # this file: import rig, build, save
#   3. export (one call each, export_glb reverts the file):
#        export_glb("Rifleman", "Rifleman_Root", {"IN_Soldier": ("IN_Chest", <all IN_ meshes>)},
#                   B + "assets/models/infantry/rifleman.glb", animation_mode='ACTIONS')
#        export_glb("Rifle", "Rifle_Root", {"RF_Rifle": ("RF_Receiver", <all RF_ meshes>)},
#                   B + "assets/models/infantry/rifle.glb", animations=False)
import bpy
B = globals()["B"]  # The repo folder ending in "/", set in the Blender session before step 1.
bpy.ops.import_scene.gltf(filepath=B + "assets/third_party/toolbench_squad/figure.glb")
for n in ("Figure", "Icosphere"):          # keep only the CC0 rig, its sockets and its 53 actions
    o = bpy.data.objects.get(n)
    if o:
        bpy.data.objects.remove(o)
for me in list(bpy.data.meshes):           # meshes first, so their materials lose their users
    if me.users == 0:
        bpy.data.meshes.remove(me)
for m in list(bpy.data.materials):
    if m.users == 0:
        bpy.data.materials.remove(m)
exec(open(B + "art_source/pipeline/model_kit.py").read())
root = kit_begin("Rifleman", "IN")
rig = bpy.data.objects["Rig"]
for o in [rig] + list(rig.children):
    for c in list(o.users_collection):
        c.objects.unlink(o)
    KIT["col"].objects.link(o)
rig.parent = root
for c in list(bpy.data.collections):
    if c.name != "Rifleman" and len(c.all_objects) == 0:
        bpy.data.collections.remove(c)
exec(open(B + "art_source/infantry/rifleman_build.py").read())
rig.animation_data.action = bpy.data.actions["idle_rifle"]
bpy.ops.wm.save_mainfile()
