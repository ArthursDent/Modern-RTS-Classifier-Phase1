"""Export three props at their own ground origins, then restore editable source."""
from pathlib import Path
import bpy
project=Path(__file__).resolve().parents[2]
assert Path(bpy.data.filepath)==project/'art_source/defenses/minefield_kit.blend'
bpy.ops.wm.save_mainfile()
window=bpy.context.window_manager.windows[0]
area=next(a for a in window.screen.areas if a.type=='VIEW_3D')
region=next(r for r in area.regions if r.type=='WINDOW')
outputs=[]
for root_name,filename in (('MF_Sign_Root','minefield_warning_sign'),('MF_Stake_Root','minefield_marker_stake'),('MF_Mine_Root','minefield_ground_detail')):
    root=bpy.data.objects[root_name]
    parts=[o for o in root.children_recursive if o.type=='MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for obj in parts: obj.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    with bpy.context.temp_override(window=window,area=area,region=region): bpy.ops.object.join()
    parts[0].name=filename+'_Mesh'
    root.parent=None
    root.location=(0,0,0)
    bpy.ops.object.select_all(action='DESELECT')
    for obj in [root]+list(root.children_recursive): obj.select_set(True)
    bpy.context.view_layer.objects.active=root
    output=project/'assets/models/defenses'/(filename+'.glb')
    with bpy.context.temp_override(window=window,area=area,region=region):
        bpy.ops.export_scene.gltf(filepath=str(output),export_format='GLB',use_selection=True,
                                  export_yup=True,export_apply=True,export_animations=False)
    outputs.append({'file':str(output),'bytes':output.stat().st_size})
bpy.ops.wm.revert_mainfile()
result={'outputs':outputs}
