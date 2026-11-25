"""Export static rail props (one joined mesh each, at their own origins), then restore the editable source.
Set BLEND (path relative to the project) and EXPORTS = [(root_name, glb_name), ...] before exec; `__file__` set."""
from pathlib import Path
import bpy
project = Path(__file__).resolve().parents[2]
assert Path(bpy.data.filepath) == project / BLEND, bpy.data.filepath
bpy.ops.wm.save_mainfile()
window = bpy.context.window_manager.windows[0]
area = next(a for a in window.screen.areas if a.type == 'VIEW_3D')
region = next(r for r in area.regions if r.type == 'WINDOW')
outputs = []
for root_name, filename in EXPORTS:
    root = bpy.data.objects[root_name]
    parts = [o for o in root.children_recursive if o.type == 'MESH']
    with bpy.context.temp_override(window=window, area=area, region=region):
        bpy.ops.object.select_all(action='DESELECT')
        for o in parts:
            o.select_set(True)
        bpy.context.view_layer.objects.active = parts[0]
        bpy.ops.object.join()
    parts[0].name = filename + '_Mesh'
    root.parent = None
    root.location = (0, 0, 0)
    with bpy.context.temp_override(window=window, area=area, region=region):
        bpy.ops.object.select_all(action='DESELECT')
        for o in [root] + list(root.children_recursive):
            o.select_set(True)
        bpy.context.view_layer.objects.active = root
        output = project / 'assets/models/rail' / (filename + '.glb')
        bpy.ops.export_scene.gltf(filepath=str(output), export_format='GLB', use_selection=True,
                                  export_yup=True, export_apply=True, export_animations=False)
    outputs.append({'file': output.name, 'bytes': output.stat().st_size})
bpy.ops.wm.revert_mainfile()
result = {'outputs': outputs}
