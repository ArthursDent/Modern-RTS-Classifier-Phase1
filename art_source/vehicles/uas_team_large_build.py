"""Long Range UAS control pickup: enclosed shelter and fixed communications dish.

Fresh file after model_kit.py; __file__ points here. Flying UAVs are separate
existing assets. Communications hardware is decorative, not new game rules.
"""
from pathlib import Path
exec(Path(__file__).with_name('technical_build.py').read_text())
for obj in list(gun.children_recursive)+[gun,bpy.data.objects['TP_Pedestal'],bpy.data.objects['TP_CargoBox']]:
    bpy.data.objects.remove(obj,do_unlink=True)
for obj in list(KIT['col'].all_objects):
    if obj.name.startswith('TP_CargoStrap'): bpy.data.objects.remove(obj,do_unlink=True)
for obj in list(KIT['col'].all_objects):
    if obj.name.startswith('TP_'): obj.name='LU_'+obj.name[3:]
KIT['root'].name='LongRangeUASTeam_Root'
KIT['col'].name='LongRangeUASTeam'
KIT.update(unit='LongRangeUASTeam',prefix='LU')
for material in bpy.data.materials:
    if material.name.startswith('M_TP_'): material.name='M_LU_'+material.name[5:]
for action in bpy.data.actions:
    if action.name.startswith('TP_'): action.name='LU_'+action.name[3:]
mat('Electronics',(.13,.17,.16,1))
mat('Dish',(.54,.58,.52,1))
mat('Mark',(.65,.72,.68,1))

# Tall shelter with clipped roof shoulders: different from the open Medium console.
prism_x('LU_Shelter',[(.65,1.02),(.65,2.25),(.77,2.45),(2.35,2.45),
                     (2.47,2.25),(2.47,1.02)],-.89,.89,'Body',hull)
box('LU_ShelterRoof',(1.84,1.61,.07),(0,1.56,2.49),'Steel',hull)
for side in (-1,1):
    box(f'LU_ShelterCorner{side}',(.07,.075,1.22),(side*.87,2.43,1.67),'Steel',hull)
    box(f'LU_SideWindowFrame{side}',(.026,.63,.35),(side*.906,1.12,2.03),'Steel',hull)
    box(f'LU_SideWindow{side}',(.03,.54,.27),(side*.924,1.12,2.03),'Glass',hull)
    box(f'LU_VentPanel{side}',(.025,.52,.63),(side*.906,1.97,1.85),'Electronics',hull)
    for i in range(5):
        box(f'LU_VentSlat{side}_{i}',(.04,.43,.035),(side*.929,1.97,1.61+i*.11),'Steel',hull)
    for y in (.86,2.24):
        box(f'LU_RoofClamp{side}_{y}',(.1,.1,.13),(side*.86,y,2.43),'Trim',hull)
box('LU_RearDoor',(.69,.035,1.13),(0,2.49,1.69),'Electronics',hull)
box('LU_DoorFrameTop',(.8,.05,.065),(0,2.515,2.29),'Steel',hull)
for x in (-.38,.38):
    box(f'LU_DoorFrame{x}',(.06,.05,1.15),(x,2.515,1.7),'Steel',hull)
box('LU_DoorWindow',(.42,.025,.26),(0,2.52,2.01),'Glass',hull)
box('LU_DoorHandle',(.12,.06,.045),(.23,2.55,1.63),'Steel',hull)
for z in (1.36,2.09):
    box(f'LU_DoorHinge{z}',(.08,.06,.08),(-.31,2.55,z),'Steel',hull)
box('LU_AccessStep',(.75,.27,.1),(0,2.68,.83),'Steel',hull)
for x in (-.26,0,.26):
    box(f'LU_StepTread{x}',(.025,.23,.015),(x,2.68,.89),'Trim',hull)

# Communications dish, with a concave face, thin rear skin, feed horn and struts.
# It is fixed in a display pose; there is no deployment or tracking animation.
dish = empty('LU_DishMount',(0,1.55,3.05),parent=hull,rot=(math.pi/4,0,0))
cyl('LU_DishPedestal',.12,.48,(0,1.55,2.76),'Z','Electronics',hull,segs=12,radius2=.08)
cyl('LU_DishFoot',.23,.1,(0,1.55,2.58),'Z','Steel',hull,segs=12)
segments=20
verts=[]
for offset in (0,-.035):
    verts.append((0,0,offset))
    for radius,z in ((.3,.045),(.65,.22)):
        for i in range(segments):
            a=i*math.tau/segments
            verts.append((radius*math.cos(a),radius*math.sin(a),z+offset))
faces=[]
for shell_offset in (0,41):
    for i in range(segments):
        j=(i+1)%segments
        faces.append((shell_offset,shell_offset+1+i,shell_offset+1+j))
        faces.append((shell_offset+1+i,shell_offset+21+i,shell_offset+21+j,shell_offset+1+j))
for i in range(segments):
    j=(i+1)%segments
    faces.append((21+i,62+i,62+j,21+j))
poly('LU_DishBowl',verts,faces,'Dish',dish)
for side in (-1,1):
    box(f'LU_FeedStrut{side}',(.68,.025,.025),(side*.28,0,.34),'Steel',dish,rot=(0,side*.5,0))
cyl('LU_FeedHorn',.065,.13,(0,0,.51),'Z','Electronics',dish,segs=10)
cyl('LU_FeedCap',.052,.018,(0,0,.584),'Z','Glass',dish,segs=10)

# Receiver/filter hardware and independent whips on the shelter roof.
box('LU_RadioBox',(.44,.52,.22),(-.52,.97,2.64),'Electronics',hull)
for i in range(4):
    box(f'LU_RadioFin{i}',(.46,.035,.13),(-.52,.78+i*.12,2.8),'Steel',hull)
for i,(x,y,height) in enumerate(((.64,.89,.77),(.66,2.12,.56))):
    cyl(f'LU_WhipBase{i}',.065,.1,(x,y,2.58),'Z','Trim',hull,segs=8)
    cyl(f'LU_Whip{i}',.014,height,(x,y,2.64+height/2),'Z','Dark',hull,segs=6)
box('LU_CableTrunk',(.06,.9,.05),(.5,1.51,2.555),'Trim',hull)

# UAV markings: wing, fuselage and separate tail, with two range bars.
for side in (-1,1):
    box(f'LU_UnitBadge{side}',(.025,.47,.32),(side*.966,-.17,1.18),'Electronics',hull)
    box(f'LU_BadgeWing{side}',(.02,.34,.04),(side*.986,-.17,1.2),'Mark',hull)
    box(f'LU_BadgeBody{side}',(.02,.04,.22),(side*.986,-.17,1.18),'Mark',hull)
    box(f'LU_BadgeTail{side}',(.02,.14,.025),(side*.986,-.17,1.09),'Mark',hull)
    for i in range(2):
        box(f'LU_RangeBar{side}_{i}',(.02,.18,.025),(side*.986,-.52-i*.07,1.18),'Mark',hull)
box('LU_RearBadge',(.38,.025,.27),(.58,2.5,1.86),'Electronics',hull)
box('LU_RearWing',(.29,.015,.035),(.58,2.52,1.89),'Mark',hull)
box('LU_RearFuselage',(.035,.015,.2),(.58,2.52,1.86),'Mark',hull)
box('LU_RearTail',(.12,.015,.025),(.58,2.52,1.78),'Mark',hull)

bpy.context.view_layer.update()
points=[o.matrix_world @ Vector(c) for o in KIT['col'].all_objects if o.type=='MESH' for c in o.bound_box]
assert all(abs(p.x)<1.3 and abs(p.y)<2.85 and -.035<=p.z<3.85 for p in points),'Unexpected Long Range UAS bounds'
assert bpy.data.objects.get('gun') is None,'UAS pickup must not have a direct-fire gun'
result=stats()
assert result['tris']<4000,result
