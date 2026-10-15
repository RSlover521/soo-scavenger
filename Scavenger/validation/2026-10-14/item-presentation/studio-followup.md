# Rendering repair and actual Studio tests — 2026-10-14

The open `SOO Scavenger.rbxl` was tested in real single-client Studio Play.
The reported short-screen clipping was reproduced and repaired. All nine
original transparent inventory icons were generated, uploaded to Roblox and
assigned their actual returned IDs in the existing Config definitions.

## Fixes

- Short landscape formerly had a 70-pixel scrolling area with a 48-pixel section
  heading, leaving almost none of the first item's header visible. A single-line
  capacity/value summary, tighter compact footer spacing and 24-pixel growing
  section labels now leave 90 pixels at the tested short viewport. Sell/Heal,
  Take/Drop and close/tab controls keep their existing full-size touch targets.
  Descriptions and rows taller than the list remain accessible through scrolling.
- Loaded artwork failed to replace the placeholder reliably through IsLoaded
  notifications. Artwork now remains drawable, and the existing render callback
  checks only the current rows' load states. Empty/invalid/missing/denied images
  keep the shared placeholder; transparent loaded artwork shows without it.
- Nested automatic label sizing truncated a 1,350-character stress description.
  Name/value/description labels now use measured full wrapped heights at their
  actual widths, while their existing parent stacks grow and scroll. The current
  row list is reset on each render; stale labels and images are not retained.
  Measurement uses Roblox's [TextService.GetTextSize](https://create.roblox.com/docs/reference/engine/classes/TextService).

The server selling logic, values, quantities, healing, drop rates and profile
format remain unchanged. No new rarity tiers or gameplay systems were added.

## Real engine results

[The recorded engine results](studio-render-results.json) include each of the 18
carried/stash rows and each image's actual loading/fallback state.

| Scenario | Result |
| --- | --- |
| Desktop, camera 1365 × 768 / safe area 1365 × 710 | All nine icons loaded in carried and stash rows; all 18 rows passed text bounds, description containment and separation from actions. Screenshot reviewed. |
| Narrow portrait stress test, camera 318 × 567 / safe area 318 × 509 | All 18 normal rows passed; names and values wrapped within their columns. All icons loaded and placeholders were hidden. Screenshot reviewed. |
| Short landscape stress test, camera 567 × 318 / safe area 567 × 260 | All 18 rows passed bounds/separation and icon loading checks. First item header/action visible; taller descriptions scroll. Full-size bottom controls remain visible. Screenshot reviewed. |
| Long text on the narrow portrait viewport | 180-character display name plus 1,350-character description: both TextFits values true in carried and stash rows. Description height 514 pixels; rows grew to 782 / 669 pixels and remained scrollable without overlap. |
| Empty image fixture | Generic placeholder shown with no artwork child. |
| Known inaccessible image fixture | IsLoaded false and placeholder visible in both carried/stash rows. Temporary fixture used an actual pre-existing inaccessible sound asset as an image, not an invented ID. |
| Chest UI Take | Clicked actual Take; one Copper Wire transferred, capacity became 1 / 24 and server acknowledgement said Taken Copper Wire. |
| Backpack Drop | Clicked actual Drop; capacity returned to 0 / 24 with server discard acknowledgement. |
| Sell secured stash | Clicked actual Sell for copper ×2 and watch ×1: Cash changed from 0 to exactly 3,400, stash cleared, Sell disabled. Replayed the existing Sell remote; Cash remained 3,400. Final-source Play repeated the sale/replay check. |
| Console | No Scavenger client or fixture script exceptions in final Play output. Existing audio authorization warnings remain; the denied-image fixture intentionally produced an image-load failure. |

Game orientation remains **LandscapeSensor**. Portrait was a deliberate stress
test, not a saved change to supported orientations. ScreenGui keeps the existing
CoreUISafeInsets. Device simulation was reset to default and Studio returned to
Edit. Temporary server/client fixtures, seeded inventories, shortened/extended
round settings, anchored positioning and long/denied metadata were confined to
Play sessions and removed by stopping Play.

During one restart the simulator temporarily reported a 1 × 1 camera viewport;
that run was excluded from final device evidence. After recovery, final checks
were performed again at the valid sizes listed above. Tool/probe errors during
investigation were corrected and are not attributed to gameplay scripts.

## Files and saved place

- `Config.luau`: actual uploaded image IDs for all nine existing definitions.
- `Client.client.luau`: compact spacing, reliable loading and measured text sizing.
- `tests/client_runtime.luau`: regression coverage for the repaired loader,
  compact list space and explicit long-text measurement.
- `assets/item-icons/`: all nine original PNGs and their exact prompts / upload
  IDs in `manifest.json`. Files are original RGBA 1254 × 1254 images with alpha.
- `ARTWORK.md`: current upload manifest; **no item icons remain missing**.
- Root saved place and handoff/testing documentation synchronized.

**292 deterministic checks pass; all 25 Luau files compile.** Saved-place checks
confirm all 19 mapped exports match; 1,504 instances and all 2,714 non-Source
chunks are preserved. Only Config and the Scavenger client sources changed.
Open Studio Edit sources match those same final exports. The root RBXL is saved
through the existing source-only sync workflow; no publication occurred.

Still untested: real touch hardware, real multiplayer and access/persistence in
a private published experience. Original icons loaded in this local Studio
session; publishing under a different owner/group may require asset permissions.
No production DataStore or cloud game publication was performed.
