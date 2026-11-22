"""Validate GLB structure and stage an isolated Godot import check.

Only writes outputs/scenery-review. Does not import or modify the live project.
"""
import json
import math
import shutil
import struct
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
REVIEW=ROOT/'outputs/scenery-review'
LIB=ROOT/'assets/models/terrain/scenery_library'
manifest=json.loads((LIB/'manifest.json').read_text(encoding='utf-8'))
entries=list(manifest['assets'])
for i in range(1,5):
    entries.append({'id':f'ridge_{i:02}','kind':'ridge',
                    'path':f'assets/models/terrain/ridge_outcrops/ridge_{i:02}.glb',
                    'lods':{'near':{'triangles':386,'surfaces':1},'far':{'triangles':134,'surfaces':1}}})
river_manifest=ROOT/'assets/models/terrain/river_kit/manifest.json'
if river_manifest.is_file():
    entries.extend(json.loads(river_manifest.read_text(encoding='utf-8'))['assets'])
bridge_manifest=ROOT/'assets/models/terrain/bridge/manifest.json'
if bridge_manifest.is_file():
    entries.extend(json.loads(bridge_manifest.read_text(encoding='utf-8'))['assets'])

def copy(source):
    relative=source.relative_to(ROOT)
    target=REVIEW/relative
    target.parent.mkdir(parents=True,exist_ok=True)
    shutil.copy2(source,target)

components={5120:('b',1),5121:('B',1),5122:('h',2),5123:('H',2),5125:('I',4),5126:('f',4)}
widths={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
total=0
for entry in entries:
    path=ROOT/entry['path']
    raw=path.read_bytes()
    magic,version,length=struct.unpack_from('<III',raw)
    assert magic==0x46546c67 and version==2 and length==len(raw),path
    n,kind=struct.unpack_from('<II',raw,12)
    assert kind==0x4e4f534a
    doc=json.loads(raw[20:20+n])
    bin_start=20+n
    binary=raw[bin_start+8:]
    assert len(doc['meshes'])==2 and not doc.get('animations') and not doc.get('skins'),path
    assert len(doc['nodes'])==2, (path,'Unexpected exported objects')
    for node in doc['nodes']:
        assert node.get('translation',[0,0,0])==[0,0,0],(path,'Exported display offset')
    for image in doc.get('images',[]):
        assert 'uri' in image and 'bufferView' not in image,(path,'Embedded image duplicates shared texture')
        texture=(path.parent/image['uri']).resolve()
        assert texture.is_relative_to(ROOT/'assets/third_party/ambientcg') and texture.is_file(),texture
        copy(texture)
    for view in doc['bufferViews']:
        assert view.get('buffer',0)==0 and view.get('byteOffset',0)+view['byteLength']<=len(binary),path
    def accessor(index):
        item=doc['accessors'][index]
        view=doc['bufferViews'][item['bufferView']]
        fmt,size=components[item['componentType']]
        width=widths[item['type']]
        stride=view.get('byteStride',width*size)
        start=view.get('byteOffset',0)+item.get('byteOffset',0)
        end=start+(item['count']-1)*stride+width*size
        assert end<=view.get('byteOffset',0)+view['byteLength']
        return [struct.unpack_from('<'+fmt*width,binary,start+i*stride) for i in range(item['count'])]
    node_names={node['mesh']:node['name'] for node in doc['nodes'] if 'mesh' in node}
    for mesh_index,mesh in enumerate(doc['meshes']):
        lod='near' if node_names[mesh_index].endswith('Near') else 'far'
        triangles=0
        assert len(mesh['primitives'])==entry['lods'][lod]['surfaces'],path
        for primitive in mesh['primitives']:
            assert primitive.get('mode',4)==4
            positions=accessor(primitive['attributes']['POSITION'])
            assert positions and all(math.isfinite(v) for p in positions for v in p),path
            assert 'TEXCOORD_0' in primitive['attributes'] and 'COLOR_0' in primitive['attributes'],path
            colour_accessor=doc['accessors'][primitive['attributes']['COLOR_0']]
            colours=accessor(primitive['attributes']['COLOR_0'])
            white={5121:255,5123:65535,5126:1.0}[colour_accessor['componentType']]
            assert any(any(c<white-1e-5 for c in value[:3]) for value in colours),(path,'Authored tint replaced by white vertex colors')
            indices=accessor(primitive['indices'])
            assert len(indices)%3==0 and max(v[0] for v in indices)<len(positions),path
            triangles+=len(indices)//3
        assert triangles==entry['lods'][lod]['triangles'],(path,lod,triangles)
    for mat in doc.get('materials',[]):
        if any(word in mat.get('name','') for word in ['Needles','Leaves','Grass']):
            assert mat['alphaMode']=='MASK' and mat['doubleSided']
    copy(path)
    total+=len(raw)

REVIEW.mkdir(parents=True,exist_ok=True)
(REVIEW/'manifest.json').write_text(json.dumps({'assets':entries},indent=2),encoding='utf-8')
(REVIEW/'project.godot').write_text('''config_version=5

[application]
config/name="Scenery Asset Review"

[rendering]
renderer/rendering_method="gl_compatibility"
''',encoding='utf-8')
shutil.copy2(ROOT/'art_source/terrain/check_scenery_import.gd',REVIEW/'check_scenery_import.gd')
report={'assets':len(entries),'lod_meshes':len(entries)*2,'glb_total_bytes':total,
        'structural_validation':'PASS','live_project_modified':False,
        'godot_review_project':str(REVIEW)}
(REVIEW/'structural-results.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print(json.dumps(report,indent=2))
