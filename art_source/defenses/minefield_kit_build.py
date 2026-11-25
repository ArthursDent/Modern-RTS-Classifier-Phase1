"""Minefield presentation props; fresh Blender file after model_kit.py."""
kit_begin('MinefieldKit','MF')
for key,color in {'Red':(.38,.025,.015,1),'Pale':(.78,.70,.48,1),
                  'Wood':(.19,.14,.08,1),'Dark':(.025,.03,.025,1),
                  'Olive':(.10,.13,.06,1),'Soil':(.16,.11,.06,1)}.items(): mat(key,color)
sign=empty('MF_Sign_Root',(0,0,0))
stake=empty('MF_Stake_Root',(2,0,0))
mine=empty('MF_Mine_Root',(4,0,0))
for x in (-.23,.23): box(f'MF_SignPost{x}',(.055,.065,.82),(x,0,.41),'Wood',sign)
box('MF_SignPlate',(.8,.045,.5),(0,0,1.05),'Red',sign)
for face in (-1,1):
    y=face*.027
    for x in (-.375,.375): box(f'MF_BorderX{face}_{x}',(.018,.008,.432),(x,y,1.05),'Pale',sign)
    for z in (.825,1.275): box(f'MF_BorderZ{face}_{z}',(.75,.008,.018),(0,y,z),'Pale',sign)
    cyl(f'MF_Skull{face}',.067,.012,(0,y+face*.009,1.155),'Y','Pale',sign,segs=12)
    box(f'MF_Jaw{face}',(.075,.012,.055),(0,y+face*.011,1.10),'Pale',sign)
    for x in (-.025,.025): cyl(f'MF_Eye{face}_{x}',.014,.005,(x,y+face*.018,1.16),'Y','Dark',sign,segs=8)
    for index,angle in enumerate((-.48,.48)): box(f'MF_Bones{face}_{angle}',(.25,.012,.026),(0,y+face*(.009+index*.002),1.027),'Pale',sign,rot=(0,angle,0))
    curve=bpy.data.curves.new(f'MF_Letters{face}','FONT')
    curve.body='MINES'
    curve.align_x='CENTER'
    curve.size=.155
    curve.resolution_u=2
    obj=bpy.data.objects.new(curve.name,curve)
    KIT['col'].objects.link(obj)
    obj.parent=sign
    obj.location=(0,y+face*.024,.85)
    obj.rotation_euler=(math.pi/2,0,0 if face<0 else math.pi)
    curve.materials.append(mat('Pale'))
box('MF_StakeWood',(.07,.07,1.10),(0,0,.55),'Wood',stake)
box('MF_StakeRedCap',(.077,.077,.24),(0,0,.98),'Red',stake)
box('MF_StakePaleBand',(.079,.079,.07),(0,0,.82),'Pale',stake)
# A shallow visual ground detail, not a specification of a real device.
outline=[(-.38,-.12),(-.27,-.31),(.08,-.36),(.34,-.20),(.39,.08),(.20,.32),(-.10,.35),(-.33,.20)]
poly('MF_DisturbedSoil',[(x,y,.008) for x,y in outline]+[(x*.90,y*.90,.032) for x,y in outline],
     [tuple(reversed(range(8))),tuple(range(8,16))]+[(i,(i+1)%8,(i+1)%8+8,i+8) for i in range(8)],'Soil',mine)
cyl('MF_MineBody',.22,.07,(0,0,.025),'Z','Olive',mine,segs=16)
cyl('MF_MineCap',.14,.025,(0,0,.0725),'Z','Olive',mine,segs=16)
empty('MF_SignGround',(0,0,0),parent=sign)
empty('MF_StakeGround',(0,0,0),parent=stake)
empty('MF_MineGround',(0,0,0),parent=mine)
window=bpy.context.window_manager.windows[0]
area=next(a for a in window.screen.areas if a.type=='VIEW_3D')
region=next(r for r in area.regions if r.type=='WINDOW')
with bpy.context.temp_override(window=window,area=area,region=region):
    for obj in list(KIT['col'].all_objects):
        if obj.type=='FONT':
            bpy.ops.object.select_all(action='DESELECT')
            obj.select_set(True)
            bpy.context.view_layer.objects.active=obj
            bpy.ops.object.convert(target='MESH')
    for parent in (sign,stake,mine):
        groups={}
        for obj in parent.children_recursive:
            if obj.type=='MESH': groups.setdefault(obj.data.materials[0].name,[]).append(obj)
        for material,parts in groups.items():
            bpy.ops.object.select_all(action='DESELECT')
            for obj in parts: obj.select_set(True)
            bpy.context.view_layer.objects.active=parts[0]
            if len(parts)>1: bpy.ops.object.join()
            parts[0].name=parent.name+'_'+material.removeprefix('M_MF_')
bpy.context.view_layer.update()
result=stats()
assert result['tris']<2500,result
