"""Own machine-gun Technical: metric pickup, nose -Y, wheels on X axles.

Run after pipeline/model_kit.py in a fresh file. Named gun and wheel pivots are
for later integration; this builder changes no gameplay. Shared atlas pipeline.
"""
kit_begin("Technical", "TP")
mat("Body", (0.24,0.28,0.17,1))
mat("Steel", (0.15,0.17,0.15,1))
mat("Trim", (0.035,0.04,0.035,1))
mat("Lamp", (0.8,0.73,0.5,1))
mat("TailLamp", (0.33,0.025,0.015,1))
mat("Team", (0.12,0.44,0.45,1))
mat("Wood", (0.19,0.13,0.06,1))
hull = empty("TP_Hull", (0,0,0))
gun = empty("gun", (0,1.35,1.65), parent=hull)
empty("TP_Muzzle", (0,-1.43,0.9), parent=gun)

# Chassis, tapered hood and bumpers. The open bed has separate floor and rails.
box("TP_Chassis", (1.55,4.85,0.21), (0,0,0.66), "Dark", hull)
box("TP_Floor", (1.85,2.3,0.16), (0,-0.35,0.86), "Body", hull)
prism_x("TP_Hood", [(-2.55,0.96),(-2.55,1.26),(-1.12,1.4),(-1.05,0.96)], -.9,.9,"Body",hull)
box("TP_Grille", (1.3,0.045,0.26), (0,-2.565,1.12), "Dark",hull)
for x in (-0.48,-0.24,0,0.24,0.48):
    box(f"TP_GrilleBar{x}", (.055,.025,.22), (x,-2.6,1.12), "Steel",hull)
for side in (-1,1):
    box(f"TP_Headlamp{side}", (.28,.05,.24), (side*.73,-2.57,1.16), "Lamp",hull)
    box(f"TP_FrontBumper{side}", (.58,.16,.18), (side*.73,-2.64,.73), "Steel",hull)
    box(f"TP_TailLamp{side}", (.15,.055,.29), (side*.85,2.58,1.17), "TailLamp",hull)
box("TP_FrontBumper", (1.95,.18,.19), (0,-2.63,.65), "Steel",hull)
box("TP_RearBumper", (1.95,.17,.18), (0,2.62,.62), "Steel",hull)
box("TP_Skid", (1.2,.4,.1), (0,-2.39,.49), "Steel",hull,rot=(.15,0,0))
for x in (-.58,.58):
    box(f"TP_TowEye{x}", (.12,.13,.12), (x,-2.74,.7), "Dark",hull)

# Raked single cab, inset-looking glass panels and door details.
prism_x("TP_Cab", [(-1.12,.94),(-1.12,1.38),(-.66,2.02),(.55,2.02),(.62,.94)], -.93,.93,"Body",hull)
box("TP_Roof", (1.98,1.38,.1), (0,-.04,2.06), "Body",hull)
plate("TP_Windscreen", [(-.82,-1.126,1.4),(.82,-1.126,1.4),(.82,-.705,1.96),(-.82,-.705,1.96)], .018,"Glass",hull)
box("TP_WindscreenDivider", (.045,.033,.64), (0,-.92,1.68), "Trim",hull,rot=(-.62,0,0))
box("TP_RearGlass", (1.45,.03,.43), (0,.598,1.7), "Glass",hull)
for side in (-1,1):
    tag = "L" if side<0 else "R"
    plate(f"TP_Window{tag}", [(side*.944,-1.02,1.43),(side*.944,-.64,1.94),
                               (side*.944,.43,1.94),(side*.944,.46,1.43)], .018,"Glass",hull)
    box(f"TP_DoorRearSeam{tag}", (.014,.026,.75), (side*.95,.43,1.02), "Trim",hull)
    box(f"TP_DoorBottomSeam{tag}", (.014,1.23,.022), (side*.95,-.22,.99), "Trim",hull)
    box(f"TP_DoorHandle{tag}", (.055,.17,.045), (side*.98,.25,1.36), "Steel",hull)
    box(f"TP_Step{tag}", (.23,1.25,.09), (side*1.02,-.24,.71), "Steel",hull)
    box(f"TP_MirrorArm{tag}", (.25,.045,.045), (side*1.05,-.83,1.51), "Dark",hull)
    box(f"TP_Mirror{tag}", (.12,.2,.22), (side*1.2,-.83,1.57), "Dark",hull)
    box(f"TP_MirrorGlass{tag}", (.125,.04,.15), (side*1.2,-.75,1.57), "Glass",hull)
    box(f"TP_BedSide{tag}", (.13,1.88,.48), (side*.95,1.62,1.22), "Body",hull)
    box(f"TP_BedRail{tag}", (.16,1.95,.06), (side*.95,1.62,1.49), "Trim",hull)
box("TP_BedFloor", (1.8,1.94,.1), (0,1.6,.99), "Body",hull)
box("TP_Tailgate", (1.8,.12,.45), (0,2.53,1.22), "Body",hull)
box("TP_TailgateHandle", (.28,.025,.05), (0,2.6,1.38), "Dark",hull)
for x in (-.7,-.35,0,.35,.7):
    box(f"TP_BedRib{x}", (.04,1.82,.025), (x,1.6,1.055), "Steel",hull)
box("TP_RoofTeamPanel", (.65,.66,.012), (0,-.02,2.12), "Team",hull)
box("TP_CargoBox", (.52,.55,.4), (-.56,2.09,1.25), "Wood",hull)
for y in (1.91,2.27):
    box(f"TP_CargoStrap{y}", (.54,.055,.012), (-.56,y,1.46), "Trim",hull)

# Four wheel assemblies retain rolling pivots; tyre lugs and eccentric bolts
# make the motion visible without increasing the exported material count.
wheel_names = []
for side in (-1,1):
    for index,y in enumerate((-1.72,1.76)):
        tag = ("L" if side<0 else "R")+str(index)
        name = "TP_Wheel"+tag
        wheel_names.append(name)
        pivot = empty(name,(side*.96,y,.462),parent=hull)
        cyl("TP_Tyre"+tag,.462,.28,(0,0,0),"X","Track",pivot,segs=20)
        cyl("TP_Rim"+tag,.29,.03,(side*.151,0,0),"X","Steel",pivot,segs=12)
        cyl("TP_Hub"+tag,.105,.065,(side*.177,0,0),"X","Dark",pivot,segs=10)
        for i in range(6):
            a=i*math.tau/6
            cyl(f"TP_Bolt{tag}_{i}",.023,.018,(side*.173,.18*math.cos(a),.18*math.sin(a)),"X","Trim",pivot,segs=6)
        for i in range(16):
            a=i*math.tau/16
            box(f"TP_Tread{tag}_{i}",(.29,.09,.035),(0,.45*math.sin(a),.45*math.cos(a)),"Track",pivot,rot=(-a,0,0))
        box("TP_Mudflap"+tag,(.27,.055,.28),(side*.98,y+.5,.4),"Track",hull)
        # Raised semicircular fender band, leaving the wheel arch visibly open.
        verts=[]
        for axle_x in (side*.83,side*1.14):
            for i in range(9):
                a=i*math.pi/8
                verts.append((axle_x,y+.58*math.cos(a),.462+.58*math.sin(a)))
        poly("TP_Fender"+tag,verts,[(i,i+1,i+10,i+9) for i in range(8)],"Body",hull)
        # One wheel turn; named strips merge to one wheel-roll clip on export.
        for frame,angle in ((1,0),(25,-math.tau)):
            pivot.rotation_euler.x=angle
            pivot.keyframe_insert('rotation_euler',index=0,frame=frame)
        action=pivot.animation_data.action
        action.name='TP_Roll_'+tag
        for layer in action.layers:
            for strip in layer.strips:
                for channelbag in strip.channelbags:
                    for curve in channelbag.fcurves:
                        for key in curve.keyframe_points: key.interpolation='LINEAR'
        track=pivot.animation_data.nla_tracks.new()
        track.name='wheel-roll'
        track.strips.new('wheel-roll',1,action)
        pivot.animation_data.action=None
bpy.context.scene.frame_start=1
bpy.context.scene.frame_end=25
bpy.context.scene.render.fps=24
bpy.context.scene.frame_set(1)

# Bed-mounted heavy machine gun, traverse about local Z, muzzle on -Y.
cyl("TP_Pedestal",.13,.6,(0,1.35,1.3),"Z","Steel",hull,segs=10)
cyl("TP_WeaponRing",.34,.12,(0,0,.04),"Z","Steel",gun,segs=14)
box("TP_Cradle",(.2,.28,.62),(0,0,.39),"Dark",gun)
box("TP_Receiver",(.22,.61,.2),(0,-.1,.9),"Dark",gun)
cyl("TP_Barrel",.04,.95,(0,-.9,.9),"Y","Dark",gun,segs=10)
cyl("TP_BarrelJacket",.065,.32,(0,-.51,.9),"Y","Steel",gun,segs=10)
cyl("TP_MuzzleBrake",.065,.12,(0,-1.38,.9),"Y","Dark",gun,segs=10)
box("TP_FrontSight",(.035,.065,.1),(0,-1.2,.98),"Dark",gun)
box("TP_RearSight",(.06,.05,.08),(0,.05,1.03),"Dark",gun)
box("TP_AmmoCan",(.3,.4,.3),(-.28,-.03,.77),"Body",gun)
box("TP_FeedBelt",(.22,.12,.07),(-.17,-.04,.93),"Steel",gun)
for side in (-1,1):
    box(f"TP_Grip{side}",(.035,.08,.13),(side*.12,.3,.82),"Trim",gun)
box("TP_GunnerShield",(.76,.055,.37),(0,-.18,.53),"Body",gun)

bpy.context.view_layer.update()
points=[o.matrix_world @ Vector(c) for o in KIT['col'].all_objects if o.type=='MESH' for c in o.bound_box]
assert all(abs(p.x)<1.3 and abs(p.y)<2.85 and p.z>=-.035 for p in points),'Unexpected pickup bounds'
assert bpy.data.objects['TP_Muzzle'].parent==gun
result=stats()
assert result['tris']<4000,result
