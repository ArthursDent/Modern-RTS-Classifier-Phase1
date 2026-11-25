"""5 m concrete wall span plus one reusable joint/corner/end post.

Fresh Blender file after model_kit.py, with __file__ set here. Along Blender X,
ground Z=0; no vehicle-style 180-degree turn is needed in Godot. Gameplay unchanged.
"""
from pathlib import Path
exec((Path(__file__).resolve().parents[1]/'buildings/building_kit.py').read_text())
kit_begin('ConcreteWallKit','CW')
for key,color in {'ConcreteA':(.32,.33,.29,1),'ConcreteB':(.29,.30,.265,1),
                  'Cap':(.46,.46,.41,1),'Foot':(.20,.21,.18,1),
                  'Steel':(.07,.08,.07,1),'Joint':(.16,.17,.14,1)}.items():
    mat(key,color)
span=empty('WallSpan_Root',(0,0,0))
post=empty('WallPost_Root',(4,0,0))
empty('Wall_Start',(-2.5,0,0),parent=span)
empty('Wall_End',(2.5,0,0),parent=span)
empty('Wall_Junction',(0,0,0),parent=post)

# Leave 0.295 m for the 0.6 m post: 5 mm hidden overlap prevents rotated seam gaps.
for i,x in enumerate((-1.15,1.15)):
    profile=[(x-1.055,.22),(x+1.055,.22),(x+1.055,2.52),
             (x+.985,2.6),(x-.985,2.6),(x-1.055,2.52)]
    prism_y(f'CW_SpanPanel{i}',profile,-.2,.2,'ConcreteA' if i==0 else 'ConcreteB',span)
    box(f'CW_SpanFoot{i}',(2.13,.55,.22),(x,0,.11),'Foot',span)
    box(f'CW_SpanCoping{i}',(2.13,.48,.12),(x,0,2.66),'Cap',span)
    for side in (-1,1):
        box(f'CW_MouldJoint{i}_{side}',(1.92,.006,.018),(x,side*.203,1.3),'Joint',span)
        cyl(f'CW_LiftingEye{i}_{side}',.04,.012,(x,side*.205,2.28),'Y','Joint',span,segs=8)
box('CW_MidPost',(.2,.55,2.5),(0,0,1.47),'ConcreteB',span)
box('CW_MidFoot',(.28,.62,.24),(0,0,.12),'Foot',span)
box('CW_MidCap',(.28,.62,.12),(0,0,2.78),'Cap',span)
box('CW_MidWireBracket',(.055,.055,.62),(0,0,2.95),'Steel',span)
for z in (2.87,3.16):
    box(f'CW_Wire{z}',(5,.025,.025),(0,0,z),'Steel',span)
    for x in (-1.7,-.6,.6,1.7):
        for angle in (-.65,.65):
            box(f'CW_Barb{x}_{z}_{angle}',(.14,.014,.014),(x,0,z),
                'Steel',span,rot=(0,angle,0))

# Square post works at any path vertex; create it only once per shared junction.
box('CW_JointFoot',(.72,.72,.24),(0,0,.12),'Foot',post)
box('CW_JointColumn',(.6,.6,2.48),(0,0,1.48),'ConcreteB',post)
box('CW_JointCap',(.66,.66,.12),(0,0,2.78),'Cap',post)
box('CW_JointWireBracket',(.055,.055,.62),(0,0,2.95),'Steel',post)
for x in (-.25,.25):
    for y in (-.25,.25):
        cyl(f'CW_Anchor{x}_{y}',.025,.045,(x,y,.26),'Z','Steel',post,segs=6)

bpy.context.view_layer.update()
span_points=[span.matrix_world.inverted() @ o.matrix_world @ Vector(c)
             for o in span.children_recursive if o.type=='MESH' for c in o.bound_box]
assert abs(min(p.x for p in span_points)+2.5)<.0001
assert abs(max(p.x for p in span_points)-2.5)<.0001
assert all(abs(p.y)<=.311 and p.z>=-.0001 and p.z<3.27 for p in span_points)
post_points=[post.matrix_world.inverted() @ o.matrix_world @ Vector(c)
             for o in post.children_recursive if o.type=='MESH' for c in o.bound_box]
assert all(abs(p.x)<=.361 and abs(p.y)<=.361 and p.z>=-.0001 and p.z<3.27 for p in post_points)
result=stats()
assert result['tris']<800,result
