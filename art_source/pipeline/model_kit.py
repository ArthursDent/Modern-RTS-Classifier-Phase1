"""bmesh shape helpers for unit models (art pass 2026-11-21). Run inside Blender:

    exec(open(r"C:/Users/Andrew/OneDrive/Documents/ChatGPT/Modern Drone RTS/art_source/pipeline/model_kit.py").read())
    kit_begin("Chinook", "CH")          # collection + <Unit>_Root empty, materials made on demand
    loft("CH_Hull", [(y, half_width, z_bottom, z_top), ...], "Body")
    ...

Conventions match atlas_pipeline.py: metres, front -Y, ground Z=0, one material per part, everything under the root.
Material keys: "Body" (camo), "Dark" (steel/guns), "Track" (rubber), "Glass", or any other name with a base colour.
"""
import bpy, bmesh, math
from mathutils import Vector, Matrix

KIT = {}
BASE = {"Body": (0.30, 0.32, 0.22, 1), "Dark": (0.035, 0.036, 0.033, 1), "Track": (0.02, 0.02, 0.019, 1),
        "Glass": (0.02, 0.03, 0.035, 1)}


def kit_begin(unit, prefix):
    col = bpy.data.collections.get(unit) or bpy.data.collections.new(unit)
    if col.name not in bpy.context.scene.collection.children:
        bpy.context.scene.collection.children.link(col)
    root = bpy.data.objects.get(unit + "_Root")
    if root is None:
        root = bpy.data.objects.new(unit + "_Root", None)
        root.empty_display_size = 2
        col.objects.link(root)
    KIT.update(unit=unit, prefix=prefix, col=col, root=root)
    return root


def mat(key, color=None):
    name = f"M_{KIT['prefix']}_{key}"
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = color or BASE.get(key, (0.5, 0.5, 0.5, 1))
        m.diffuse_color = color or BASE.get(key, (0.5, 0.5, 0.5, 1))   # workbench previews
    return m


def _obj(name, bm, key, parent=None, smooth_angle=None):
    old = bpy.data.objects.get(name)
    if old is not None:
        bpy.data.objects.remove(old)
    me = bpy.data.meshes.get(name)
    if me is not None and me.users == 0:
        bpy.data.meshes.remove(me)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat(key))
    if smooth_angle:
        me.shade_smooth()
        me.set_sharp_from_angle(angle=smooth_angle)
    o = bpy.data.objects.new(name, me)
    KIT["col"].objects.link(o)
    o.parent = parent or KIT["root"]
    return o


def empty(name, loc, parent=None, rot=(0, 0, 0)):
    o = bpy.data.objects.get(name) or bpy.data.objects.new(name, None)
    if o.name not in KIT["col"].objects:
        KIT["col"].objects.link(o)
    o.empty_display_size = 0.6
    o.parent = parent or KIT["root"]
    o.location = loc
    o.rotation_euler = rot
    return o


def _ring(cx, y, hw, zb, zt, n, p, off=0.0):
    zc, hh = (zb + zt) / 2, (zt - zb) / 2
    pts = []
    for i in range(n):
        t = -math.pi / 2 + 2 * math.pi * i / n           # start at bottom centre, go +X side first
        c, s = math.cos(t), math.sin(t)
        x = (hw + off) * math.copysign(abs(c) ** (2 / p), c)
        z = (hh + off) * math.copysign(abs(s) ** (2 / p), s)
        pts.append(Vector((cx + x, y, zc + z)))
    return pts


def loft_bm(stations, n=24, p=3.5, cx=0.0, caps=True, segs=None, off=0.0):
    """stations: (y, half_width, z_bottom, z_top[, p]) along Y. segs: ring segment indices to keep (open strip)."""
    bm = bmesh.new()
    rings = []
    for st in stations:
        y, hw, zb, zt = st[:4]
        pp = st[4] if len(st) > 4 else p
        rings.append([bm.verts.new(v) for v in _ring(cx, y, hw, zb, zt, n, pp, off)])
    for a, b in zip(rings, rings[1:]):
        for i in range(n):
            if segs is not None and i not in segs:
                continue
            j = (i + 1) % n
            f = bm.faces.new((a[i], a[j], b[j], b[i]))
    if caps and segs is None:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
    bm.normal_update()
    # Orient outward: compare with direction from the station's axis.
    for f in bm.faces:
        c = f.calc_center_median()
        if len(f.verts) > 4:
            continue
        st = min(stations, key=lambda s: abs(s[0] - c.y))
        axis = Vector((cx, c.y, (st[2] + st[3]) / 2))
        if f.normal.dot(c - axis) < 0:
            f.normal_flip()
    if caps and segs is None:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def loft(name, stations, key="Body", parent=None, smooth=0.7, **kw):
    return _obj(name, loft_bm(stations, **kw), key, parent, smooth)


def box(name, size, loc, key="Body", parent=None, rot=(0, 0, 0), taper=None):
    """Box of `size` centred at `loc`. taper=(sx, sz) scales the +Y end face (wedges, sloped plates)."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        if taper and v.co.y > 0:
            v.co.x *= taper[0]
            v.co.z *= taper[1]
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    bmesh.ops.transform(bm, matrix=Matrix.Translation(loc) @ _rot(rot), verts=bm.verts)
    return _obj(name, bm, key, parent)


def _rot(r):
    from mathutils import Euler
    return Euler(r, 'XYZ').to_matrix().to_4x4()


def cyl(name, radius, depth, loc, axis="Z", key="Dark", parent=None, segs=12, radius2=None, smooth=0.9):
    """Cylinder (or cone with radius2) along a world axis, centred at loc."""
    segs = max(segs, int(round(segs * KIT.get("seg_scale", 1.0))))
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=segs, radius1=radius,
                          radius2=radius if radius2 is None else radius2, depth=depth)
    r = {"Z": (0, 0, 0), "X": (0, math.pi / 2, 0), "Y": (math.pi / 2, 0, 0), "-Y": (-math.pi / 2, 0, 0)}[axis]
    bmesh.ops.transform(bm, matrix=Matrix.Translation(loc) @ _rot(r), verts=bm.verts)
    return _obj(name, bm, key, parent, smooth)


def poly(name, verts, faces, key="Body", parent=None, smooth=None):
    bm = bmesh.new()
    vs = [bm.verts.new(v) for v in verts]
    for f in faces:
        bm.faces.new([vs[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obj(name, bm, key, parent, smooth)


def rotor(prefix_name, pivot, blades, radius, chord, root_r=0.45, thick=0.07, tip_chord=None, key="Dark", droop=0.0):
    """Blades (local to the pivot, spinning about local Z) plus a hub. Returns the list of objects."""
    out = []
    tip_chord = tip_chord or chord
    for i in range(blades):
        a = 2 * math.pi * i / blades
        v = [(root_r, -chord / 2, -thick / 2), (radius, -tip_chord / 2, -thick / 2 - droop),
             (radius, tip_chord / 2, -thick / 2 - droop), (root_r, chord / 2, -thick / 2),
             (root_r, -chord / 2, thick / 2), (radius, -tip_chord / 2, thick / 2 - droop),
             (radius, tip_chord / 2, thick / 2 - droop), (root_r, chord / 2, thick / 2)]
        rz = Matrix.Rotation(a, 3, 'Z')
        v = [tuple(rz @ Vector(p)) for p in v]
        out.append(poly(f"{prefix_name}_Blade{i + 1}", v,
                        [(0, 1, 2, 3), (4, 7, 6, 5), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)],
                        key, pivot))
    return out


def spin(pivot, turns=1.0, frames=24):
    """Linear rotation_euler.z keys, frame 1 -> frames+1, one loop (as the Apache)."""
    sc = bpy.context.scene
    sc.frame_start, sc.frame_end = 1, frames
    pivot.rotation_euler.z = 0
    pivot.keyframe_insert("rotation_euler", index=2, frame=1)
    pivot.rotation_euler.z = 2 * math.pi * turns
    pivot.keyframe_insert("rotation_euler", index=2, frame=frames + 1)
    pivot.rotation_euler.z = 0
    a = pivot.animation_data.action
    try:
        fcs = list(a.fcurves)
    except Exception:
        fcs = [fc for l in a.layers for s in l.strips for cb in s.channelbags for fc in cb.fcurves]
    for fc in fcs:
        for k in fc.keyframe_points:
            k.interpolation = 'LINEAR'
    return a.name


def stats():
    dg = bpy.context.evaluated_depsgraph_get()
    tris = 0
    for o in KIT["col"].all_objects:
        if o.type == 'MESH':
            me = o.evaluated_get(dg).to_mesh()
            me.calc_loop_triangles()
            tris += len(me.loop_triangles)
            o.evaluated_get(dg).to_mesh_clear()
    return {"meshes": sum(o.type == 'MESH' for o in KIT["col"].all_objects), "tris": tris}


def preview(path, elev=50, azim=-35, dist=None, res=(900, 600), target=None):
    """Workbench render from a temporary camera (removed afterwards). elev/azim in degrees; azim 0 looks from the front."""
    sc = bpy.context.scene
    objs = [o for o in KIT["col"].all_objects if o.type == 'MESH']
    pts = [o.matrix_world @ Vector(c) for o in objs for c in o.bound_box]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    tgt = Vector(target) if target else (lo + hi) / 2
    dist = dist or (hi - lo).length * 1.25
    e, a = math.radians(elev), math.radians(azim)
    cam_loc = tgt + Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e))) * dist
    cd = bpy.data.cameras.new("TMP_PreviewCam")
    cam = bpy.data.objects.new("TMP_PreviewCam", cd)
    sc.collection.objects.link(cam)
    cam.location = cam_loc
    cam.rotation_euler = (tgt - cam_loc).to_track_quat('-Z', 'Y').to_euler()
    cd.lens = 50
    prev = (sc.camera, sc.render.engine, sc.render.resolution_x, sc.render.resolution_y, sc.render.filepath)
    sc.camera = cam
    sc.render.engine = 'BLENDER_WORKBENCH'
    sh = sc.display.shading
    sh.light, sh.color_type = 'STUDIO', 'MATERIAL'
    sh.show_shadows, sh.show_cavity = True, True
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.filepath = path
    try:
        bpy.ops.render.render(write_still=True)
    finally:
        sc.camera, sc.render.engine, sc.render.resolution_x, sc.render.resolution_y, sc.render.filepath = prev
        bpy.data.objects.remove(cam)
        bpy.data.cameras.remove(cd)
    return path


def auto_groups(body_active, pivots, extra=None):
    """export_glb groups: each pivot's descendant meshes -> "<pivot>_Mesh" (active = first, sorted), the rest -> body.
    extra: {"NewName": [mesh names]} for static sub-groups that must stay separate. Hull mesh named <P>_Body."""
    meshes = {o.name for o in KIT["col"].all_objects if o.type == 'MESH'}
    groups, used = {}, set()
    for p in pivots:
        names = sorted(o.name for o in bpy.data.objects[p].children_recursive if o.type == 'MESH')
        # Keep only meshes whose nearest pivot ancestor is this one (nested pivots get their own group).
        names = [n for n in names if _nearest_pivot(bpy.data.objects[n], pivots) == p]
        if names:
            groups[p + "_Mesh"] = (names[0], names)
            used.update(names)
    for k, names in (extra or {}).items():
        groups[k] = (names[0], names)
        used.update(names)
    rest = sorted(meshes - used)
    if rest:
        groups[KIT["prefix"] + "_Body"] = (body_active if body_active in rest else rest[0], rest)
    return groups


def _nearest_pivot(o, pivots):
    p = o.parent
    while p is not None:
        if p.name in pivots:
            return p.name
        p = p.parent
    return None


def plate(name, pts, thick, key="Body", parent=None, bevel_tip=False):
    """Slab from a planar outline (list of 3D points, in order). Extruded +/- thick/2 along the outline's normal."""
    bm = bmesh.new()
    vs = [bm.verts.new(Vector(p)) for p in pts]
    f = bm.faces.new(vs)
    f.normal_update()
    n = f.normal.copy()
    for v in vs:
        v.co -= n * thick / 2
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    nv = [g for g in r["geom"] if isinstance(g, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=n * thick, verts=nv)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obj(name, bm, key, parent)


def mirror_x(pts):
    return [(-p[0], p[1], p[2]) for p in reversed(pts)]


def prism_x(name, profile, x0, x1, key="Body", parent=None):
    """Side profile [(y, z), ...] (any winding) extruded across X from x0 to x1: hulls, tracks, plates."""
    bm = bmesh.new()
    a = [bm.verts.new((x0, y, z)) for y, z in profile]
    b = [bm.verts.new((x1, y, z)) for y, z in profile]
    bm.faces.new(a)
    bm.faces.new(list(reversed(b)))
    n = len(profile)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obj(name, bm, key, parent)


def frustum(name, outline, z0, z1, key="Body", parent=None, top_scale=1.0, top_shift=(0.0, 0.0)):
    """Top-view outline [(x, y), ...] extruded up from z0 to z1; the top is scaled about the outline centre
    (sloped sides) and shifted by top_shift. Turrets, cabs, boxes with sloped faces."""
    cx = sum(p[0] for p in outline) / len(outline)
    cy = sum(p[1] for p in outline) / len(outline)
    bm = bmesh.new()
    a = [bm.verts.new((x, y, z0)) for x, y in outline]
    b = [bm.verts.new((cx + (x - cx) * top_scale + top_shift[0], cy + (y - cy) * top_scale + top_shift[1], z1))
         for x, y in outline]
    bm.faces.new(a)
    bm.faces.new(list(reversed(b)))
    n = len(outline)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((a[i], a[j], b[j], b[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obj(name, bm, key, parent)


def grousers(name, x0, x1, y0, y1, z, pitch=0.3, size=(0.09, 0.05), key="Track", parent=None):
    """Track shoes: one mesh of thin bars across X on a track's top run, every `pitch` metres from y0 to y1."""
    bm = bmesh.new()
    n = int((y1 - y0) / pitch) + 1
    for i in range(n):
        y = y0 + i * pitch
        r = bmesh.ops.create_cube(bm, size=1.0)
        vs = r["verts"]
        for v in vs:
            v.co = Vector(((x0 + x1) / 2 + v.co.x * abs(x1 - x0), y + v.co.y * size[0], z + v.co.z * size[1]))
    return _obj(name, bm, key, parent)


def tube(name, p0, p1, stations, key="Body", parent=None, n=8, squash=1.0, smooth=0.9, caps=True):
    """Tapered tube along any segment p0 -> p1 (limbs, booms, missiles). stations: [(t 0..1, radius), ...].
    squash scales the cross-section's second axis (oval limbs, flat booms)."""
    a, b = Vector(p0), Vector(p1)
    ax = (b - a).normalized()
    ref = Vector((0, 0, 1)) if abs(ax.z) < 0.9 else Vector((0, 1, 0))
    u = ax.cross(ref).normalized()
    v = ax.cross(u).normalized()
    bm = bmesh.new()
    rings = []
    for t, r in stations:
        c = a.lerp(b, t)
        rings.append([bm.verts.new(c + (u * math.cos(2 * math.pi * k / n) + v * math.sin(2 * math.pi * k / n) * squash) * r)
                      for k in range(n)])
    for r0, r1 in zip(rings, rings[1:]):
        for k in range(n):
            bm.faces.new((r0[k], r0[(k + 1) % n], r1[(k + 1) % n], r1[k]))
    if caps:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return _obj(name, bm, key, parent, smooth)


def blob(name, loc, radii, key="Body", parent=None, segs=10, rings=6, rot=(0, 0, 0), zcut=None, smooth=0.9):
    """Ellipsoid (heads, helmets, fuselage ends). zcut: drop vertices below this local z (domes), capped flat."""
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0)
    bmesh.ops.scale(bm, vec=Vector(radii), verts=bm.verts)
    if zcut is not None:
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        res = bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, zcut), plane_no=(0, 0, 1), clear_inner=True)
        edges = [e for e in res["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        if edges:
            bmesh.ops.edgeloop_fill(bm, edges=edges)
    bmesh.ops.transform(bm, matrix=Matrix.Translation(loc) @ _rot(rot), verts=bm.verts)
    return _obj(name, bm, key, parent, smooth)
