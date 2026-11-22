"""Five static river modules, near/far LODs, matching water and bank ports.

Staged authoring only: no live game files are changed. Water is opaque and
texture-free; banks share the existing ambientCG Ground054 terrain image.
"""
import ast
import bpy
import json
import math
import struct
from pathlib import Path
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[2]
DEST=ROOT/'assets/models/terrain/river_kit'
DEST.mkdir(parents=True,exist_ok=True)
scene=bpy.data.scenes.get('RiverKit') or bpy.data.scenes.new('RiverKit')
bpy.context.window.scene=scene
col=bpy.data.collections.get('RiverKit_Generated')
if col is None:
    col=bpy.data.collections.new('RiverKit_Generated')
    scene.collection.children.link(col)
else:
    for obj in list(col.objects):
        data=obj.data
        bpy.data.objects.remove(obj,do_unlink=True)
        if isinstance(data,bpy.types.Mesh) and data.users==0:
            bpy.data.meshes.remove(data)

materials=[]
for role in ['Water','Bank']:
    mat=bpy.data.materials.get('River_'+role) or bpy.data.materials.new('River_'+role)
    mat.use_nodes=True
    mat.node_tree.nodes.clear()
    output=mat.node_tree.nodes.new('ShaderNodeOutputMaterial')
    bsdf=mat.node_tree.nodes.new('ShaderNodeBsdfPrincipled')
    bsdf.inputs['Roughness'].default_value=.28 if role=='Water' else 1
    bsdf.inputs['Metallic'].default_value=0
    bsdf.inputs['IOR'].default_value=1.33 if role=='Water' else 1.45
    tint=mat.node_tree.nodes.new('ShaderNodeVertexColor')
    tint.layer_name='RiverTint'
    if role=='Bank':
        image=mat.node_tree.nodes.new('ShaderNodeTexImage')
        image.image=bpy.data.images.load(str(ROOT/'assets/third_party/ambientcg/ground054_alb_ht.png'),check_existing=True)
        multiply=mat.node_tree.nodes.new('ShaderNodeMixRGB')
        multiply.blend_type='MULTIPLY'
        multiply.inputs[0].default_value=1
        mat.node_tree.links.new(image.outputs['Color'],multiply.inputs[1])
        mat.node_tree.links.new(tint.outputs[0],multiply.inputs[2])
        mat.node_tree.links.new(multiply.outputs[0],bsdf.inputs['Base Color'])
    else:
        mat.node_tree.links.new(tint.outputs[0],bsdf.inputs['Base Color'])
    mat.node_tree.links.new(bsdf.outputs[0],output.inputs[0])
    materials.append(mat)

# Reuse only the established GLB image-externalisation helper, not its builder.
source=ast.parse((ROOT/'art_source/terrain/build_scenery_library.py').read_text(encoding='utf-8'))
helper=next(node for node in source.body if isinstance(node,ast.FunctionDef) and node.name=='externalise_textures')
namespace={'struct':struct,'json':json,'Path':Path,'TEXTURES':{'Bank':'ground054_alb_ht.png'}}
exec(compile(ast.Module(body=[helper],type_ignores=[]),'externalise_textures','exec'),namespace)
externalise=namespace['externalise_textures']

SHORE=(.12,.25,.21,1)
DEEP=(.035,.13,.17,1)
PROFILE=[(7.0,-.04,.60),(10.0,.65,.93),(13.0,-.9,.82)]

class MeshBuilder:
    def __init__(self):
        self.vertices=[]; self.faces=[]; self.uvs=[]; self.tints=[]; self.roles=[]

    def face(self,points,colours,role):
        points=list(points); colours=list(colours)
        normal=(Vector(points[1])-Vector(points[0])).cross(Vector(points[2])-Vector(points[0]))
        if normal.z<0:
            points.reverse(); colours.reverse()
        start=len(self.vertices)
        self.vertices.extend(tuple(p) for p in points)
        self.faces.append(tuple(range(start,start+len(points))))
        self.uvs.append([(p[0]/5,p[1]/5) for p in points])
        self.tints.append(colours)
        self.roles.append(role)

    def object(self,name):
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata(self.vertices,[],self.faces)
        mesh.update()
        uv=mesh.uv_layers.new(name='RiverUV')
        colours=mesh.color_attributes.new(name='RiverTint',type='BYTE_COLOR',domain='CORNER')
        for poly,coords,tints,role in zip(mesh.polygons,self.uvs,self.tints,self.roles):
            poly.material_index=role
            for loop,coord,tint in zip(poly.loop_indices,coords,tints):
                uv.data[loop].uv=coord
                colours.data[loop].color=tint
        for material in materials:
            mesh.materials.append(material)
        obj=bpy.data.objects.new(name,mesh)
        col.objects.link(obj)
        return obj

def line(kind,t):
    if kind=='straight':
        return Vector((0,t*40)),Vector((0,1))
    if kind in ['bend45','bend90']:
        angle=t*math.radians(45 if kind=='bend45' else 90)
        return Vector((40*(1-math.cos(angle)),40*math.sin(angle))),Vector((math.sin(angle),math.cos(angle)))
    angle=math.radians(60)
    radius=32
    if t<=.5:
        theta=t*2*angle
        return Vector((radius*(1-math.cos(theta)),radius*math.sin(theta))),Vector((math.sin(theta),math.cos(theta)))
    theta=(t-.5)*2*angle
    return Vector((radius*(1-2*math.cos(angle)+math.cos(angle-theta)),radius*(2*math.sin(angle)-math.sin(angle-theta)))),Vector((math.sin(angle-theta),math.cos(angle-theta)))

def strip(kind,segments):
    geo=MeshBuilder()
    rows=[]
    for i in range(segments+1):
        p,tangent=line(kind,i/segments)
        left=Vector((-tangent.y,tangent.x))
        water=[(p.x+left.x*w,p.y+left.y*w,0) for w in [-7,0,7]]
        banks=[]
        for side in [-1,1]:
            banks.append([(p.x+left.x*w*side,p.y+left.y*w*side,z) for w,z,_ in PROFILE])
        rows.append((water,banks))
    for i in range(segments):
        a,b=rows[i],rows[i+1]
        water_tints=[SHORE,DEEP,SHORE]
        for j in range(2):
            geo.face([a[0][j],a[0][j+1],b[0][j+1],b[0][j]],
                     [water_tints[j],water_tints[j+1],water_tints[j+1],water_tints[j]],0)
        for side in range(2):
            for j in range(2):
                points=[a[1][side][j],a[1][side][j+1],b[1][side][j+1],b[1][side][j]]
                colours=[(PROFILE[k][2],)*3+(1,) for k in [j,j+1,j+1,j]]
                if side==0:
                    points.reverse(); colours.reverse()
                geo.face(points,colours,1)
    return geo

def y_polygon(width):
    points=[]
    for arm in range(3):
        theta=arm*math.tau/3
        d=Vector((math.cos(theta),math.sin(theta)))
        n=Vector((-d.y,d.x))
        end=d*32
        points.extend([end-n*width,end+n*width,
                       Vector((math.cos(theta+math.pi/3),math.sin(theta+math.pi/3)))*(width/math.sin(math.pi/3))])
    return points

def junction(far):
    geo=MeshBuilder()
    border=y_polygon(7)
    boundary=[]
    for arm in range(3):
        a,b,c=border[arm*3:arm*3+3]
        boundary.extend([(a,SHORE),((a+b)*.5,DEEP),(b,SHORE),(c,SHORE)])
    for i,(a,tint_a) in enumerate(boundary):
        b,tint_b=boundary[(i+1)%len(boundary)]
        geo.face([(0,0,0),(a.x,a.y,0),(b.x,b.y,0)],[DEEP,tint_a,tint_b],0)
    rings=[y_polygon(width) for width,_,_ in PROFILE]
    for edge in range(9):
        if edge%3==0: # Open ports: never put a bank across the channel.
            continue
        next_edge=(edge+1)%9
        for step in range(1 if far else 4):
            lo=step/(1 if far else 4); hi=(step+1)/(1 if far else 4)
            for band in range(2):
                points=[]
                for r,t in [(band,lo),(band+1,lo),(band+1,hi),(band,hi)]:
                    p=rings[r][edge].lerp(rings[r][next_edge],t)
                    points.append((p.x,p.y,PROFILE[r][1]))
                colours=[(PROFILE[r][2],)*3+(1,) for r in [band,band+1,band+1,band]]
                geo.face(points,colours,1)
    return geo

manifest={'status':'staged; integrate after parallel gameplay task finishes',
          'water':'opaque static surface; no refraction, reflection pass or animation',
          'cross_section_m':{'water_width':14,'bank_width_each':6,'water_z':0,'crest_z':.65,'buried_outer_z':-.9},
          'coordinate_system':'Blender metres Z up; glTF/Godot (x,z,-y)',
          'source':'art_source/terrain/river_kit.blend','assets':[]}
for index,(kind,near_segments,far_segments) in enumerate([('straight',12,4),('bend45',12,4),('bend90',24,8),('s_bend',24,8),('junction_y',0,0)]):
    pair=[]
    entry={'id':'river_'+kind,'kind':'river','path':f'assets/models/terrain/river_kit/river_{kind}.glb','lods':{}}
    for far in [False,True]:
        suffix='Far' if far else 'Near'
        geo=junction(far) if kind=='junction_y' else strip(kind,far_segments if far else near_segments)
        obj=geo.object('river_'+kind+'_'+suffix)
        obj.data.calc_loop_triangles()
        entry['lods'][suffix.lower()]={'node':obj.name,'triangles':len(obj.data.loop_triangles),'surfaces':2,'dimensions_m':list(obj.dimensions)}
        pair.append(obj)
    if kind=='junction_y':
        entry['ports_blender']=[{'position':[32*math.cos(i*math.tau/3),32*math.sin(i*math.tau/3),0],'outward':[math.cos(i*math.tau/3),math.sin(i*math.tau/3),0]} for i in range(3)]
    else:
        entry['ports_blender']=[]
        for t,sign in [(0,-1),(1,1)]:
            p,d=line(kind,t)
            entry['ports_blender'].append({'position':[p.x,p.y,0],'outward':[d.x*sign,d.y*sign,0]})
    for obj in bpy.context.selected_objects:
        obj.select_set(False)
    for obj in pair:
        obj.select_set(True)
    bpy.context.view_layer.objects.active=pair[0]
    path=DEST/(entry['id']+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,use_active_scene=True,export_materials='EXPORT',export_vertex_color='NAME',export_vertex_color_name='RiverTint',export_all_vertex_colors=False,export_cameras=False,export_lights=False,export_animations=False)
    doc=externalise(path)
    entry['bytes']=path.stat().st_size
    entry['materials']=[m['name'] for m in doc.get('materials',[])]
    entry['texture_uris']=[image['uri'] for image in doc.get('images',[])]
    manifest['assets'].append(entry)
    for row,obj in enumerate(pair):
        obj.location=(index*90,row*100,0)

(DEST/'manifest.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'art_source/terrain/river_kit.blend'))
result={'source':bpy.data.filepath,'modules':len(manifest['assets']),'triangles':{a['id']:{k:v['triangles'] for k,v in a['lods'].items()} for a in manifest['assets']},'glb_bytes':sum(a['bytes'] for a in manifest['assets'])}
