"""Check the integrated place against a pre-change local snapshot; read-only.

Allows source synchronization, appended ModuleScripts and explicit reparenting
of legacy starts to ServerStorage. All original map properties must survive.
"""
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
old_bytes, new_bytes = args.before.read_bytes(), PLACE.read_bytes()
before, after = Place(old_bytes), Place(new_bytes)
added = set(after.names) - set(before.names)
storage = next(ref for ref, path in before.paths.items() if path == 'ServerStorage')
starts = {ref for ref, path in before.paths.items()
          if before.paths.get(before.parents[ref]) == 'Workspace.ScavengerMap.Spawns'}
assert set(before.names) <= set(after.names)
for ref, name in before.names.items():
    assert after.names[ref] == name
    assert after.parents[ref] == (storage if ref in starts else before.parents[ref])
for ref in added:
    assert any(kind == 'ModuleScript' and ref in refs for kind, refs in after.classes.values())
assert len(before.chunks) == len(after.chunks)
assert before.header[:20] == after.header[:20] and before.header[24:] == after.header[24:]
assert struct.unpack_from('<I', after.header, 20)[0] == len(after.names)
mapped = sources()
for ref, source in after.sources.items():
    path = after.paths[ref]
    assert source == (mapped[path] if path in mapped else before.sources[ref]), path
changed = []
for (kind, old, old_raw, _), (new_kind, new, new_raw, _) in zip(before.chunks, after.chunks):
    assert kind == new_kind
    if old_raw == new_raw:
        continue
    if kind == b'PRNT':
        changed.append('PRNT: privatized legacy starts and appended module parents')
    elif kind == b'INST':
        cid, = struct.unpack_from('<I', old)
        assert before.classes[cid][0] == 'ModuleScript'
        assert after.classes[cid][1][:len(before.classes[cid][1])] == before.classes[cid][1]
        changed.append('INST: appended ModuleScripts')
    elif kind == b'PROP':
        cid, = struct.unpack_from('<I', old)
        prop, pos = string(old, 4)
        if prop == b'Source':
            changed.append(f'PROP: {before.classes[cid][0]}.Source')
            continue
        assert before.classes[cid][0] == 'ModuleScript', prop
        ty = old[pos]
        old_payload, new_payload = old[pos + 1:], new[pos + 1:]
        count, new_count = len(before.classes[cid][1]), len(after.classes[cid][1])
        if ty == 1:
            old_offset = new_offset = 0
            for _ in range(count):
                old_value, old_offset = string(old_payload, old_offset)
                new_value, new_offset = string(new_payload, new_offset)
                assert old_value == new_value, prop
        elif ty == 2:
            assert old_payload == new_payload[:count], prop
        else:
            width = {27: 8, 28: 4, 31: 16, 33: 8}[ty]
            for column in range(width):
                assert old_payload[column * count:(column + 1) * count] == new_payload[column * new_count:column * new_count + count], prop
        changed.append('PROP: ModuleScript.' + prop.decode() + ' appended values; existing values preserved')
    else:
        raise AssertionError(f'Unexpected changed chunk: {kind}')
report = {
    'before_sha256': hashlib.sha256(old_bytes).hexdigest(),
    'after_sha256': hashlib.sha256(new_bytes).hexdigest(),
    'before_instances': len(before.names), 'after_instances': len(after.names),
    'added_modules': sorted(after.paths[ref] for ref in added),
    'legacy_starts_privatized': sorted(before.paths[ref] for ref in starts),
    'all_existing_names_and_properties_preserved': True,
    'all_geometry_chunks_byte_identical': True,
    'original_non_source_module_values_preserved': True,
    'all_unmapped_sources_preserved': True,
    'exported_sources_match': len(mapped),
    'changed_chunks': changed,
    'unchanged_chunks': len(before.chunks) - len(changed),
    'engine_reopen_verified': False,
}
args.report.write_text(json.dumps(report, indent=2) + '\n', encoding='utf-8')
print(f'PASS: preserved {len(before.names)} existing instances/properties; {len(added)} modules added; {len(starts)} starts privatized; {len(mapped)} sources match.')
