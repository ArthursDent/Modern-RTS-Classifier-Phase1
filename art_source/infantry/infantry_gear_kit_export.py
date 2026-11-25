"""Export the gear props in their socket frames (attach as identity children), then restore source."""
from pathlib import Path
import bpy
from mathutils import Matrix
project = Path(__file__).resolve().parents[2]
assert Path(bpy.data.filepath) == project / 'art_source/infantry/infantry_gear_kit.blend'
bpy.ops.wm.save_mainfile()
window = bpy.context.window_manager.windows[0]
area = next(a for a in window.screen.areas if a.type == 'VIEW_3D')
region = next(r for r in area.regions if r.type == 'WINDOW')
outputs = []
for root_name, filename in (('IG_Engineer_Root', 'engineer_pack'), ('IG_OperatorPack_Root', 'operator_pack'),
                            ('IG_Controller_Root', 'drone_controller'), ('IG_Command_Root', 'command_radio'),
                            ('IG_Javelin_Root', 'javelin_launcher'), ('IG_SA7_Root', 'sa7_launcher')):
    root = bpy.data.objects[root_name]
    parts = [o for o in root.children if o.type == 'MESH']
    with bpy.context.temp_override(window=window, area=area, region=region):
        bpy.ops.object.select_all(action='DESELECT')
        for o in parts:
            o.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        bpy.ops.object.join()
    parts[0].name = 'IG_' + filename
    root.parent = None
    root.matrix_world = Matrix.Identity(4)
    bpy.context.view_layer.update()
    output = project / 'assets/models/infantry' / (filename + '.glb')
    with bpy.context.temp_override(window=window, area=area, region=region):
        bpy.ops.object.select_all(action='DESELECT')
        root.select_set(True)
        parts[0].select_set(True)
        bpy.context.view_layer.objects.active = root
        bpy.ops.export_scene.gltf(filepath=str(output), export_format='GLB', use_selection=True,
                                  export_yup=True, export_apply=True, export_animations=False)
    outputs.append({'file': str(output), 'bytes': output.stat().st_size})
bpy.ops.wm.revert_mainfile()
result = {'outputs': outputs}
