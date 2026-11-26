"""Export four baked trench modules independently, with floor/occupant markers."""
from pathlib import Path
import bpy

project=Path(__file__).resolve().parents[2]
caps=globals().get('TRENCH_VARIANT')=='caps'
source=project/('art_source/defenses/trench_caps.blend' if caps else 'art_source/defenses/trench_kit.blend')
if Path(bpy.data.filepath)!=source: bpy.ops.wm.open_mainfile(filepath=str(source))
bpy.ops.wm.save_mainfile()
window=bpy.context.window_manager.windows[0]
area=next(a for a in window.screen.areas if a.type=='VIEW_3D')
region=next(r for r in area.regions if r.type=='WINDOW')
outdir=project/'assets/models/defenses'
outdir.mkdir(parents=True,exist_ok=True)
outputs=[]
for kind in (('cross','end','single') if caps else ('straight','corner','t_junction','access')):
    root=bpy.data.objects['Trench_'+kind+'_Root']
    parts=[obj for obj in root.children_recursive if obj.type=='MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for obj in parts: obj.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    with bpy.context.temp_override(window=window,area=area,region=region): bpy.ops.object.join()
    parts[0].name='trench_'+kind+'_Mesh'
    root.parent=None
    root.location=(0,0,0)
    bpy.ops.object.select_all(action='DESELECT')
    for obj in [root]+list(root.children_recursive): obj.select_set(True)
    bpy.context.view_layer.objects.active=root
    output=outdir/('trench_'+kind+'_5m.glb')
    with bpy.context.temp_override(window=window,area=area,region=region):
        bpy.ops.export_scene.gltf(filepath=str(output),export_format='GLB',use_selection=True,
                                  export_yup=True,export_apply=True,export_animations=False,export_extras=True)
    outputs.append({'file':str(output),'bytes':output.stat().st_size})
bpy.ops.wm.revert_mainfile()
result={'outputs':outputs}
