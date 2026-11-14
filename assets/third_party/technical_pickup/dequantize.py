"""Reproduce this asset's Godot-compatible GLB without KHR_mesh_quantization.

Uses glTF's normalized integer decoding; keeps authored node transforms, pivots,
indices, materials and animations. Standard library only. Scoped to this GLB.
"""
import json
import struct
from pathlib import Path


def convert(source: Path, output: Path) -> None:
    raw = source.read_bytes()
    magic, version, total = struct.unpack_from('<III', raw)
    assert magic == 0x46546C67 and version == 2 and total == len(raw)
    json_size, json_type = struct.unpack_from('<II', raw, 12)
    assert json_type == 0x4E4F534A
    doc = json.loads(raw[20:20 + json_size])
    bin_offset = 20 + json_size
    bin_size, bin_type = struct.unpack_from('<II', raw, bin_offset)
    assert bin_type == 0x004E4942 and len(doc['buffers']) == 1
    binary = bytearray(raw[bin_offset + 8:bin_offset + 8 + bin_size])
    attributes = set()
    for mesh in doc['meshes']:
        for primitive in mesh['primitives']:
            assert not primitive.get('targets'), 'Morph targets need separate handling'
            for semantic, accessor in primitive['attributes'].items():
                if not semantic.startswith('JOINTS_'):
                    attributes.add(accessor)
    formats = {5120: ('b', 127), 5121: ('B', 255),
               5122: ('h', 32767), 5123: ('H', 65535)}
    for index in sorted(attributes):
        accessor = doc['accessors'][index]
        component = accessor['componentType']
        if component == 5126:
            continue
        assert 'sparse' not in accessor and component in formats
        code, divisor = formats[component]
        width = {'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[accessor['type']]
        view = doc['bufferViews'][accessor['bufferView']]
        assert view['buffer'] == 0
        packed = struct.Struct('<' + code * width)
        stride = view.get('byteStride', packed.size)
        start = view.get('byteOffset', 0) + accessor.get('byteOffset', 0)
        values = []
        for row in range(accessor['count']):
            value = packed.unpack_from(binary, start + row * stride)
            if accessor.get('normalized', False):
                value = tuple(max(v / divisor, -1.0) for v in value)
            values.append(value)
        while len(binary) % 4:
            binary.append(0)
        offset = len(binary)
        for value in values:
            binary.extend(struct.pack('<' + 'f' * width, *value))
        accessor['bufferView'] = len(doc['bufferViews'])
        doc['bufferViews'].append({'buffer': 0, 'byteOffset': offset,
                                  'byteLength': len(binary) - offset, 'target': 34962})
        accessor['byteOffset'] = 0
        accessor['componentType'] = 5126
        accessor.pop('normalized', None)
        for name, operation in [('min', min), ('max', max)]:
            if name in accessor:
                accessor[name] = [operation(v[column] for v in values)
                                  for column in range(width)]
    for name in ['extensionsRequired', 'extensionsUsed']:
        doc[name] = [e for e in doc.get(name, []) if e != 'KHR_mesh_quantization']
        if not doc[name]:
            del doc[name]
    doc['buffers'][0]['byteLength'] = len(binary)
    metadata = json.dumps(doc, separators=(',', ':')).encode()
    metadata += b' ' * (-len(metadata) % 4)
    binary.extend(b'\0' * (-len(binary) % 4))
    length = 12 + 8 + len(metadata) + 8 + len(binary)
    output.write_bytes(struct.pack('<IIIII', magic, version, length,
                                  len(metadata), json_type) + metadata
                       + struct.pack('<II', len(binary), bin_type) + binary)


if __name__ == '__main__':
    directory = Path(__file__).resolve().parent
    convert(directory / 'original.glb.source', directory / 'technical_pickup.glb')
