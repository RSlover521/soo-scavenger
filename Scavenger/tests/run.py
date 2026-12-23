"""Run actual exported Luau sources in a deterministic Roblox API test double.
These tests do not simulate physics, networking, Studio, or live DataStores.
"""
import argparse
import json
import hashlib
from datetime import datetime, timezone
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--luau', default=shutil.which('luau') or '/workspace/cloud-tools/luau-0.722/luau')
parser.add_argument('--report', type=Path, help='Write current successful-run evidence to this JSON file')
parser.add_argument('--rehearsal', type=Path, help='Verify both private builds and exercise their shared server modules')
args = parser.parse_args()
files = sorted(p for p in (ROOT/'Scavenger').rglob('*.luau') if '.scratch' not in p.parts)
subprocess.run([str(Path(args.luau).with_name('luau-compile')), '--null', *map(str, files)], check=True)
sources = {p.relative_to(ROOT/'Scavenger').as_posix(): p.read_text(encoding='utf-8') for p in files if 'tests' not in p.parts}
universe = 7  # Synthetic source-only fixture.
manifest = None
if args.rehearsal:
    sys.path.insert(0, str(ROOT / 'Scavenger/tools'))
    from build_multiplayer import Place, PRODUCTION, REHEARSAL, targets
    universe, lobby, match = REHEARSAL
    manifest = json.loads((args.rehearsal / 'manifest.json').read_text(encoding='utf-8'))
    if manifest['universe'] != universe:
        raise ValueError('Expected STASH Testing')
    for role, expected in targets(*REHEARSAL):
        raw = (args.rehearsal / f'STASH {role}.rbxl').read_bytes()
        entry = manifest['places'][role]
        if entry['id'] != (lobby if role == 'Lobby' else match) or entry['sha256'] != hashlib.sha256(raw).hexdigest():
            raise ValueError(f'Invalid {role} manifest')
        current, reference = Place(raw), Place(expected)
        if current.paths != reference.paths or current.sources != reference.sources:
            raise ValueError(f'{role} differs from the current release sources')
        for ref, source in current.sources.items():
            path = current.paths[ref]
            if any(str(value) in source for value in PRODUCTION):
                raise ValueError(f'Production identifier in {role} {path}')
            if path.startswith('ServerScriptService.Scavenger.'):
                name = path.split('.')[-1] + '.luau'
                if name in sources:
                    sources[name] = source
        print(f'Verified {role} scripts, paths, IDs and file hash')
def literal(text):
    delimiter = '='
    while ']'+delimiter+']' in text:
        delimiter += '='
    return '['+delimiter+'[\n'+text+']'+delimiter+']'
bundle = f'local TestUniverse = {universe}\n'
bundle += 'local Sources = {\n'+''.join('['+json.dumps(name)+']='+literal(source)+',\n' for name,source in sources.items())+'}\n'
bundle += (ROOT/'Scavenger/tests/runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/progression_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/death_drop_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/timeout_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/tutorial_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/objectives_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/onboarding_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/missions_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/deployment_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/economy_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/marketplace_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/equipment_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/rarity_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/client_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/spectator_body_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/spectator_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/spectator_camera_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/flight_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/boss_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/boss_hud_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/onboarding_ui_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/mission_ui_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/school_bot_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/dagger_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/matchmaking_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/match_transfer_runtime.luau').read_text(encoding='utf-8')
bundle += '\n' + (ROOT/'Scavenger/tests/place_roles_runtime.luau').read_text(encoding='utf-8')
with tempfile.TemporaryDirectory(prefix='scavenger-tests-') as temp:
    script = Path(temp)/'tests.luau'
    script.write_text(bundle, encoding='utf-8')
    result = subprocess.run([args.luau, str(script)], text=True, encoding='utf-8', capture_output=True)
    print(result.stdout, end='')
    if result.stderr:
        print(result.stderr, end='')
    result.check_returncode()
if args.report:
    checks = [line.removeprefix('PASS: ') for line in result.stdout.splitlines() if line.startswith('PASS: ')]
    args.report.write_text(json.dumps({
        'environment': 'Local Luau CLI; deterministic Roblox API test doubles',
        'rehearsal_manifest': manifest,
        'luau_executable_sha256': hashlib.sha256(Path(args.luau).read_bytes()).hexdigest(),
        'generated_at_utc': datetime.now(timezone.utc).isoformat(),
        'compiled_luau_files': len(files),
        'checks': [{'name': name, 'pass': True} for name in checks],
        'source_sha256': {str(p.relative_to(ROOT)): hashlib.sha256(p.read_bytes()).hexdigest() for p in files},
        'studio_executed': False, 'live_datastores_executed': False,
        'limitations': ['No real physics, replication, rendering, asset loading, or networking.',
                        'Historical qa-results.json is from the pre-handoff Studio session.']
    }, indent=2) + '\n', encoding='utf-8')
print(f'PASS: compiled {len(files)} Luau files. No Studio validation performed.')
