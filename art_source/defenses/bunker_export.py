"""Export shell and removable roof; keep the source editable."""
from pathlib import Path
import bpy
project=Path(__file__).resolve().parents[2]
bpy.ops.wm.save_mainfile()
window=bpy.context.window_manager.windows[0]
area=next(a for a in window.screen.areas if a.type=='VIEW_3D')
region=next(r for r in area.regions if r.type=='WINDOW')
for name in ('BK_Shell','BK_Roof'):
    parent=bpy.data.objects[name]
    parts=[o for o in parent.children_recursive if o.type=='MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for obj in parts: obj.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    with bpy.context.temp_override(window=window,area=area,region=region): bpy.ops.object.join()
    parts[0].name=name+'_Mesh'
bpy.ops.object.select_all(action='DESELECT')
for obj in bpy.data.collections['DugInBunker'].all_objects: obj.select_set(True)
bpy.context.view_layer.objects.active=bpy.data.objects['DugInBunker_Root']
output=project/'assets/models/defenses/dug_in_bunker.glb'
with bpy.context.temp_override(window=window,area=area,region=region):
    bpy.ops.export_scene.gltf(filepath=str(output),export_format='GLB',use_selection=True,
                              export_yup=True,export_apply=True,export_animations=False)
bpy.ops.wm.revert_mainfile()
result={'file':str(output),'bytes':output.stat().st_size}
