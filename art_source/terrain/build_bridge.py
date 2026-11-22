"""Static two-lane steel-girder/concrete bridge for the staged river kit.

One vertex-colour material, no textures, collision or animation. Near/far LODs
share exact deck/ramp surfaces and clearance; stage only, no game integration.
"""
import bpy
import json
import math
from pathlib import Path
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[2]
DEST=ROOT/'assets/models/terrain/bridge'
DEST.mkdir(parents=True,exist_ok=True)
scene=bpy.data.scenes.get('RiverBridge') or bpy.data.scenes.new('RiverBridge')
bpy.context.window.scene=scene
col=bpy.data.collections.get('RiverBridge_Generated')
if col is None:
    col=bpy.data.collections.new('RiverBridge_Generated'); scene.collection.children.link(col)
else:
    for obj in list(col.objects):
        data=obj.data; bpy.data.objects.remove(obj,do_unlink=True)
        if isinstance(data,bpy.types.Mesh) and data.users==0: bpy.data.meshes.remove(data)
mat=bpy.data.materials.get('Bridge_VertexColour') or bpy.data.materials.new('Bridge_VertexColour')
mat.use_nodes=True
bsdf=mat.node_tree.nodes.get('Principled BSDF')
bsdf.inputs['Roughness'].default_value=.78
colour=mat.node_tree.nodes.new('ShaderNodeVertexColor'); colour.layer_name='BridgeTint'
mat.node_tree.links.new(colour.outputs[0],bsdf.inputs['Base Color'])

CONCRETE=(.43,.46,.44,1); DARK_CONCRETE=(.31,.34,.32,1)
STEEL=(.13,.19,.20,1); RAIL=(.47,.51,.49,1); ROAD=(.095,.115,.12,1)
PAINT=(.87,.83,.60,1); WHITE=(.83,.85,.80,1)

class Geometry:
    def __init__(self): self.vertices=[]; self.faces=[]; self.colours=[]
    def face(self,points,colour):
        start=len(self.vertices); self.vertices.extend(tuple(p) for p in points)
        self.faces.append(tuple(range(start,start+len(points)))); self.colours.append(colour)
    def box(self,centre,size,colour):
        x,y,z=centre; a,b,c=[v*.5 for v in size]
        p=[(x-a,y-b,z-c),(x+a,y-b,z-c),(x+a,y+b,z-c),(x-a,y+b,z-c),
           (x-a,y-b,z+c),(x+a,y-b,z+c),(x+a,y+b,z+c),(x-a,y+b,z+c)]
        for f in [(0,3,2,1),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)]:
            self.face([p[i] for i in f],colour)
    def beam(self,a,b,width,depth,colour):
        a,b=Vector(a),Vector(b); axis=(b-a).normalized()
        side=axis.cross(Vector((0,0,1))).normalized()*width*.5
        up=side.normalized().cross(axis).normalized()*depth*.5
        p=[a-side-up,a+side-up,a+side+up,a-side+up,b-side-up,b+side-up,b+side+up,b-side+up]
        for f in [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]:
            self.face([p[i] for i in f],colour)
    def ramp(self,side):
        y0,y1=side*18,side*26
        p=[(-8.1,y0,2.35),(8.1,y0,2.35),(8.1,y1,.10),(-8.1,y1,.10),
           (-8.1,y0,3),(8.1,y0,3),(8.1,y1,.65),(-8.1,y1,.65)]
        for f in [(0,3,2,1),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7),(4,5,6,7)]:
            points=[p[i] for i in f]
            if side<0: points.reverse()
            self.face(points,CONCRETE)
        # Continuous asphalt surface; the walkable road is 14.4 m wide.
        self.face([(-7.2,y0,3.015),(7.2,y0,3.015),(7.2,y1,.665),(-7.2,y1,.665)][::side],ROAD)
    def object(self,name):
        mesh=bpy.data.meshes.new(name); mesh.from_pydata(self.vertices,[],self.faces); mesh.update()
        uv=mesh.uv_layers.new(name='BridgeUV')
        colours=mesh.color_attributes.new(name='BridgeTint',type='BYTE_COLOR',domain='CORNER')
        for poly,colour in zip(mesh.polygons,self.colours):
            for loop in poly.loop_indices:
                p=mesh.vertices[mesh.loops[loop].vertex_index].co
                uv.data[loop].uv=(p.x/8,p.y/8); colours.data[loop].color=colour
        mesh.materials.append(mat)
        obj=bpy.data.objects.new(name,mesh); col.objects.link(obj); return obj

def build(far):
    geo=Geometry()
    geo.box((0,0,2.675),(16.2,36,.65),CONCRETE)
    geo.face([(-7.2,-18,3.015),(7.2,-18,3.015),(7.2,18,3.015),(-7.2,18,3.015)],ROAD)
    for side in [-1,1]:
        geo.ramp(side)
        geo.box((0,side*12,0.475),(15.6,2.5,3.75),DARK_CONCRETE)
        if not far: geo.box((0,side*12,2.15),(16.2,3.2,.4),CONCRETE)
        for x in [-7.65,7.65]:
            geo.beam((x,side*18,3.16),(x,side*26,.81),.55,.32,CONCRETE)
            if not far: geo.beam((x,side*18,4.05),(x,side*26,1.7),.15,.17,RAIL)
    # Under-deck longitudinal girders and cross-members are visible from river level.
    for x in ([-7,7] if far else [-7,-2.4,2.4,7]):
        geo.box((x,0,1.95),(.28,35,1.1),STEEL)
        if not far:
            for z in [1.45,2.45]: geo.box((x,0,z),(.65,35,.10),STEEL)
    if not far:
        for y in [-15,-9,-3,3,9,15]: geo.box((0,y,2.12),(14.6,.22,.35),STEEL)
    for x in [-7.65,7.65]:
        geo.box((x,0,3.16),(.55,36,.32),CONCRETE)
        geo.box((x,0,4.05),(.15,36,.17),RAIL)
        for y in ([-18,18] if far else range(-18,19,4)):
            geo.box((x,y,3.62),(.16,.18,.9),STEEL)
        if not far: geo.box((x,0,3.65),(.12,36,.12),RAIL)
    # Low-cost markings remain visible from the RTS camera.
    for x in [-6.95,6.95]:
        geo.face([(x-.07,-18,3.022),(x+.07,-18,3.022),(x+.07,18,3.022),(x-.07,18,3.022)],WHITE)
    for y in ([-12,-4,4,12] if far else range(-15,16,5)):
        geo.face([(-.10,y-1.3,3.024),(.10,y-1.3,3.024),(.10,y+1.3,3.024),(-.10,y+1.3,3.024)],PAINT)
    return geo

pair=[]; lods={}
for far in [False,True]:
    name='bridge_girder_'+('Far' if far else 'Near')
    obj=build(far).object(name); obj.data.calc_loop_triangles(); pair.append(obj)
    lods['far' if far else 'near']={'node':name,'triangles':len(obj.data.loop_triangles),'surfaces':1,'dimensions_m':list(obj.dimensions)}
for obj in bpy.context.selected_objects: obj.select_set(False)
for obj in pair: obj.select_set(True)
bpy.context.view_layer.objects.active=pair[0]
path=DEST/'bridge_girder.glb'
bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,use_active_scene=True,export_materials='EXPORT',export_vertex_color='NAME',export_vertex_color_name='BridgeTint',export_all_vertex_colors=False,export_cameras=False,export_lights=False,export_animations=False)
pair[1].location.x=28
manifest={'status':'staged; integration after parallel task finishes','source':'art_source/terrain/bridge.blend',
          'coordinate_system':'Blender metres Z up; glTF/Godot (x,z,-y)',
          'clearances_m':{'road_width':14.4,'deck_length':36,'total_length_with_ramps':52,'water_channel_width':14,'clear_span_between_abutments':21.5,'deck_road_z':3.015,'girder_bottom_z':1.4,'approach_road_z':.665,'rail_top_z':4.135},
          'deck_ports_blender':[{'position':[0,-26,.665],'outward':[0,-1,0]},{'position':[0,26,.665],'outward':[0,1,0]}],
          'assets':[{'id':'bridge_girder','kind':'bridge','path':'assets/models/terrain/bridge/bridge_girder.glb','lods':lods,'bytes':path.stat().st_size,'materials':['Bridge_VertexColour']}]}
(DEST/'manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art_source/terrain/bridge.blend'))
result={'source':bpy.data.filepath,'lods':lods,'bytes':path.stat().st_size,'clearances':manifest['clearances_m']}
