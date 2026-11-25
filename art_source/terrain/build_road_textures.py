"""Tileable mountain-road textures, 2026-11-25: gravel bed and dirt shoulder, one 5 m period each.

Run in a fresh Blender file (read_homefile(use_empty=True)); renders PNGs with a top-down orthographic camera.
Every scattered pebble near a tile edge is duplicated one period over (shadows included), and the ground colour
is 4D noise sampled on a torus, so the image tiles seamlessly. Direction-neutral (no ruts): the world's road pieces form blobs, not oriented strips.
Image right = +X, image up = +Y (Blender); 1024 px over 5 m is about 5 mm per pixel.
Set OUT_DIR before exec. Result: {texture: {path, objects, seconds}}.
"""
import bpy, bmesh, math, random, time
from mathutils import Vector, Matrix

PERIOD = 5.0
MARGIN = 0.45  # Copies whose centre is this close outside the tile; must exceed the largest stone (0.21 m) + shadow.


def _material(name, color, rough=0.9):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = rough
    return m


def _pebble_mesh(name, rng, segs=7, rings=5):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0)
    for v in bm.verts:  # Irregular, flattened stone.
        v.co *= 1.0 + rng.uniform(-0.22, 0.22)
        v.co.z *= 0.55
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    return me


def _wrapped(col, mesh, x, y, z, rot, scale):
    """Place an object (sharing `mesh`) and its periodic copies that fall inside the margin around the tile."""
    count = 0
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            px, py = x + dx * PERIOD, y + dy * PERIOD
            if -MARGIN <= px <= PERIOD + MARGIN and -MARGIN <= py <= PERIOD + MARGIN:
                o = bpy.data.objects.new(mesh.name + "_i", mesh)
                o.location = (px, py, z)
                o.rotation_euler = rot
                o.scale = scale
                col.objects.link(o)
                count += 1
    return count


def _periodic_ground(name, colors, noise, seed):
    """Ground colour from 4D noise sampled on a torus: (cos u, sin u, cos v) + W = sin v with u, v = 2*pi*xy/PERIOD,
    so it repeats exactly every PERIOD in X and Y. Two octaves (large blotches + fine grain) drive a 3-stop ramp."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    N, L = nt.nodes, nt.links
    bsdf = N["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 0.95
    coord = N.new("ShaderNodeNewGeometry")
    sep = N.new("ShaderNodeSeparateXYZ")
    L.new(coord.outputs["Position"], sep.inputs[0])

    def math_node(op, a, b=None):
        n = N.new("ShaderNodeMath")
        n.operation = op
        for i, v in enumerate((a, b)):
            if v is None:
                continue
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                L.new(v, n.inputs[i])
        return n.outputs[0]

    u = math_node('MULTIPLY', sep.outputs["X"], 2 * math.pi / PERIOD)
    v = math_node('MULTIPLY', sep.outputs["Y"], 2 * math.pi / PERIOD)
    total = None
    for scale, radius, weight in noise:
        comb = N.new("ShaderNodeCombineXYZ")
        L.new(math_node('MULTIPLY', math_node('COSINE', u), radius), comb.inputs[0])
        L.new(math_node('MULTIPLY', math_node('SINE', u), radius), comb.inputs[1])
        L.new(math_node('MULTIPLY', math_node('COSINE', v), radius), comb.inputs[2])
        tex = N.new("ShaderNodeTexNoise")
        tex.noise_dimensions = '4D'
        tex.inputs["Scale"].default_value = scale
        tex.inputs["Detail"].default_value = 3.0
        L.new(comb.outputs[0], tex.inputs["Vector"])
        w = math_node('ADD', math_node('MULTIPLY', math_node('SINE', v), radius), seed * 7.3 + scale)
        L.new(w, tex.inputs["W"])
        part = math_node('MULTIPLY', tex.outputs["Fac"], weight)
        total = part if total is None else math_node('ADD', total, part)
    ramp = N.new("ShaderNodeValToRGB")
    L.new(total, ramp.inputs["Fac"])
    els = ramp.color_ramp.elements
    els[0].position, els[0].color = 0.38, colors[0]
    els[1].position, els[1].color = 0.62, colors[2]
    mid = els.new(0.5)
    mid.color = colors[1]
    L.new(ramp.outputs["Color"], bsdf.inputs["Base Color"])
    return m


def build_texture(key, spec, out_path, seed):
    rng = random.Random(seed)
    sc = bpy.data.scenes.new("Tex_" + key)
    col = sc.collection
    ground = bpy.data.meshes.new(key + "_Ground")
    ground.from_pydata([(-1, -1, 0), (PERIOD + 1, -1, 0), (PERIOD + 1, PERIOD + 1, 0), (-1, PERIOD + 1, 0)], [],
                       [[0, 1, 2, 3]])
    ground.materials.append(_periodic_ground(key + "_GroundMat", spec["ground"], spec["noise"], seed))
    col.objects.link(bpy.data.objects.new(key + "_Ground", ground))
    objects = 1
    # Stones: a few base meshes shared by many instances, coloured from the palette.
    stone_mats = [_material(f"{key}_Stone{i}", c, 0.85) for i, c in enumerate(spec["stones"])]
    bases = []
    for i in range(12):
        me = _pebble_mesh(f"{key}_StoneMesh{i}", rng)
        me.materials.append(stone_mats[i % len(stone_mats)])
        bases.append(me)
    for size_range, count in spec["stone_layers"]:
        for _ in range(count):
            r = rng.uniform(*size_range)
            me = rng.choice(bases)
            sx, sy = r * rng.uniform(0.8, 1.3), r * rng.uniform(0.7, 1.1)
            objects += _wrapped(col, me, rng.uniform(0, PERIOD), rng.uniform(0, PERIOD), r * 0.12,
                                (rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), rng.uniform(0, math.tau)), (sx, sy, r))
    # Top-down orthographic camera covering exactly one period.
    cam_data = bpy.data.cameras.new(key + "_Cam")
    cam_data.type = 'ORTHO'
    cam_data.ortho_scale = PERIOD
    cam = bpy.data.objects.new(key + "_Cam", cam_data)
    cam.location = (PERIOD / 2, PERIOD / 2, 10.0)
    col.objects.link(cam)
    sc.camera = cam
    # Soft sky plus a high sun: shading reads as relief without a strong directional cast.
    world = bpy.data.worlds.new(key + "_World")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (1, 1, 1, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = spec["sky"]
    sc.world = world
    sun_data = bpy.data.lights.new(key + "_Sun", 'SUN')
    sun_data.energy = spec["sun"]
    sun_data.angle = math.radians(12)
    sun = bpy.data.objects.new(key + "_Sun", sun_data)
    sun.rotation_euler = (math.radians(28), 0, math.radians(35))
    col.objects.link(sun)
    sc.render.engine = 'CYCLES'
    sc.cycles.samples = 48
    sc.cycles.use_denoising = True
    sc.render.resolution_x = sc.render.resolution_y = spec["size"]
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGB'
    sc.view_settings.view_transform = 'Standard'
    sc.view_settings.look = 'None'
    sc.render.filepath = out_path
    t = time.time()
    window = bpy.context.window_manager.windows[0]
    previous = window.scene
    window.scene = sc
    try:
        bpy.ops.render.render(write_still=True, scene=sc.name)
    finally:
        window.scene = previous
    return {"path": out_path, "objects": objects, "seconds": round(time.time() - t, 1)}


SPECS = {
    "road_gravel_bed": {
        # Light grey-tan compacted fines; darker damp/oil-free variation; scattered mixed gravel.
        "ground": [(0.17, 0.16, 0.13, 1), (0.21, 0.195, 0.16, 1), (0.25, 0.235, 0.195, 1)],
        "noise": [(1.1, 1.0, 0.7), (6.0, 1.0, 0.3)], "size": 1024, "sky": 0.6, "sun": 0.45,
        "stones": [(0.28, 0.27, 0.25, 1), (0.36, 0.34, 0.30, 1), (0.20, 0.19, 0.17, 1), (0.42, 0.38, 0.31, 1),
                   (0.25, 0.22, 0.18, 1)],
        "stone_layers": [((0.012, 0.022), 2600), ((0.025, 0.045), 520), ((0.05, 0.08), 40)],
    },
    "road_shoulder_dirt": {
        # Brown hillside soil with a faint olive cast where fines collect; sparse larger stones.
        "ground": [(0.11, 0.085, 0.055, 1), (0.15, 0.12, 0.08, 1), (0.15, 0.14, 0.09, 1)],
        "noise": [(1.0, 1.0, 0.7), (5.0, 1.0, 0.3)], "size": 1024, "sky": 0.6, "sun": 0.45,
        "stones": [(0.30, 0.28, 0.25, 1), (0.22, 0.21, 0.19, 1), (0.36, 0.33, 0.28, 1)],
        "stone_layers": [((0.015, 0.03), 700), ((0.04, 0.09), 110), ((0.10, 0.16), 14)],
    },
}

result = {}
for i, (key, spec) in enumerate(SPECS.items()):
    result[key] = build_texture(key, spec, OUT_DIR + key + ".png", seed=1125 + i)
