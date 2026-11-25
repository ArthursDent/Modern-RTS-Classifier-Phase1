"""Medium UAS control pickup, without the base Technical's direct-fire weapon.

Fresh Blender file after model_kit.py, __file__ set to this path. Flying UAVs are
separate existing assets; this equipment does not add stock or deployment rules.
"""
from pathlib import Path
exec(Path(__file__).with_name('technical_build.py').read_text())
for obj in list(gun.children_recursive)+[gun,bpy.data.objects['TP_Pedestal'],bpy.data.objects['TP_CargoBox']]:
    bpy.data.objects.remove(obj,do_unlink=True)
for obj in list(KIT['col'].all_objects):
    if obj.name.startswith('TP_CargoStrap'): bpy.data.objects.remove(obj,do_unlink=True)
for obj in list(KIT['col'].all_objects):
    if obj.name.startswith('TP_'): obj.name='MU_'+obj.name[3:]
KIT['root'].name='MediumUASTeam_Root'
KIT['col'].name='MediumUASTeam'
KIT.update(unit='MediumUASTeam',prefix='MU')
for material in bpy.data.materials:
    if material.name.startswith('M_TP_'): material.name='M_MU_'+material.name[5:]
for action in bpy.data.actions:
    if action.name.startswith('TP_'): action.name='MU_'+action.name[3:]
mat('Electronics',(.13,.17,.16,1))
mat('Screen',(.035,.23,.28,1))
mat('Mark',(.65,.72,.68,1))

# A compact shelter behind the cab, with rear-facing flight-control console.
box('MU_EquipmentShelter',(1.38,.95,1.05),(0,1.22,1.58),'Body',hull)
box('MU_ShelterRoof',(1.48,1.03,.07),(0,1.22,2.15),'Steel',hull)
box('MU_ConsoleBack',(1.2,.08,.62),(0,1.73,1.73),'Electronics',hull)
for side in (-1,1):
    box(f'MU_ScreenFrame{side}',(.47,.075,.34),(side*.29,1.79,1.78),'Dark',hull)
    box(f'MU_Screen{side}',(.39,.018,.26),(side*.29,1.835,1.78),'Screen',hull)
    for i in range(3):
        box(f'MU_ScreenTrace{side}_{i}',(.22-i*.035,.008,.012),(side*.29,1.85,1.71+i*.065),'Mark',hull)
box('MU_ControlShelf',(1.22,.34,.06),(0,1.92,1.39),'Electronics',hull)
for side in (-1,1):
    cyl(f'MU_Stick{side}',.025,.09,(side*.35,1.96,1.46),'Z','Dark',hull,segs=8)
    cyl(f'MU_ControlKnob{side}',.04,.04,(side*.35,1.96,1.52),'Z','Trim',hull,segs=8)
    box(f'MU_Keypad{side}',(.22,.15,.02),(side*.12,1.96,1.435),'Trim',hull)
    for i in range(4):
        box(f'MU_Vent{side}_{i}',(.02,.47,.035),(side*.705,1.17,1.43+i*.1),'Dark',hull)
    box(f'MU_ShelterLatch{side}',(.04,.11,.09),(side*.72,1.58,1.82),'Steel',hull)

# Low protective rear case and an obvious UAV silhouette on the lid.
box('MU_TransitCase',(1.36,.45,.4),(0,2.27,1.27),'Electronics',hull)
box('MU_TransitLid',(1.42,.49,.045),(0,2.27,1.495),'Steel',hull)
box('MU_CaseMarkFuselage',(.04,.3,.012),(0,2.27,1.526),'Mark',hull)
box('MU_CaseMarkWing',(.73,.05,.012),(0,2.24,1.526),'Mark',hull)
box('MU_CaseMarkTail',(.26,.035,.012),(0,2.38,1.526),'Mark',hull)
for side in (-1,1):
    box(f'MU_CaseLatch{side}',(.09,.035,.1),(side*.47,2.51,1.32),'Trim',hull)
    box(f'MU_CaseHandle{side}',(.035,.18,.06),(side*.715,2.27,1.31),'Dark',hull)
    if side>0:
        box(f'MU_SideCase{side}',(.3,.9,.36),(side*.79,1.83,1.2),'Body',hull)
        box(f'MU_SideCaseLid{side}',(.33,.93,.04),(side*.79,1.83,1.4),'Steel',hull)

# Short mast, directional data panel and two whip antennas. Static equipment;
# no radar sweep or automatic deployment is implied by the model.
cyl('MU_MastFoot',.13,.11,(-.55,.9,2.25),'Z','Steel',hull,segs=12)
cyl('MU_DataMast',.055,.91,(-.55,.9,2.72),'Z','Dark',hull,segs=10)
cyl('MU_MastCollar',.085,.07,(-.55,.9,2.45),'Z','Steel',hull,segs=10)
box('MU_DataPanel',(.6,.13,.55),(-.55,.83,3.02),'Electronics',hull)
box('MU_PanelFace',(.53,.025,.48),(-.55,.75,3.02),'Mark',hull)
for x in (-.68,-.42):
    box(f'MU_PanelGridX{x}',(.012,.01,.44),(x,.731,3.02),'Steel',hull)
box('MU_PanelGridZ',(.48,.01,.012),(-.55,.731,3.02),'Steel',hull)
for i,(x,y,height) in enumerate(((.54,.93,.83),(.53,1.52,.58))):
    cyl(f'MU_WhipFoot{i}',.055,.12,(x,y,2.24),'Z','Trim',hull,segs=8)
    cyl(f'MU_Whip{i}',.014,height,(x,y,2.3+height/2),'Z','Dark',hull,segs=6)
box('MU_Receiver',(.35,.4,.18),(.14,1.17,2.28),'Electronics',hull)
for i in range(3):
    box(f'MU_ReceiverFin{i}',(.37,.025,.11),(.14,1.04+i*.12,2.4),'Steel',hull)

# A compact power unit and cable trunking, with no separate generator rules.
box('MU_PowerUnit',(.3,.85,.42),(-.845,1.83,1.65),'Electronics',hull)
for i in range(4):
    box(f'MU_PowerVent{i}',(.02,.5,.025),(-1.005,1.83,1.52+i*.085),'Dark',hull)
box('MU_CableTrunk',(.065,.7,.06),(-.57,1.78,1.05),'Trim',hull)
for side in (-1,1):
    box(f'MU_UnitBadge{side}',(.024,.48,.29),(side*.966,-.16,1.18),'Electronics',hull)
    box(f'MU_BadgeWing{side}',(.02,.34,.045),(side*.984,-.16,1.2),'Mark',hull)
    box(f'MU_BadgeBody{side}',(.02,.045,.2),(side*.984,-.16,1.18),'Mark',hull)
    box(f'MU_BadgeTail{side}',(.02,.14,.025),(side*.984,-.16,1.09),'Mark',hull)

bpy.context.view_layer.update()
points=[o.matrix_world @ Vector(c) for o in KIT['col'].all_objects if o.type=='MESH' for c in o.bound_box]
assert all(abs(p.x)<1.3 and abs(p.y)<2.85 and -.035<=p.z<3.5 for p in points),'Unexpected UAS pickup bounds'
assert bpy.data.objects.get('gun') is None,'UAS pickup must have no direct-fire gun'
result=stats()
assert result['tris']<4000,result
