"""Synchronize script sources and append missing server/client ModuleScripts.

Requires lz4==4.4.5 and zstandard==0.25.0. Default is a read-only sync check.
Geometry and unknown class properties are never reserialized. Adding modules
extends only the header count, ModuleScript arrays and parent referents; once
installed, later synchronizations patch Source chunks only.
"""
import argparse
from pathlib import Path
import struct
import uuid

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


def encode_refs(values):
    previous = 0
    encoded = []
    for value in values:
        delta = value - previous
        encoded.append(((delta << 1) ^ (delta >> 31)).to_bytes(4, 'big'))
        previous = value
    return bytes(row[column] for column in range(4) for row in encoded)


def packed_string(value):
    value = value.encode('utf-8') if isinstance(value, str) else value
    return struct.pack('<I', len(value)) + value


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

    def add_modules(self, additions):
        """Append only missing ModuleScripts, preserving existing property values.

        Extend the existing ModuleScript class (not duplicate class groups). Refuse
        unknown property encodings rather than risking map data. No geometry changes.
        """
        existing = {path: ref for ref, path in self.paths.items()}
        missing = [(path, source) for path, source in additions.items() if path not in existing]
        if not missing:
            return b''.join([self.header] + [chunk[2] for chunk in self.chunks])
        class_id, old_refs = next((i, values[1]) for i, values in self.classes.items() if values[0] == 'ModuleScript')
        first_ref = max(self.names) + 1
        new_refs = list(range(first_ref, first_ref + len(missing)))
        parents = [existing[path.rsplit('.', 1)[0]] for path, _ in missing]
        count = len(old_refs)
        header = bytearray(self.header)
        struct.pack_into('<I', header, 20, struct.unpack_from('<I', header, 20)[0] + len(missing))
        output = [bytes(header)]
        for kind, data, raw, reserved in self.chunks:
            updated = data
            if kind == b'INST' and struct.unpack_from('<I', data)[0] == class_id:
                name, pos = string(data, 4)
                assert data[pos] == 0, 'ModuleScript is not a service'
                assert len(data) == pos + 5 + count * 4
                updated = data[:pos + 1] + struct.pack('<I', count + len(missing)) + encode_refs(old_refs + new_refs)
            elif kind == b'PROP' and struct.unpack_from('<I', data)[0] == class_id:
                name, pos = string(data, 4)
                ty = data[pos]
                payload = data[pos + 1:]
                if ty == 1:
                    values, offset = [], 0
                    for _ in old_refs:
                        value, offset = string(payload, offset)
                        values.append(value)
                    assert offset == len(payload)
                    for path, source in missing:
                        value = {'Name': path.rsplit('.', 1)[1], 'Source': source,
                                 'ScriptGuid': '{' + str(uuid.uuid4()).upper() + '}'}.get(name.decode(), '')
                        values.append(value.encode())
                    updated = data[:pos + 1] + b''.join(packed_string(v) for v in values)
                elif ty == 2:
                    assert len(payload) == count
                    updated = data + bytes(len(missing))
                elif ty in (27, 28, 31, 33):
                    width = {27: 8, 28: 4, 31: 16, 33: 8}[ty]
                    assert len(payload) == count * width
                    # All four types are byte-interleaved arrays in the binary format.
                    rows = [bytes(payload[i + j * count] for j in range(width)) for i in range(count)]
                    extra = [uuid.uuid4().bytes if name == b'UniqueId' else bytes(width) for _ in missing]
                    rows += extra
                    updated = data[:pos + 1] + bytes(row[j] for j in range(width) for row in rows)
                else:
                    raise ValueError(f'Unsupported ModuleScript property {name!r}, type {ty}')
            elif kind == b'PRNT':
                children = list(self.parents)
                updated = b'\0' + struct.pack('<I', len(children) + len(missing))
                updated += encode_refs(children + new_refs)
                updated += encode_refs([self.parents[r] for r in children] + parents)
            if updated != data:
                compressed = lz4.block.compress(updated, store_size=False)
                raw = struct.pack('<4sIII', kind, len(compressed), len(updated), reserved) + compressed
            output.append(raw)
        result = b''.join(output)
        check = Place(result)
        assert all(check.paths[r] == path for r, path in self.paths.items())
        assert all(check.sources[r] == source for r, source in self.sources.items())
        assert len(check.names) == len(self.names) + len(missing)
        return result


def sources(*, release=False):
    files = {'ReplicatedStorage.Scavenger.Config': 'Config.luau',
             'StarterPlayer.StarterPlayerScripts.ScavengerClient': 'Client.client.luau',
             'ServerScriptService.Scavenger.Bootstrap': 'Bootstrap.server.luau'}
    for name in ('Service', 'Ledger', 'Profiles', 'Deployment', 'DeploymentConfig', 'DeploymentWorld', 'DropWorld', 'SpectatorBody', 'Dagger'):
        files['ServerScriptService.Scavenger.' + name] = name + '.luau'
    files.update(boss_files())
    files.update(deployment_files())
    files.update(spectator_files())
    files.update(onboarding_files())
    files.update(rarity_files())
    files.update(mission_files())
    files.update(school_bot_files())
    files.update(ui_files())
    files.update(equipment_modules())
    if release:
        files['ReplicatedStorage.Scavenger.Audio'] = 'Audio.luau'
        for name in ('MatchConfig', 'MatchQueue', 'Matchmaking', 'Progression', 'RankConfig'):
            files['ServerScriptService.Scavenger.' + name] = name + '.luau'
    result = {path: (ROOT / 'Scavenger' / file).read_text(encoding='utf-8') for path, file in files.items()}
    result.update({p.stem: p.read_text(encoding='utf-8') for p in (ROOT / 'Scavenger/integrations').glob('*.luau')})
    return result


def boss_files():
    return {'ServerScriptService.Scavenger.' + name: name + '.luau'
            for name in ('BossPolicy', 'BossRig', 'BossService')} | {
                'ReplicatedStorage.Scavenger.BossHUD': 'BossHUD.luau',
                'ReplicatedStorage.Scavenger.MarketplaceUI': 'MarketplaceUI.luau'}


def deployment_files():
    return {'ServerScriptService.Scavenger.' + name: name + '.luau'
            for name in ('Deployment', 'DeploymentConfig', 'DeploymentWorld')} | {
                'ReplicatedStorage.Scavenger.' + name: name + '.luau'
                for name in ('ExtractionPresentation', 'MapConfig', 'MapCoordinates')}


def drop_files():
    return {'ServerScriptService.Scavenger.DropWorld': 'DropWorld.luau'}


def spectator_files():
    return {'ServerScriptService.Scavenger.SpectatorBody': 'SpectatorBody.luau',
            'ReplicatedStorage.Scavenger.SpectatorFlight': 'SpectatorFlight.luau'}


def onboarding_files():
    return {'ServerScriptService.Scavenger.' + name: name + '.luau'
            for name in ('Tutorial', 'Objectives', 'ObjectiveConfig')} | {
                'ReplicatedStorage.Scavenger.OnboardingUI': 'OnboardingUI.luau'}


def rarity_files():
    return {'ReplicatedStorage.Scavenger.RarityPresentation': 'RarityPresentation.luau'}


def mission_files():
    return {'ServerScriptService.Scavenger.' + name: name + '.luau'
            for name in ('Missions', 'MissionConfig')} | {
                'ReplicatedStorage.Scavenger.MissionUI': 'MissionUI.luau'}


def school_bot_files():
    return {'ServerScriptService.Scavenger.' + name: name + '.luau'
            for name in ('SchoolBotConfig', 'SchoolBotPolicy', 'SchoolBotWorld', 'SchoolBotRig', 'SchoolBotService')}


def migrate_school_bots(place):
    """Reuse the five obsolete ambient ModuleScript identities; preserve all geometry.

    Only exact server-module names are migrated. No unrelated instance is renamed,
    removed or reparented. The normal source patch then replaces the old behavior.
    """
    renames = {'ServerScriptService.Scavenger.Ambient' + suffix:
               'ServerScriptService.Scavenger.SchoolBot' + suffix
               for suffix in ('Config', 'Policy', 'World', 'Rig', 'Service')}
    by_path = {path: ref for ref, path in place.paths.items()}
    changes = {}
    for old, new in renames.items():
        if old not in by_path:
            continue
        assert new not in by_path, f'Ambiguous NPC migration: {old} and {new}'
        ref = by_path[old]
        assert any(kind == 'ModuleScript' and ref in values for kind, values in place.classes.values())
        changes[ref] = new.rsplit('.', 1)[1]
    output = [place.header]
    for kind, data, raw, reserved in place.chunks:
        if kind == b'PROP':
            cid, = struct.unpack_from('<I', data)
            name, pos = string(data, 4)
            if name == b'Name' and any(ref in changes for ref in place.classes[cid][1]):
                assert data[pos] == 1
                payload = data[:pos + 1] + b''.join(packed_string(changes.get(ref, place.names[ref]))
                                                  for ref in place.classes[cid][1])
                compressed = lz4.block.compress(payload, store_size=False)
                raw = struct.pack('<4sIII', kind, len(compressed), len(payload), reserved) + compressed
        output.append(raw)
    result = b''.join(output)
    check = Place(result)
    assert check.parents == place.parents and check.sources == place.sources and check.header == place.header
    assert all(check.names[ref] == changes.get(ref, name) for ref, name in place.names.items())
    return result


def ui_files():
    return {
        "ReplicatedStorage.Scavenger." + name: name + ".luau"
        for name in ("UI", "StagingUI", "WorldUI")
    }


def equipment_modules():
    return {'ServerScriptService.Scavenger.Equipment': 'Equipment.luau'} | {
        'ReplicatedStorage.Scavenger.' + name: name + '.luau'
        for name in ('EquipmentConfig', 'EquipmentAssets')
    }


def private_starts(place):
    """Reparent legacy spawn pads out of Workspace, preserving all their properties.

    The server still reads manually authored transforms from ServerStorage. No
    floor, mesh, chest, extraction anchor, terrain or map geometry is rebuilt.
    """
    storage = next(ref for ref, path in place.paths.items() if path == 'ServerStorage')
    changes = {ref: storage for ref, path in place.paths.items()
               if path.startswith('Workspace.ScavengerMap.Spawns.')
               and place.parents[ref] in place.paths
               and place.paths[place.parents[ref]] == 'Workspace.ScavengerMap.Spawns'}
    if not changes:
        return b''.join([place.header] + [chunk[2] for chunk in place.chunks])
    output = [place.header]
    for kind, data, raw, reserved in place.chunks:
        if kind == b'PRNT':
            count, = struct.unpack_from('<I', data, 1)
            children = refs(data[5:5 + count * 4], count)
            payload = data[:5] + encode_refs(children) + encode_refs([changes.get(ref, place.parents[ref]) for ref in children])
            compressed = lz4.block.compress(payload, store_size=False)
            raw = struct.pack('<4sIII', kind, len(compressed), len(payload), reserved) + compressed
        output.append(raw)
    result = b''.join(output)
    check = Place(result)
    assert check.sources == place.sources and check.names == place.names
    assert all(check.parents[ref] == changes.get(ref, parent) for ref, parent in place.parents.items())
    return result


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--write', action='store_true')
    parser.add_argument('--equipment-only', action='store_true',
                        help='Synchronize only equipment progression sources')
    parser.add_argument('--output', type=Path, help='Write to a separate place file')
    args = parser.parse_args()
    if args.output and (not args.equipment_only or not args.write or args.output.resolve() == PLACE.resolve()):
        parser.error('--output requires --equipment-only --write and a separate place file')
    original = PLACE.read_bytes()
    place = Place(original)
    replacements = sources()
    if args.equipment_only:
        scope = equipment_modules() | {
            'StarterPlayer.StarterPlayerScripts.ScavengerClient': 'Client.client.luau',
            **{'ServerScriptService.Scavenger.' + name: name + '.luau'
               for name in ('Service', 'Profiles', 'Objectives')},
            **{'ReplicatedStorage.Scavenger.' + name: name + '.luau'
               for name in ('MarketplaceUI', 'StagingUI')},
        }
        replacements = {path: replacements[path] for path in scope}
        additions = {path: replacements[path] for path in equipment_modules()}
    else:
        module_paths = (boss_files() | deployment_files() | drop_files() | spectator_files() |
                        onboarding_files() | rarity_files() | mission_files() | school_bot_files() |
                        ui_files() | equipment_modules() | {'ServerScriptService.Scavenger.Dagger': 'Dagger.luau'})
        additions = {path: replacements[path] for path in module_paths}
        place = Place(private_starts(Place(migrate_school_bots(place))))
    updated = Place(place.add_modules(additions)).patch(replacements)
    if args.write and (args.output or updated != original):
        destination = args.output or PLACE
        temporary = destination.with_name(destination.name + '.' + uuid.uuid4().hex + '.tmp')
        try:
            temporary.write_bytes(updated)
            if not args.output and PLACE.read_bytes() != original:
                raise SystemExit('The place changed during synchronization. Retry against the newest saved place.')
            temporary.replace(destination)
        finally:
            temporary.unlink(missing_ok=True)
        print(f'Updated {destination}.')
    elif updated != original:
        raise SystemExit('Place scripts differ from exports. Run with --write to synchronize.')
    print(f'PASS: {len(replacements)} exported scripts match the saved place; {len(Place(updated).names)} total instances.')
