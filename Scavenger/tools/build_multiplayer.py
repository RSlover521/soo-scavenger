"""Build a local, unpublished STASH candidate from the pinned Studio download."""
import argparse
import json
import re
import tempfile
from pathlib import Path
from urllib.request import urlopen
from hashlib import sha256
from sync_place import Place, ROOT, sources

BASE = ROOT / "STASH Production v13.rbxl"
OUTPUT = ROOT / "STASH RC.rbxl"
EXPECTED = "05c3c383329546ce8d12bbb3c6bc2015006324c92373eb479787bc69552d123a"


def build(exports):
    data = BASE.read_bytes()
    if sha256(data).hexdigest() != EXPECTED:
        raise ValueError("Review changes to the production baseline before rebuilding")
    original = Place(data)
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
    return merged


def get_json(url):
    with urlopen(url, timeout=20) as response:
        return json.load(response)


def verify(universe, lobby, match):
    if min(universe, lobby, match) <= 0 or lobby == match:
        raise ValueError("Supply a universe and two distinct positive Place IDs")
    game, = get_json(f"https://games.roblox.com/v1/games?universeIds={universe}")["data"]
    places = get_json(f"https://develop.roblox.com/v1/universes/{universe}/places?limit=100")
    if (game["id"] != universe or game["rootPlaceId"] != lobby or places["nextPageCursor"]
            or len(places["data"]) != 2 or {(p["universeId"], p["id"]) for p in places["data"]}
            != {(universe, lobby), (universe, match)}):
        raise ValueError("Roblox did not confirm the start place and exactly one Match sibling")


def targets(universe, lobby, match):
    exports = sources(release=True)
    config = "ServerScriptService.Scavenger.MatchConfig"
    bootstrap = "ServerScriptService.Scavenger.Bootstrap"
    for key, value in (("Lobby", lobby), ("Match", match)):
        exports[config], count = re.subn(rf"(?m)^\s*{key} = \d+,", f"\t{key} = {value},", exports[config])
        if count != 1:
            raise ValueError(f"Review MatchConfig.{key}")
    common, gate, encounters = exports[bootstrap].partition("if not multiplayer.IsMatch then return end")
    if not gate or "BossService" not in encounters or "SchoolBotService" not in encounters:
        raise ValueError("Review bootstrap role boundary")
    for role, place in (("Lobby", lobby), ("Match", match)):
        guard = f'assert(game.GameId == {universe} and game.PlaceId == {place}, "Wrong STASH target")\n'
        entry = common if role == "Lobby" else common + gate + encounters
        yield role, build({**exports, bootstrap: guard + entry})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--places", nargs=3, type=int, metavar=("UNIVERSE", "LOBBY", "MATCH"))
    args = parser.parse_args()
    if not args.places:
        candidate = Place(build(sources(release=True)))
        saved = Place(OUTPUT.read_bytes())
        if saved.paths != candidate.paths or saved.sources != candidate.sources:
            raise ValueError("Tracked RC differs from source")
        print("RC paths and scripts verified. No deployment files written.")
        return
    verify(*args.places)
    pair = dict(targets(*args.places))
    base = ROOT / ".scratch" / "deploy"
    base.mkdir(parents=True, exist_ok=True)
    directory = Path(tempfile.mkdtemp(prefix="-".join(map(str, args.places)) + "-", dir=base))
    for role, data in pair.items():
        output = directory / f"STASH {role}.rbxl"
        output.write_bytes(data)
        print(output, sha256(data).hexdigest())


if __name__ == "__main__":
    main()
