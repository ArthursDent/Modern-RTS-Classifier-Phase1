"""Workbench fit previews of each gear prop on the posed rifleman (run in infantry_gear_kit.blend).
Set SHOTS = [(root_name, action, frame, elev, azim, path), ...] before exec."""
import bpy, math
from mathutils import Vector

roots = ['IG_Engineer_Root', 'IG_OperatorPack_Root', 'IG_Controller_Root', 'IG_Command_Root',
         'IG_Javelin_Root', 'IG_SA7_Root']
rifle = [o for o in bpy.data.objects if o.name.startswith('RF_') or o.name == 'Rifle_Root']
rig = bpy.data.objects['Rig']
sc = bpy.context.scene
done = []
for root_name, action, frame, elev, azim, path in SHOTS:
    rig.animation_data.action = bpy.data.actions[action]
    if hasattr(rig.animation_data, 'action_slot') and rig.animation_data.action_slot is None:
        rig.animation_data.action_slot = rig.animation_data.action_suitable_slots[0]
    sc.frame_set(frame)
    for name in roots:
        for o in [bpy.data.objects[name]] + list(bpy.data.objects[name].children_recursive):
            o.hide_render = not (root_name in (name, 'ALL') and (root_name != 'ALL' or name != 'IG_Command_Root'))
    for o in rifle:
        o.hide_render = True
    target = Vector((0, 0, 1.25 if root_name != 'IG_Controller_Root' else 1.0))
    dist = 2.6 if root_name != 'IG_Command_Root' else 3.4
    e, a = math.radians(elev), math.radians(azim)
    cam_data = bpy.data.cameras.new('TMP_Cam')
    cam = bpy.data.objects.new('TMP_Cam', cam_data)
    sc.collection.objects.link(cam)
    cam.location = target + Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) * dist
    cam.rotation_euler = (target - cam.location).to_track_quat('-Z', 'Y').to_euler()
    sc.camera = cam
    sc.render.engine = 'BLENDER_WORKBENCH'
    sc.display.shading.light, sc.display.shading.color_type = 'STUDIO', 'MATERIAL'
    sc.display.shading.show_shadows = sc.display.shading.show_cavity = True
    sc.render.resolution_x, sc.render.resolution_y = 700, 800
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam)
    bpy.data.cameras.remove(cam_data)
    done.append(path)
for o in bpy.data.objects:
    o.hide_render = False
result = {'rendered': done}
