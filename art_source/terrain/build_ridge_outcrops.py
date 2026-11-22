"""Original, deterministic low-poly layered rock outcrops. Run in Blender via MCP.

Metres, Z up, buried base below Z=0. Each GLB contains one near and one far mesh,
both at the origin, sharing a single opaque vertex-colour material. Godot reuses
the terrain's existing stone albedo with these face-projected UVs.
The .blend keeps the four variants arranged for inspection in a separate scene.
"""
import bpy
import math
import random
from pathlib import Path
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
DEST = ROOT / 'assets/models/terrain/ridge_outcrops'
DEST.mkdir(parents=True, exist_ok=True)
scene = bpy.data.scenes.get('RidgeOutcrops') or bpy.data.scenes.new('RidgeOutcrops')
bpy.context.window.scene = scene
collection = bpy.data.collections.get('RidgeOutcrops_Original')
if collection is None:
    collection = bpy.data.collections.new('RidgeOutcrops_Original')
    scene.collection.children.link(collection)
else:
    # Rebuild only this generator's own collection; preserve other open scenes.
    for obj in list(collection.objects):
        mesh = obj.data
        bpy.data.objects.remove(obj, do_unlink=True)
        if mesh is not None and mesh.users == 0:
            bpy.data.meshes.remove(mesh)

material = bpy.data.materials.get('RidgeStone_VertexColour') or bpy.data.materials.new('RidgeStone_VertexColour')
material.use_nodes = True
bsdf = material.node_tree.nodes.get('Principled BSDF')
bsdf.inputs['Roughness'].default_value = 1.0
colour = material.node_tree.nodes.new('ShaderNodeVertexColor')
colour.layer_name = 'RockTint'
material.node_tree.links.new(colour.outputs['Color'], bsdf.inputs['Base Color'])


def make_mesh(variant, detail):
    rng = random.Random(6401 + variant * 97)
    segments = 16 if detail == 'Near' else 8
    heights = [-4, 0, 2.9, 3.2, 5.9, 6.2, 8.9, 9.2, 11.8, 12.1, 14]
    widths = [1.12, 1.03, .94, 1.00, .85, .91, .77, .83, .66, .72, .61]
    rings = list(range(len(heights))) if detail == 'Near' else [0, 1, 3, 5, 7, 9, 10]
    aspect = [(12, 17), (15, 12), (10, 20), (16, 14)][variant]
    # Shared angular samples keep the distant mesh's main silhouette stable.
    angular = [rng.uniform(.88, 1.10) for _ in range(16)]
    roof = [rng.uniform(-1.1, 1.1) for _ in range(16)]
    verts, faces = [], []
    for ring in rings:
        t = ring / (len(heights) - 1)
        for k in range(segments):
            j = k * (16 // segments)
            angle = math.tau * j / 16
            c, s = math.cos(angle), math.sin(angle)
            x = math.copysign(abs(c) ** .65, c) * aspect[0]
            y = math.copysign(abs(s) ** .65, s) * aspect[1]
            scale = (widths[ring] + .035 * math.sin(angle*3 + ring*.5 + variant)) * angular[j]
            verts.append((x * scale + t * (variant - 1.5) * 1.6,
                          y * scale + t * 3.0,
                          heights[ring] + roof[j] * t + math.sin(angle*2+variant+ring*.7)*.3*t))
    for r in range(len(rings) - 1):
        for k in range(segments):
            a = r * segments + k
            b = r * segments + (k + 1) % segments
            faces.append((a, b, b + segments, a + segments))
    faces.append(tuple(reversed(range(segments))))
    peak = len(verts)
    verts.append(((variant-1.5)*1.6, 3.0, 15.2+variant*.4))
    for k in range(segments):
        faces.append(((len(rings)-1)*segments+k,(len(rings)-1)*segments+(k+1)%segments,peak))
    # Low, angular talus fused into the same mesh/draw surface.
    for shard in range(3 if detail == 'Near' else 2):
        angle = (variant * .7 + shard * 2.1)
        cx = math.cos(angle) * aspect[0] * .85
        cy = math.sin(angle) * aspect[1] * .85
        radius = 3.5 + shard * .6
        base = len(verts)
        verts.extend([(cx-radius,cy-radius,-3), (cx+radius,cy-radius,-3),
                      (cx+radius,cy+radius,-3), (cx-radius,cy+radius,-3),
                      (cx-radius*.65,cy-radius*.5,1.3+shard),
                      (cx+radius*.4,cy-radius*.8,2.8+shard),
                      (cx+radius*.6,cy+radius*.5,2.2+shard),
                      (cx-radius*.5,cy+radius*.6,1.8+shard)])
        faces.extend(tuple(base+i for i in f) for f in
                     [(0,3,2,1),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)])
    mesh = bpy.data.meshes.new(f'Ridge_{variant+1:02}_{detail}')
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    uv = mesh.uv_layers.new(name='StoneUV')
    for poly in mesh.polygons:
        n = poly.normal
        for loop_index in poly.loop_indices:
            p = mesh.vertices[mesh.loops[loop_index].vertex_index].co
            axes = (p.x,p.y) if abs(n.z) > .65 else ((p.y,p.z) if abs(n.x) > abs(n.y) else (p.x,p.z))
            uv.data[loop_index].uv = (axes[0]/8.0,axes[1]/8.0)
    attr = mesh.color_attributes.new(name='RockTint', type='BYTE_COLOR', domain='CORNER')
    for poly in mesh.polygons:
        z = sum(mesh.vertices[i].co.z for i in poly.vertices) / len(poly.vertices)
        ledge = abs(poly.normal.z) > .7
        tone = .62 + .035 * math.sin(z * 1.7 + variant) + (.055 if ledge else 0)
        # Restrained grey limestone, weathered warm faces and a darker buried base.
        if z < -.5:
            tone *= .78
        for loop in poly.loop_indices:
            attr.data[loop].color = (tone * 1.02, tone, tone * .92, 1)
    mesh.materials.append(material)
    mesh.calc_loop_triangles()
    obj = bpy.data.objects.new(mesh.name, mesh)
    collection.objects.link(obj)
    obj['triangle_budget'] = len(mesh.loop_triangles)
    obj['purpose'] = 'Terrain3D visual outcrop; no gameplay collision'
    return obj


objects = []
stats = []
for variant in range(4):
    near, far = [make_mesh(variant, detail) for detail in ['Near', 'Far']]
    for obj in bpy.context.selected_objects:
        obj.select_set(False)
    near.select_set(True)
    far.select_set(True)
    bpy.context.view_layer.objects.active = near
    bpy.ops.export_scene.gltf(filepath=str(DEST / f'ridge_{variant+1:02}.glb'),
                             export_format='GLB', use_selection=True, use_active_scene=True,
                             export_materials='EXPORT', export_vertex_color='NAME',
                             export_vertex_color_name='RockTint', export_all_vertex_colors=False, export_cameras=False,
                             export_lights=False, export_animations=False)
    near.location = ((variant - 1.5) * 48, 0, 0)
    far.location = ((variant - 1.5) * 48, 48, 0)
    objects.extend([near, far])
    stats.append({'variant': variant+1,
                  'near_triangles': near['triangle_budget'],
                  'far_triangles': far['triangle_budget']})

scene.world = bpy.data.worlds.new('RidgePreviewWorld')
scene.world.color = (.25, .25, .25)
for obj in bpy.context.selected_objects:
    obj.select_set(False)
for obj in objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = objects[0]
for area in bpy.context.screen.areas:
    if area.type == 'VIEW_3D':
        area.spaces.active.shading.type = 'MATERIAL'
        area.spaces.active.region_3d.view_distance = 135
        area.spaces.active.region_3d.view_location = Vector((0,18,5))
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT / 'art_source/terrain/ridge_outcrops.blend'))
result = {'blend': bpy.data.filepath, 'exports': str(DEST), 'variants': stats}
