# Onboarding installed into the open Studio place — 2026-10-22

Target: **Scavenger new ver**, place ID **115062683317730**.
This pass applies the previously committed onboarding checkpoint to the actual
open Studio place at the user's request. The previous 2026-10-21 checkpoint
updated exported sources and the local RBXL, not that open Studio session.

## Installation

Backed up all 37 existing mapped scripts under workspace `.scratch/` before
modification. Four checkpoint modules were missing: Tutorial, Objectives,
ObjectiveConfig and OnboardingUI. Six checkpoint scripts differed: ScavengerClient,
MapClient, BlasterController, Profiles, Service and DeploymentWorld (the latter
included only a source text difference).

The concurrent rarity task was allowed to finish before the remaining changes
were applied. Its Studio client changes were three-way merged with the committed
onboarding client and compiled successfully. RarityPresentation and the updated
marketplace were preserved. Source guards rejected an earlier concurrent change
instead of overwriting it. Existing scripts were updated through ScriptEditorService.

The later missions task was coordinated to reserve Studio until this pass ended.
Its repository edits were not installed as part of this onboarding checkpoint.

## Executed engine checks

- Fresh Play received the first-time welcome, mission and Find objective.
- Teleported near an existing C01 chest as a test fixture; real E-hold opened the
  shared loot window. Stage became Collect; backpack remained empty.
- The real Take button collected one Copper Wire with existing value **900**.
  Stage became Extract, carried payable value was 900, and the risk/school choice
  was visible. Existing rarity row styling and artwork remained present.
- F1 opened Help, set its existing Help-open attribute and released the cursor.
- Teleported to the assigned East Exit and requested extraction through the
  existing client Action remote. Normal server position/assignment/channel rules
  accepted the request. The six-second channel completed; Cash changed from 0
  to **900**, tutorial became Complete and results showed exactly one loot item,
  900 secured value, 900 Cash earned and zero bonus/retained purchased supplies.
- The extraction prompt key did not activate at the teleported fixture's camera
  angle. This pass verifies the existing remote and validated channel, not an
  unassisted extraction-prompt interaction or route through the map.
- Actual Studio safe viewport was **1148×478**. Initial screenshots exposed a
  summary/objective/results overlap. A live presentation fix uses the right-hand
  column in short wide viewports, hides Summary during results, and suppresses
  redundant overlapping notices while those panels are displayed.
- A UI-only replay of the already confirmed receipt verified no summary overlap
  and true TextFits for title, rewards and marketplace explanation. No currency
  or loot was granted by that layout fixture. The real first-time primary and
  detail labels also fit after the fix.
- Studio was stopped back to Edit. Temporary runtime protection, snapshot
  listener, teleports and layout probe were discarded. No saved QA script or
  fixture was added.

## Preservation and save status

All **452 Workspace BaseParts** retained the same fingerprint of their paths,
transforms, sizes, transparency, collision and anchored properties:
**1462285164** before and after. All 14 authored containers remain. This is a
runtime inspection fingerprint, not a cryptographic binary-place audit.

The installed client contains both onboarding and rarity integration. All four
onboarding modules are present, and Service exposes the tutorial snapshot.

No publication or production profile access occurred. Studio's open Edit
changes require its normal save workflow. The root RBXL had already been updated
by the completed rarity task; its next source-only synchronization, including
the new live layout fixes, was handed to the concurrent missions task to avoid
writing its in-progress integration. This pass deliberately did not replace
the root place or overwrite those repository implementation files.

## Remaining limits

This is a single-client smoke pass with temporary positioning/protection, not
an unassisted gameplay, multiplayer, touch/controller, published persistence or
all-screen-size certification. Existing unrelated asset-type/permission warnings
remain in Studio output. Follow the broader scenarios in ONBOARDING.md for a
full playtest; the earlier deterministic test evidence remains separately dated.
