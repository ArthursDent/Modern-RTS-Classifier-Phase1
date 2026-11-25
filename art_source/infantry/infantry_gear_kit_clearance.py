"""Mesh-overlap test of hand-held launchers against the rifleman body (gloves excluded: they grip).
Run in infantry_gear_kit.blend. Samples every 3rd frame of each *_heavy clip; result lists the
body parts each launcher intersects per clip (empty = clear)."""
import bpy
from mathutils.bvhtree import BVHTree

rig = bpy.data.objects['Rig']
sc = bpy.context.scene
body = [o for o in bpy.data.objects
        if o.type == 'MESH' and o.name.startswith('IN_') and not o.name.startswith('IN_Glove')]

def tree(objs, dg):
    verts, faces = [], []
    for o in objs:
        e = o.evaluated_get(dg)
        m = e.to_mesh()
        base = len(verts)
        verts += [e.matrix_world @ v.co for v in m.vertices]
        faces += [[base + i for i in p.vertices] for p in m.polygons]
        e.to_mesh_clear()
    return BVHTree.FromPolygons(verts, faces)

result = {}
for root in ('IG_Javelin_Root', 'IG_SA7_Root'):
    parts = [o for o in bpy.data.objects[root].children if o.type == 'MESH']
    for clip in ('aim_heavy', 'fire_heavy', 'idle_heavy', 'run_heavy'):
        action = bpy.data.actions[clip]
        rig.animation_data.action = action
        hits = set()
        frames = range(int(action.frame_range[0]), int(action.frame_range[1]) + 1, 3)
        for frame in frames:
            sc.frame_set(frame)
            dg = bpy.context.evaluated_depsgraph_get()
            launcher = tree(parts, dg)
            hits.update(o.name for o in body if tree([o], dg).overlap(launcher))
        result[f'{root}/{clip}'] = {'frames': len(frames), 'hits': sorted(hits)}
rig.animation_data.action = bpy.data.actions['idle_rifle']
sc.frame_set(1)
