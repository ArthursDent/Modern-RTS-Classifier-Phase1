"""Check exported LOD ports, water orientation and bank seams without Blender."""
import json
import math
import struct
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
manifest=json.loads((ROOT/'assets/models/terrain/river_kit/manifest.json').read_text())
checked=0
for entry in manifest['assets']:
    raw=(ROOT/entry['path']).read_bytes()
    n=struct.unpack_from('<I',raw,12)[0]
    doc=json.loads(raw[20:20+n]); binary=raw[28+n:]
    for mesh in doc['meshes']:
        points={}
        for primitive in mesh['primitives']:
            role=doc['materials'][primitive['material']]['name']
            assert doc['materials'][primitive['material']].get('alphaMode','OPAQUE')=='OPAQUE'
            accessor=doc['accessors'][primitive['attributes']['POSITION']]
            view=doc['bufferViews'][accessor['bufferView']]
            start=view.get('byteOffset',0)+accessor.get('byteOffset',0)
            stride=view.get('byteStride',12)
            gltf=[struct.unpack_from('<fff',binary,start+i*stride) for i in range(accessor['count'])]
            points[role]=[(x,-z,y) for x,y,z in gltf]
        assert all(abs(p[2])<1e-6 for p in points['River_Water'])
        for port in entry['ports_blender']:
            x,y,_=port['position']; dx,dy,_=port['outward']
            nx,ny=-dy,dx
            def has(role,lateral,z):
                target=(x+nx*lateral,y+ny*lateral,z)
                return any(sum((a-b)**2 for a,b in zip(p,target))<1e-7 for p in points[role])
            for lateral in [-7,0,7]:
                assert has('River_Water',lateral,0),(entry['id'],mesh['name'],'water seam',lateral)
            for lateral,z in [(7,-.04),(10,.65),(13,-.9)]:
                for side in [-1,1]:
                    assert has('River_Bank',lateral*side,z),(entry['id'],mesh['name'],'bank seam',lateral,side)
            checked+=1
report={'modules':len(manifest['assets']),'lod_meshes':len(manifest['assets'])*2,'ports_checked':checked,'water_and_bank_seams':'PASS','static_opaque_water':'PASS'}
out=ROOT/'outputs/river-ports-results.json'; out.write_text(json.dumps(report,indent=2))
print(json.dumps(report,indent=2))
