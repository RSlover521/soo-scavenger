# Sellable item presentation — 2026-10-14

**Current follow-up:** actual Studio testing reproduced and repaired compact
clipping, artwork loading and long-text truncation. All nine original icons are
now generated, uploaded and verified in Play. 292 automated checks pass; desktop,
narrow portrait and short landscape engine checks and real Take/Drop/Sell tests
pass. See [the current Studio follow-up](studio-followup.md),
[engine evidence](studio-render-results.json) and [current artwork manifest](../../../ARTWORK.md).
The original implementation report below records the initial placeholder-only
checkpoint and its then-untested engine limitations.

---

The existing chest, backpack and secured-stash rows now display an item icon,
display name, concise flavor description and existing Cash sell value. Secured
rows retain their quantity multiplier and total stack value. Take, Drop, Heal,
Sell stash, tabs, pending acknowledgements and the responsive panel/footer remain
in place. The game sells the entire legacy secured stash; it has no per-item
selling selection or selling quantity control to replace.

## Existing architecture and changes

`ReplicatedStorage.Scavenger.Config.Items` is already the centralized item catalog.
`Name` is its display-name field, `Value` its unit price, and `Kind`/`Heal` govern
existing medical behavior. It now also contains `Description` and `Image` for
every item. `ItemPresentation.PlaceholderImage` references the built-in placeholder
already used in the saved place. There is no rarity system; optional `Rarity`
text is supported without assigning new tiers or changing drop rates.

Profiles keep secured inventory as item-ID counts. Ledger creates server-issued
identities for transient chest/backpack items and describes them as
`InstanceId`, `Id`, `Name`, `Value`. Service sends these through the existing
Update remote, with count/capacity, stash counts and authoritative totals.
The client joins each row's ID to Config for presentation. Names and descriptions
are never hardcoded by item in the UI. No new runtime module, inventory schema,
remote, transaction or price source was introduced.

The existing scrolling row builder has a 48-pixel image beside its name/value
header and a full-width description underneath. Automatic vertical sizing and
wrapping keep font sizes readable; lists scroll as before. The action column
reserves its original 80 × 44 button space. Stash rows use the spare header width.
Missing descriptions use generic salvage text; missing names use the snapshot
name, item ID or generic name. Unknown stash definitions display their quantity
and an unavailable-value message without crashing. Loading/failed artwork retains
the shared placeholder. Only actual positive numeric `rbxassetid://` references
are accepted as per-item artwork.

The sizing follows Roblox's [AutomaticSize guidance](https://create.roblox.com/docs/reference/engine/enums/AutomaticSize),
and artwork visibility follows [ImageLabel.IsLoaded](https://create.roblox.com/docs/reference/engine/classes/ImageLabel).
Engine rendering remains a manual validation requirement.

Server Service, Ledger, Profiles and integrations were not edited in this task.
Existing server prices, ownership validation, selling, extraction payouts, healing
and loot balance remain unchanged. Existing workspace changes from earlier work
were retained; preservation compares against this task's starting saved place,
not Git HEAD.

## Modified files

| File | Change |
| --- | --- |
| `Scavenger/Config.luau` | Nine descriptions, empty per-item image fields, one verified shared placeholder setting. Existing names/values/kinds/healing retained. |
| `Scavenger/Client.client.luau` | Extend the existing row renderer with images, wrapped descriptions, optional rarity and metadata/asset fallbacks. Preserve callbacks and controls. |
| `Scavenger/tests/client_runtime.luau` | Extend existing client doubles and checks for presentation, image loading/failure, quantity, safe sizes and selling. |
| `SOO Scavenger.rbxl` | Synchronize only the two existing embedded Config/client sources. |
| `Scavenger/ARTWORK.md` | Nine pending icons, generation prompts and real-image import steps. |
| `README.md`, `Scavenger/HANDOFF.md`, `Scavenger/TESTING.md` | Link this checkpoint and its remaining Studio checks. |
| This validation directory | Inspection, successful test report and binary preservation evidence. |

## Descriptions added

No existing item descriptions were present to preserve. These nine are new:

| Item | Flavor description |
| --- | --- |
| Copper Wire | Pulled from something that no longer works. The wire would like to blame the other parts. |
| Pocket Watch | A little dignity on a very small chain. Checking it makes being late look intentional. |
| Vintage Camera | Built to capture memories. Its last owner apparently forgot this one. |
| Silver Medal | Proof that someone almost won. Second place is looking surprisingly profitable. |
| Gold Chain | A tasteful way to announce you have valuables. Subtlety was sold separately. |
| School Trophy | Once the pride of a display cabinet. Turns out school spirit has resale value. |
| Cut Sapphire | Blue, polished, and remarkably bad at staying unnoticed. Keep your admiration brief. |
| Field Bandage | Practical cloth for impractical situations. A small vote of confidence in your next decision. |
| First Aid Kit | Someone packed for an emergency. Thoughtful of them to leave it for yours. |

## Artwork status

All nine items still need their original stylized icons. No generated files,
uploads, moderation approval or asset permissions are claimed. Studio lists a
connection but reports **Place is not open** for state and inspection requests.
The saved place's existing image/texture references were inspected locally;
none supplies an appropriate scavenged-item icon. The project has no existing
item-art upload pipeline, so this implements the requested fallback route.

The [artwork manifest](../../../ARTWORK.md) lists every missing icon with a
consistent transparent-background generation prompt and manual import steps.
Real IDs belong only in each item's Config `Image` field. Updating Config is
enough to display uploaded art; no UI edits are required.

## Validation results

- **PASS:** [291 deterministic checks](automated-results.json), including all
  prior 264 checks and 27 additional presentation checks. All 25 Luau files compile
  with the project's pinned Luau 0.722 tools.
- **PASS:** All nine items render the authored metadata in the client test double
  for chest, carried and secured views, with the existing values and quantities.
- **PASS:** Empty/missing/malformed metadata, unknown stash definitions, valid
  image loading/success/failure, invalid image references and optional rarity.
- **PASS:** Long descriptions/names use wrapped automatic sizing and the existing
  scroll area at authored safe viewports 1280 × 662, 320 × 510 and 568 × 262.
  These checks examine properties and callbacks; they do not render text.
- **PASS:** Existing server sale payout/replay/forged-price, ownership, capacity,
  drop/heal/extraction, profile and spectator regressions. The decorated stash
  also sends the existing price-free Sell request and accepts its acknowledgement.
- **PASS:** [Saved-place preservation](place-preservation.json): all 19 mapped
  exports match, all 1,504 instances and 2,714 non-Source chunks are retained
  byte-for-byte. Exactly Config and the Scavenger client sources changed. All
  nine item names, values, kinds and healing amounts are unchanged.
- **NOT TESTED:** Actual Roblox text/image rendering, moderation/permissions,
  touch hardware, real multiplayer, published persistence and engine transactions.
  No Studio source mutation, publication or production data access occurred.

Reproduce the available checks with the bundled Python runtime (or another Python
with the existing `Scavenger/tools/requirements.txt` dependencies) and Luau 0.722:

```powershell
$env:TEMP = (Resolve-Path Scavenger/tools/.scratch).Path
$env:TMP = $env:TEMP
python Scavenger/tests/run.py --luau Scavenger/tools/.scratch/luau-0.722/luau.exe --report Scavenger/validation/2026-10-14/item-presentation/automated-results.json
$env:PYTHONPATH = (Resolve-Path Scavenger/tools/.deps).Path
python Scavenger/tools/sync_place.py
```

`python` on this machine is an unavailable WindowsApps alias; this task used
the Codex bundled Python executable. Test binaries and the pre-change binary
snapshot were kept in the existing ignored `.scratch` directory. Source-only
sync remains the established project workflow; never rerun BuildMap.

## Required manual Studio pass

1. Open the **root saved place** in a fresh Studio session. The feature is already
   embedded; no manual script installation is needed. Verify GameMode Scavenger
   and check Output for missing references or runtime errors.
2. Inspect chests and medical cases. Verify icon/name/description/value and Take;
   open Backpack and verify the same metadata with Drop. Check repeated instances
   still identify the selected item correctly. Verify full/empty/pending states,
   shared chest updates, healing and extraction still behave normally.
3. On desktop, portrait phone and short landscape phone simulation, inspect
   long names/descriptions, scrolling and the bottom-most stash row. In a
   disposable Play session, temporarily give a Config description several
   paragraphs to verify actual wrapping and row growth. Text, icons and actions
   must stay separate, and the Sell/Heal/footer controls must remain reachable.
   Remove the temporary fixture by stopping Play.
4. Studio profiles start without a legacy stash. For a sale test in a disposable
   server Play session only, use the existing required Service state to seed
   `Secured={copper=2,watch=1}` for a Waiting, non-spectating player and call
   `Service.Send(player)`. Expect quantity multipliers, 1,800 and 1,600 Cash row
   totals, and **3,400 Cash** overall. Sell through the existing UI once; verify
   the stash clears, Cash increases by exactly 3,400 and a repeat adds nothing.
   This is a temporary fixture, not a saved source change. Stop Play afterward.
5. Import approved original icons using the manifest. Test empty Image fields
   first, then real accessible assets and a known inaccessible asset in a
   disposable Config fixture. Verify placeholder retention while loading/failing
   and replacement after success, including transparent margins.
6. Test real touch controls and two actual clients before making touch or
   multiplayer claims. Use the project's existing private experience/separate
   DataStore procedure for any persistence checks. Do not publish as part of this
   local implementation task.
