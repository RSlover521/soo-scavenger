"""Build a local, unpublished STASH candidate from the pinned Studio download."""
from hashlib import sha256
from sync_place import Place, ROOT, sources

BASE = ROOT / "STASH Production v13.rbxl"
OUTPUT = ROOT / "STASH RC.rbxl"
EXPECTED = "05c3c383329546ce8d12bbb3c6bc2015006324c92373eb479787bc69552d123a"


def build():
    data = BASE.read_bytes()
    if sha256(data).hexdigest() != EXPECTED:
        raise ValueError("Review changes to the production baseline before rebuilding")
    original = Place(data)
    exports = sources(release=True)
    additions = {path: src for path, src in exports.items() if path not in original.paths.values()}
    allowed = {"Equipment", "EquipmentConfig", "EquipmentAssets", "MatchConfig",
               "MatchQueue", "Matchmaking", "RankConfig", "Progression"}
    if len(additions) != len(allowed) or {p.split(".")[-1] for p in additions} != allowed:
        raise ValueError(f"Unexpected module set: {list(additions)}")
    merged = Place(original.add_modules(additions)).patch(exports)
    check = Place(merged)
    assert len(check.sources) == len(original.sources) + len(additions)
    assert len(check.names) == len(original.names) + len(additions)
    for ref, path in original.paths.items():
        assert check.paths[ref] == path
    for ref, source in check.sources.items():
        path = check.paths[ref]
        assert source == (exports[path] if path in exports else original.sources[ref]), path
    if OUTPUT.with_suffix(".rbxl.lock").exists():
        raise RuntimeError("Close the release candidate in Studio before rebuilding")
    temp = OUTPUT.with_suffix(".rbxl.tmp")
    temp.write_bytes(merged)
    temp.replace(OUTPUT)
    print(f"{OUTPUT}: {len(exports)} exports verified, {len(check.sources)} scripts")
    print(sha256(merged).hexdigest())


if __name__ == "__main__":
    build()
