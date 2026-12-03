# Rarity presentation validation — 2026-10-22

## Automated

`automated-results.json`: **848 passing checks**, **64 compiled Luau files**,
with source hashes. Executed through the existing deterministic Roblox test
harness. Added exact six-color identity checks, case/whitespace normalization,
invalid/nil fallback checks, all-state text contrast checks, six-rarity rendered
fixtures across shared backpack/stash/chest/death-drop rows and marketplace
buy/sell cards, and selection/hover/press/gamepad-focus/disabled/empty-state checks.
Existing transaction, prices, economy, gameplay and persistence regressions pass.

## Actual Studio

Target: **Scavenger new ver**, place ID **115062683317730**. Single-client Play.

- All six exact accent colors and actual Frame background/stroke application
  passed engine assertions against the shared ModuleScript.
- Display-only snapshots rendered all six tiers through the actual shared
  inventory renderer. Observed backgrounds: Common `2C3138`, Uncommon `1E4131`,
  Rare `1F3656`, Epic `3A2C56`, Mythic `503A24`, Fabled `504931`.
- All six rendered description labels reported `TextFits=true`. Names, values,
  descriptions and actions remained readable; scrolling retained the layout.
- Copper, watch, chain and trophy artwork loaded, including transparent gold
  chain/trophy artwork over Mythic/Fabled backgrounds. Other icons retained the
  existing placeholder until loaded; exhaustive asset permission tests were not run.
- Actual marketplace mouse selection of the Fabled preview showed background
  `544D33`, white selection border `F5F8FF`, thickness 2, existing Buy 4500 /
  Sell 1800 prices and disabled purchase/insufficient-funds feedback.
- Preview assignments existed only in a temporary Studio-only client fixture
  during Play. Snapshots did not mutate server inventory or Cash. No transaction
  was submitted against a preview item. After stopping Play, the fixture script
  was deleted; all 13 Edit item definitions still have no assigned rarity.
- Studio was returned to Edit mode. Our permanent Edit changes are the shared
  palette module and the two targeted UI script integrations. Other concurrent
  additions to the place were preserved. Its older UI source was not replaced
  wholesale with the repository version.
- The local RBXL was separately synchronized. Comparing it with the pre-change
  backup confirms only Client and MarketplaceUI sources changed, plus the new
  RarityPresentation ModuleScript. Config and all gameplay sources are identical.
  All 42 mapped sources matched the saved local place immediately after sync.
  Existing-instance/map data is preserved by the sync tool's verified module
  append and source-only patch operations.

Screenshots are test fixtures, not new production item assignments:

![Common and Uncommon chest rows](chest-common-uncommon.png)

![Mythic and test-only Fabled, with loaded artwork](chest-mythic-fabled.png)

![Selected Fabled marketplace preview with original price and disabled purchase](market-selected-fabled.png)

## Remaining manual checks / limits

- Production definitions have no rarity assignments. All current items therefore
  use gray. Assigning production tiers is deliberately outside this visual task.
- Studio snapshots prove rendering, not real chest/death-bag transfer or purchase
  completion. Existing automated functional regressions pass, but repeat real
  chest Take, death-drop recovery, marketplace buy/sell and simultaneous-client
  actions during the next gameplay session.
- Desktop Studio rendering was inspected. Deterministic tests cover desktop,
  portrait and short landscape authored bounds; real device simulation, touch
  hardware and exhaustive gamepad navigation were not rerun in Studio.
- Existing asset type/access warnings appeared in Studio output. Four scavenged
  icons and the medical preview rendered successfully; published-experience asset
  permissions remain a separate manual check.
- Open-place edits remain in Studio memory; save that place through Studio.
  The local `SOO Scavenger.rbxl` is saved. Nothing was published and no production
  DataStore was accessed.
