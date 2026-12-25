# Rarity backgrounds

Presentation-only styling is shared by `RarityPresentation.luau`, installed at
`ReplicatedStorage.Scavenger.RarityPresentation`. `Config.Items[id].Rarity`
remains the source of item rarity. [Weapon variants](WEAPON_RARITY.md)
use `WeaponColor` with light blue Divine (#03E8FC) and the other seven rank accents. The following
six-color palette applies to non-weapons. The original 13 definitions have **no rarity metadata**;
they therefore display the safe neutral gray fallback. Do not infer rarity
from item value, loot-table weight or artwork.

| Rarity | Accent identity |
| --- | --- |
| Common | #747B85 |
| Uncommon | #43B66B |
| Rare | #448EF0 |
| Epic | #A66AF1 |
| Mythic | #F39B3F |
| Fabled | #F3D26C |

The module normalizes capitalization and surrounding whitespace for lookup only.
Missing, blank, unknown and non-string metadata fall back to Common's gray.
Stored metadata is never rewritten. Backgrounds are dark tints of these accents;
borders use the exact colors. Selected cards retain their tint and use a white
two-pixel border. Hover, gamepad focus, pressed and disabled treatments share the
same palette. Description text is brighter to maintain contrast. No animation,
glow, dimensions, layout, icon paths or item actions were added or changed.

## Coverage

- `Client.client.luau`: the existing shared item row covers carried backpack
  items, secured stash and its item descriptions, treasure/medical chests,
  Commander caches and player death-drop contents.
- `MarketplaceUI.luau`: existing purchase cards, carried-supply selling cards
  and secured-stash selling cards.
- Empty-state labels and empty slots are not passed to rarity styling.
- The separate weapon shop and mobile weapon hotbar have no Scavenger item
  rarity metadata; their existing appearance and empty slots are preserved.
  There is no separate item inspection screen; descriptions live inside rows.

Future Fabled items only need their normal definition's existing optional
`Rarity` field set to `Fabled` (case-insensitive). This change creates no Fabled
items, drop probabilities, mechanics or economy rules.

## Files changed for this feature

- `Scavenger/RarityPresentation.luau`: palette, normalization and shared styling.
- `Scavenger/Client.client.luau`: shared inventory/loot/stash row integration.
- `Scavenger/MarketplaceUI.luau`: purchase and selling card integration.
- `Scavenger/tests/rarity_runtime.luau`: palette, fallback and contrast checks.
- `Scavenger/tests/client_runtime.luau`: six-rarity UI fixtures and interaction checks.
- `Scavenger/tests/run.py`: registers the rarity suite.
- `Scavenger/tools/sync_place.py`: registers the new shared ModuleScript.
- `SOO Scavenger.rbxl`: synchronized presentation scripts/module.
- This guide, README link and `validation/2026-10-22/rarity/` evidence.

## Validation

848 deterministic automated checks pass; all 64 Luau files compile. Tests execute
the real exported UI and gameplay sources against Roblox API doubles. Six-rarity
fixtures exercise backpack, stash, chest, death-drop, purchase and selling rows,
including Fabled gold, missing/invalid metadata, empty states, artwork, selected,
hovered, pressed, gamepad-focus and disabled states. Tests temporarily change
metadata only in isolated fixtures, restoring original definitions afterward.
All existing economy, loot, death-drop, persistence and gameplay regressions pass.
Every palette/state keeps the existing name, price and ownership text and the
updated description text at a computed contrast ratio of at least 4.5:1.

Reproduce with Python and matching Luau/luau-compile executables:

```powershell
python Scavenger/tests/run.py --luau .scratch/luau/luau.exe
python Scavenger/tools/sync_place.py
```

If sandbox temporary-directory access fails, set TEMP and TMP to an existing
writable workspace scratch directory. The local runner used Luau from `.scratch`.

Studio testing used the user's open **Scavenger new ver**, place ID
115062683317730, in single-client Play. Its pre-existing UI sources differ from
the repository, so only the targeted rarity edits were applied there. See
`validation/2026-10-22/rarity/README.md` for exact scope and remaining checks.

The local RBXL is saved. The open place's edits are in Studio memory and must
be saved through Studio to persist that separate place. Nothing was published.
