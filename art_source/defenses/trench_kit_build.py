"""Occupiable 5 m trench tiles: straight, corner, T and stair access.

Fresh Blender file after model_kit.py; __file__ set here. Ground Z=0, floor
Z=-1.2, normal-sized occupants (user decision), 2.4 m interior, open sky.
Set TRENCH_VARIANT='caps' for the second set (user, 2026-11-25): the four-way
hallway crossing and the sandbag-closed line end and single piece.
"""
import math,bpy

kit_begin('TrenchKit','TR')
for key,color in {'Earth':(.17,.12,.07,1),'EarthTop':(.23,.18,.10,1),
                  'Wood':(.20,.14,.075,1),'Dark':(.075,.055,.035,1),
                  'Sand':(.40,.34,.22,1),'SandAlt':(.34,.28,.18,1),
                  'Steel':(.095,.105,.09,1)}.items(): mat(key,color)

tiles={}
FLOOR=-1.20
FIRE=-.65
cuts=(-2.5,-1.2,1.2,2.5)
definitions=[('straight',('W','E'),(0,0,0)),('corner',('W','N'),(7,0,0)),
             ('t_junction',('W','E','N'),(0,7,0)),('access',('W','E'),(7,7,0))]
if globals().get('TRENCH_VARIANT')=='caps':
    definitions=[('cross',('W','E','N','S'),(0,0,0)),('end',('W',),(7,0,0)),('single',(),(0,7,0))]

def sandbag(name,along,normal,z,length,parent,alternate):
    # Octagonal footprint and tapered top soften the bag without a high-poly bevel.
    a,b=length/2,.30
    outline=[(-a+.045,-b),(a-.045,-b),(a,-b+.045),(a,b-.045),
             (a-.045,b),(-a+.045,b),(-a,b-.045),(-a,-b+.045)]
    bag=frustum(name,outline,z,z+.17,'SandAlt' if alternate else 'Sand',parent,top_scale=.91)
    angle=math.atan2(along.y,along.x)
    bag.rotation_euler.z=angle
    bag.location=normal
    return bag

def border(parent,kind,tag,a,b,normal):
    a,b=Vector(a),Vector(b)
    normal=Vector(normal)
    along=(b-a).normalized()
    length=(b-a).length
    centre=(a+b)/2
    yaw=math.atan2(along.y,along.x)
    box(tag+'_Lining',(length+.01,.12,1.34),centre+normal*.06+Vector((0,0,-.53)),
        'Wood',parent,rot=(0,0,yaw))
    for i in range(6):
        box(tag+f'_PlankJoint{i}',(length,.006,.018),centre+normal*.001+Vector((0,0,-1.02+i*.2)),
            'Dark',parent,rot=(0,0,yaw))
    for i in range(max(2,math.ceil(length/.7)+1)):
        t=i/(max(2,math.ceil(length/.7)+1)-1)
        at=a+(b-a)*t+normal*.12+Vector((0,0,-.54))
        box(tag+f'_Stake{i}',(.095,.13,1.36),at,'Dark',parent,rot=(0,0,yaw))
    for course in range(2):
        count=math.ceil(length/.65)
        bag_length=length/count
        for i in range(count):
            at=a+along*((i+.5)*bag_length)+normal*.38
            # Small course offset prevents coplanar bag tops at right-angle turns.
            z=.15+course*.17+(.008 if abs(along.y)>.5 else 0)
            sandbag(tag+f'_Bag{course}_{i}',along,at,z,bag_length-.012,parent,(i+course)%3==0)
    # A continuous standing ledge. No props or cross-beams obstruct the channel.
    ledge=centre-normal*.275
    box(tag+'_Step',(length+.008,.55,.50),ledge+Vector((0,0,-.95)),
        'Earth',parent,rot=(0,0,yaw))
    box(tag+'_StepBoard',(length+.008,.55,.05),ledge+Vector((0,0,-.675)),
        'Wood',parent,rot=(0,0,yaw))
    if kind!='access' or centre.x < -1.2:
        at=centre-normal*.35+Vector((0,0,FIRE))
        empty(tag+'_Fire',at,parent=parent,rot=(0,0,math.atan2(normal.y,normal.x)+math.pi/2))

for kind,ports,location in definitions:
    tile=empty('Trench_'+kind+'_Root',location)
    tile['occupant_scale']=1.0
    tile['terrain_height']=0.0
    tile['floor_height']=FLOOR
    tile['pitch_metres']=5.0
    tiles[kind]=tile
    box('TR_'+kind+'_Underfloor',(5.01,5.01,.06),(0,0,-1.27),'Dark',tile)
    open_cells={(1,1)}
    for port,cell in {'W':(0,1),'E':(2,1),'N':(1,2),'S':(1,0)}.items():
        if port in ports: open_cells.add(cell)
    for x in range(3):
        for y in range(3):
            x0,x1,y0,y1=cuts[x],cuts[x+1],cuts[y],cuts[y+1]
            cx,cy=(x0+x1)/2,(y0+y1)/2
            prefix=f'TR_{kind}_{x}_{y}'
            if (x,y) in open_cells:
                # Boards cover all seams; the supporting floor is just below them.
                run_x=y==1
                run=(x1-x0) if run_x else (y1-y0)
                count=math.ceil(run/.24)
                for i in range(count):
                    at=(x0+(i+.5)*run/count,cy,-1.22) if run_x else (cx,y0+(i+.5)*run/count,-1.22)
                    size=(run/count+.004,y1-y0+.004,.04) if run_x else (x1-x0+.004,run/count+.004,.04)
                    box(prefix+f'_Board{i}',size,at,'Wood',tile)
                continue
            box(prefix+'_Bank',(x1-x0+.004,y1-y0+.004,1.20),(cx,cy,-.65),'Earth',tile)
            frustum(prefix+'_Berm',[(x0,y0),(x1,y0),(x1,y1),(x0,y1)],-.05,.17,'EarthTop',tile,top_scale=.88)
            for dx,dy,a,b,normal in [
                (-1,0,(x0,y0,0),(x0,y1,0),(1,0,0)),
                (1,0,(x1,y0,0),(x1,y1,0),(-1,0,0)),
                (0,-1,(x0,y0,0),(x1,y0,0),(0,1,0)),
                (0,1,(x0,y1,0),(x1,y1,0),(0,-1,0))]:
                if (x+dx,y+dy) in open_cells:
                    border(tile,kind,prefix+f'_Edge{dx}_{dy}',a,b,normal)
    for port,at in {'W':(-2.5,0,FLOOR),'E':(2.5,0,FLOOR),'N':(0,2.5,FLOOR),'S':(0,-2.5,FLOOR)}.items():
        if port in ports:
            height=0.0 if kind=='access' and port=='E' else FLOOR
            empty('TR_'+kind+'_Port'+port,(at[0],at[1],height),parent=tile)
    # Sandbag wall from floor to parapet across a closed end of the channel.
    for side in {'end':(1,),'single':(1,-1)}.get(kind,()):
        for course in range(10):
            spans=[(-.8,.8),(0,.8),(.8,.8)] if course%2==0 else [(-1.0,.4),(-.4,.8),(.4,.8),(1.0,.4)]
            for i,(y,length) in enumerate(spans):
                sandbag(f'TR_{kind}_Cap{side}_{course}_{i}',Vector((0,1,0)),Vector((side*.92,y,0)),
                        FLOOR+course*.17,length-.012,tile,(i+course)%3==0)
    empty('TR_'+kind+'_WalkCentre',(-1.2 if kind=='access' else 0,0,FLOOR),parent=tile,rot=(0,0,math.pi/2))
    if kind=='access':
        for i in range(6):
            top=FLOOR+(i+1)*.2
            x=(i+.5)*2.5/6
            box(f'TR_access_Stair{i}',(2.5/6+.006,2.4,top-FLOOR),(x,0,(top+FLOOR)/2),'Earth',tile)
            box(f'TR_access_Tread{i}',(2.5/6+.006,2.4,.04),(x,0,top-.02),'Wood',tile)
            empty(f'TR_access_StairTop{i}',(x,0,top),parent=tile,rot=(0,0,math.pi/2))

bpy.context.view_layer.update()
for kind,tile in tiles.items():
    points=[tile.matrix_world.inverted() @ obj.matrix_world @ Vector(c)
            for obj in tile.children_recursive if obj.type=='MESH' for c in obj.bound_box]
    assert all(abs(p.x)<2.56 and abs(p.y)<2.56 and -1.31<p.z<.53 for p in points),(kind,'bounds')
    assert tile['occupant_scale']==1.0
result=stats()
assert result['tris']<12000,result

# Keep edit-mode mesh islands, but batch material groups before UV baking.
# This avoids hundreds of separate bake jobs for repeated boards and bags.
window=bpy.context.window_manager.windows[0]
area=next(a for a in window.screen.areas if a.type=='VIEW_3D')
region=next(r for r in area.regions if r.type=='WINDOW')
for kind,tile in tiles.items():
    groups={}
    for obj in tile.children_recursive:
        if obj.type=='MESH': groups.setdefault(obj.data.materials[0].name,[]).append(obj)
    for material,parts in groups.items():
        bpy.ops.object.select_all(action='DESELECT')
        for obj in parts: obj.select_set(True)
        bpy.context.view_layer.objects.active=parts[0]
        with bpy.context.temp_override(window=window,area=area,region=region): bpy.ops.object.join()
        parts[0].name='TR_'+kind+'_'+material.removeprefix('M_TR_')
result=stats()
