"""Export a baked vehicle with four wheel pivots; slide its NLA clip to zero for looping.

Run in Blender with __file__ set to this script, after saving the baked source.
Set variant to the catalogue ID; the default is the machine-gun Technical.
"""
from pathlib import Path
import bpy

project = Path(__file__).resolve().parents[2]
variant = globals().get('variant','technical')
unit,prefix = {'technical':('Technical','TP'),'anti_armor':('AntiArmorTechnical','AT'),
               'engineer_technical':('EngineerTechnical','ET'),
               'uas_team_medium':('MediumUASTeam','MU'),
               'uas_team_large':('LongRangeUASTeam','LU'),
               'delivery_truck':('DeliveryTruck','DT')}[variant]
source = project / ('art_source/vehicles/'+variant+'.blend')
if Path(bpy.data.filepath) != source:
    bpy.ops.wm.open_mainfile(filepath=str(source))
exec((project / 'art_source/pipeline/model_kit.py').read_text())
kit_begin(unit,prefix)
bpy.context.scene.frame_end = 25
bpy.context.scene.render.fps = 24
bpy.context.scene.frame_set(1)
bpy.ops.wm.save_mainfile()
pivots = ['gun'] if bpy.data.objects.get('gun') is not None else []
groups = auto_groups(prefix+'_Chassis',pivots+[prefix+'_Wheel'+s+str(i) for s in ('L','R') for i in (0,1)])
window = bpy.context.window_manager.windows[0]
area = next(a for a in window.screen.areas if a.type == 'VIEW_3D')
region = next(r for r in area.regions if r.type == 'WINDOW')
for name,(active,names) in groups.items():
    bpy.ops.object.select_all(action='DESELECT')
    for item in names: bpy.data.objects[item].select_set(True)
    bpy.context.view_layer.objects.active=bpy.data.objects[active]
    if len(names)>1:
        with bpy.context.temp_override(window=window,area=area,region=region):
            bpy.ops.object.join()
    bpy.context.object.name=name
bpy.ops.object.select_all(action='DESELECT')
for obj in KIT['col'].all_objects: obj.select_set(True)
bpy.context.view_layer.objects.active=KIT['root']
output=project / ('assets/models/vehicles/'+variant+'.glb')
with bpy.context.temp_override(window=window,area=area,region=region):
    bpy.ops.export_scene.gltf(filepath=str(output),export_format='GLB',use_selection=True,
                              export_yup=True,export_apply=True,export_animations=True,
                              export_animation_mode='NLA_TRACKS',export_anim_slide_to_zero=True)
bpy.ops.wm.revert_mainfile()
result={'file':str(output),'bytes':output.stat().st_size,'meshes':len(groups)}
