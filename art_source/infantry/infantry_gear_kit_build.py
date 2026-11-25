"""Infantry role gear: socket-mounted props for the existing rifleman rig (four role
props plus Javelin and SA-7 shoulder launchers for the *_heavy clips).

Run in Blender after opening art_source/infantry/rifleman.blend and exec'ing
art_source/pipeline/model_kit.py; then save as infantry_gear_kit.blend (the rifleman
stays in that file as a fit reference and is never exported).

Back props are authored in the rifleman's REST pose (front -Y, up +Z, back +Y), then
their mesh data is moved into Socket_Back's rest frame, so each GLB attaches as an
identity child of Socket_Back and follows the Chest bone. The hand controller is
authored directly in Socket_Hand_R's frame (same convention as the rifle: grip at the
origin, device toward +X, top +Y). Flat palette materials like the rifle; no atlas.
"""
import bpy, math
from mathutils import Matrix

kit_begin('InfantryGear', 'IG')
for key, color in {'Gear': (.16, .15, .09, 1), 'Dark': (.025, .025, .022, 1),
                   'Steel': (.22, .22, .21, 1), 'Wood': (.12, .08, .045, 1),
                   'Orange': (.75, .23, .03, 1), 'Tan': (.42, .35, .22, 1),
                   'Screen': (.03, .09, .13, 1),
                   'Olive': (.13, .14, .07, 1), 'Green': (.07, .10, .05, 1)}.items():
    mat(key, color)

rig = bpy.data.objects['Rig']
rig.data.pose_position = 'REST'
bpy.context.view_layer.update()
socket_rest = {s: bpy.data.objects[s].matrix_world.copy() for s in ('Socket_Back', 'Socket_Hand_R')}
rig.data.pose_position = 'POSE'
bpy.context.view_layer.update()

PROPS = {  # root name: (exported file, socket, authored in rest world space?)
    'IG_Engineer_Root': ('engineer_pack', 'Socket_Back', True),
    'IG_OperatorPack_Root': ('operator_pack', 'Socket_Back', True),
    'IG_Controller_Root': ('drone_controller', 'Socket_Hand_R', False),
    'IG_Command_Root': ('command_radio', 'Socket_Back', True),
    'IG_Javelin_Root': ('javelin_launcher', 'Socket_Hand_R', False),
    'IG_SA7_Root': ('sa7_launcher', 'Socket_Hand_R', False),
}
roots = {name: empty(name, (0, 0, 0)) for name in PROPS}
for r in roots.values():
    r.empty_display_size = .08

# --- Engineer: entrenching tool, demolition satchel, det-cord coil, pry bar ----------------
E = roots['IG_Engineer_Root']
# Carried blade-down on the pack face so nothing rises behind the helmet.
cyl('IG_E_ToolHandle', .014, .30, (-.055, .300, 1.30), 'Z', 'Wood', E, segs=8)
box('IG_E_ToolGrip', (.09, .022, .025), (-.055, .300, 1.45), 'Wood', E)
box('IG_E_ToolBlade', (.14, .016, .16), (-.055, .302, 1.07), 'Steel', E)
box('IG_E_ToolNeck', (.04, .02, .04), (-.055, .301, 1.165), 'Steel', E)
for z in (1.22, 1.38):
    box(f'IG_E_ToolStrap{z}', (.06, .03, .025), (-.055, .292, z), 'Dark', E)
box('IG_E_Satchel', (.085, .19, .20), (-.170, .215, 1.25), 'Gear', E)
box('IG_E_SatchelFlap', (.090, .195, .07), (-.172, .215, 1.33), 'Gear', E)
box('IG_E_SatchelBand', (.092, .196, .025), (-.172, .215, 1.215), 'Orange', E)
for r, z in ((.085, 1.435), (.072, 1.455)):
    cyl(f'IG_E_Coil{r}', r, .022, (0, .215, z), 'Z', 'Orange', E, segs=14)
cyl('IG_E_CoilCore', .045, .05, (0, .215, 1.445), 'Z', 'Dark', E, segs=10)
tube('IG_E_PryBar', (.150, .200, 1.06), (.150, .245, 1.60), [(0, .013), (1, .013)], 'Steel', E, n=6)
box('IG_E_PryClaw', (.03, .07, .025), (.150, .262, 1.615), 'Steel', E, rot=(.5, 0, 0))

# --- Drone operator: hard case over the pack, folded quadcopter strapped on top -----------
P = roots['IG_OperatorPack_Root']
box('IG_P_Case', (.28, .11, .34), (.005, .322, 1.29), 'Tan', P)
box('IG_P_CaseRim', (.29, .118, .03), (.005, .322, 1.38), 'Dark', P)
for x in (-.08, .09):
    box(f'IG_P_Latch{x}', (.035, .012, .045), (x, .382, 1.38), 'Steel', P)
box('IG_P_Handle', (.12, .02, .025), (.005, .322, 1.475), 'Dark', P)
box('IG_P_QuadBody', (.10, .16, .05), (-.03, .30, 1.51), 'Dark', P)
cyl('IG_P_QuadCamera', .022, .03, (-.03, .21, 1.50), 'Y', 'Screen', P, segs=10)
for sx in (-1, 1):
    for sy in (-1, 1):
        tube(f'IG_P_Arm{sx}{sy}', (-.03 + sx * .045, .30 + sy * .06, 1.51),
             (-.03 + sx * .06, .30 + sy * .14, 1.51), [(0, .012), (1, .010)], 'Dark', P, n=6)
        box(f'IG_P_Prop{sx}{sy}', (.012, .16, .005), (-.03 + sx * .07, .30 + sy * .07, 1.538), 'Steel', P)
for y in (.25, .35):
    box(f'IG_P_Strap{y}', (.12, .022, .062), (-.03, y, 1.51), 'Gear', P)
tube('IG_P_Antenna', (.12, .35, 1.47), (.12, .35, 1.82), [(0, .008), (1, .005)], 'Dark', P, n=6)
box('IG_P_AntennaPanel', (.06, .012, .09), (.12, .35, 1.86), 'Dark', P)

# --- Drone controller in Socket_Hand_R's frame --------------------------------------------
C = roots['IG_Controller_Root']
cyl('IG_C_Grip', .018, .11, (0, -.045, 0), 'Y', 'Dark', C, segs=8)
box('IG_C_Body', (.21, .035, .14), (.07, .025, 0), 'Dark', C)
box('IG_C_Screen', (.13, .006, .09), (.07, .045, 0), 'Screen', C)
for z in (-.055, .055):
    cyl(f'IG_C_Stick{z}', .009, .02, (.005, .05, z), 'Y', 'Steel', C, segs=6)
    tube(f'IG_C_Antenna{z}', (.175, .03, z * .8), (.27, .03, z * 1.3), [(0, .007), (1, .005)], 'Steel', C, n=6)

# --- Commander: second manpack radio, long bent whip, map case ----------------------------
K = roots['IG_Command_Root']
box('IG_K_Radio', (.13, .07, .22), (-.055, .315, 1.25), 'Gear', K)
box('IG_K_RadioFace', (.11, .012, .09), (-.055, .353, 1.31), 'Dark', K)
for x in (-.085, -.035):
    cyl(f'IG_K_Knob{x}', .011, .02, (x, .362, 1.28), 'Y', 'Steel', K, segs=6)
tube('IG_K_WhipBase', (-.09, .315, 1.36), (-.09, .315, 1.52), [(0, .014), (1, .010)], 'Dark', K, n=6)
tube('IG_K_Whip', (-.09, .315, 1.52), (-.09, .42, 2.25), [(0, .008), (1, .004)], 'Dark', K, n=5)
tube('IG_K_WhipTip', (-.09, .42, 2.25), (-.09, .56, 2.42), [(0, .004), (1, .003)], 'Dark', K, n=5)
box('IG_K_MapCase', (.035, .17, .24), (.150, .215, 1.23), 'Tan', K)
box('IG_K_MapFlap', (.038, .172, .06), (.151, .215, 1.33), 'Gear', K)

# --- Shoulder launchers in Socket_Hand_R's frame, fitted to the *_heavy clips ---------------
# Measured in aim_heavy: left hand at local (+.29, 0, 0); right shoulder top y +.14 at x -.28..-.42;
# face at z <= -.08. Tube rests on the shoulder (axis +X forward, +Y up), right of the face.
J = roots['IG_Javelin_Root']
JY = .235  # Tube axis height above the grip: clears the carry-pose shoulder (top +.165).
cyl('IG_J_Tube', .068, 1.12, (.04, JY, .02), 'X', 'Olive', J, segs=14)
cyl('IG_J_RearCap', .135, .12, (-.56, JY, .02), 'X', 'Dark', J, segs=14)
cyl('IG_J_FrontCap', .125, .10, (.64, JY, .02), 'X', 'Dark', J, segs=14)
for x in (-.25, .45):
    cyl(f'IG_J_Band{x}', .074, .03, (x, JY, .02), 'X', 'Tan', J, segs=14)
# Sight unit starts ahead of the face (head reaches x +.025 in idle_heavy).
box('IG_J_CLU', (.30, .17, .13), (.21, JY-.03, -.10), 'Olive', J)
cyl('IG_J_CLULens', .045, .05, (.38, JY-.01, -.10), 'X', 'Screen', J, segs=10)
cyl('IG_J_Eyepiece', .03, .06, (.035, JY, -.10), 'X', 'Dark', J, segs=8)
for x in (0, .305):  # Front handle sits just ahead of the left wrist in the carry clips.
    box(f'IG_J_Handle{x}', (.03, .15, .03), (x, .04, -.01), 'Dark', J)
box('IG_J_HandleBar', (.345, .03, .04), (.1525, .115, -.03), 'Dark', J)
box('IG_J_Sling', (.70, .012, .03), (.04, JY-.078, .095), 'Dark', J)

S = roots['IG_SA7_Root']
SY = .20  # Tube axis height: bottom at +.164, above the carry-pose shoulder.
cyl('IG_S_Tube', .036, 1.40, (-.02, SY, -.02), 'X', 'Green', S, segs=12)
cyl('IG_S_FrontCap', .046, .07, (.70, SY, -.02), 'X', 'Dark', S, segs=12)
cyl('IG_S_RearBell', .052, .06, (-.73, SY, -.02), 'X', 'Dark', S, segs=12)
box('IG_S_Grip', (.03, .15, .03), (.012, .045, -.01), 'Dark', S)
box('IG_S_Gripstock', (.34, .05, .04), (.15, .14, -.02), 'Green', S)  # Meets the tube underside (+.164).
box('IG_S_Foregrip', (.03, .10, .03), (.30, .07, -.01), 'Green', S)
# Thermal battery forward of the left hand, under the tube.
cyl('IG_S_Battery', .028, .13, (.43, .136, -.02), 'X', 'Tan', S, segs=10)
box('IG_S_SightPost', (.012, .07, .012), (.42, SY+.06, -.055), 'Dark', S)
box('IG_S_SightFrame', (.012, .05, .05), (.42, SY+.09, -.06), 'Dark', S)
box('IG_S_RearSight', (.02, .05, .02), (.05, SY+.05, -.055), 'Dark', S)
for x in (-.40, .30):
    cyl(f'IG_S_Band{x}', .039, .025, (x, SY, -.02), 'X', 'Dark', S, segs=12)

# Move back props into their socket's rest frame; join parts by material per prop.
window = bpy.context.window_manager.windows[0]
area = next(a for a in window.screen.areas if a.type == 'VIEW_3D')
region = next(r for r in area.regions if r.type == 'WINDOW')
for name, (_, socket, rest_space) in PROPS.items():
    root = roots[name]
    parts = [o for o in root.children if o.type == 'MESH']
    if rest_space:
        inverse = socket_rest[socket].inverted()
        for o in parts:
            o.data.transform(inverse @ o.matrix_world)
            o.matrix_world = Matrix.Identity(4)
            o.parent = root
    groups = {}
    for o in parts:
        groups.setdefault(o.data.materials[0].name, []).append(o)
    with bpy.context.temp_override(window=window, area=area, region=region):
        for material, members in groups.items():
            bpy.ops.object.select_all(action='DESELECT')
            for o in members:
                o.select_set(True)
            bpy.context.view_layer.objects.active = members[0]
            if len(members) > 1:
                bpy.ops.object.join()
            members[0].name = name.removesuffix('_Root') + '_' + material.removeprefix('M_IG_')
    # Preview attachment: identity child of the socket, so the prop follows the posed bone.
    root.parent = bpy.data.objects[socket]
    root.matrix_parent_inverse = Matrix.Identity(4)
    root.location, root.rotation_euler = (0, 0, 0), (0, 0, 0)
bpy.context.view_layer.update()
result = stats()
assert result['tris'] < 4000, result
