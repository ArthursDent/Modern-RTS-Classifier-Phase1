"""Hollow dug-in bunker, 15 m apron, normal infantry scale, removable roof.
Fresh file after model_kit.py. Front +Y, floor -0.8 m, terrain at Z=0.
"""
kit_begin('DugInBunker','BK')
for key,col in {'Concrete':(.30,.31,.28,1),'Trim':(.42,.43,.38,1),
                'Earth':(.20,.15,.085,1),'Sand':(.39,.33,.21,1),
                'Wood':(.18,.12,.065,1),'Dark':(.065,.07,.06,1)}.items(): mat(key,col)
shell=empty('BK_Shell',(0,0,0))
roof=empty('BK_Roof',(0,0,0))
box('BK_Floor',(8.45,6.65,.14),(0,0,-.87),'Concrete',shell)
for side in (-1,1):
    box(f'BK_Side{side}',(.6,5.4,2.2),(side*3.9,0,.3),'Concrete',shell)
    box(f'BK_Rear{side}',(3.5,.6,2.2),(side*2.45,-3,.3),'Concrete',shell)
box('BK_DoorHeader',(1.4,.6,.1),(0,-3,1.35),'Concrete',shell)
box('BK_FrontSill',(8.4,.6,1.15),(0,3,-.225),'Concrete',shell)
box('BK_FrontHeader',(8.4,.6,.6),(0,3,1.1),'Concrete',shell)
for i,(x,width) in enumerate(((-3.375,1.65),(0,2.1),(3.375,1.65))):
    box(f'BK_FrontPier{i}',(width,.6,.45),(x,3,.575),'Concrete',shell)
for x in (-1.8,1.8):
    box(f'BK_SlitSill{x}',(1.56,.72,.07),(x,3,.315),'Trim',shell)
    box(f'BK_SlitLintel{x}',(1.58,.72,.08),(x,3,.84),'Trim',shell)
    empty('BK_FireLeft' if x<0 else 'BK_FireRight',(x,2.3,-.8),parent=shell,rot=(0,0,math.pi))
empty('BK_WalkCentre',(0,0,-.8),parent=shell,rot=(0,0,math.pi))
empty('BK_EntryFloor',(0,-3,-.8),parent=shell,rot=(0,0,math.pi))
empty('BK_GroundEntry',(0,-5.9,0),parent=shell,rot=(0,0,math.pi))
for i in range(4):
    top=-.8+(i+1)*.2
    y=-3.3-(i+.5)*.65
    box(f'BK_EntryStep{i}',(1.4,.656,top+.8),(0,y,(top-.8)/2),'Concrete',shell)
    empty(f'BK_StepTop{i}',(0,y,top),parent=shell,rot=(0,0,math.pi))
for side in (-1,1):
    box(f'BK_EntryRetain{side}',(.25,2.65,1.05),(side*.825,-4.625,-.275),'Concrete',shell)
    box(f'BK_Bench{side}',(.45,2.3,.1),(side*3.25,-.8,-.30),'Wood',shell)
    for y in (-1.7,.1): box(f'BK_BenchLeg{side}_{y}',(.12,.12,.45),(side*3.25,y,-.575),'Dark',shell)
box('BK_EquipmentCase',(.7,.55,.5),(2.7,-2,-.55),'Wood',shell)
# Earth apron leaves the rear entrance and front firing lanes open.
for tag,x0,x1,y0,y1 in [('L',-7.5,-4.2,-7.5,7.5),('R',4.2,7.5,-7.5,7.5),
                       ('F',-4.2,4.2,3.3,7.5),('BL',-4.2,-.98,-7.5,-3.3),('BR',.98,4.2,-7.5,-3.3)]:
    box('BK_Bank'+tag,(x1-x0,y1-y0,.76),((x0+x1)/2,(y0+y1)/2,-.42),'Earth',shell)
    frustum('BK_Berm'+tag,[(x0,y0),(x1,y0),(x1,y1),(x0,y1)],-.04,.13,'Earth',shell,top_scale=1)
box('BK_EntryApproach',(1.96,1.6,.8),(0,-6.7,-.4),'Earth',shell)
# Low sandbags stay below the firing apertures.
for course in range(2):
    for i in range(12):
        x=-3.9+(i+.5)*.65
        a,b=.315,.26
        frustum(f'BK_Bag{course}_{i}',[(x-a+.04,3.65-b),(x+a-.04,3.65-b),
                 (x+a,3.65-b+.04),(x+a,3.65+b-.04),(x+a-.04,3.65+b),
                 (x-a+.04,3.65+b),(x-a,3.65+b-.04),(x-a,3.65-b+.04)],
                 .10+course*.17,.27+course*.17,'Sand',shell,top_scale=.92)
box('BK_RoofSlab',(8.7,6.9,.35),(0,0,1.575),'Concrete',roof)
frustum('BK_RoofEarth',[(-4.45,-3.55),(4.45,-3.55),(4.45,3.55),(-4.45,3.55)],1.75,2.35,'Earth',roof,top_scale=.78)
cyl('BK_Vent',.14,.5,(-2,-1,2.42),'Z','Dark',roof,segs=10)
cyl('BK_VentCap',.25,.08,(-2,-1,2.69),'Z','Trim',roof,segs=10)
bpy.context.view_layer.update()
result=stats()
assert result['tris']<3000,result
assert abs(bpy.data.objects['BK_FireLeft'].location.z+.8)<.0001
# Group materials separately under shell/roof; the roof stays removable.
window=bpy.context.window_manager.windows[0]
area=next(a for a in window.screen.areas if a.type=='VIEW_3D')
region=next(r for r in area.regions if r.type=='WINDOW')
for parent in (shell,roof):
    groups={}
    for obj in parent.children_recursive:
        if obj.type=='MESH': groups.setdefault(obj.data.materials[0].name,[]).append(obj)
    for material,parts in groups.items():
        bpy.ops.object.select_all(action='DESELECT')
        for obj in parts: obj.select_set(True)
        bpy.context.view_layer.objects.active=parts[0]
        if len(parts)>1:
            with bpy.context.temp_override(window=window,area=area,region=region): bpy.ops.object.join()
        parts[0].name=parent.name+'_'+material.removeprefix('M_BK_')
result=stats()
