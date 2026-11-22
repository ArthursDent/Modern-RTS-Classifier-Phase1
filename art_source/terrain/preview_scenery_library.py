"""Render the staged asset families in Blender, without loading the game."""
import bpy
import math
from pathlib import Path
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'planning/media/terrain/library'
OUT.mkdir(parents=True,exist_ok=True)
scene=bpy.data.scenes['SceneryLibrary']
bpy.context.window.scene=scene
collection=bpy.data.collections['SceneryLibrary_Generated']
preview=bpy.data.collections.get('SceneryLibrary_Preview')
if preview is None:
    preview=bpy.data.collections.new('SceneryLibrary_Preview')
    scene.collection.children.link(preview)
else:
    for obj in list(preview.objects):
        bpy.data.objects.remove(obj,do_unlink=True)

def add(name,data,location):
    obj=bpy.data.objects.new(name,data)
    preview.objects.link(obj)
    obj.location=location
    return obj

cam=add('SceneryPreviewCamera',bpy.data.cameras.new('SceneryPreviewCamera'),(0,0,0))
cam.data.type='ORTHO'
scene.camera=cam
sun=add('SceneryPreviewSun',bpy.data.lights.new('SceneryPreviewSun','SUN'),(40,-40,80))
sun.data.energy=2.1
sun.rotation_euler=(math.radians(28),math.radians(-20),math.radians(-25))
area=add('SceneryPreviewFill',bpy.data.lights.new('SceneryPreviewFill','AREA'),(-70,-60,90))
area.data.energy=1800
area.data.shape='DISK'
area.data.size=70
area.rotation_euler=(Vector((60,80,5))-area.location).to_track_quat('-Z','Y').to_euler()
mesh=bpy.data.meshes.new('SceneryPreviewFloor')
mesh.from_pydata([(-200,-200,-.08),(400,-200,-.08),(400,400,-.08),(-200,400,-.08)],[],[(0,1,2,3)])
floor=add('SceneryPreviewFloor',mesh,(0,0,0))
mat=bpy.data.materials.get('SceneryPreviewFloor') or bpy.data.materials.new('SceneryPreviewFloor')
mat.diffuse_color=(.16,.19,.14,1)
mesh.materials.append(mat)
scene.world.use_nodes=True
background=scene.world.node_tree.nodes.get('Background')
background.inputs['Color'].default_value=(.35,.4,.45,1)
background.inputs['Strength'].default_value=.7
scene.render.engine='BLENDER_EEVEE'
if hasattr(scene.eevee,'taa_render_samples'):
    scene.eevee.taa_render_samples=16
scene.render.resolution_x=1400
scene.render.resolution_y=800
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.view_settings.view_transform='AgX'
scene.render.film_transparent=False

renders=[]
for name,prefixes,target,scale in [
    ('trees',('pine_','broadleaf_'),(76,14,6),180),
    ('understory',('shrub_','grass_'),(24,77,1.2),90),
    ('boulders',('boulder_',),(43,125,3),132),
    ('cliffs',('cliff_',),(55,183,7),165),
]:
    for obj in collection.objects:
        obj.hide_render=not obj.name.startswith(prefixes)
    target=Vector(target)
    cam.location=target+Vector((scale*.22,-scale*.7,scale*.5))
    cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.ortho_scale=scale
    scene.render.filepath=str(OUT/(name+'.png'))
    bpy.ops.render.render(write_still=True)
    renders.append(str(OUT/(name+'.png')))
for obj in collection.objects:
    obj.hide_render=False
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art_source/terrain/scenery_library.blend'))
result={'renders':renders}
