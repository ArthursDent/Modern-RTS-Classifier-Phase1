"""Import/export box truck: metres, nose -Y, rolling 0.6 m-radius wheels.

Fresh Blender file after model_kit.py. Art only: closed cargo body and fixed
doors do not introduce goods capacity, handling or trade-rule changes.
"""
kit_begin('DeliveryTruck','DT')
mat('Body',(.20,.23,.18,1))
mat('Cargo',(.36,.30,.19,1))
mat('Steel',(.31,.33,.29,1))
mat('Trim',(.035,.04,.035,1))
mat('Lamp',(.8,.73,.5,1))
mat('TailLamp',(.36,.025,.015,1))
mat('Marker',(.7,.22,.018,1))
mat('Mark',(.65,.67,.57,1))
hull=empty('DT_Hull',(0,0,0))

# Ladder frame, cargo floor and tapered cab-over front with actual wheel cutouts.
box('DT_Chassis',(1.5,7.0,.24),(0,0,.83),'Dark',hull)
for side in (-1,1):
    box(f'DT_FrameRail{side}',(.13,6.6,.24),(side*.65,.1,.86),'Trim',hull)
box('DT_CargoFloor',(2.5,4.85,.16),(0,1.2,1.28),'Steel',hull)
cab_profile=[(-3.65,.85),(-3.65,2.0),(-3.35,2.75),(-1.5,2.75),(-1.5,.85),
             (-1.96,.85),(-2.10,1.25),(-2.28,1.38),(-3.02,1.38),(-3.19,1.22),(-3.3,.85)]
prism_x('DT_Cab',cab_profile,-1.15,1.15,'Body',hull)
box('DT_CabRoof',(2.38,1.93,.09),(0,-2.42,2.79),'Body',hull)
plate('DT_Windscreen',[(-1.02,-3.63,2.05),(1.02,-3.63,2.05),
                        (1.02,-3.39,2.66),(-1.02,-3.39,2.66)],.018,'Glass',hull)
box('DT_WindscreenDivider',(.045,.03,.66),(0,-3.51,2.35),'Trim',hull,rot=(-.375,0,0))
for side in (-1,1):
    tag='L' if side<0 else 'R'
    plate(f'DT_SideWindow{tag}',[(side*1.163,-3.43,1.95),(side*1.163,-3.22,2.61),
                                (side*1.163,-1.78,2.61),(side*1.163,-1.78,1.95)],.02,'Glass',hull)
    box(f'DT_DoorSeam{tag}',(.016,.025,1.32),(side*1.166,-1.74,1.68),'Trim',hull)
    box(f'DT_DoorHandle{tag}',(.05,.16,.05),(side*1.19,-1.96,1.77),'Steel',hull)
    box(f'DT_Step{tag}',(.29,.52,.1),(side*1.2,-1.7,.74),'Steel',hull)
    box(f'DT_MirrorArm{tag}',(.29,.04,.045),(side*1.28,-3.25,2.1),'Trim',hull)
    box(f'DT_Mirror{tag}',(.12,.19,.34),(side*1.45,-3.23,2.12),'Dark',hull)
    box(f'DT_MirrorGlass{tag}',(.125,.025,.27),(side*1.45,-3.12,2.12),'Glass',hull)
    box(f'DT_Headlamp{tag}',(.32,.06,.22),(side*.85,-3.68,1.18),'Lamp',hull)
    box(f'DT_TurnSignal{tag}',(.13,.065,.1),(side*1.04,-3.68,1.39),'Marker',hull)
    box(f'DT_MudflapFront{tag}',(.34,.065,.4),(side*1.11,-1.98,.46),'Track',hull)
box('DT_Grille',(1.55,.06,.35),(0,-3.68,1.57),'Dark',hull)
for i in range(5):
    box(f'DT_GrilleBar{i}',(1.42,.025,.035),(0,-3.724,1.44+i*.065),'Steel',hull)
box('DT_FrontBumper',(2.43,.2,.22),(0,-3.7,.77),'Steel',hull)
box('DT_FrontPlate',(.42,.02,.11),(0,-3.815,.83),'Mark',hull)
for side in (-1,1):
    box(f'DT_TowEye{side}',(.1,.12,.1),(side*.66,-3.81,.76),'Trim',hull)

# Enclosed freight body, restrained corner trim, and shallow panel ribs.
box('DT_CargoBox',(2.5,4.8,2.08),(0,1.2,2.4),'Cargo',hull)
box('DT_CargoRoof',(2.56,4.86,.065),(0,1.2,3.47),'Steel',hull)
for side in (-1,1):
    for y in (-1.17,3.57):
        box(f'DT_Corner{side}_{y}',(.06,.08,2.08),(side*1.25,y,2.4),'Steel',hull)
    box(f'DT_LowerRail{side}',(.065,4.82,.12),(side*1.25,1.2,1.42),'Steel',hull)
    box(f'DT_UpperRail{side}',(.06,4.82,.07),(side*1.25,1.2,3.38),'Steel',hull)
    for i in range(7):
        y=-.8+i*.65
        box(f'DT_BoxRib{side}_{i}',(.023,.04,1.72),(side*1.263,y,2.4),'Cargo',hull)
    for y in (-.85,1.2,3.25):
        box(f'DT_SideMarker{side}_{y}',(.04,.15,.075),(side*1.292,y,1.57),'Marker',hull)
    # Neutral package pictogram: closed square and central packing tape.
    for z in (2.11,2.79):
        box(f'DT_PackageEdge{side}_{z}',(.018,.8,.045),(side*1.29,1.2,z),'Mark',hull)
    for y in (.8,1.6):
        box(f'DT_PackageSide{side}_{y}',(.018,.045,.7),(side*1.29,y,2.45),'Mark',hull)
    box(f'DT_PackageTape{side}',(.018,.11,.68),(side*1.29,1.2,2.45),'Mark',hull)
    box(f'DT_UnderrunRail{side}',(.08,2.65,.09),(side*1.18,1.05,.62),'Steel',hull)
    for y in (-.15,2.15):
        box(f'DT_RailBracket{side}_{y}',(.08,.08,.45),(side*1.18,y,.85),'Steel',hull)

# Closed twin loading doors with lock bars, hinges, reflectors and rear step.
for side in (-1,1):
    box(f'DT_RearDoor{side}',(1.17,.04,1.94),(side*.61,3.625,2.4),'Cargo',hull)
    box(f'DT_LockBar{side}',(.035,.04,1.78),(side*.55,3.66,2.4),'Steel',hull)
    box(f'DT_LockHandle{side}',(.26,.05,.055),(side*.49,3.69,1.87),'Trim',hull)
    for z in (1.68,2.4,3.12):
        box(f'DT_Hinge{side}_{z}',(.13,.07,.09),(side*1.13,3.66,z),'Steel',hull)
    box(f'DT_TailLamp{side}',(.25,.09,.17),(side*.95,3.68,1.16),'TailLamp',hull)
    box(f'DT_RearReflector{side}',(.2,.02,.06),(side*.92,3.67,1.57),'Mark',hull)
box('DT_DoorSeal',(.035,.05,1.96),(0,3.657,2.4),'Trim',hull)
box('DT_RearStep',(2.35,.32,.12),(0,3.66,.88),'Steel',hull)
box('DT_RearPlate',(.42,.02,.11),(0,3.7,1.15),'Mark',hull)

# Two axles: front singles and rear dual tires. Each side/axle has one pivot.
for side in (-1,1):
    for index,y in enumerate((-2.65,2.35)):
        tag=('L' if side<0 else 'R')+str(index)
        pivot=empty('DT_Wheel'+tag,(side*(1.11 if index==0 else 1.0),y,.6),parent=hull)
        offsets=(0,) if index==0 else (-.15,.15)
        for j,offset in enumerate(offsets):
            cyl(f'DT_Tyre{tag}_{j}',.6,.29 if index==0 else .26,(side*offset,0,0),'X','Track',pivot,segs=20)
        outer=side*(.16 if index==0 else .29)
        cyl('DT_Rim'+tag,.36,.025,(outer,0,0),'X','Steel',pivot,segs=12)
        cyl('DT_Hub'+tag,.12,.055,(outer+side*.025,0,0),'X','Dark',pivot,segs=10)
        for i in range(6):
            a=i*math.tau/6
            cyl(f'DT_Bolt{tag}_{i}',.024,.015,(outer+side*.022,.23*math.cos(a),.23*math.sin(a)),'X','Trim',pivot,segs=6)
        for i in range(16):
            a=i*math.tau/16
            box(f'DT_Tread{tag}_{i}',(.29 if index==0 else .26,.1,.035),
                (0 if index==0 else side*.15,.588*math.sin(a),.588*math.cos(a)),
                'Track',pivot,rot=(-a,0,0))
        for frame,angle in ((1,0),(25,math.tau)):
            pivot.rotation_euler.x=angle
            pivot.keyframe_insert('rotation_euler',index=0,frame=frame)
        action=pivot.animation_data.action
        action.name='DT_Roll_'+tag
        for layer in action.layers:
            for strip in layer.strips:
                for channelbag in strip.channelbags:
                    for curve in channelbag.fcurves:
                        for key in curve.keyframe_points: key.interpolation='LINEAR'
        track=pivot.animation_data.nla_tracks.new()
        track.name='wheel-roll'
        track.strips.new('wheel-roll',1,action)
        pivot.animation_data.action=None
        box('DT_Mudflap'+tag,(.38 if index==0 else .65,.065,.42),
            (side*(1.11 if index==0 else 1.0),y+.7,.45),'Track',hull)
        verts=[]
        for x in (side*.92,side*1.32):
            for i in range(9):
                a=i*math.pi/8
                verts.append((x,y+.73*math.cos(a),.6+.73*math.sin(a)))
        poly('DT_Fender'+tag,verts,[(i,i+1,i+10,i+9) for i in range(8)],'Body',hull)
bpy.context.scene.frame_start=1
bpy.context.scene.frame_end=25
bpy.context.scene.render.fps=24
bpy.context.scene.frame_set(1)
bpy.context.view_layer.update()
points=[o.matrix_world @ Vector(c) for o in KIT['col'].all_objects if o.type=='MESH' for c in o.bound_box]
assert all(abs(p.x)<1.55 and abs(p.y)<3.9 and -.035<=p.z<3.6 for p in points),'Unexpected delivery-truck bounds'
result=stats()
assert result['tris']<4000,result
