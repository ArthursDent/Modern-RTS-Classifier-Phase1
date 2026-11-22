"""Check actual exported road ports and open water clearance for both LODs."""
import json
import struct
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
path=ROOT/'assets/models/terrain/bridge/bridge_girder.glb'
raw=path.read_bytes(); n=struct.unpack_from('<I',raw,12)[0]
doc=json.loads(raw[20:20+n]); binary=raw[28+n:]
types={5121:('B',1),5123:('H',2),5125:('I',4),5126:('f',4)}
widths={'SCALAR':1,'VEC3':3}

def read(index):
    a=doc['accessors'][index]; v=doc['bufferViews'][a['bufferView']]
    fmt,size=types[a['componentType']]; width=widths[a['type']]
    start=v.get('byteOffset',0)+a.get('byteOffset',0); stride=v.get('byteStride',size*width)
    return [struct.unpack_from('<'+fmt*width,binary,start+i*stride) for i in range(a['count'])]

def clip(poly,bound,above):
    out=[]
    for a,b in zip(poly,poly[1:]+poly[:1]):
        inside_a=a[1]>=bound if above else a[1]<=bound
        inside_b=b[1]>=bound if above else b[1]<=bound
        if inside_a: out.append(a)
        if inside_a!=inside_b:
            t=(bound-a[1])/(b[1]-a[1]); out.append(tuple(x+(y-x)*t for x,y in zip(a,b)))
    return out

results={}
for mesh in doc['meshes']:
    lod='near' if mesh['name'].endswith('Near') else 'far'
    assert len(mesh['primitives'])==1
    primitive=mesh['primitives'][0]
    positions=[(x,-z,y) for x,y,z in read(primitive['attributes']['POSITION'])]
    indices=[v[0] for v in read(primitive['indices'])]
    assert len(indices)//3 <= (1000 if lod=='near' else 250)
    for y,z in [(-18,3.015),(18,3.015),(-26,.665),(26,.665)]:
        for x in [-7.2,7.2]:
            assert any(sum((a-b)**2 for a,b in zip(p,(x,y,z)))<1e-7 for p in positions),(lod,'Road port',x,y,z)
    minimum=float('inf')
    for i in range(0,len(indices),3):
        triangle=[positions[index] for index in indices[i:i+3]]
        section=clip(clip(triangle,-7,True),7,False)
        if section: minimum=min(minimum,min(p[2] for p in section))
    assert minimum>=1.3999,(lod,'Support intrudes into water',minimum)
    results[lod]={'triangles':len(indices)//3,'roadway_and_ramp_ports':'PASS','minimum_geometry_above_water_m':minimum}
assert not doc.get('images') and not doc.get('animations')
clearance=json.loads((ROOT/'outputs/bridge-clearance-results.json').read_text())
assert clearance['fits_two_scaled_abrams'] and clearance['remaining_lateral_margin_m']>1
report={'exported_geometry':'PASS','lods':results,'vehicle_clearance':clearance,'game_integration':'queued'}
(ROOT/'outputs/bridge-validation-results.json').write_text(json.dumps(report,indent=2))
print(json.dumps(report,indent=2))
