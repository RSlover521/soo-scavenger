# SOO Scavenger — Equipment progression UI architecture

Date: 2026-10-26. Status: architecture proposal; no runtime implementation.

Build one equipment presentation layer and reuse it within the existing backpack,
loot window, supply market, weapon shop and a new workstation. Keep those screens'
navigation and transactions with their current owners. Introduce an equipment
view adapter, shared components and explicit modal/input ownership before adding
affixes or sockets to individual screens.

## 1. Investigation scope and verified findings

**Evidence boundary.** Findings below come from the current working-tree exports,
including existing uncommitted work, rather than only Git HEAD. The root
`SOO Scavenger.rbxl` is the documented integrated artifact; historical ZIPs and
`Scavenger/backup/` are not current sources. Read-only Studio inspection also found
the expected UI scripts/modules in **Scavenger new ver**, place ID
115062683317730, in Edit mode. This was a presence/source spot-check, not a
source-parity audit or a rendering/playtest pass. Prior rarity documentation
explicitly records differences between that open place and repository sources.
No Studio source, gameplay, place file or published experience was changed.

“Verified” means inspected code supports the statement. Sections 2–8 specify
proposed behavior unless explicitly labeled otherwise. Randomized equipment,
affixes, sockets and equipment modification are not implemented by this report.

### Existing interface map

Paths in this report are relative to `Scavenger/` unless stated otherwise.
Integration filenames encode their Roblox instance paths.

| Area | Verified source and entry points | Reuse and limitations |
| --- | --- | --- |
| Backpack, stash and loot | [Client.client.luau](Client.client.luau), especially `row` around line 159 and `render` around line 204; installed as `StarterPlayer.StarterPlayerScripts.ScavengerClient` | One generated `ScavengerHUD` ScreenGui, `Inventory` panel, Backpack/Loot tabs, scrolling item list. The same row renders backpack items, count-based secured stash and container items. Extend this entry point; do not create another inventory. |
| Shared chests, death bags and boss caches | `Client.client.luau:228–243`; [Service.luau](Service.luau), `Loot`, `TakeItem`, `CloseLoot`, `GrantBossLoot`; [DEATH_DROPS.md](DEATH_DROPS.md) | The client consumes the same `Container` envelope. Take is explicit and uses container/item IDs. A full backpack can still inspect loot. Inspecting an equipment item must remain distinct from taking it. |
| Supply marketplace | [MarketplaceUI.luau](MarketplaceUI.luau), `M.Start`, `render`, `transact`; booted once by `Client.client.luau:337` | Separate `ScavengerMarketplace` ScreenGui, Buy/Sell tabs, category filter, quantity, max, pending feedback and confirmation. Own card renderer; shared rarity styling. Buy entries are supplies; this is not a player-trading market. |
| Weapon shop | [integrations/StarterPlayer.StarterPlayerScripts.ShopClient.luau](integrations/StarterPlayer.StarterPlayerScripts.ShopClient.luau), `buildCards`, `setShopVisible`; [integrations/ServerScriptService.Shop.ShopServer.luau](integrations/ServerScriptService.Shop.ShopServer.luau), `statsFor`, `sendCatalog`, `sendShopUpdate` | Independent catalog/shop flow with owned-name set, balance, loading, correlated purchase result and timeout recovery. Scavenger-specific styling already matches the main UI. Catalog cards represent weapon definitions/entitlements, not rolled equipment instances. |
| Equipped Tool hotbar | [integrations/StarterPlayer.StarterPlayerScripts.inv mobile.luau](integrations/StarterPlayer.StarterPlayerScripts.inv%20mobile.luau), `onSlotTapped`, `_updateHotbarImpl`; [integrations/StarterPlayer.StarterPlayerScripts.LocalScript.luau](integrations/StarterPlayer.StarterPlayerScripts.LocalScript.luau), `getTools`, `equip` | `CustomMobileHotbar` disables CoreGui Backpack and has four visible Tool slots, click/tap and number keys. A separate first-person wheel script follows its `SlotOrder`. These are different from the 24-slot scavenged backpack. Both use weapon names for layout/lookup; duplicate rolled weapons need an identity-aware adapter later. |
| Item descriptions/inspection | `Client.client.luau:159–202`, `MarketplaceUI.luau` card generation | Item name, artwork, sell value, optional rarity text and flavor descriptions live in rows/cards. No equipment stat inspection or affix/socket tooltip system was found in current exported UI. |
| Existing tooltip precedent | [integrations/StarterPlayer.StarterPlayerScripts.MapClient.luau](integrations/StarterPlayer.StarterPlayerScripts.MapClient.luau), map `Tooltip` and marker `hint` | Map-specific hover/tap hint, not a general item-tooltip component. Reuse its interaction ideas, not its map-specific data/layout code. |
| Reusable module precedent | [MissionUI.luau](MissionUI.luau), `Start(options) → Apply(snapshot), Destroy()`; [OnboardingUI.luau](OnboardingUI.luau) with the same pattern | Callback injection, tracked connections, cursor/focus restoration and explicit cleanup are useful precedents. No React/Roact/Fusion dependency or established declarative UI framework was found in these exports. |
| Existing rarity presentation | [RarityPresentation.luau](RarityPresentation.luau); [RARITY_UI.md](RARITY_UI.md) | Shared `Normalize`, `GetColor`, `GetStyle`, `Apply`; inventory and supply market already consume it. Preserve its tint, border and focus vocabulary. Do not copy palettes into new screens. |

Do not add a second `MarketplaceUI.Start()` call when inventory opens an inspector;
the existing client already starts it once after its HUD modules.

### Styling and layout conventions — verified

- Scavenger uses charcoal/teal panels `(20,29,32)`, item surfaces `(29,42,45)`,
  teal controls `(43,64,63)`, ivory text `(236,240,224)`, mint `(124,231,175)`
  for positive/section emphasis, amber `(255,196,94)` for value/warnings and
  salmon `(255,151,140)` for errors. GothamMedium/GothamBold are the main fonts.
  There are still legacy fonts in non-Scavenger branches of the weapon shop.
- Typical spacing is 6/8/12/16 px, panels use 8 px corners and controls commonly
  use 44 px height. Inventory clamps to 560×560; supply market to 600×620.
  Both adapt to short landscape with reduced header chrome and a scrolling body.
- Inventory sizes against `ScreenGui.AbsoluteSize`, accounting for usable GUI
  space rather than camera dimensions. Descriptions wrap; inventory measures
  text height using `TextService:GetTextSize` because nested automatic text
  sizing previously clipped rows. Artwork keeps a drawable placeholder until
  the image loads.
- Existing display orders include weapon shop 10, ScavengerHUD 15, shop toggle
  16, map 18, market 25 and spectator GUI 50. Ordering alone does not coordinate
  cursor, firing, visibility or focus.
- Current rarity accents: Common `#747B85`, Uncommon `#43B66B`, Rare `#448EF0`,
  Epic `#A66AF1`, Mythic `#F39B3F`, Fabled `#F3D26C`. Occupied cards receive a
  dark tint and accent border; selected styling uses a white two-pixel border.
  Hover, pressed, disabled and gamepad-selection visuals exist in the helper.
  Missing/unknown rarity uses neutral gray; this does not assign Common rarity.
  Current `Config.Items` entries have no rarity assignment.

### Data and client/server boundaries — verified

| Boundary | Current behavior | Architectural implication |
| --- | --- | --- |
| Scavenger transport | `Service.Send:81–105` privately sends `ReplicatedStorage.Scavenger.Update`; `Service.Init:829+` handles `Scavenger.Action`. Client sends action intent, not reward/stat data. | Keep requests in the existing action dispatcher and route new operations to focused modules. Do not give components remotes or authoritative state. |
| Inventory payload | `Unsecured` and `Secured` are definition/count summaries. `Backpack` and `Container.Items` use `Ledger.DescribeInstances`, including `InstanceId`, `Id`, `Name`, `Value`, `Units`, `Purchased`. | Count rows cannot describe multiple distinct equipment rolls. New instance summaries must coexist with these legacy count rows. |
| Identity | [Ledger.luau](Ledger.luau), `NewItem:18`, issues process-local `item:<counter>` IDs; purchased supplies are restored with newly allocated IDs. | Do not persist these as final equipment IDs, or use item names as inspection/compare/commit keys. Equipment Architecture owns durable identity. |
| Definitions | [Config.luau](Config.luau), `Items`, `ItemPresentation`, `Marketplace`, `Economy` | Reuse names, icons, placeholder and currency labels. `Items.gem` is **Cut Sapphire**, a sellable Valuable; its name/art does not make it socketable. |
| Weapon shop payload | `ShopServer.statsFor:79–88`, `sendCatalog:100–113`, `sendShopUpdate:116+`; `ReplicatedStorage.Shop` has `SendCatalog`, `BuyWeapon`, `UpdateShop` | Shop stats are formatted text, derived in Scavenger from Tool attributes `damage`, `raysPerShot`, `rateOfFire`, `magazineSize`, with fallback text. Do not parse that text to recover stats or compute comparison. |
| Ownership/save | [Profiles.luau](Profiles.luau), normalization and save snapshot, currently version 3; `Service.TryPurchase` and ShopServer use `OwnedWeapons` | Current Scavenger weapon entitlements are saved by name. Older handoffs saying weapons are session-only are superseded by current code. This is still not a persisted randomized instance inventory. |
| Extraction | `Service.Secure:558–583`; `Ledger.Secure:129–140` | Normal extraction pays scavenged loot into Cash; cash-limit overflow goes to count-based stash. Purchased supplies remain carried. Existing extraction is not an equipment-retention path. Never promise equipment retention until the new lifecycle exists. |
| Results/retries | Inventory uses request IDs with `ActionResult` and a five-second refresh on delay. Marketplace uses token/monotonic sequence, cached most recent result, and resends the same request on Check result. | Reuse feedback concepts, but an equipment transaction needs its own specified quote/revision/idempotency guarantees; inventory timeout behavior is insufficient for costly modifications. |
| Security | Service validates readiness, alive/status, distance/session, capacity, ownership and throttles actions; marketplace mutations do not yield before saving. | A UI-disabled button is explanatory only. The server must validate every inspection access and modification independently. |

### Input and interface coexistence — verified

| Input/screen | Existing support | Gap to address in equipment UI |
| --- | --- | --- |
| Loot search | Hold E / touch prompt / gamepad X; server `bindSearch` checks hold duration and proximity. | Use the prompt pattern for workstation entry only after the new server session exists. |
| Inventory | V toggle, Escape close, J medical, Y stash sell; `Activated` buttons and 44 px controls. | No explicit initial gamepad focus, navigation graph or ButtonB close in this client. `Activated` by itself does not establish navigation. |
| Supply market/weapon shop | N/B toggles, clickable/touch controls; market Escape. | No equivalent explicit gamepad navigation/focus management in these screen controllers. Avoid claiming complete controller support. |
| Map/Help/Missions | Map has explicit `NextSelection*`, gamepad Y and input-mode changes. Help has F1/D-pad Up. Help/Missions support ButtonB close and preserve `GuiService.SelectedObject`. | Reuse these local patterns for inspector/workstation. Audit new bindings against existing actions rather than reserving more global keys. |
| Modal coordination | PlayerGui attributes include `ScavengerInventoryOpen`, `ScavengerMarketOpen`, `ScavengerMapOpen`, `ScavengerHelpOpen`, `ScavengerMissionsOpen`. Screens independently hide other ScreenGuis and restore mouse state. | New overlays require one cursor/focus owner and a parent-child route. Independent hide/restore lists can re-enable a screen that should stay closed. |
| Combat/tool input | [integrations/ReplicatedStorage.Blaster.Scripts.BlasterController.luau](integrations/ReplicatedStorage.Blaster.Scripts.BlasterController.luau), `canShoot:77`, checks Help/Market/Map/Missions attributes. Help/Map/Missions also sink fire/aim actions. Wheel/number-key Tool selection is separate. | Inventory-open is absent from that firing predicate. New UI needs coordinated firing, aiming, reload and Tool-switch suppression, including touch. Cursor release or input sinking alone does not cover all paths. |
| Spectator | [integrations/StarterPlayer.StarterPlayerScripts.FirstPersonCameraClient.luau](integrations/StarterPlayer.StarterPlayerScripts.FirstPersonCameraClient.luau), `blockedGuis` and `SOOSpectating` lifecycle | New standalone ScreenGuis must integrate with spectator cleanup. Close equipment workflows on forced spectator/death transitions; do not restore a stale focus target. |

## 2. Proposed component and controller hierarchy

Use imperative ModuleScripts. Follow `Start(options)`, `Apply(view)` and `Destroy()`
for screen controllers; use `Create(parent, props, callbacks)` returning
`Update(props)` / `Destroy()` for smaller components. These are proposed
interfaces, not existing APIs. Require no UI framework migration.

Proposed export tree (all new names/paths below are suggestions):

```text
ReplicatedStorage.Scavenger
├── RarityPresentation                         existing, extended carefully
├── EquipmentPresentation                      shared client display contracts
│   ├── ViewAdapter                            legacy/definition/instance views
│   ├── StatFormatting                         units, precision, comparison copy
│   └── PresentationTypes                      read-only Luau types, no saves
└── EquipmentUI
    ├── Theme                                  extracted Scavenger design tokens
    ├── Components
    │   ├── RarityIndicator
    │   ├── EquipmentCard                      Compact / List / Catalog variants
    │   ├── ItemTooltip
    │   ├── AffixDescription
    │   ├── GemIcon
    │   ├── SocketSlot / SocketList
    │   ├── StatComparisonRow / StatList
    │   └── ModificationConfirmation
    ├── InspectionUI                            screen controller, no transactions
    ├── WorkstationUI                           selection/preview/commit flow
    ├── OverlayCoordinator                     route, focus, cursor/input ownership
    └── EquipmentClient                        one cache/network subscription owner

Existing ScavengerClient / MarketplaceUI / ShopClient
  → adapt their data → mount shared components → invoke host-owned callbacks
EquipmentClient → existing Scavenger.Action / Update dispatcher
  → future server Equipment / Workstation service (Equipment Architecture owner)
```

Keep replicated code presentation-only; server validation, roll generation,
pricing and executable affix behavior belong in server-owned modules. Share
pure format/type helpers only where useful. `EquipmentClient` is conceptually a
single feature controller, not another independently booted LocalScript per screen.

| Component | Required input | Output/behavior and reuse |
| --- | --- | --- |
| `RarityIndicator` | Explicit rarity ID, display label and supported style mapping; unknown state | Text badge + accent border, optional rank mark. Delegate colors to `RarityPresentation`; never infer rarity from cost. Use across cards, inspector, gems and confirmations. |
| `EquipmentCard` | Stable view key, identity kind, title/icon, rarity, compact stat summary, affix/socket counts, storage/status, selection/disabled state; optional host action | Emits Select, Inspect and a separate host action. No Take/Buy/Sell remote logic. Catalog cards say “Base item” or describe roll uncertainty. No nested whole-card button plus overlapping action button. |
| `ItemTooltip` | Same summary view, anchor bounds, context, active input mode | Compact noninteractive summary; emits no transaction. One tooltip host, clamped to safe bounds. Full details use the inspector. |
| `AffixDescription` | Stable row key, name/tier, actual rolled effect, optional roll range, condition and affected-stat keys | Wrapped description, optional expandable roll detail. Uses supplied modifier description/formatter; no stat evaluation. Supports zero to configured maximum affixes. |
| `GemIcon` | Gem identity/definition, name/icon, quality label, effect summary, optional count | Placeholder on missing artwork; quality text separate from equipment rarity. Does not classify Cut Sapphire salvage as a gem. |
| `SocketSlot` | Stable socket ID, compatibility label, state (empty/occupied/locked), inserted gem view, selected state, allowed action/reason | Emits Select(socket ID). Uses distinct empty/occupied/locked symbols and words; a selected outline is independent of rarity. Locked slots only appear if explicitly supplied. |
| `StatComparisonRow` | Stat key/label/unit, base and effective values, equipped/preview value when comparable, precision, beneficial direction, modifier breakdown | Effective value prominent; numeric delta and Better/Worse/Neutral/Not comparable text. No “bigger always green” assumption. Shared by inspector and preview. |
| `ModificationConfirmation` | Exact equipment/socket/gem identities, operation, before/after, cost lines, consumed/returned items, quote expiry/validity, pending/error state | Emits Confirm(quote reference) or Cancel. A common confirmation shell can support large market purchases later, while each host keeps transaction rules. No client-derived price or generic unqualified “Are you sure?”. |

All components receive immutable-by-convention snapshots and callbacks. They
must not mutate parent state, compute authoritative stats or bind global keys.
Destroy removes owned signals, deferred callbacks, tooltip anchors and instances.
`Update` must not reconnect handlers. Existing `RarityPresentation.Apply` attaches
listeners; call it once per new button or add an explicit update/cleanup contract
before reusing it on long-lived cards. Repeated Apply on the same button would
accumulate handlers.

Keep visible rows keyed by instance/socket/affix identity. Update changed rows and
preserve focus/scroll rather than copying existing destroy-and-rebuild-on-every-
snapshot rendering into the new screens. Virtualize only if later inventory
limits require it; the present backpack limit does not justify that complexity.

## 3. Equipment inspection layout

### Entry and navigation

Add an explicit **Inspect** affordance beside the existing item action, with
title/icon selection opening the same inspector. Take, Drop, Buy and Sell stay
separate. Full backpack or unavailable purchase does not disable inspection.
From backpack/loot/market, inspector is a child route: Back returns to the same
tab, selection and scroll offset. Inspection never equips, reserves or claims
an item and never pauses the round or extraction deadline.

For a shared chest, keep the container session until the parent loot screen
actually closes. Returning from Inspect must not accidentally send `CloseLoot`.
If another player takes the item or access/distance expires, show “Item no longer
available”, disable its parent action and refresh or return to the current list.
Do not silently redirect Inspect to a different instance of the same weapon.

### Desktop/wide proposal

```text
┌ Back to Loot      [icon] Equipment name                  Close ┐
│ RARE · Weapon class     Carried / Shared loot / Secured        │
├───────────────────────────────────┬───────────────────────────┤
│ STATS                 Effective   │ COMPARE: equipped [name]  │
│ Damage per ray              12    │ 10 → 12   +2 Better       │
│ Fire rate               600 RPM   │ 600       unchanged       │
│ Reload                     2.4 s  │ 2.0 → 2.4 +0.4 Worse     │
│ [Show base + modifier breakdown] │ [Change comparison item]  │
│                                   │ [Hide comparison]         │
│ AFFIXES (variable length)          │                           │
│ Affix name · rolled effect        │                           │
│ Conditional effect description   │                           │
│                                   │                           │
│ SOCKETS    [empty] [gem] [locked*] │                           │
│ Selected gem / compatibility text │                           │
├───────────────────────────────────┴───────────────────────────┤
│ [Inspect only / host action]  Capacity/status · Round time     │
└───────────────────────────────────────────────────────────────┘
* A locked socket is shown only when the data declares one.
```

Values are illustrative layout content, not balance settings. The body scrolls;
header, close/back and a compact context footer remain visible. Primary stats
show **effective** values and indicate modification. Expanded rows show Base,
affix/gem contributions and final value. Never add modifier percentages in the
UI to reconstruct a total: stacking, clamping, integer magazine rounding and
conditional effects must match the server's canonical evaluation.

Affixes use a vertical content stack with measured wrapped text. Sockets wrap
into rows, each with a readable target and selection details underneath. No fixed
three-affix/three-socket placeholder layout. Empty arrays render “No affixes” /
“No sockets”; unavailable data renders “Details unavailable”, not a factual zero.
Keep flavor copy secondary and expandable when necessary. Start with 2D artwork;
a ViewportFrame weapon model is optional later and must not block inspection.

### Responsive proposal

- Initial layout gate: two columns only when usable width is at least 900 px and
  usable height at least 520 px. Cap the inspector near 1040×720 with 12–16 px
  safe margins. Treat these as fixture values to tune, not gameplay constants.
- Otherwise use one vertical body with comparison deltas in stat rows and a
  collapsible “Compared with [equipped item]” section. On short landscape,
  collapse decorative header content before reducing text or targets.
- Target body text 14–16 px, secondary text at least 13 px, primary controls at
  least 44×44 px; allow wrapped labels and larger text. Use the current measured-
  height approach where nested auto-sizing clips. Avoid whole-window UIScale
  shrinking. One main vertical scroll surface; no nested scroll traps.
- Fixture set: 320×568, 360×640, 568×320, 768×1024, 1280×720, 1920×1080 usable
  GUI bounds, plus platform insets and device rotation. Width alone cannot choose
  the layout on short displays.

Roblox's current [size/automatic-sizing guidance](https://create.roblox.com/docs/ui/size-modifiers)
and [ScrollingFrame reference](https://create.roblox.com/docs/reference/engine/classes/ScrollingFrame)
support content-driven sizing and scrolling. Actual fit still requires Studio
rendering; arithmetic bounds are not visual evidence.

### Comparison rules

Compare to the player's **currently equipped compatible slot/category**, as
resolved by equipment authority, not the first Tool found or a same-name card.
When multiple slots are eligible, show a target selector with the current slot
selected. With nothing equipped, show “Nothing equipped in this slot”; do not
render invented zero-stat deltas. Unrelated categories show “Not comparable”.

Use matching stat keys/units and a declared comparison basis. Higher damage can
be beneficial; lower reload time can be beneficial; recoil vectors/conditional
procs may require textual comparison. Show raw effective numeric difference
`candidate − equipped`, then judge its benefit from metadata. Use neutral `—`
for a missing stat and neutral text for mixed or conditional outcomes. Do not
collapse every item into an unapproved power score or label one universally best.

Compare unrounded canonical values, display using shared precision, and suppress
misleading `+0.0` improvements. Percentage-point changes must be distinct from
relative percentages. Damage per ray and rays per shot remain separate; damage
times ray count is not a guaranteed hit total or a complete DPS estimate.
Condition-dependent effects are described with their condition, not folded into
an unconditional stat without an explicit server-defined evaluation context.

Refresh when either equipment revision or equipped-slot revision changes. If the
target changes while a preview is open, label the new baseline and invalidate
dependent confirmation. Workstation comparison means Before → After on the same
instance; the equipped-item comparison is an optional secondary view.

### Tooltips, touch and controller

- Mouse: optional short dwell (initially 250 ms) on title/icon shows a compact
  tooltip, anchored away from the cursor and Take/Buy controls. Clamp/flip at the
  screen edge. Never cover the reticle, essential combat HUD or extraction timer.
  Show tooltips only inside the open equipment-related surface, not passively
  over active combat. Hover does not capture input or unlock the cursor.
- Touch: tapping Inspect opens details. No required hover, right click, long
  press or drag-and-drop. A gem/socket tap selects it; a separate action commits.
- Controller: seed focus on the first safe control, provide deterministic
  `NextSelection*` paths, make focused content scroll into view and keep focus
  within the active route. A activates, B returns one level; optional contextual
  comparison action is shown as a normal focusable button on every device.
- Keyboard: Enter/Space activate focused controls; Escape returns one route.
  Add keyboard focus traversal if needed because gamepad selection alone does not
  supply the full keyboard UX. Do not bind I or another global inspector key
  without auditing existing controls. Suppress shortcuts while chat/text entry
  or Roblox menus own input, and update hints when the active device changes.

The explicit focus/navigation proposal follows the current
[GuiObject selection properties](https://create.roblox.com/docs/reference/engine/classes/GuiObject)
and [GuiService focus API](https://create.roblox.com/docs/reference/engine/classes/GuiService/SelectedObject).
Use rarity text, state symbols and Better/Worse copy as well as color; preserve
the white focus outline. Focus styling must remain distinct from hover and
equipment rarity.

## 4. Workstation interaction flow

**Proposed initial scope:** socket insertion/removal at a server-authorized
workstation in the safe area. Location, participation rules, removal semantics,
costs and upgrade availability remain game-design decisions. The client consumes
capabilities and reasons; it does not assume every safe-area player may modify.
No physical workstation, prompt or existing modification service was found.

On wide displays: Equipment list | Selected equipment and sockets | Compatible
gems and preview. On small displays: sequential Equipment → Socket → Gem → Review
pages using the same component state, with breadcrumb/back and retained selection.
Put cost and Confirm in a persistent footer with enough body space for feedback.

| State | Player action and visible content | Server/data transition |
| --- | --- | --- |
| Closed / opening | Interact with station; show loading or access reason. | Validate station, player eligibility and access; return an authorized session/capabilities. No client-only open flag grants permission. |
| Choose equipment | Show eligible owned instances, storage location and optional disabled items with reasons. Empty list explains how eligible equipment is obtained. | Resolve by stable identity/revision. Hide unrelated salvage/count rows. Changing equipment clears socket/gem/quote selections. |
| Choose socket | Show actual socket count/state and inserted gems. Selecting an occupied socket offers Remove; Replace only if separately supported. | Server describes compatible types and available operations. Changing socket invalidates preview. No implicit replacement/destruction. |
| Choose gem | Filter compatible owned gems; offer “Show incompatible” with clear reasons. Distinguish otherwise identical gems by quality/effect and identity or authoritative stack reference. | Server validates availability and compatibility. List may be local-filtered for speed, but preview is authoritative. Zero matches explains the requirement. |
| Request preview | Show noninteractive pending indicator, equipment identity, operation, socket and selected gem. | Request with selection identities/revisions and station session. Late responses for previous selections are discarded by request/selection key. Preview makes no inventory/Cash mutation. |
| Review / ready | Show Before → After effective stats, affected affixes/conditions, costs, balance afterward, consumed items and exact removal/return outcome. | Server returns bound quote and preview, expiry and any blocked reason. A quantity/identity/revision/cost change invalidates confirmation. |
| Confirm / pending | Explicit Confirm “Insert [gem]”, “Remove [gem]” or supported upgrade; disable repeat submission. Keep a visible pending state. | Commit only the quote/session reference and correlated request identity. Server revalidates all conditions and applies one atomic operation. Client does not submit desired final stats or a price. |
| Success | Show a compact receipt, updated sockets/stats/balance, and consumed/returned item counts. Keep the same equipment selected if still eligible. | Apply authoritative changed revisions and inventory/balance updates. “Applied” and save status are separate; do not say “Saved” before persistence acknowledgement. |
| Failure / stale | Keep valid selection, state the problem and next action (refresh, select another gem, free space, earn Cash or reopen station). | Refresh changed state; a rejected/expired quote requires a fresh preview and deliberate confirmation. Never silently auto-confirm a new cost. |
| Result unknown | “Result delayed. Checking this modification…”; prevent a second unrelated attempt on affected equipment. Allow safe close. | Query/retry the **same** operation identity. Do not roll back optimistically or create a new purchase because a timeout elapsed. Keep resolution outside the mounted screen. |
| Access revoked / forced close | Death, deployment, spectator, station destruction or leaving range closes the route and explains why. | Invalidate unused quote/session; refresh ownership. A commit already accepted still resolves through the client controller and receipt. Closing a panel cannot undo it. |

Confirmation defaults focus to Cancel/Back, not the destructive action. B/Escape
from Review returns to selection without changing inventory. During Pending it
may close the view but does not claim to cancel the committed request. Cancel
before Confirm is entirely local except for releasing a session/quote if needed.

Removal must explicitly state whether the gem is returned, destroyed or bound,
where it goes and whether inventory space is required. Replacement must quote
both the outgoing and incoming gem. An upgrade entry point is capability-gated;
omit it until rules and a server operation exist. If upgrading is later approved,
reuse Choose target → Materials → Preview → Confirm, including consumed resources,
quality changes and any failure probability/outcome only when those rules exist.

## 5. Required read-only equipment data contract

This is a **UI consumer requirements contract**, not a final equipment record,
save schema, new inventory or approved remote signature. Equipment Architecture
owns persistence, stat evaluation, lifecycle and authoritative operation names.
The adapter should map that authority to these views. Identity and version are
opaque; names here are conceptual and can change during joint review.

### Views and required information

| View | Data the UI needs | Required semantics |
| --- | --- | --- |
| Catalog/legacy summary | Discriminant (definition/count row vs equipment instance), display key, definition reference, title, description, icon/fallback, explicit rarity or unknown, optional quantity/price/storage | A definition/count row does not gain fake instance identity or known rolled properties. Show “Roll determined on acquisition” only if authority declares that behavior. Legacy valuables retain current presentation. |
| Equipment summary | Opaque equipment reference, equipment revision, definition ID, localized display fields, rarity, comparison class/slot, location/risk label, compact stat/affix/socket counts, permitted actions + reasons | Two same-definition items have distinct keys. Revision changes when content relevant to preview/stats changes. Storage/risk is server-derived; no protection promise from a client label. |
| Equipment detail | Summary + ordered stat rows, ordered affix entries, ordered socket entries, supported feature states and detail completeness/version | Empty lists mean known zero; omitted/unloaded/unsupported fields have explicit status. Bounded ordered lists, not table traversal order. Unsupported future content degrades to readable unavailable text and disables unsafe actions. |
| Stat row | Stable stat key, localized label, numeric base/effective value when numeric, unit, precision/format key, beneficial direction or neutral/custom, comparable group/basis, optional text value/condition, modifier breakdown | Modifier breakdown references source affix/gem keys and canonical stacking/rounding or an evaluated explanation. UI does not assume an additive formula. Numeric values must be finite; never render NaN/infinity as a real stat. |
| Affix entry | Stable entry key distinct from definition ID, display name/tier, actual rolled parameters/effect text or localization arguments, optional min/max roll, conditions, affected stat keys, ordering | Multiple affixes can affect one stat; entries are not keyed only by affected stat or display name. UI renders actual rolls, not registry maximums or fabricated rolls. No executable functions cross the wire. |
| Socket entry | Stable socket reference/order, empty/occupied/locked state, compatibility label/rule reference, lock reason when applicable, inserted gem summary, action capability/reason | Socket count comes from the list/capacity contract. Socket identity must survive view reordering. An empty socket is not a rarity-tinted occupied card. |
| Owned gem | Opaque owned-gem or authoritative stack reference and revision, definition, name/icon, quality/tier, effect descriptions/parameters, available count, eligibility/reason | Quality and equipment rarity are distinct. UI never manufactures one reference from a gem name. Server owns compatibility and stack consumption. |
| Comparison baseline | Equipped slot/category reference and revision, target equipment summary/detail or explicit none/incompatible, stat evaluation context/version | Exposes only the local player's authorized equipment; no scan of other players' private inventory. Candidate and baseline require matching calculation context. |
| Station capability | Station/session reference, allowed operations, eligibility reasons, access validity, compatible equipment/gem availability | Decides whether insertion/removal/upgrade/replace controls exist and which are blocked. Station session is separate from the marketplace token. |
| Modification quote | Opaque quote reference, request/selection key, operation and exact referenced equipment/socket/gem/material revisions, before/after detail or affected-stat view, costs, consumed/returned items, destination/space implications, expiry, blocked reason | Quote is bound server-side to the requesting player/session and selections. Cost is authoritative. A client countdown is informational; server expiry is final. No preview implies reservation unless the contract explicitly says so. |
| Operation result | Correlated operation identity, success/failure/unknown status, machine-readable reason + safe user text, authoritative updated revisions/inventory/Cash or explicit resync need, receipt, save status if available | Duplicate commit/query returns the same operation outcome. Unrelated snapshots do not clear pending. Stale detail responses cannot overwrite newer revisions. |

### Proposed exchange using existing transport conventions

Logical operations: Inspect, Fetch comparison/summary as needed, Open workstation,
Preview modification, Commit quoted modification, Check result and Close session.
Prefer a single equipment action namespace on the existing Scavenger dispatcher,
with names/signatures settled by Equipment Architecture. Do not reuse BuyWeapon
or Market tokens for socket edits. Keep `ActionResult` namespaces distinct from
the legacy flat inventory result and existing `Market` / `Mission` results.

1. Existing inventory/market snapshots carry compact equipment summaries once
   those inventories actually support equipment. Fetch full detail only for the
   selected instance; cache by opaque identity + revision + calculation version.
2. Inspect requests identify an item and authorized source context (owned
   inventory or current container/session). Server checks access again; a summary
   in an old chest snapshot is not an enduring right to inspect it remotely.
3. Preview requests carry operation, station session, equipment/socket/gem
   references and expected revisions. The server computes all effects/costs.
4. Commit references the server quote and an idempotent operation key scoped to
   the player session. The server revalidates ownership, revisions, access, space,
   materials, Cash, eligibility and quote expiry; pricing/stat arguments are not
   accepted from the UI.
5. Correlate inspection/preview/result replies separately. An older response for
   a prior selected gem must never enable Confirm. Invalidate cached quotes when
   any dependency changes, including baseline or rule/config version as defined
   by authority. Retry/status checks preserve the original operation key.
6. Bound and rate-limit requests and list lengths server-side. Send private
   detail/results only to authorized viewers. Do not include RNG seeds, private
   roll tables, profiles, other players' stashes or server validation internals.
7. Reuse already-loaded detail for UI-only disclosure toggles. Avoid full affix/
   socket histories in every periodic HUD snapshot and avoid per-frame remotes.
   Virtualization/pagination and numeric payload budgets should follow measured
   inventory limits agreed with Equipment Architecture.

Treat server strings/localization arguments as plain text or escape them before
RichText use. Missing icons use the existing placeholder. Missing stats render
unavailable; missing revisions/identity disable modification instead of guessing.
Feature flags allow inspection-only rollout while workstation authority is absent.

### Coordination record

The independently running chat **Design equipment progression** was identified
and read. This UI task sent its consumer requirements there through the authorized
coordination request. It also highlighted two concrete compatibility decisions:
the equipment brief proposes **Legendary**, while the existing UI recognizes
**Mythic/Fabled** and explicitly treats Legendary as unknown; and Cut Sapphire is
salvage rather than an implemented socketable gem.

Pending reconciliation: link and review the equipment agent's proposed contract
before finalizing field/operation names. Until agreement, this report defines the
information required, not final serialized structures. The implementation gate
is a jointly reviewed mapping, not a UI-invented profile schema.

## 6. Integration points and ownership

| Existing owner | Proposed extension | Keep intact |
| --- | --- | --- |
| `Client.client.luau` | Adapt equipment summaries into shared cards; Inspect as a child route for Backpack/Loot; preserve list selection/scroll and container access. | Existing count/supply rows, capacity, Take/Drop/Heal/Sell callbacks, extraction HUD and server confirmation. Inspect does not close a still-open parent container. |
| `MarketplaceUI.luau` | Mount the same item presentation/card/inspector only for data it actually receives. Generalize confirmation shell after equipment flow is stable. | Buy/Sell filters, quantity, supply ownership rules, prices, monotonic transaction sequence and pending retry behavior. Equipment trading is not implied. |
| `ShopClient.luau` / `ShopServer.luau` | Catalog adapter provides a definition preview; a future server-approved detail adapter provides structured base stats. Feature-gate instance inspection if rolled stock is ever offered. | Existing purchases/owned entitlements and `ReplicatedStorage.Shop` remotes; no parsing `statsText` or quietly changing purchases to equipment-instance sales. |
| `RarityPresentation.luau` / `Config.luau` | Centralize agreed labels/styles; Theme references the existing palette and extracted common tokens. | Neutral unknown fallback, current item values/art, no rarity assignment from value/weight and no duplicate palette. |
| `MissionUI`, `OnboardingUI`, `MapClient` | Reuse focus/cursor/cleanup patterns; teach each route to consult the coordinator incrementally. | Help, results, objectives, map navigation and established shortcuts. No broad screen rewrite as a prerequisite. |
| `FirstPersonCameraClient`, BlasterController, hotbar and wheel scripts | Add the eventual modal-state bridge to existing input guards and spectator visibility handling in a later implementation phase. | Existing spectator modes, normal equipment switching and combat mechanics. Input gating is required for UI correctness, not a weapon-stat redesign. |
| `Service`, `Ledger`, `Profiles`, future equipment modules | Server-owned presentation projection and a dispatch bridge to future authoritative equipment/workstation services. | Current gameplay/economy/lifecycle until the equipment project deliberately introduces migration and retention rules. No save-data changes in this UI task. |
| [tools/sync_place.py](tools/sync_place.py) | Register only implemented modules under their actual runtime paths when each phase is ready; preserve the authored place. | Source-preserving workflow, existing module mappings and map. Do not hand-install a parallel UI tree or regenerate the map. |

### Overlay/input ownership proposal

Add a narrow coordinator for equipment routes first, with adapters to existing
attributes. It owns one root equipment screen and a stack of children
(`inventory → inspection → detail` or `workstation → review → confirmation`).
Only the top route captures focus/input. The parent is suspended, not independently
closed/reopened. Publish proposed `ScavengerEquipmentOpen` and
`ScavengerWorkstationOpen` flags, or one agreed generic modal flag, through an
adapter; these names are not existing contracts. Do not rely on adding flags
that old consumers never read.

Acquire cursor/focus/fire/Tool-switch control as one lifetime-bound token. Release
it on close/destroy/forced transition and restore prior state only if that token
still owns it and the previous selection exists, is visible and remains enabled.
Track only the GUI visibility changes owned by the token. Never restore every
ScreenGui blindly or let a late close reclaim the mouse from a new screen.
Use a small explicit Z-order policy for equipment content/tooltips/confirmation;
allocate an order after auditing current roots instead of stacking ever-higher
DisplayOrders. Tooltips stay within their host layer. Core Roblox menus and
spectator transitions take priority.

Full inspection/workstation blocks firing/aim/reload/Tool-switch input using the
existing controller guard points plus context action handling; passive tooltip
does not. Underlying Take/Buy buttons cannot activate through an overlay. Keep a
compact round/extraction warning visible if inspecting in a live round. Damage,
extraction deadline and simulation continue normally. Whether damage should
auto-close inspection is a separate UX decision; death/spectator always closes.

## 7. Recommended implementation order and acceptance gates

This section is a future plan. No UI implementation or gameplay test execution
is claimed by this architecture task.

1. **Reconcile authority and vocabulary.** Agree equipment identity/revision,
   summary/detail projection, stat units/evaluation, comparison slot, rarity
   vocabulary and quote/result semantics with Equipment Architecture. Decide
   retention/storage, gem removal and station policy. Gate: both architecture
   reports reference the same mapping and unresolved decisions have owners.
2. **Build fixture-only presentation foundation.** Introduce Theme, types/adapter,
   shared card/rarity/stat/affix/socket primitives with connection cleanup. Use
   legacy/unknown plus zero/one/many affix/socket fixtures. Gate: text fits,
   selection survives updates and existing rarity/card appearance is preserved.
3. **Read-only inspection in one host.** Backpack/Loot first, behind a flag and
   only for supported data. Add detail cache, access revocation and equipped
   comparison. Establish modal/input bridge before enabling live entry. Gate:
   Inspect has no inventory side effects; returning preserves tab/scroll; full
   backpack and contended loot still behave correctly.
4. **Adopt presentation across hosts.** Reuse the same cards/inspector in market
   and weapon shop through separate adapters; preserve each transaction owner.
   Do not expose instance rolls for definition-only listings. Gate: cross-device
   navigation and unchanged Buy/Take/Sell/Drop behavior; no duplicate startup or
   network subscriptions.
5. **Workstation selection + server preview.** After server session/capability
   and equipment lifecycle exist, add selection and read-only quote preview.
   Gate: incompatible/unowned/stale items cannot produce an actionable quote;
   late previews never re-enable Confirm for a newer selection.
6. **Commit and recovery.** Integrate atomic quote commit, idempotent status
   checks, receipts, cost/consumption/removal outcomes and save status. Gate:
   retry/reopen/reconnect policy cannot double-consume Cash/gems; forced closure
   resolves an in-flight result safely. Upgrade remains hidden until approved.
7. **Complete device/coexistence validation, then optional polish.** Render in
   Studio, real touch/controller tests, multiplayer contention, isolated-profile
   persistence checks. Only afterward consider model previews/animations.

### Focused future verification matrix

| Area | Acceptance scenarios |
| --- | --- |
| Variable content | Known zero, one, many and server maximum affixes/sockets; long/localized descriptions; unknown rarity/effect, missing image and incomplete detail; stat values at precision boundaries. No clipped last row. |
| Comparison | Same definition/different rolls; no equipped target; multiple eligible slots; incompatible category; lower-is-better, neutral and conditional stats; equip/revision changes; consistent multi-ray labels. |
| Input | Mouse, touch and actual controller; focus never escapes modal; scroll reveals focused rows; B/Escape returns one level; rotation/input-mode change; chat focus; no firing/aim/reload/wheel/number-key switching through open equipment UI. |
| Integration | Open from each host; maintain parent tab/scroll; full backpack; shared container item taken/destroyed/out of range; Help/Map/Missions/results/shop transitions; death, deployment, spectator and GUI destruction restore the right owner. |
| Workstation | Wrong gem/socket, no gems, no sockets, locked socket, insufficient Cash/material/return space; quote expiry, stale inventory and late response; duplicate Confirm, delayed result, Check result, close/reopen and access revoked mid-request. |
| Ownership/save | Only owner/authorized loot viewer gets detail; update cannot resurrect stale item; consume/return/balance match receipt; unknown outcome never triggers a new operation; save failure is not labeled saved. |
| Performance | Only selected detail fetched; hidden/destroyed views stop work; no handler growth on updates; no full-detail HUD broadcasts; no per-frame remote/complete list rebuilding. |

Use existing [tests/client_runtime.luau](tests/client_runtime.luau),
[tests/rarity_runtime.luau](tests/rarity_runtime.luau),
[tests/marketplace_runtime.luau](tests/marketplace_runtime.luau) and
[tests/mission_ui_runtime.luau](tests/mission_ui_runtime.luau) as harness precedents
when implementing. Add behavioral tests for meaningful new state/contract rules,
not snapshots that merely reproduce component construction. Run the repository
Luau checks and read-only place sync audit at implementation checkpoints.
Roblox doubles cannot certify engine text fit, real input or multiplayer behavior.

## 8. Risks, unresolved decisions and dependencies

| Decision/risk | Proposed owner | Required resolution / effect |
| --- | --- | --- |
| Stable identity, duplicate weapons and equipment storage | Equipment Architecture | Durable ID and Tool-to-instance mapping; current hotbar/owned-name logic conflates duplicates. UI cache/compare must not depend on names or transient ledger IDs. |
| Extraction payout versus retaining gear | Equipment Architecture + game design | Equipment needs explicit storage/risk lifecycle before UI can promise “secured equipment”. Normal extraction currently monetizes salvage. Preserve existing behavior until migrated deliberately. |
| Legendary versus Mythic/Fabled | Both architecture owners + game design | Agree rarity registry/labels and visual mapping. Current `Normalize` does not recognize Legendary; no silent alias. Unknown labels remain readable with gray fallback. |
| Canonical stat rules | Equipment Architecture / combat owner | Confirm RPM/units, per-ray damage, integer rounding, stacking/clamps, proc conditions, ammo per-instance and rule version. UI receives evaluated values; formatted shop text is insufficient. |
| Gem semantics | Game design + Equipment Architecture | Approve compatible types, quality, stack identity, insertion/removal/replacement outcomes, return destination and costs. Cut Sapphire must not become socketable by implication. |
| Workstation eligibility | Game design + server owner | Station location, safe-area/round eligibility, proximity/access session lifetime, inventory source, whether equipped items may be modified and inventory lock policy. UI must explain authoritative rejection. |
| Upgrade feature | Game design | Optional future capability, not initial promised functionality. Materials, deterministic/probabilistic outcomes and value rules remain undefined. |
| Transaction/result recovery | Equipment Architecture / persistence owner | Quote expiry, operation replay scope, reconnect/durable receipt policy, rate limits and atomic save/mutation boundaries. Existing marketplace latest-result cache is a precedent, not sufficient evidence of these guarantees. |
| Display projection compatibility | Both architecture owners | Summary/detail contract versions, payload/list limits, localization keys, handling unavailable/unsupported fields and stale rule versions. Freeze mapping before wiring real UI. |
| Input/visibility interference | UI owner | Incremental coordinator bridge must cover existing hiding lists, spectator blocking, firing paths and Tool switching. Avoid a global UI rewrite; validate each adopted host. |
| Layout/performance | UI owner | Variable-length content, narrow/short safe bounds, font size/localization, scrolling/focus, icon fallbacks and connection cleanup need actual engine checks. No gamepad/touch certification from source reading. |
| Source drift | Integration owner | Reconcile root exports and the open Studio place before later implementation. Historical validation applies only to its documented revision. Preserve pre-existing working-tree edits. |

This report's only intended artifact is the architecture document. Implementation
can proceed incrementally after the equipment contract and the lifecycle/rarity/
transaction decisions above are reconciled; no new UI, schema migration or
gameplay behavior is introduced here.
