import bpy
import json
import math
from pathlib import Path
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[2]
scene=bpy.data.scenes['RiverBridge']; bpy.context.window.scene=scene
col=bpy.data.collections.get('RiverBridge_Preview')
if col is None:
    col=bpy.data.collections.new('RiverBridge_Preview'); scene.collection.children.link(col)
else:
    for obj in list(col.objects): bpy.data.objects.remove(obj,do_unlink=True)

def add(name,data,position=(0,0,0)):
    obj=bpy.data.objects.new(name,data); col.objects.link(obj); obj.location=position; return obj

for x in [-20,20,60]:
    obj=add('BridgePreviewRiver',bpy.data.objects['river_straight_Near'].data,(x,0,0))
    obj.rotation_euler.z=math.pi/2
ground_mesh=bpy.data.meshes.new('BridgePreviewGround')
ground_mesh.from_pydata([(-95,-65,-1),(95,-65,-1),(95,65,-1),(-95,65,-1)],[],[(0,1,2,3)])
ground=add('BridgePreviewGround',ground_mesh)
ground_mat=bpy.data.materials.get('BridgePreviewGround') or bpy.data.materials.new('BridgePreviewGround')
ground_mat.diffuse_color=(.20,.29,.12,1); ground_mesh.materials.append(ground_mat)
earth=bpy.data.materials.get('BridgePreviewEmbankment') or bpy.data.materials.new('BridgePreviewEmbankment')
earth.diffuse_color=(.28,.32,.18,1)
asphalt=bpy.data.materials.get('BridgePreviewRoad') or bpy.data.materials.new('BridgePreviewRoad')
asphalt.diffuse_color=(.095,.115,.12,1)
for side in [-1,1]:
    # Raised approach ground aligns with the declared bridge road ports.
    mesh=bpy.data.meshes.new('BridgePreviewEmbankment')
    p=[(-15,side*13,-.95),(15,side*13,-.95),(15,side*44,.65),(-15,side*44,.65),
       (-11,side*20,.65),(11,side*20,.65)]
    faces=[(0,1,5,4),(4,5,2,3),(0,4,3),(1,2,5)]
    if side<0: faces=[tuple(reversed(f)) for f in faces]
    mesh.from_pydata(p,[],faces); mesh.materials.append(earth); add('BridgePreviewEmbankment',mesh)
    road=bpy.data.meshes.new('BridgePreviewRoad')
    p=[(-7.2,side*26,.668),(7.2,side*26,.668),(7.2,side*44,.668),(-7.2,side*44,.668)]
    road.from_pydata(p,[],[(0,1,2,3) if side>0 else (3,2,1,0)]); road.materials.append(asphalt); add('BridgePreviewRoad',road)

# Use the actual existing Abrams asset as a scale reference, at the game's 1.65x visual scale.
before=set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=str(ROOT/'assets/models/vehicles/abrams.glb'))
imported=list(set(bpy.data.objects)-before)
bpy.context.view_layer.update()
points=[o.matrix_world@Vector(p) for o in imported if o.type=='MESH' for p in o.bound_box]
lo=Vector(tuple(min(p[i] for p in points) for i in range(3)))
hi=Vector(tuple(max(p[i] for p in points) for i in range(3)))
width=(hi.x-lo.x)*1.65
assert 2*width+1.0 < 14.4,('Two visual Abrams tanks need more deck width',width)
root=add('BridgePreviewTankRoot',None)
for obj in imported:
    for owner in list(obj.users_collection): owner.objects.unlink(obj)
    col.objects.link(obj)
    if obj.parent not in imported: obj.parent=root
root.scale=(1.65,)*3; root.location=(-3.6-(lo.x+hi.x)*.825,-5,3.03-lo.z*1.65)
copies={}
for obj in imported:
    clone=obj.copy(); col.objects.link(clone); copies[obj]=clone
second=add('BridgePreviewTankRootSecond',None)
for old,clone in copies.items(): clone.parent=copies.get(old.parent,second)
second.scale=(1.65,)*3; second.rotation_euler.z=math.pi
second.location=(3.6+(lo.x+hi.x)*.825,5,3.03-lo.z*1.65)
camera=add('BridgePreviewCamera',bpy.data.cameras.new('BridgePreviewCamera'),(60,-74,53))
target=Vector((0,0,1.3)); camera.rotation_euler=(target-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.type='ORTHO'; camera.data.ortho_scale=85; scene.camera=camera
sun=add('BridgePreviewSun',bpy.data.lights.new('BridgePreviewSun','SUN'),(0,0,100)); sun.data.energy=2.1
sun.rotation_euler=(math.radians(25),math.radians(-20),math.radians(-30))
scene.world=bpy.data.worlds.get('BridgePreviewWorld') or bpy.data.worlds.new('BridgePreviewWorld')
scene.world.use_nodes=True; bg=scene.world.node_tree.nodes.get('Background')
bg.inputs['Color'].default_value=(.35,.4,.45,1); bg.inputs['Strength'].default_value=.65
scene.render.engine='BLENDER_EEVEE'
if hasattr(scene.eevee,'taa_render_samples'): scene.eevee.taa_render_samples=16
scene.render.resolution_x=1400; scene.render.resolution_y=900; scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'; scene.view_settings.view_transform='AgX'
near=bpy.data.objects['bridge_girder_Near']; far=bpy.data.objects['bridge_girder_Far']
far_location=far.location.copy(); far.location=(0,0,0)
renders=[]
for detail in ['near','far']:
    near.hide_render=detail!='near'; far.hide_render=detail!='far'
    path=ROOT/f'planning/media/terrain/library/bridge-{detail}.png'
    scene.render.filepath=str(path); bpy.ops.render.render(write_still=True); renders.append(str(path))
near.hide_render=False; far.hide_render=False; far.location=far_location
report={'scaled_abrams_width_m':width,'two_vehicle_combined_width_m':2*width,'road_width_m':14.4,'remaining_lateral_margin_m':14.4-2*width,'clear_span_m':21.5,'river_width_m':14,'fits_two_scaled_abrams':True,'renders':renders}
(ROOT/'outputs/bridge-clearance-results.json').write_text(json.dumps(report,indent=2))
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art_source/terrain/bridge.blend'))
result=report
