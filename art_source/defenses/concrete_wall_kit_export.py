"""Export both baked wall modules, resetting each module origin independently.

Interactive Blender, __file__ set here; source stays editable after export.
"""
from pathlib import Path
import bpy

project=Path(__file__).resolve().parents[2]
source=project/'art_source/defenses/concrete_wall_kit.blend'
if Path(bpy.data.filepath)!=source: bpy.ops.wm.open_mainfile(filepath=str(source))
bpy.ops.wm.save_mainfile()
window=bpy.context.window_manager.windows[0]
area=next(a for a in window.screen.areas if a.type=='VIEW_3D')
region=next(r for r in area.regions if r.type=='WINDOW')
outdir=project/'assets/models/defenses'
outdir.mkdir(parents=True,exist_ok=True)
outputs=[]
for root_name,filename in (('WallSpan_Root','wall_straight_5m'),('WallPost_Root','wall_joint_post')):
    root=bpy.data.objects[root_name]
    parts=[o for o in root.children_recursive if o.type=='MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for obj in parts: obj.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    with bpy.context.temp_override(window=window,area=area,region=region): bpy.ops.object.join()
    bpy.context.object.name=filename+'_Mesh'
    root.parent=None
    root.location=(0,0,0)
    bpy.ops.object.select_all(action='DESELECT')
    for obj in [root]+list(root.children_recursive): obj.select_set(True)
    bpy.context.view_layer.objects.active=root
    output=outdir/(filename+'.glb')
    with bpy.context.temp_override(window=window,area=area,region=region):
        bpy.ops.export_scene.gltf(filepath=str(output),export_format='GLB',use_selection=True,
                                  export_yup=True,export_apply=True,export_animations=False)
    outputs.append({'file':str(output),'bytes':output.stat().st_size})
bpy.ops.wm.revert_mainfile()
result={'outputs':outputs}
