"""Engineer Technical: armed pickup with engineering tools and work equipment.

Fresh file after model_kit.py, __file__ set to this path. Keep the catalogue's
machine gun and wheel pivots; tools are decorative, not new gameplay abilities.
"""
from pathlib import Path
exec(Path(__file__).with_name('technical_build.py').read_text())
for obj in list(KIT['col'].all_objects):
    if obj.name.startswith('TP_'): obj.name='ET_'+obj.name[3:]
KIT['root'].name='EngineerTechnical_Root'
KIT['col'].name='EngineerTechnical'
KIT.update(unit='EngineerTechnical',prefix='ET')
for material in bpy.data.materials:
    if material.name.startswith('M_TP_'): material.name='M_ET_'+material.name[5:]
for action in bpy.data.actions:
    if action.name.startswith('TP_'): action.name='ET_'+action.name[3:]
mat('WorkYellow',(.72,.42,.035,1))
mat('Bag',(.26,.22,.13,1))
mat('Beacon',(.9,.2,.015,1))

# Low tool lockers flank the weapon pedestal, leaving barrel traverse clear.
for side in (-1,1):
    tag='L' if side<0 else 'R'
    box(f'ET_Locker{tag}',(.38,.94,.46),(side*.65,1.34,1.29),'Body',hull)
    box(f'ET_LockerLid{tag}',(.42,.98,.045),(side*.65,1.34,1.55),'Steel',hull)
    for y in (1.04,1.64):
        box(f'ET_Latch{tag}_{y}',(.03,.08,.1),(side*.865,y,1.39),'Trim',hull)

# Cab-back equipment hoop and rear work rack, all below the MG's traverse plane.
for y,tag in ((.75,'Front'),(2.4,'Rear')):
    for side in (-1,1):
        box(f'ET_{tag}RackPost{side}',(.075,.075,.87),(side*.87,y,1.61),'Steel',hull)
    box(f'ET_{tag}RackCross',(1.82,.075,.075),(0,y,2.07),'Steel',hull)
box('ET_RackTie',(.075,1.65,.075),(.87,1.575,2.07),'Steel',hull)

# Right-side ladder: six rungs and two rails, mounted outside the cargo side.
for z in (1.7,2.03):
    box(f'ET_LadderRail{z}',(.065,2.15,.055),(1.115,1.43,z),'Steel',hull)
for i in range(6):
    box(f'ET_LadderRung{i}',(.065,.045,.36),(1.115,.43+i*.4,1.865),'Steel',hull)
for y in (.65,2.2):
    box(f'ET_LadderBracket{y}',(.21,.08,.08),(1.025,y,1.68),'Trim',hull)

# Left-side cable reel with visible wound loops and a separate hand crank.
cyl('ET_ReelDrum',.2,.18,(-1.07,1.55,1.17),'X','Trim',hull,segs=12)
for x in (-1.18,-.96):
    cyl(f'ET_ReelFlange{x}',.27,.035,(x,1.55,1.17),'X','WorkYellow',hull,segs=12)
for i in range(3):
    cyl(f'ET_CableTurn{i}',.225,.03,(-1.14+i*.07,1.55,1.17),'X','Dark',hull,segs=10)
cyl('ET_ReelAxle',.045,.29,(-1.08,1.55,1.17),'X','Steel',hull,segs=8)
box('ET_ReelCrank',(.03,.19,.035),(-1.235,1.62,1.17),'Steel',hull)

# Spade and pick on the left side, with a recognisable crossed-tools door badge.
cyl('ET_SpadeHandle',.026,.92,(-1.03,.88,1.4),'Z','Wood',hull,segs=8)
plate('ET_SpadeBlade',[(-1.045,.74,.94),(-1.045,1.02,.94),
                         (-1.045,.99,.74),(-1.045,.88,.64),(-1.045,.77,.74)],.03,'Steel',hull)
box('ET_SpadeGrip',(.035,.19,.04),(-1.03,.88,1.88),'Wood',hull)
cyl('ET_PickHandle',.026,.92,(-1.03,.62,1.34),'Z','Wood',hull,segs=8)
box('ET_PickHead',(.06,.45,.075),(-1.03,.62,1.82),'Steel',hull,rot=(.12,0,0))
for side in (-1,1):
    box(f'ET_DoorBadge{side}',(.025,.5,.32),(side*.966,-.18,1.19),'Trim',hull)
    for angle in (-.7,.7):
        box(f'ET_BadgeTool{side}_{angle}',(.02,.38,.045),(side*.985,-.18,1.19),'WorkYellow',hull,rot=(angle,0,0))

# Rear sandbag bundle, tied timber and high-visibility work markings.
for layer in range(2):
    for i in range(2):
        box(f'ET_Sandbag{layer}_{i}',(.6,.27,.16),(.36,2.02+i*.28,1.16+layer*.15),'Bag',hull)
for i in range(3):
    box(f'ET_Timber{i}',(.12,1.15,.12),(-.62+i*.14,1.9,1.69),'Wood',hull)
for y in (1.5,2.3):
    box(f'ET_TimberStrap{y}',(.45,.055,.035),(-.48,y,1.77),'Trim',hull)
box('ET_WorkTailPanel',(1.4,.025,.2),(0,2.603,1.17),'WorkYellow',hull)
for x in (-.52,-.17,.18,.53):
    box(f'ET_TailStripe{x}',(.1,.028,.24),(x,2.625,1.17),'Trim',hull,rot=(0,.5,0))
cyl('ET_BeaconBase',.105,.055,(-.65,.42,2.145),'Z','Trim',hull,segs=12)
cyl('ET_WorkBeacon',.085,.14,(-.65,.42,2.235),'Z','Beacon',hull,segs=12)

bpy.context.view_layer.update()
points=[o.matrix_world @ Vector(c) for o in KIT['col'].all_objects if o.type=='MESH' for c in o.bound_box]
assert all(abs(p.x)<1.3 and abs(p.y)<2.85 and p.z>=-.035 for p in points),'Unexpected engineer bounds'
assert bpy.data.objects['ET_Muzzle'].parent==gun
result=stats()
assert result['tris']<4000,result
