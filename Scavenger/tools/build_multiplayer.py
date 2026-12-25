"""Build a local, unpublished STASH candidate from the pinned Studio download."""
import argparse
from collections import Counter
import json
import re
import subprocess
import tempfile
from pathlib import Path
from urllib.request import urlopen
from hashlib import sha256
from sync_place import Place, ROOT, sources

BASE = ROOT / "STASH Production v13.rbxl"
OUTPUT = ROOT / "STASH RC.rbxl"
LOBBY = ROOT / "STASH Lobby.rbxl"
LOCAL_LOBBY = 'local localLobby = game:GetService("RunService"):IsStudio() and game.GameId == 0 and game.PlaceId == 0\n'
EXPECTED = "05c3c383329546ce8d12bbb3c6bc2015006324c92373eb479787bc69552d123a"
RC_HASH = "83cd33148200f3fc88d04bab126a38ddeaaee58ac20bde722a56dccabb264b1b"
PRODUCTION = (10784338001, 95959589801712, 136710165814639)
# Authenticated Open Cloud confirmed PRIVATE, rootPlace and both place paths.
REHEARSAL = (10793401306, 98369647671318, 109345802234822)
ROLE_SCRIPTS = {
    "Lobby": ("ServerScriptService.Shop.ShopServer", "StarterPlayer.StarterPlayerScripts.ShopClient"),
    "Match": ("ServerScriptService.Blaster.Scripts.Blaster", "ServerScriptService.FallDmg",
              "ServerScriptService.SubPlaceKillTracker", "StarterPlayer.StarterCharacterScripts.FallDmg",
              "ServerScriptService.Targets", "ServerScriptService.Blaster.Scripts.AccessoryFiltering",
              "ServerScriptService.TwoXHealthGamePass", "ServerScriptService.Script"),
}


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
    if (universe, lobby, match) != PRODUCTION and set(PRODUCTION).intersection((universe, lobby, match)):
        raise ValueError("Rehearsals require a separate universe and two isolated places")
    game, = get_json(f"https://games.roblox.com/v1/games?universeIds={universe}")["data"]
    places = get_json(f"https://develop.roblox.com/v1/universes/{universe}/places?limit=100")
    identity = game["id"], game["rootPlaceId"]
    # The public games endpoint masks private roots. Never accept a contradictory
    # root or infer roles from place ordering. Still require live membership below.
    masked = (identity == (0, 0) and game.get("name") == "[TITLE UNAVAILABLE]"
              and (universe, lobby, match) == REHEARSAL)
    if (identity != (universe, lobby) and not masked):
        raise ValueError("Unverified start place")
    if (places["nextPageCursor"]
            or len(places["data"]) != 2 or {(p["universeId"], p["id"]) for p in places["data"]}
            != {(universe, lobby), (universe, match)}):
        raise ValueError("Roblox did not confirm the start place and exactly one Match sibling")
    if masked:
        print("Using pinned STASH Testing root with live place membership. Recheck privacy before upload.")


def targets(universe, lobby, match):
    exports = sources(release=True)
    config = "ServerScriptService.Scavenger.MatchConfig"
    bootstrap = "ServerScriptService.Scavenger.Bootstrap"
    client = "StarterPlayer.StarterPlayerScripts.ScavengerClient"
    # Guard legacy entry points too, including the client waiting for the fall remote.
    original = Place(BASE.read_bytes())
    legacy = {original.paths[i]: src for i, src in original.sources.items()}
    reporter = "ServerScriptService.RoomReporter"
    exports[reporter] = ('if game.ReplicatedStorage:GetAttribute("GameMode") == "Scavenger" then return end\n'
                         + legacy[reporter])
    for role, target in (("Lobby", lobby), ("Match", match)):
        for path in ROLE_SCRIPTS[role]:
            exports[path] = (f"if game.GameId ~= {universe} or game.PlaceId ~= {target} then return end\n"
                             + exports.get(path, legacy[path]))
    for key, value in (("Lobby", lobby), ("Match", match)):
        if universe == PRODUCTION[0] and f"{key} = {value}," not in exports[config]:
            raise ValueError(f"Production ID drift in MatchConfig.{key}")
        exports[config], count = re.subn(rf"(?m)^\s*{key} = \d+,", f"\t{key} = {value},", exports[config])
        if count != 1:
            raise ValueError(f"Review MatchConfig.{key}")
    common, gate, encounters = exports[bootstrap].partition("if not multiplayer.IsMatch then return end")
    if not gate or "BossService" not in encounters or "SchoolBotService" not in encounters:
        raise ValueError("Review bootstrap role boundary")
    for role, place in (("Lobby", lobby), ("Match", match)):
        guard = f'assert(game.GameId == {universe} and game.PlaceId == {place}, "Wrong STASH target")\n'
        overrides = {}
        if role == "Lobby":
            # Local Play has no universe/place identity. Never grant the exception
            # to Match, published servers or Studio sessions bound to another ID.
            guard = LOCAL_LOBBY + guard.replace("assert(", "assert(localLobby or ")
            for path in ROLE_SCRIPTS["Lobby"]:
                check, body = exports[path].split("\n", 1)
                condition = check.removeprefix("if ").removesuffix(" then return end")
                overrides[path] = LOCAL_LOBBY + f"if not localLobby and ({condition}) then return end\n" + body
        entry = common if role == "Lobby" else common + gate + encounters
        ui = exports[client]
        # The shared client ends with the two optional UI initializers.
        skip = "BossHUD" if role == "Lobby" else "MarketplaceUI"
        lines = [line for line in ui.splitlines(True) if f'WaitForChild("{skip}")' in line]
        if len(lines) != 1 or "task.spawn" not in lines[0]:
            raise ValueError(f"Review {skip} startup")
        scripts = {**exports, **overrides, bootstrap: guard + entry, client: ui.replace(lines[0], "")}
        if role == "Lobby":
            # Preserve the Studio-authored waiting area and empty interaction folders.
            # Source patches never reintroduce Match geometry into the Lobby.
            template = Place(LOBBY.read_bytes())
            paths = set(template.paths.values())
            required = {"Workspace.WaitingPlatform", "Workspace.ScavengerMap.Trader.Trade",
                        "Workspace.ScavengerMap.Drops", "Workspace.ScavengerMap.Containers",
                        "Workspace.ScavengerMap.Extractions", "Workspace.ScavengerMap.Spawns"}
            if not required <= paths or any(p.startswith(("Workspace.School Reconstruction",
                    "Workspace.AlderbankCampus", "Workspace.Mesh_", "Workspace.Jeep",
                    "Workspace.ScavengerMap.Containers.", "Workspace.ScavengerMap.Extractions.")) for p in paths):
                raise ValueError("Review Lobby waiting area and map separation")
            yield role, template.patch(scripts)
        else:
            yield role, build(scripts)


def compile_embedded(pair, compiler):
    lobby, match = (Place(pair[role]) for role in ("Lobby", "Match"))
    # Studio assigns different referents to the smaller Lobby. Compare by path
    # and source, retaining duplicate LocalScript paths in the comparison.
    specific = {"ServerScriptService.Scavenger.Bootstrap",
                "StarterPlayer.StarterPlayerScripts.ScavengerClient", *ROLE_SCRIPTS["Lobby"]}
    def shared(place):
        return Counter((place.paths[i], src) for i, src in place.sources.items()
                       if place.paths[i] not in specific and not place.paths[i].startswith("Workspace.Jeep."))
    if shared(lobby) != shared(match):
        raise ValueError("Unexpected difference between paired builds")
    with tempfile.TemporaryDirectory() as tmp:
        for role, data in pair.items():
            place = Place(data)
            files = []
            for ref, source in place.sources.items():
                file = Path(tmp) / f"{role}-{ref}.luau"
                file.write_text(source, encoding="utf-8")
                files.append(str(file))
            subprocess.run([compiler, "--null", *files], check=True)
            print(f"{role}: compiled {len(files)} embedded scripts")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--places", nargs=3, type=int, metavar=("UNIVERSE", "LOBBY", "MATCH"))
    parser.add_argument("--compiler", default="luau-compile")
    args = parser.parse_args()
    if sha256(OUTPUT.read_bytes()).hexdigest() != RC_HASH:
        raise ValueError("Archived RC changed")
    if not args.places:
        compile_embedded(dict(targets(*PRODUCTION)), args.compiler)
        print("Archived RC and paired sources verified. No deployment files written.")
        return
    verify(*args.places)
    pair = dict(targets(*args.places))
    compile_embedded(pair, args.compiler)
    base = ROOT / ".scratch" / "deploy"
    base.mkdir(parents=True, exist_ok=True)
    directory = Path(tempfile.mkdtemp(prefix="-".join(map(str, args.places)) + "-", dir=base))
    manifest = {"universe": args.places[0], "places": {}}
    for role, data in pair.items():
        output = directory / f"STASH {role}.rbxl"
        output.write_bytes(data)
        digest = sha256(data).hexdigest()
        if sha256(output.read_bytes()).hexdigest() != digest:
            raise IOError(output)
        manifest["places"][role] = {"id": args.places[1 if role == "Lobby" else 2], "sha256": digest}
        print(output, digest)
    (directory / "manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
