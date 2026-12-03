"""Verify that replacing the former ambient modules preserves unrelated place data."""
import argparse
import hashlib
import json
import struct
from pathlib import Path
from sync_place import Place, PLACE, string, sources

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--before', type=Path, required=True)
parser.add_argument('--report', type=Path, required=True)
args = parser.parse_args()
old_data, new_data = args.before.read_bytes(), PLACE.read_bytes()
before, after = Place(old_data), Place(new_data)
renames = {'ServerScriptService.Scavenger.Ambient' + suffix:
           'ServerScriptService.Scavenger.SchoolBot' + suffix
           for suffix in ('Config', 'Policy', 'World', 'Rig', 'Service')}
allowed_sources = set(renames.values()) | {
    'ServerScriptService.Scavenger.Bootstrap', 'ServerScriptService.Scavenger.Service',
    'ReplicatedStorage.Blaster.Utility.canPlayerDamageHumanoid',
    'ServerScriptService.Blaster.Scripts.Blaster', 'ServerScriptService.Shop.ShopServer',
    'ServerScriptService.TDM.TDMServer', 'ServerScriptService.SubPlaceKillTracker'}
assert before.header == after.header
assert before.parents == after.parents
assert before.classes == after.classes
assert set(before.names) == set(after.names)
for ref, path in before.paths.items():
    assert after.paths[ref] == renames.get(path, path), path
mapped = sources()
changed_sources = []
for ref, source in before.sources.items():
    path = after.paths[ref]
    if after.sources[ref] != source:
        assert path in allowed_sources, f'Unrelated source changed: {path}'
        assert after.sources[ref] == mapped[path]
        changed_sources.append(path)
for ref, source in after.sources.items():
    if after.paths[ref] in mapped:
        assert source == mapped[after.paths[ref]], after.paths[ref]
assert not any(path in renames for path in after.paths.values())
assert len(before.chunks) == len(after.chunks)
changes = []
for (kind, old, raw, _), (new_kind, new, new_raw, _) in zip(before.chunks, after.chunks):
    assert kind == new_kind
    if raw == new_raw:
        continue
    assert kind == b'PROP', f'Changed geometry/hierarchy chunk: {kind}'
    cid, = struct.unpack_from('<I', old)
    prop, pos = string(old, 4)
    assert prop == b'Source' or (prop == b'Name' and before.classes[cid][0] == 'ModuleScript')
    changes.append(before.classes[cid][0] + '.' + prop.decode())
args.report.write_text(json.dumps({
    'before_sha256': hashlib.sha256(old_data).hexdigest(),
    'after_sha256': hashlib.sha256(new_data).hexdigest(),
    'before_instances': len(before.names), 'after_instances': len(after.names),
    'renamed_obsolete_modules': renames, 'changed_sources': sorted(changed_sources),
    'changed_chunks': changes, 'all_geometry_chunks_byte_identical': True,
    'all_instance_identities_parents_and_other_properties_preserved': True,
    'all_unrelated_sources_byte_identical': True,
    'old_ambient_modules_absent': True, 'mapped_sources_match': len(mapped),
    'engine_reopen_verified': False,
}, indent=2) + '\n', encoding='utf-8')
print(f'PASS: {len(before.names)} existing instance identities preserved; only five NPC module names and {len(changed_sources)} intended sources changed.')
