# Scavenger UI redesign

The integrated match place uses a dark industrial palette, mint interaction cues, amber earnings and warnings, square surfaces, and a mix of display type and monospaced status text. Staging layers a cinematic angle on the existing Alderbank facility geometry behind the deployment countdown and player identity. The primary action joins the existing deployment queue. Queued players can choose to stay in the lobby. The server continues to assign the deployment slot and private destination.

## Scope and interface changes

The audit included the exported client scripts, GUI objects and scripts embedded in the saved place, and the deployment, onboarding, objective, economy, marketplace, item artwork, spectator, and testing documentation. The integration also reviewed the [GDD](../docs/planning/GDD.md), [delivery responsibilities](../docs/planning/DRI.md), and [KPI framework](../docs/planning/KPI.md) added to `main`. The current lobby runs inside the match place.

| Surface | Before | Current design |
| --- | --- | --- |
| Match staging | Queue controls and waiting state in the field HUD | Full-screen sector preview, avatar and player name, authoritative cash and backpack count, available gear, current objective, server countdown when queued, and a single desktop navigation row |
| Field map | Rounded panels and generic controls | Dark mapping surface, monospaced navigation aids, coordinated controls and focus feedback. Existing markers, zoom, drag and private extraction visibility are retained |
| Backpack, stash and containers | Stacked text-heavy cards | Illustrated slots, paired columns on wide layouts, category rails, quantities and ammunition counts, separate scrollable inspection, and visible Take or Drop controls |
| Marketplace and gear | Tall product cards | Compact supply rows open into transaction details. Equipment retains its stats, artwork, exact prices and ownership states |
| Field and encounter HUD | Large status panel and mixed visual conventions | Compact status instrument, extraction and prompt progress, coordinated boss readout, equipped slots, ammunition, reticle integration and touch controls |
| Missions, objectives, help and results | Similar informational panels | Coordinated mission tracker, claims and preferences, compact tutorial guidance, and a responsive receipt with prominent actual Cash earned and scrollable reward details |
| Settings, room roster and chat | Existing authored Roblox GUI styles | Unified typography and surfaces, a settings entry in staging, leave-room confirmation, styled chat panel and bubbles |
| Spectator and loading | Separate palettes and heavy controls | Coordinated spectator controls, darker loading treatment with actual asset load progress, and reduced-motion support |

Staging, deployment, the field map, the backpack and stash, item inspection, equipment purchases, the trader and market, objectives and tutorial, spectator view, field HUD, prompts, extraction, results, settings, roster, chat, and loading are implemented in this place. The server assigns the deployment and destination. Separate map and difficulty pickers, multi-player party screens, workshops, crafting, upgrades, formal levels, and item comparison have no implementation in this checkout. The audit found no planned-feature placeholder screens in this place.

## Shared components and tokens

`UI.luau` provides the palette, type roles and sizes, spacing, line and corner geometry, opacity,  focus and enabled or selected states, animation durations, and easing. Shared primitives include surfaces, labels, buttons, rules, scrolling regions, image fallback, authored GUI styling, and reduced-motion-aware transitions. The existing `RarityPresentation` supplies contextual item colors and the neutral fallback. The existing item definitions assign no rarity tiers.

`StagingUI.luau` assembles the deployment landing screen and routes buttons to existing clients. `WorldUI.luau` renders local interaction prompts through the native Roblox lifecycle, including the original hold and activation behavior. The staging view uses Roblox avatar thumbnails and the existing map geometry. No external libraries or artwork are required.

## File inventory

| Area | New or updated files |
| --- | --- |
| Shared UI | Added `Scavenger/UI.luau`, `Scavenger/StagingUI.luau` and `Scavenger/WorldUI.luau` |
| Match UI | Updated `Scavenger/Client.client.luau`, `MarketplaceUI.luau`, `OnboardingUI.luau`, `MissionUI.luau`, `BossHUD.luau` and `SpectatorFlight.luau` |
| Existing integrations | Updated the `MapClient`, `ShopClient`, `FirstPersonCameraClient`, `inv mobile`, and `StatBoardClient` exports under `Scavenger/integrations/` |
| Previously embedded client scripts | Exported and updated `ReplicatedFirst.LoadingScreenClient.luau`, `ReplicatedStorage.Blaster.Scripts.GuiController.luau`, `ReplicatedStorage.Blaster.Scripts.TouchInputController.luau`, and `StarterGui.ChatGui.ChatClientScript.luau` under `Scavenger/integrations/` |
| Packaging | Updated `Scavenger/tools/sync_place.py` and synchronized `SOO Scavenger.rbxl` |
| Verification | Updated `client_runtime.luau`, `boss_hud_runtime.luau`, `spectator_camera_runtime.luau`, and `onboarding_ui_runtime.luau` under `Scavenger/tests/` |

## Functionality and performance

Existing remotes and authoritative snapshots continue to govern item ownership, prices, confirmations, rewards, ammo, objectives, persistence, team and spectator behavior, and deployment. The saved place retains all 1,818 original instance paths, parent links, non-source properties, and server sources. Fifteen existing client sources changed and three client modules were added.

The staging viewport mounts the existing geometry only while the staging view is visible. Hidden inventory skips slot construction. Visible item artwork checks run at a limited frequency and finished items leave the polling list. The loading screen measures asset completion with the existing preload callback. Hover, selection, and panel effects use input or state changes, and reduced-motion mode skips decorative tweens. Frame rate, memory, and asset rendering still need engine measurements.

## Verification

- **Luau CLI** compiled 83 files and passed 1,090 deterministic assertions with Roblox API doubles. These cover the existing gameplay and transaction suite, staging countdown and routing, slot inspection, marketplace interactions, prompt hold and cleanup, spectator behavior, tutorial states, authoritative receipt data, and authored desktop, portrait, and short landscape bounds.
- **Saved place** passed the read-only synchronization check for 57 exports. A comparison with the original binary verified the original hierarchy and non-source property values and confirmed that only the intended client sources and modules changed.
- **Roblox Studio** was unavailable in this Cloud session. Actual rendering, text fit, field-map and icon asset loading, avatar appearance, touch and gamepad focus, multiplayer behavior, and frame rate remain unverified. Open the synchronized root place in Studio to evaluate those paths.
