"""Anti-Armor Technical: shielded AP machine gun, matching the current catalogue.

Fresh file, run after model_kit.py with __file__ set to this script. Reuses the
pickup geometry; authoring-only changes, no new missile or gameplay capability.
"""
from pathlib import Path
exec(Path(__file__).with_name('technical_build.py').read_text())

# Replace only the new scene's weapon module, preserving the rolling chassis.
for obj in list(gun.children_recursive):
    bpy.data.objects.remove(obj,do_unlink=True)
for obj in list(KIT['col'].all_objects):
    if obj.name.startswith('TP_'): obj.name='AT_'+obj.name[3:]
KIT['root'].name='AntiArmorTechnical_Root'
KIT['col'].name='AntiArmorTechnical'
KIT.update(unit='AntiArmorTechnical',prefix='AT')
for material in bpy.data.materials:
    if material.name.startswith('M_TP_'): material.name='M_AT_'+material.name[5:]
for action in bpy.data.actions:
    if action.name.startswith('TP_'): action.name='AT_'+action.name[3:]

# Angular light armor on the doors and cargo sides; same chassis dimensions.
for side in (-1,1):
    tag='L' if side<0 else 'R'
    plate(f'AT_DoorArmor{tag}',[(side*.975,-.85,1.02),(side*.975,-.85,1.34),
                               (side*.975,.3,1.34),(side*.975,.3,1.02)],.025,'Body',hull)
    box(f'AT_BedArmor{tag}',(.04,1.45,.36),(side*1.035,1.64,1.23),'Body',hull)
    for y in (1.1,1.7,2.2):
        cyl(f'AT_ArmorBolt{tag}_{y}',.025,.015,(side*1.065,y,1.3),'X','Steel',hull,segs=6)
    box(f'AT_ArmorStripe{tag}',(.018,.24,.08),(side*1.065,1.2,1.26),'Lamp',hull)

# Cradle and long, heavy barrel: still a machine gun, not a missile launcher.
cyl('AT_WeaponRing',.37,.14,(0,0,.05),'Z','Steel',gun,segs=16)
box('AT_Mount',(.24,.32,.62),(0,0,.4),'Dark',gun)
box('AT_Receiver',(.28,.72,.24),(0,-.12,1.0),'Dark',gun)
cyl('AT_Barrel',.052,1.24,(0,-1.0,1.0),'Y','Dark',gun,segs=12)
cyl('AT_Jacket',.09,.45,(0,-.48,1.0),'Y','Steel',gun,segs=12)
for i in range(4):
    cyl(f'AT_CoolingRing{i}',.1,.035,(0,-.36-i*.095,1.0),'Y','Dark',gun,segs=12)
cyl('AT_MuzzleBrake',.085,.14,(0,-1.66,1.0),'Y','Steel',gun,segs=12)
cyl('AT_MuzzleBore',.048,.012,(0,-1.737,1.0),'Y','Dark',gun,segs=10)
empty('AT_Muzzle',(0,-1.745,1.0),parent=gun)
box('AT_FrontSight',(.04,.06,.12),(0,-1.49,1.1),'Dark',gun)
box('AT_RearSight',(.07,.07,.1),(0,.06,1.15),'Dark',gun)

# Shoulder-cut shield with a narrow central firing slot and side wings.
for side in (-1,1):
    plate(f'AT_Shield{side}',[(side*.1,-.25,.45),(side*.6,-.25,.45),
                              (side*.6,-.25,1.04),(side*.43,-.25,1.28),
                              (side*.1,-.25,1.28)],.055,'Body',gun)
    plate(f'AT_ShieldWing{side}',[(side*.6,-.25,.45),(side*.6,-.25,1.04),
                                  (side*.57,.3,1.04),(side*.57,.3,.45)],.045,'Body',gun)
    box(f'AT_ShieldRim{side}',(.07,.07,.6),(side*.6,-.25,.75),'Steel',gun)
    box(f'AT_Grip{side}',(.04,.12,.18),(side*.14,.31,.91),'Trim',gun)
box('AT_ShieldBridge',(.22,.055,.31),(0,-.25,.59),'Body',gun)
box('AT_Optic',(.19,.26,.2),(.36,-.12,1.28),'Dark',gun)
box('AT_OpticGlass',(.14,.02,.13),(.36,-.26,1.28),'Glass',gun)
box('AT_AmmoCan',(.38,.52,.4),(-.41,.09,.87),'Body',gun)
box('AT_AmmoLid',(.41,.55,.045),(-.41,.09,1.09),'Steel',gun)
box('AT_FeedBelt',(.26,.14,.07),(-.24,-.04,1.05),'Steel',gun)
for i in range(4):
    box(f'AT_FeedRound{i}',(.035,.16,.035),(-.33+i*.055,-.04,1.09),'Lamp',gun)

# Extra ammunition box, distinct from the base pickup's small wooden crate.
box('AT_SpareAmmo',(.5,.65,.47),(.57,2.02,1.3),'Body',hull)
box('AT_SpareAmmoLid',(.54,.69,.055),(.57,2.02,1.56),'Steel',hull)
for x in (.4,.74):
    box(f'AT_AmmoStrap{x}',(.045,.7,.02),(x,2.02,1.6),'Trim',hull)
box('AT_AmmoMark',(.25,.025,.12),(.57,2.38,1.35),'Lamp',hull)

bpy.context.view_layer.update()
points=[o.matrix_world @ Vector(c) for o in KIT['col'].all_objects if o.type=='MESH' for c in o.bound_box]
assert all(abs(p.x)<1.3 and abs(p.y)<2.85 and p.z>=-.035 for p in points),'Unexpected variant bounds'
assert bpy.data.objects['AT_Muzzle'].parent==gun
result=stats()
assert result['tris']<4000,result
