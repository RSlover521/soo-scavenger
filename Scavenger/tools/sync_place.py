"""Patch only existing script Source properties; preserve all other RBXL chunks.

Requires lz4==4.4.5 and zstandard==0.25.0. Default is a read-only sync check.
This deliberately does not deserialize/reserialize geometry or unknown properties.
"""
import argparse
from pathlib import Path
import struct

import lz4.block
import zstandard

ROOT = Path(__file__).resolve().parents[2]
PLACE = ROOT / 'SOO Scavenger.rbxl'


def string(data, offset):
    size, = struct.unpack_from('<I', data, offset)
    end = offset + 4 + size
    if end > len(data):
        raise ValueError('Truncated string')
    return data[offset + 4:end], end


def refs(data, count):
    assert len(data) == count * 4
    previous = 0
    result = []
    for i in range(count):
        value = int.from_bytes(bytes(data[i + j * count] for j in range(4)), 'big')
        previous += (value >> 1) ^ -(value & 1)
        result.append(previous)
    return result


class Place:
    def __init__(self, data):
        assert data[:16] == b'<roblox!\x89\xff\r\n\x1a\n\x00\x00', 'Unsupported place header'
        self.header = data[:32]
        self.chunks = []
        self.classes, self.names, self.parents, self.sources = {}, {}, {}, {}
        offset = 32
        while offset < len(data):
            kind, compressed, size, reserved = struct.unpack_from('<4sIII', data, offset)
            end = offset + 16 + (compressed or size)
            assert end <= len(data)
            payload = data[offset + 16:end]
            if compressed:
                if payload.startswith(b'\x28\xb5\x2f\xfd'):
                    payload = zstandard.ZstdDecompressor().decompress(payload)
                else:
                    payload = lz4.block.decompress(payload, uncompressed_size=size)
            assert len(payload) == size
            self.chunks.append((kind, payload, data[offset:end], reserved))
            offset = end
        assert self.chunks[-1][0] == b'END\x00'
        for kind, d, _, _ in self.chunks:
            if kind == b'INST':
                class_id, = struct.unpack_from('<I', d)
                name, pos = string(d, 4)
                count, = struct.unpack_from('<I', d, pos + 1)
                self.classes[class_id] = (name.decode(), refs(d[pos + 5:pos + 5 + count * 4], count))
            elif kind == b'PRNT':
                assert d[0] == 0
                count, = struct.unpack_from('<I', d, 1)
                children = refs(d[5:5 + count * 4], count)
                parents = refs(d[5 + count * 4:], count)
                self.parents = dict(zip(children, parents))
        for kind, d, _, _ in self.chunks:
            if kind != b'PROP':
                continue
            class_id, = struct.unpack_from('<I', d)
            name, pos = string(d, 4)
            if name not in (b'Name', b'Source'):
                continue
            assert d[pos] == 1, 'Expected string property'
            pos += 1
            target = self.names if name == b'Name' else self.sources
            for ref in self.classes[class_id][1]:
                value, pos = string(d, pos)
                target[ref] = value.decode('utf-8')
            assert pos == len(d)
        self.paths = {ref: self.path(ref) for ref in self.names}

    def path(self, ref):
        parts, seen = [], set()
        while ref != -1:
            assert ref not in seen, 'Cyclic parent hierarchy'
            seen.add(ref)
            parts.append(self.names[ref])
            ref = self.parents[ref]
        return '.'.join(reversed(parts))

    def patch(self, replacements):
        by_path = {}
        for ref in self.sources:
            by_path.setdefault(self.paths[ref], []).append(ref)
        updates = {}
        for path, source in replacements.items():
            assert len(by_path.get(path, [])) == 1, f'Missing/ambiguous script: {path}'
            updates[by_path[path][0]] = source
        output = [self.header]
        for kind, d, raw, reserved in self.chunks:
            if kind == b'PROP':
                class_id, = struct.unpack_from('<I', d)
                name, pos = string(d, 4)
                if name == b'Source':
                    values = [updates.get(ref, self.sources[ref]).encode() for ref in self.classes[class_id][1]]
                    payload = d[:pos + 1] + b''.join(struct.pack('<I', len(v)) + v for v in values)
                    if payload != d:
                        compressed = lz4.block.compress(payload, store_size=False)
                        raw = struct.pack('<4sIII', kind, len(compressed), len(payload), reserved) + compressed
            output.append(raw)
        result = b''.join(output)
        check = Place(result)
        assert check.paths == self.paths and check.header == self.header
        assert len(check.chunks) == len(self.chunks)
        for before, after in zip(self.chunks, check.chunks):
            if before[2] != after[2]:
                assert before[0] == b'PROP' and string(before[1], 4)[0] == b'Source'
        for ref, old in self.sources.items():
            assert check.sources[ref] == updates.get(ref, old)
        return result


def sources():
    files = {'ReplicatedStorage.Scavenger.Config': 'Config.luau',
             'StarterPlayer.StarterPlayerScripts.ScavengerClient': 'Client.client.luau',
             'ServerScriptService.Scavenger.Bootstrap': 'Bootstrap.server.luau'}
    for name in ('Service', 'Ledger', 'Profiles'):
        files['ServerScriptService.Scavenger.' + name] = name + '.luau'
    result = {path: (ROOT / 'Scavenger' / file).read_text(encoding='utf-8') for path, file in files.items()}
    result.update({p.stem: p.read_text(encoding='utf-8') for p in (ROOT / 'Scavenger/integrations').glob('*.luau')})
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--write', action='store_true')
    args = parser.parse_args()
    original = PLACE.read_bytes()
    place = Place(original)
    updated = place.patch(sources())
    if args.write and updated != original:
        temporary = PLACE.with_suffix('.rbxl.tmp')
        temporary.write_bytes(updated)
        temporary.replace(PLACE)
        print('Updated existing script sources; all non-Source chunks preserved byte-for-byte.')
    elif updated != original:
        raise SystemExit('Place scripts differ from exports. Run with --write to synchronize.')
    print(f'PASS: {len(sources())} exported scripts match the saved place; {len(place.names)} instances preserved.')
