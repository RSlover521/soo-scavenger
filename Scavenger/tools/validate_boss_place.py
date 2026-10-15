"""Verify boss installation against the saved pre-boss checkpoint; never edit the place."""
import hashlib
import json
import struct
from pathlib import Path

from sync_place import Place, ROOT, PLACE, string, sources

EVIDENCE = ROOT / 'Scavenger/validation/2026-10-14/boss'
before_bytes = (EVIDENCE / 'before.rbxl').read_bytes()
after_bytes = PLACE.read_bytes()
before, after = Place(before_bytes), Place(after_bytes)
assert len(after.names) == len(before.names) + 4
assert all(after.paths[ref] == path for ref, path in before.paths.items())
assert all(after.parents[ref] == parent for ref, parent in before.parents.items())
assert len(before.chunks) == len(after.chunks)
assert before.header[:20] == after.header[:20] and before.header[24:] == after.header[24:]
assert struct.unpack_from('<I', after.header, 20)[0] == len(after.names)
mapped = sources()
for ref, source in after.sources.items():
    path = after.paths[ref]
    if path in mapped:
        assert source == mapped[path], path
    else:
        assert source == before.sources[ref], path

changed = []
for (kind, old, old_raw, _), (new_kind, new, new_raw, _) in zip(before.chunks, after.chunks):
    assert kind == new_kind
    if old_raw == new_raw:
        continue
    if kind == b'PRNT':
        changed.append('PRNT: appended four module parent references')
    elif kind == b'INST':
        cid, = struct.unpack_from('<I', old)
        assert before.classes[cid][0] == 'ModuleScript'
        assert after.classes[cid][1][:-4] == before.classes[cid][1]
        changed.append('INST: appended four ModuleScript referents')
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
        changed.append('PROP: ModuleScript.' + prop.decode() + ' appended values; all prior values retained')
    else:
        raise AssertionError(f'Unexpected changed chunk: {kind}')

report = {
    'before_sha256': hashlib.sha256(before_bytes).hexdigest(),
    'after_sha256': hashlib.sha256(after_bytes).hexdigest(),
    'before_instances': len(before.names), 'after_instances': len(after.names),
    'exported_sources_match': len(mapped), 'original_paths_and_parents_preserved': True,
    'all_geometry_chunks_byte_identical': True, 'original_non_source_module_values_preserved': True,
    'all_unmapped_sources_preserved': True, 'unchanged_chunks': len(before.chunks) - len(changed),
    'changed_chunks': changed,
    'engine_reopen_verified': False,
}
(EVIDENCE / 'place-preservation.json').write_text(json.dumps(report, indent=2) + '\n', encoding='utf-8')
print(f'PASS: {len(before.names)} existing instances and geometry preserved; four boss modules added; {len(mapped)} sources synchronized.')
