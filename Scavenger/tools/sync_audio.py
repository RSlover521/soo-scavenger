"""Check or install only the Scavenger audio sources in the saved place."""

import argparse
from pathlib import Path
import struct
import uuid

from sync_place import PLACE, ROOT, Place, string


def disable_legacy_loop(place):
    """Retain the old asset and its properties, with autoplay disabled."""
    output = [place.header]
    for kind, data, raw, reserved in place.chunks:
        if kind == b'PROP':
            class_id, = struct.unpack_from('<I', data)
            class_name, ids = place.classes[class_id]
            name, pos = string(data, 4)
            if class_name == 'Sound' and name == b'Playing':
                matches = [index for index, ref in enumerate(ids) if place.paths[ref] == 'SoundService.Sound']
                assert len(matches) <= 1, 'Ambiguous legacy lobby sound'
                assert data[pos] == 2 and len(data) == pos + 1 + len(ids)
                if matches:
                    index = pos + 1 + matches[0]
                    if data[index]:
                        updated = data[:index] + bytes(1) + data[index + 1:]
                        raw = struct.pack('<4sIII', kind, 0, len(updated), reserved) + updated
        output.append(raw)
    return b''.join(output)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--write', action='store_true')
    parser.add_argument('--output', type=Path, help='Write a separate place for Studio testing')
    args = parser.parse_args()
    if args.output and (not args.write or args.output.resolve() == PLACE.resolve()):
        parser.error('--output requires --write and a separate place file')

    folder = ROOT / 'Scavenger'
    audio_path = 'ReplicatedStorage.Scavenger.Audio'
    audio = (folder / 'Audio.luau').read_text(encoding='utf-8')
    script_paths = (
        'StarterPlayer.StarterPlayerScripts.ButtonClickSound',
        'StarterPlayer.StarterPlayerScripts.RbxCharacterSounds',
        'StarterGui.ChatGui.ChatClientScript',
    )
    replacements = {path: (folder / 'integrations' / (path + '.luau')).read_text(encoding='utf-8')
                    for path in script_paths}
    replacements[audio_path] = audio
    original = PLACE.read_bytes()
    place = Place(disable_legacy_loop(Place(original)))
    updated = Place(place.add_modules({audio_path: audio})).patch(replacements)

    if args.write and (args.output or updated != original):
        destination = args.output or PLACE
        temporary = destination.with_name(destination.name + '.' + uuid.uuid4().hex + '.tmp')
        try:
            temporary.write_bytes(updated)
            if not args.output and PLACE.read_bytes() != original:
                raise SystemExit('The place changed during synchronization. Retry against the newest place.')
            temporary.replace(destination)
        finally:
            temporary.unlink(missing_ok=True)
        print(f'Updated {destination}.')
    elif updated != original:
        raise SystemExit('Place audio differs from the exports. Run with --write to synchronize.')
    print('PASS: audio sources are installed and the legacy lobby loop is disabled.')


if __name__ == '__main__':
    main()
