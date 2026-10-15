# Sellable item artwork manifest

All nine sellable items now have original stylized icons generated with the
built-in image-generation tool and uploaded with Roblox Studio's image uploader.
The actual returned image IDs are assigned in `Config.Items[id].Image`. All nine
loaded successfully in Studio's carried and secured-stash rows. **Missing icons:
none.** Asset access in a private published experience still needs verification.

The original transparent RGBA PNGs (1254 × 1254) are saved under
[`assets/item-icons/`](assets/item-icons/). The [machine-readable manifest](assets/item-icons/manifest.json)
records filenames, actual Roblox image IDs and the generation prompts. The saved
place previously had no suitable scavenged-item icons; the initial
[asset inspection](validation/2026-10-14/item-presentation/asset-inspection.json) is retained.

The consistent fallback is `rbxasset://textures/ui/GuiImagePlaceholder.png`,
already present in the saved place's Blaster GUI. Its one shared setting is
`Config.ItemPresentation.PlaceholderImage`. Empty, missing or malformed item
image fields use that placeholder. Valid but loading, denied or unavailable
images retain it until Roblox reports the artwork loaded.

## Generation prompts

Each row below is a reusable generation prompt. For future replacements, generate
separate square PNGs, preferably
512 × 512 with transparent backgrounds. Keep the subject in the central 80% so
the silhouette reads at the selling UI's 48 × 48 display size. Use the first
approved icon as the visual reference for the rest. These are instructions for
future replacements. The current original files and exact prompts are recorded
in the machine-readable manifest.

| Item ID | Display name | Status | Prompt |
| --- | --- | --- | --- |
| copper | Copper Wire | Uploaded: `rbxassetid://104540489450360` | Stylized hand-painted 2D inventory icon of a loose coil of salvaged copper wire, warm reddish metal with worn dark insulation at the ends. Three-quarter view, upper-left soft light, crisp readable silhouette, centered square framing, transparent background, no text, no logos. |
| watch | Pocket Watch | Uploaded: `rbxassetid://128257977982034` | Stylized hand-painted 2D inventory icon of a worn brass pocket watch with a short curled chain and pale clock face with simple tick marks. Three-quarter view, upper-left soft light, crisp readable silhouette, centered square framing, transparent background, no text, no logos. |
| camera | Vintage Camera | Uploaded: `rbxassetid://73013275453905` | Stylized hand-painted 2D inventory icon of a vintage black camera with a silver lens ring, worn leather body and short folded strap. Three-quarter view, upper-left soft light, crisp readable silhouette, centered square framing, transparent background, no text, no logos. |
| medal | Silver Medal | Uploaded: `rbxassetid://72963086868766` | Stylized hand-painted 2D inventory icon of a scuffed silver medal with a simple embossed laurel and a folded muted blue ribbon. Three-quarter view, upper-left soft light, crisp readable silhouette, centered square framing, transparent background, no text, no logos. |
| chain | Gold Chain | Uploaded: `rbxassetid://80399627608512` | Stylized hand-painted 2D inventory icon of a heavy gold link chain loosely curled with a small clasp and subtle wear. Three-quarter view, upper-left soft light, crisp readable silhouette, centered square framing, transparent background, no text, no logos. |
| trophy | School Trophy | Uploaded: `rbxassetid://79379319837636` | Stylized hand-painted 2D inventory icon of a slightly tarnished school cup trophy with two handles and a dark square base with a blank plate. Three-quarter view, upper-left soft light, crisp readable silhouette, centered square framing, transparent background, no text, no logos. |
| gem | Cut Sapphire | Uploaded: `rbxassetid://86272928927543` | Stylized hand-painted 2D inventory icon of a single faceted deep blue cut sapphire with restrained bright highlights and no magical glow. Three-quarter view, upper-left soft light, crisp readable silhouette, centered square framing, transparent background, no text, no logos. |
| bandage | Field Bandage | Uploaded: `rbxassetid://95073179036374` | Stylized hand-painted 2D inventory icon of a clean off-white rolled field bandage with a short loose tail and a plain paper wrap. Three-quarter view, upper-left soft light, crisp readable silhouette, centered square framing, transparent background, no text, no logos. |
| medkit | First Aid Kit | Uploaded: `rbxassetid://140431589739741` | Stylized hand-painted 2D inventory icon of a compact worn olive first aid case with a carrying handle, cream straps and a simple medical cross. Three-quarter view, upper-left soft light, crisp readable silhouette, centered square framing, transparent background, no text, no logos. |

## Adding approved artwork in Roblox Studio

1. Open the current root `SOO Scavenger.rbxl` and use the intended experience's
   owner or group when importing the original PNGs through Asset Manager.
2. Wait for processing/moderation and confirm the images are accessible to that
   experience. Copy the actual **image** asset IDs; do not copy a decal container
   ID or type a speculative ID.
3. Set only the corresponding `Config.Items[id].Image` values, for example
   `"rbxassetid://" .. theActualImageId`. Keep `Name`, `Value`, `Kind`, `Heal` and
   loot table weights unchanged. `Config.luau` is the sole runtime item source.
4. Keep the exported Config and the saved place synchronized through the
   existing `Scavenger/tools/sync_place.py` workflow. Save any Studio edits before
   syncing the file; reopen it afterward so stale in-memory sources cannot
   overwrite the updated file. Mark each manifest row ready only after verifying
   the icon in chest, carried and stash rows.
5. Test the approved images in a fresh Play session and in the intended private
   published experience, including loading/denied-asset fallback. No UI script
   changes are necessary for new icons.

Adding a new sellable definition with `Name`, `Value`, `Kind`, `Description` and
`Image` automatically uses the same UI. Optional `Rarity` text renders only if
provided; this revision assigns no tiers because the game has no rarity system.
