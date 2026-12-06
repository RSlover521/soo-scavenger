"""Install or verify the school replacement in ServerStorage of the root RBXL.

Use a pre-rebuild version-controlled place as --before. The importer appends
native instances and checks every existing property in the affected classes.
"""
import argparse
from collections import defaultdict
from math import cos, sin
from pathlib import Path
import stat
import struct
import tempfile
from uuid import NAMESPACE_URL, uuid5

import lz4.block

from school_geometry import FINISHES, build
from sync_place import PLACE, Place, encode_refs, packed_string, string


STAGED = 'School Reconstruction'
COLUMN_WIDTHS = {3: 4, 4: 4, 12: 12, 14: 12, 18: 4, 26: 3, 27: 8,
                 28: 4, 31: 16, 33: 8}


def read_rows(kind, data, count):
    """Split a class property into its per-instance serialized values."""
    if kind in (1, 16, 25):
        rows = []
        pos = 0
        for _ in range(count):
            start = pos
            if kind == 1:
                _, pos = string(data, pos)
            elif kind == 16:
                pos += 37 if data[pos] == 0 else 1
            else:
                pos += {0: 1, 1: 21, 2: 1, 3: 25}[data[pos]]
            rows.append(data[start:pos])
        if kind == 16:
            points = read_rows(14, data[pos:], count)
            return [frame + point for frame, point in zip(rows, points, strict=True)]
        assert pos == len(data)
        return rows
    if kind == 34:
        # Some Studio versions save an empty Folder.ExplorerIconContent column.
        # Refuse nonempty Content so its URI and referent tables remain intact.
        if data != bytes(4 * count + 12):
            raise ValueError('Expected an empty Content column')
        return [bytes(4)] * count
    if kind == 2:
        assert len(data) == count
        return [bytes((value,)) for value in data]
    width = COLUMN_WIDTHS[kind]
    assert len(data) == width * count
    return [data[i::count] for i in range(count)]


def encode_rows(kind, rows):
    if kind == 16:
        return b''.join(row[:-12] for row in rows) + encode_rows(14, [row[-12:] for row in rows])
    if kind == 34:
        assert all(row == bytes(4) for row in rows)
        return bytes(4 * len(rows) + 12)
    if kind in (1, 2, 25):
        return b''.join(rows)
    return bytes(row[i] for i in range(COLUMN_WIDTHS[kind]) for row in rows)


def encoded_numbers(*values):
    encoded = bytearray()
    for value in values:
        (bits,) = struct.unpack('>I', struct.pack('>f', value))
        encoded.extend(struct.pack('>I', (bits << 1 & 0xffffffff) | (bits >> 31)))
    return bytes(encoded)


def part_properties(part):
    material, color = FINISHES[part.finish]
    frame = b'\x02'
    if part.pitch:
        c, s = cos(part.pitch), sin(part.pitch)
        frame = struct.pack('<B9f', 0, 1, 0, 0, 0, c, -s, 0, s, c)
    return {
        'Name': packed_string(part.name),
        'CFrame': frame + encoded_numbers(*part.center),
        'size': encoded_numbers(*part.size),
        'Material': struct.pack('>I', material),
        'Color3uint8': bytes(color),
        'Transparency': encoded_numbers(part.transparency),
        'Anchored': b'\x01',
        'CanCollide': bytes((part.collide,)),
        'CanQuery': bytes((part.collide,)),
        'CanTouch': b'\x00',
        'AudioCanCollide': bytes((part.collide,)),
        'CastShadow': bytes((part.transparency == 0 and not part.light,)),
        'shape': struct.pack('>I', 1),
        'Locked': b'\x00',
        'CustomPhysicalProperties': b'\x00',
        'Reflectance': encoded_numbers(0),
        **{direction + 'Surface': bytes(4)
           for direction in ('Top', 'Bottom', 'Front', 'Back', 'Right', 'Left')},
    }


def compressed_chunk(kind, payload, reserved):
    compressed = lz4.block.compress(payload, store_size=False)
    return struct.pack('<4sIII', kind, len(compressed), len(payload), reserved) + compressed


def stage(before):
    storage = next(ref for ref, path in before.paths.items() if path == 'ServerStorage')
    if f'ServerStorage.{STAGED}' in before.paths.values():
        raise ValueError('--before must be a place before staging the reconstruction')

    instances = defaultdict(list)
    parents = {}
    next_ref = max(before.names) + 1

    def append(kind, parent, props):
        nonlocal next_ref
        ref = next_ref
        next_ref += 1
        props = dict(props, UniqueId=uuid5(NAMESPACE_URL, f'SOO/School Reconstruction/{ref}').bytes)
        instances[kind].append((ref, props))
        parents[ref] = parent
        return ref

    root = append('Folder', storage, {'Name': packed_string(STAGED)})
    groups = {'': root}

    def named_group(path):
        if path not in groups:
            parent, _, name = path.rpartition('/')
            groups[path] = append('Folder', named_group(parent), {'Name': packed_string(name)})
        return groups[path]

    for part in build():
        ref = append('Part', named_group(part.group), part_properties(part))
        if part.light:
            append('PointLight', ref, {
                'Name': packed_string('Diffused light'),
                'Color': encoded_numbers(1, 0.955, 0.864),
                'Brightness': encoded_numbers(.85),
                'Range': encoded_numbers(38),
                'Shadows': b'\x00',
                'Enabled': b'\x01',
            })

    class_refs = {cid: rr for cid, (kind, rr) in before.classes.items() if kind in instances}
    templates = {'Folder': 'Workspace.ScavengerMap.Drops', 'Part': 'Workspace.WaitingPlatform'}
    template_rows = {}
    for cid, rr in class_refs.items():
        kind = before.classes[cid][0]
        template = templates.get(kind)
        template_rows[cid] = next(i for i, ref in enumerate(rr) if before.paths[ref] == template) if template else 0

    found_props = defaultdict(set)
    output = [before.header[:20] + struct.pack('<I', len(before.names) + len(parents)) + before.header[24:]]
    for kind, data, raw, reserved in before.chunks:
        changed = None
        if kind in (b'INST', b'PROP'):
            (cid,) = struct.unpack_from('<I', data)
            if cid in class_refs:
                old_refs = class_refs[cid]
                context = before.classes[cid][0]
                added = instances[context]
                prop, offset = string(data, 4)
                if kind == b'INST':
                    assert data[offset] == 0 and len(data) == offset + 5 + 4 * len(old_refs)
                    ids = old_refs + [ref for ref, _ in added]
                    changed = data[:offset + 1] + struct.pack('<I', len(ids)) + encode_refs(ids)
                else:
                    name = prop.decode('utf-8')
                    found_props[context].add(name)
                    encoding = data[offset]
                    old_rows = read_rows(encoding, data[offset + 1:], len(old_refs))
                    value = old_rows[template_rows[cid]]
                    if name in ('AttributesSerialize', 'SerializedOverrides', 'MaterialVariantSerialized'):
                        value = packed_string(b'')
                    elif name in ('Tags', 'HistoryId', 'Capabilities', 'DefinesCapabilities'):
                        value = bytes(len(value))
                    vals = [props.get(name, value) for _, props in added]
                    changed = data[:offset + 1] + encode_rows(encoding, old_rows + vals)
        elif kind == b'PRNT':
            child_refs = list(before.parents) + list(parents)
            parent_refs = list(before.parents.values()) + list(parents.values())
            changed = (data[:1] + struct.pack('<I', len(child_refs))
                       + encode_refs(child_refs) + encode_refs(parent_refs))
        output.append(raw if changed is None else compressed_chunk(kind, changed, reserved))

    for kind, added in instances.items():
        assert all(props.keys() <= found_props[kind] for _, props in added), kind
    result = b''.join(output)
    verify(before, Place(result), parents, instances)
    return result


def verify(before, after, parents, instances):
    assert after.parents == before.parents | parents
    assert after.sources == before.sources
    assert all(after.paths[ref] == path for ref, path in before.paths.items())
    assert set(after.names) - set(before.names) == set(parents)
    assert len(after.chunks) == len(before.chunks)
    for old, new in zip(before.chunks, after.chunks, strict=True):
        kind, data, raw, _ = old
        assert kind == new[0]
        if raw == new[2] or kind == b'PRNT':
            continue
        cid, = struct.unpack_from('<I', data)
        class_name, refs = before.classes[cid]
        additions = instances[class_name]
        assert after.classes[cid] == (class_name, refs + [ref for ref, _ in additions])
        if kind == b'PROP':
            prop, offset = string(data, 4)
            encoding = data[offset]
            assert data[:offset+1] == new[1][:offset+1]
            original = read_rows(encoding, data[offset+1:], len(refs))
            final = read_rows(encoding, new[1][offset+1:], len(refs) + len(additions))
            assert final[:len(refs)] == original, prop
            for (_, overrides), val in zip(additions, final[len(refs):], strict=True):
                if prop.decode('utf-8') in overrides:
                    assert val == overrides[prop.decode('utf-8')], prop
        else:
            assert kind == b'INST'
    print(f'PASS: {len(before.names)} original instances and properties preserved. '
          f'{len(parents)} native instances staged under ServerStorage.{STAGED}.')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--before', type=Path, required=True)
    parser.add_argument('--output', type=Path, help='Write a staged place. Omit to check the root RBXL.')
    args = parser.parse_args()
    original = args.before.read_bytes()
    staged = stage(Place(original))
    if args.output:
        if args.output.exists():
            existing = args.output.read_bytes()
            if existing == staged:
                return
            if existing != original:
                raise ValueError('--output differs from both --before and the expected staged build')
        with tempfile.NamedTemporaryFile(dir=args.output.parent, delete=False) as file:
            candidate = Path(file.name)
            file.write(staged)
        if args.output.exists():
            candidate.chmod(stat.S_IMODE(args.output.stat().st_mode))
        candidate.replace(args.output)
    elif PLACE.read_bytes() != staged:
        raise ValueError('Root RBXL differs from the expected stage')


if __name__ == '__main__':
    main()
