import bpy
import math
from pathlib import Path
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'planning/media/terrain/library/rivers.png'
scene=bpy.data.scenes['RiverKit']
bpy.context.window.scene=scene
col=bpy.data.collections.get('RiverKit_Preview')
if col is None:
    col=bpy.data.collections.new('RiverKit_Preview')
    scene.collection.children.link(col)
else:
    for obj in list(col.objects):
        bpy.data.objects.remove(obj,do_unlink=True)

def add(name,data,position):
    obj=bpy.data.objects.new(name,data)
    col.objects.link(obj)
    obj.location=position
    return obj

camera=add('RiverPreviewCamera',bpy.data.cameras.new('RiverPreviewCamera'),(285,-215,340))
target=Vector((185,65,0))
camera.rotation_euler=(target-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.type='ORTHO'; camera.data.ortho_scale=500
scene.camera=camera
sun=add('RiverPreviewSun',bpy.data.lights.new('RiverPreviewSun','SUN'),(0,0,100))
sun.data.energy=2.1
sun.rotation_euler=(math.radians(22),math.radians(-25),math.radians(-30))
floor_mesh=bpy.data.meshes.new('RiverPreviewGround')
floor_mesh.from_pydata([(-120,-120,-1),(500,-120,-1),(500,280,-1),(-120,280,-1)],[],[(0,1,2,3)])
uv=floor_mesh.uv_layers.new(name='GroundUV')
for loop,coord in zip(uv.data,[(0,0),(62,0),(62,40),(0,40)]):
    loop.uv=coord
floor=add('RiverPreviewGround',floor_mesh,(0,0,0))
material=bpy.data.materials.get('RiverPreviewGround') or bpy.data.materials.new('RiverPreviewGround')
material.use_nodes=True
bsdf=material.node_tree.nodes.get('Principled BSDF')
bsdf.inputs['Roughness'].default_value=1
image=material.node_tree.nodes.new('ShaderNodeTexImage')
image.image=bpy.data.images.load(str(ROOT/'assets/third_party/ambientcg/grass004_alb_ht.png'),check_existing=True)
material.node_tree.links.new(image.outputs['Color'],bsdf.inputs['Base Color'])
floor_mesh.materials.append(material)
text_mat=bpy.data.materials.get('RiverPreviewLabels') or bpy.data.materials.new('RiverPreviewLabels')
text_mat.diffuse_color=(.04,.06,.03,1)
for i,label in enumerate(['Straight','45 degree bend','90 degree bend','S bend','Y junction']):
    text=bpy.data.curves.new('RiverLabel','FONT'); text.body=label; text.size=4; text.align_x='CENTER'
    obj=add('RiverLabel_'+str(i),text,(i*90+8,-45,-.8)); text.materials.append(text_mat)
for y,label in [(-1,'Near'),(100,'Far')]:
    text=bpy.data.curves.new('RiverRowLabel','FONT'); text.body=label; text.size=5
    obj=add('RiverRow_'+label,text,(-50,y,-.8)); text.materials.append(text_mat)
scene.world=bpy.data.worlds.get('RiverPreviewWorld') or bpy.data.worlds.new('RiverPreviewWorld')
scene.world.use_nodes=True
background=scene.world.node_tree.nodes.get('Background')
background.inputs['Color'].default_value=(.35,.4,.45,1); background.inputs['Strength'].default_value=.65
scene.render.engine='BLENDER_EEVEE'
if hasattr(scene.eevee,'taa_render_samples'): scene.eevee.taa_render_samples=16
scene.render.resolution_x=1600; scene.render.resolution_y=900; scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'; scene.render.filepath=str(OUT)
scene.view_settings.view_transform='AgX'
bpy.ops.render.render(write_still=True)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art_source/terrain/river_kit.blend'))
result={'preview':str(OUT),'source':bpy.data.filepath}
