# SOO Scavenger equipment progression architecture

Date: 2026-10-26. Status: investigation and proposed design only. No runtime, place, balance, or player-save changes are part of this report.

## 1. Verified codebase findings

### Scope and evidence

The investigation read the current exported sources, relevant tests and guides, and additional scripts/properties embedded in the root `SOO Scavenger.rbxl`. A read-only Studio Edit inspection of **Scavenger new ver**, place ID `115062683317730`, supplied corroborating template/Constants observations. This was not a gameplay test; live Studio sources were not assumed to equal disk sources. No live profiles were accessed.

The existing sync checker reports drift. A subsequent source comparison identifies **48 of 50 mapped exports matching** the saved place; the differences are `ServerScriptService.Scavenger.SchoolBotConfig` and `.SchoolBotService`. The equipment-related mapped exports match. No synchronization was performed. Reproducible property observations, hashes and scope are recorded in `Scavenger/validation/2026-10-26/equipment-architecture/inspection.json`. The 58 additional embedded scripts were also searched for affix/socket/enchant/upgrade terminology, with no matches; the relevant weapon/drop scripts were read separately. Existing README/handoff test counts describe earlier checkpoints, not fresh validation of this proposal.

### Integration map

Paths below are repository paths unless explicitly identified as embedded Roblox paths. Symbols are more stable than line numbers as other architecture work proceeds.

| Area | Verified source / entry points | Existing behavior and architectural implication |
| --- | --- | --- |
| Configuration | `Scavenger/Config.luau`: `Items`, `LootTables`, `Marketplace`, `Economy` | Thirteen item definitions cover salvage, medical supplies and ammunition; no equipment-instance, affix or socket definitions. `gem` means **Cut Sapphire**, a 24,000-Cash valuable, not a socketable gem. |
| Weapon definitions | Root place: `StarterPack.Deagle`, `ReplicatedStorage.Shop.Weapons.{AK-47,MP5,Sniper}`; embedded `ReplicatedStorage.Blaster.Constants` | Actual combat statistics live on Tool attributes, not in `Config.Items`. The shop also has presentation metadata. Extend through an adapter and validate definitions against these templates before centralizing anything. |
| Combat | `Scavenger/integrations/ServerScriptService.Blaster.Scripts.Blaster.luau`, `.validateShot.luau`, `.validateReload.luau`; embedded `.validateShootArguments`, `.validateTag` | Server reads damage, spread, range, ray count/radius and reload parameters from the Tool; recasts rays and validates reported targets. The existing raycast/damage routing can remain. |
| Client weapon behavior | `Scavenger/integrations/ReplicatedStorage.Blaster.Scripts.BlasterController.luau`: `shoot`, `startShooting`, `reload`, `recoil` | RPM pacing and recoil run on the client; reads Tool attributes. **Inspected server `validateShot` has no RPM/cadence check.** Server cadence validation must precede fire-rate affixes. Recoil is a camera effect, not a server-enforced accuracy penalty. |
| Weapon ownership/shop | `Scavenger/integrations/ServerScriptService.Shop.ShopServer.luau`: `purchasesFor`, `giveWeaponToPlayer`, respawn callback; `Service.TryPurchase` | Scavenger ownership is `OwnedWeapons[weaponName]=true`, one permanent entitlement per name. Delivery clones templates and checks duplicates by name. Cash and entitlement mutate without yielding, then save asynchronously. Classic uses its separate Coins/round behavior. |
| Backpack identity | `Scavenger/Ledger.luau`: `NewItem`, `Instances`, `TakeInstance`, `RemoveInstance`; `Service.inventory`, `TakeItem` | Backpack has both definition counts (`Unsecured`) and per-record `BackpackItems`. IDs are process-local `item:<counter>`, not durable GUIDs. Values may be strings or `{Id, Units, Purchased}`. Transfers preserve transient IDs and do not yield. This is a useful transfer pattern, but not a persistent equipment model. |
| Loot generation | `Ledger.Roll`; `Service.StartRound`, `GrantBossLoot`, `Pickup` | Weighted definition/count rolls are expanded into records at round start. Shared chests roll once, not per inspection. Boss contribution rewards create owner-restricted caches; boss pickup currently takes as many records as capacity allows. Equipment must roll once per generated item and preserve that roll through every transfer. |
| Capacity | `Config.CarryLimit`, `Ledger.Count`; `Service.MarketSnapshot`, `TakeItem`, `deploy` | Capacity is 24 item slots, including each nonempty ammo pack. Tools/loadout are outside that count. New equipment needs a shared capacity calculation; inserting it only into a second inventory would bypass the limit. |
| Death/world drops | `Ledger.DeathEligible`, `DeathItems`, `CommitDeathItems`; `Service.Drop`, `eliminate`; `Scavenger/DropWorld.luau` | Only eligible backpack records enter public selective-loot bags. `Purchased`, `Persistent`, `Protected`, `Equipped`, `Secured` exclude existing records. Placement is synchronous; inventory removal follows successful world creation and full validation. A failed placement retains current records. Loadout Tools and secured stash are separate and protected. |
| Manual discard | `Service.DropItem`; `Config.DiscardDroppedItems` | The current backpack Drop action **destroys** the selected record; it does not create a world item. Do not silently route valuable equipment through this action. |
| Extraction | `Service.extractionValid`, `StartExtract`, `Secure`; `Ledger.Secure` | Six-second hold at the player's assigned exit, canceled by damage or invalid position. Requires alive/active state and completion strictly before the 600-second deadline. Normally non-purchased scavenged items are consumed for Cash. Only Cash-overflow fallback moves their definition counts into `Secured`. Purchased supplies stay carried. There is no current equipment-retention extraction path. |
| Timeout | `Service.EndRound`, `eliminate` | Phase freezes before remaining players are eliminated. Eligible loot is forfeited without inaccessible Results-phase bags. Timeout never secures or pays for scavenged loot. |
| Departure/reconnect | `Service.releasePlayer`, `addPlayer`, `deploy`, `BindToClose` | Active departure attempts a public death bag; final save preserves protected fields and purchased supplies. Boss caches owned by a departing player are removed. Shutdown clears drops and suppresses new bags. Ordinary raid loot is not restored on reconnect. Fresh joins have no prior deployment reservation; there is no persisted raid-resume system. |
| Persistence | `Scavenger/Profiles.luau`: `clean`, `Load`, `Save`; `Service.saveProfile` | `SOO_Scavenger_v1`, key `tostring(UserId)`, current `Version=3`; saves Cash, secured counts, weapon entitlements, purchased carried supplies, name-keyed loaded ammo, tutorial/objectives/missions. Studio uses session-only profiles. Load takes a per-join token with a 180-second lease. Saves serialize through `state.Saving`, retry and require the token; autosave runs every 60 seconds. Save failure freezes/kicks the session. |
| Save limitations relevant to extension | `Profiles.Save`; `Service.RecordAmmo`, `InitializeAmmo`, `ReloadAmmo` | Snapshot cloning is adequate for mostly flat current fields, not future nested affixes/sockets. Loaded ammo is keyed by **Tool name**. Reload capacity comes from `Config.Items[ammoId].Magazine`, while Blaster validation/client read Tool `magazineSize`: a future magazine modifier would disagree unless both paths use one resolver. Save checks token identity, not an explicit local lease-expiry mutation fence. |
| Supply market | `Service.MarketTransaction`, `MarketSnapshot`; `Scavenger/MarketplaceUI.luau` | Buys medical/ammo by definition and quantity; can buy while active if alive and not spectating. Selling requires the safe area outside Active, and either secured counts or eligible carried catalog supplies. Session token + monotonic sequence rejects replays, with the latest result cached. No equipment resale, reroll, socketing or player trading exists here. |
| Equipment presentation | `Scavenger/Client.client.luau`, `MarketplaceUI.luau`, `RarityPresentation.luau` | Item descriptions/icons/optional rarity come from `Config.Items[id]`, which cannot describe two variants of the same definition. Update sends the owner's complete bag/market snapshot and visible container records. Add a server projection for equipment. |
| Rarity | `RarityPresentation.luau`; `MissionConfig.luau`; `tests/rarity_runtime.luau` | Palette supports Common/Uncommon/Rare/Epic/**Mythic/Fabled**. Equipment rarity does not exist. Missions separately classify reward amounts into rarity labels; this must not become equipment rarity logic. **Legendary currently falls back to gray**, explicitly covered by tests. |
| Hotbar/selection | `Scavenger/integrations/StarterPlayer.StarterPlayerScripts.inv mobile.luau`; `.LocalScript.luau` | Mobile layout/`SlotOrder` use Tool names; first-person selection builds a name-keyed Tool map. Same-base variants would collide. Refactor identity lookups without renaming Tools, because names also select ammo, view models and animations. |
| Other weapon drop path | Root place embedded `ServerScriptService.ToolDropSystem`, `StarterPlayer.StarterCharacterScripts.ToolDropClient`, `ReplicatedStorage.ToolDropSystem.ToolDropConfig` | Server and client scripts are **Disabled=true** in the saved place. Their generic path moves Tools independently of Scavenger ownership and checks attributes `NoDrop`/`CanDrop`, not the `CanBeDropped` property. Leave disabled in Scavenger or explicitly delegate to the new ownership service before enabling. This is not an active exploit finding. |
| Other multiplayer systems | `BossService.luau`, `SchoolBotService.luau`, `Missions.luau`, `Tutorial.luau`, `Objectives.luau`; integrations for TDM and `canPlayerDamageHumanoid` | Preserve server damage routing, boss contribution policy, bot exclusions, spectator rules, private exit presentation, and Classic mode guards. Equipment effects must not introduce extra elimination events or reward claims. |

### Weapon baseline, verified from saved-place attributes

Damage is **per ray**. RPM is the attribute used by the firing loop, not the old catalog's human-readable rate string. Range is 1,000 and ray radius is 0.4 on all four templates.

| Base Tool | Damage × rays | RPM | Magazine | Reload seconds | Spread degrees |
| --- | ---: | ---: | ---: | ---: | ---: |
| Deagle | 35 × 1 | 600 | 7 | 1 | 2 |
| AK-47 | 10 × 1 | 600 | 30 | 1.5 | 0 |
| MP5 | 3 × 4 | 800 | 30 | 1.5 | 0 |
| Sniper | 100 × 1 | 600 | 1 | 2.5 | 0 |

AK-47 and MP5 currently have zero recoil vectors; a percentage recoil reduction on them would have no effect. Sniper's one-round capacity makes even one extra magazine round a substantial change. These facts rule out treating all base weapons as equally eligible for every affix.

### Extend versus refactor

**Extend:** existing round/deployment validation, shared chest viewer updates, synchronous item transfer pattern, DropWorld placement, Cash bounds, leased profile boundary, presentation helpers, existing combat/raycast and NPC routing.

**Targeted refactors required:** instance-aware ownership/materialization; capacity across item kinds; extraction routing for retained equipment; death policy independent of Tool parenting; instance ammo/reload resolution; name-keyed shop/respawn/hotbar adapters; nested persistence validation and transaction receipts; server cadence enforcement. Do not rewrite the gun controller, map, deployment, or Classic economy to introduce progression.

## 2. Proposed equipment instance model

Everything from this section onward is **proposed**, unless explicitly called a current constraint.

### Core separation

Use stable base definitions, immutable versioned modifier definitions, persistent instances, and temporary Tool projections. A Tool is a materialized view of an item, never the ownership record. Two `AK-47` Tools retain the same base name but have different GUIDs, affixes, gems, loaded ammo and revisions.

Use PascalCase fields/module names to match Scavenger. Definition IDs are stable machine identifiers, independent of display names. `EquipmentConfig` maps a new ID such as `ak47` to the existing Tool name/template/ammo definition. Do not change old `C.Items` IDs.

Proposed Luau type shape, not executable configuration or an assigned loot roll. `InstalledGemRecord` contains the gem fields described in section 5, without independent custody; its host supplies custody. A round-only record uses the alternative custody/location described below.

```luau
type EquipmentInstance = {
    SchemaVersion: number,
    InstanceId: string, -- server GUID
    DefinitionId: string, -- e.g. ak47
    DefinitionVersion: number,
    RarityId: string, -- e.g. rare
    RollTableVersion: number,
    Revision: number,
    Affixes: {{
        EntryId: string, AffixId: string, AffixVersion: number,
        TierId: string, Values: {[string]: number},
    }},
    SocketCapacity: number,
    Sockets: {{
        SocketId: string, SocketTypeId: string,
        Gem: InstalledGemRecord | false,
    }},
    LoadedAmmo: number,
    Ownership: {
        Custody: "Profile", OwnerUserId: number,
        Binding: "Account", ProtectionPolicyId: string,
    },
    Location: {Kind: "Stash"} | {Kind: "Loadout", SlotId: string},
    Origin: {Kind: string, SourceToken: string, CreatedAt: number},
}
```

Actual records contain only valid finite numbers, booleans, bounded strings and tables; validators further require integer revisions, counts and quantized roll parameters. For round-generated items, ownership instead identifies `Custody="Round"`, `RaidId`, optional `HolderUserId`, `Binding="None"`, `ProtectionPolicyId="raid_unsecured"`; location identifies a chest, death bag or raid backpack. Do not assign durable ownership merely because a player inspects or holds an item.

Invariants:

- Generate GUIDs with server `HttpService:GenerateGUID(false)`; use an independently unique raid GUID, not process-local `RoundId`, in origin/receipt keys. Reject collisions rather than replacing a record. GUIDs identify items; they do not authorize access.
- One record per item, one authoritative custody/location. Inventory/container/loadout maps contain references to that record. A Tool never adds a second inventory item. No copying or re-rolling on pickup, respawn, extraction, socket removal or reconnect.
- Profile ownership must match the containing profile UserId. Installed gems inherit host custody. Round items exist only in the server's round registry until an extraction transaction imports them.
- Structural `Revision` increments on modifier, socket, ownership and storage changes. Rapid ammo updates have a separate runtime sequence and do not invalidate modifier caches/quotes; `LoadedAmmo` is persisted through the ammo-save path. Workstation access requires quiescent combat state.
- `SocketCapacity` equals the number of actual socket entries. Socket IDs remain stable; arrays are ordered and dense. Installed gems are embedded records, absent from loose-gem inventory.
- Never persist effective stats, arbitrary callback code, Tool instances, CFrames or transient UI caches. Persist actual rolled values and the immutable affix/gem version that defines their meaning. Origin is bounded audit metadata, not a client-editable seed or unbounded history.

Proposed additive profile root:

```luau
Equipment = {
    SchemaVersion = 1, InventoryRevision = 1,
    Items = { [instanceId] = EquipmentInstance },
    LooseGems = { [gemInstanceId] = GemInstance },
    Migration = { Version = 1, LegacyWeaponIds = { [toolName] = instanceId } },
    OperationReceipts = { -- bounded by session/sequence retention policy
        [operationId] = { Kind = "InsertGem", ItemId = "...", ResultRevision = 2 },
    },
}
```

For the first release, `Location` is authoritative; loadout slot and ordered inventory indexes are derived and checked for duplicate references. If indexes are later persisted for speed, rebuild them from records on load. Equipment inventory revision covers moves, loose gems and item composition; wallet has its own revision for quote dependencies. Existing `Secured`, `CarriedItems`, `OwnedWeapons`, missions and other fields remain until migration adapters are retired.

### Proposed module boundaries

| Runtime location | Module responsibility |
| --- | --- |
| `ServerScriptService.Scavenger.EquipmentConfig` | Stable base IDs, immutable base-stat versions, equipment capabilities, template/ammo mapping and structural limits |
| Same server folder: `EquipmentRarityConfig`, `EquipmentLootConfig`, `AffixConfig`, `GemConfig`, `SocketConfig`, `WorkstationConfig` | Validated declarative registries, weights and policies; server owns generation and economics |
| Same server folder: `EquipmentGenerator`, `EquipmentStats`, `EquipmentValue` | Pure generation/validation/calculation; injected RNG and no remote or DataStore access |
| Same server folder: `EquipmentService`, `EquipmentTools` | Ownership reducers and Tool projection; `Service` remains round/access authority, `Ledger` retains commodity helpers |
| Same server folder: `EquipmentProjection` | Build authorized summary/detail/quote DTOs; distinct from the UI report's client `EquipmentPresentation` modules |
| Existing `Profiles`, with a focused `ProfileTransactions` helper if needed | Single aggregate writer, migrations, deep serialization, lease and durable receipts; no second profile owner |
| `ReplicatedStorage.Scavenger` UI modules | Types, formatting and rendering adapters only; finalized names follow the UI architecture report |

Initially transcribe the verified base attributes into versioned `EquipmentConfig.BaseStats` and assert template parity at startup/build validation. Effective stats always derive from that versioned baseline; never read a previously modified Tool as a fresh base. Tool templates still provide geometry, animations, view models and unchanged script mechanics. A mismatch disables affected materialization instead of silently changing weapon power. Future base rebalances create an explicit new version/policy.

## 3. Rarity and loot-generation architecture

### Configuration and balance policy

Introduce server-owned `EquipmentRarityConfig` with Common, Uncommon, Rare, Epic and Legendary IDs. Each entry contains `AffixCountWeights`, `AffixTierWeights`, `RollQualityPolicyId`, `SocketCountWeights`, `PowerBudget`, `ValuePolicyId` and `DisplayOrder`. Source-specific `EquipmentLootConfig` owns rarity weights; a tier itself does not have one universal drop probability.

| Rarity | Proposed role | Affix quality/count | Sockets | Probability/value policy |
| --- | --- | --- | --- | --- |
| Common | Baseline and legacy conversion | Zero random affixes for migrated/basic weapons | Zero for migrated/basic weapons | Source configuration supplies baseline weight/value; no migration windfall |
| Uncommon | Introduction to customization | Smallest positive affix budget, entry tiers | Lowest optional socket distribution | More accessible than higher tiers within an ordinary source |
| Rare | Noticeable specialization | Larger compatible set; better tier/quality distribution | Broader allowed distribution | Lower ordinary-source probability; larger potential sale value |
| Epic | Strong specialization with tradeoffs | Higher budget with the same interaction caps | Higher opportunity for compatible sockets | Restricted source weights; value follows actual rolls |
| Legendary | Scarce endgame discovery | Highest approved budget, never exempt from stat caps | Highest approved distribution | Scarcity and economy targets require playtest evidence |

These are ordering requirements, **not shipping balance numbers**. Apart from the neutral legacy baseline, no probabilities, bonus ranges, socket quantities or workstation prices are assigned by this report. Define numeric profiles in data and validate them before enabling drops. Require nondecreasing expected affix quality/count/socket opportunity and nonnegative finite weights, but do not require every higher-tier roll to dominate every lower-tier weapon.

Rationale for postponing numeric balance: current weapons differ in ray count, recoil baseline and magazine breakpoints; permanent protection also removes equipment-loss sinks. Measure PvP time to kill, solo/group boss damage, reload-adjusted DPS, extraction success, discovery time, Cash sources/sinks and storage growth before approving release values. Zero-affix/zero-socket legacy conversion preserves paid entitlements and avoids free random rewards.

**Naming decision:** honor this task's proposed Legendary equipment tier without renaming mission Mythic/Fabled or aliasing their identities. Add an explicit Legendary presentation entry in a later implementation phase, with a separately agreed color and tests. Until then UI shows the explicit label with the existing unknown-gray fallback. Equipment rarity must never derive from sale price or mission reward thresholds.

### Generation sequence

1. A validated server source selects an entry kind: existing commodity, equipment definition pool, or socketable-gem pool. Initially use an explicitly configured additional equipment roll or a deliberate replacement policy; do not silently change current Cash loot distributions.
2. Select an eligible base definition and rarity using that source's weighted tables. Future source context can include area or encounter difficulty; do not invent player-level scaling now.
3. Roll target affix count, eligible tier/quality and sockets within rarity, base capabilities and global structural bounds.
4. Select compatible affixes without replacement unless their registry explicitly permits bounded repeats. Validate after every addition against family exclusions, per-stat/family limits and total power budget.
5. Roll finite values using that immutable tier definition; calculate candidate stats and validate complete combinations, including reserved maximum gem headroom.
6. Assign identity/origin once and insert into the authoritative source container. Inspecting only reads this record. Transfer never calls the generator again.

The generator is pure apart from identity allocation: `Roll(definitionId, sourceContext, rng, registryVersion)` returns a validated candidate or a typed configuration error. Inject seeded RNG in tests; use server-owned RNG in gameplay and never accept client seeds. Set bounded attempts; if a requested count cannot be satisfied, use a declared lower-count outcome allowed by that rarity or fail generation with telemetry. Do not loop indefinitely, substitute a higher tier, or mint a second item during retries.

A unique source token identifies each chest roll and each boss claim/roll index. Repeated reward callbacks return/reuse the same result for that source token. Track distribution after compatibility filtering, since rejection can change nominal rarity/affix frequencies.

Value is computed server-side by `EquipmentValue`: base value plus bounded rarity/actual-affix/socket/gem contributions under a versioned policy. Zero/empty sockets and actual rolled strength can affect value; rarity is not sufficient. Never reuse the existing 50k/65k/150k **entitlement purchase prices** as unreviewed equipment sale values. Show estimate versus exact sale quote separately. Preserve all current commodity values and prevent buy/remove/sell loops from returning more Cash or materials than spent.

## 4. Affix registry and stat calculation

### Registry

Propose `AffixConfig` and pure `EquipmentStats` ModuleScripts under `ServerScriptService.Scavenger`. A normalized registry entry describes:

| Field | Purpose |
| --- | --- |
| `Id`, immutable `Version`, display/localization key | Stable persistent identity and meaning |
| `EligibleTypes`, `EligibleTags`, `ExcludedTags`, `RequiredCapabilities` | Weapon/class/base filtering; reject no-effect choices such as recoil reduction on zero recoil |
| `Tiers[TierId]` | Tier weight, per-roll-key min/max/step, roll distribution, cost contribution |
| `Modifiers` | Whitelisted `StatId`, `Operation`, `ValueKey`, optional recognized condition ID |
| `FamilyId`, `ExclusiveGroups`, `IncompatibleAffixIds` | Prevent duplicate families and explicitly conflicting combinations |
| `MaxPerItem`, `MaxPerFamily`, `StackGroupId` | Bound repeats, including matching gem contributions |
| `BudgetCost`, `InteractionGroups` | Constrain combined offensive/utility power, not just each isolated number |

Compile-time/startup checks reject unknown stats, asymmetric conflicts, invalid ranges/steps, missing capabilities, nonfinite numbers, unsupported operations and impossible rarity pools. Validate saved instances against the referenced immutable registry version. Unknown versions are quarantined, never rerolled or silently deleted.

Initial examples are data entries for damage percentage, rate-of-fire percentage, recoil scale, reload-time reduction and magazine capacity. Handling is deferred until it names a real supported mechanic such as equip delay; there is no generic handling statistic in the inspected gameplay code. Conditional procs, lifesteal and player-wide stacking are outside the first implementation. If added later, they need server event hooks and explicit evaluation scopes.

### One pipeline for affixes and gems

Normalize both sources into the same modifier type. Use a small operation set, initially `Flat` and `AddPercentBps`; no arbitrary stat override or unbounded multiplicative chains. Basis points are an integer precision format (10,000 = 100%), not a proposed bonus magnitude.

For scalar stat `s`:

```text
raw(s) = (base(s) + sum(Flat(s))) * (1 + sum(AddPercentBps(s)) / 10000)
effective(s) = roundForStat(clamp(raw(s), configuredMin(s), configuredMax(s)))
```

Apply clamps again after integer rounding if necessary. Perform aggregation in stable source/key order; keep full precision until the stat's declared rounding step. Magazine capacity is a positive integer with a declared rounding rule; seconds/RPM/damage stay finite in their allowed units. Lower recoil/reload time is better; higher damage/capacity is generally better. Display direction is metadata, not inferred from a plus sign.

For example only, base damage 10, flat +2, and additive +10% yields 13.2 before that stat's rounding. This arithmetic is not a recommended balance roll. Combining another +10% produces 14.4, not repeated percentage compounding.

Use a nonnegative recoil scale to multiply each base `recoilMin`/`recoilMax` Vector2 component, preserving negative yaw signs and valid min/max order; do not clamp signed yaw components to positive values. Represent vectors as numeric components in definitions/persistence, reconstruct Vector2 only at the Tool adapter. Accuracy/spread and recoil remain distinct stats.

### Stat-to-existing-mechanic adapters

| Canonical stat | Existing attribute / consumer | Required integration |
| --- | --- | --- |
| `DamagePerRay` | `damage`, server Blaster damage routing | Cache server effective value; preserve boss/bot/PvP routing |
| `RateOfFireRpm` | `rateOfFire`, client firing loop | Add server monotonic cadence accounting, bounded latency tolerance and rejection before ammo/hit processing; client timestamps cannot authorize extra shots |
| `MagazineCapacity` | `magazineSize`; currently also ammo definition `Magazine` | `InitializeAmmo`, `ReloadAmmo`, reload validator and client must read the same resolved capacity; ammo pack rounds remain a separate definition |
| `ReloadSeconds` | `reloadTime` | Capture item identity, revision and Tool materialization generation at reload start; cancel/revalidate on swap/destruction/ownership or stat changes |
| `RecoilScale` | `recoilMin`, `recoilMax`, client camera | Legitimate presentation benefit; do not treat client compliance as a security boundary |
| `SpreadDegrees` | `spread`, client/server ray directions | Preserve shared ray generation; many current bases have zero spread and cannot benefit from a reduction |

Keep `raysPerShot`, `fireMode`, `rayRadius`, aim assist, impulse and scope capability definition-only initially. In particular, changing MP5 ray count multiplies damage, target-processing work and network load; it is not an ordinary damage affix.

Use per-stat hard bounds plus an item interaction budget covering affixes **and installed/possible gems**. Evaluate burst damage, `damagePerRay × raysPerShot × RPM / 60`, reload-adjusted DPS, magazine breakpoints and minimum reload time. A valid individual modifier is not automatically a valid whole item. Prefer generation constraints and rejecting invalid workstation combinations over silently clipping promised bonuses; final clamps are defense in depth. UI breakdown explicitly identifies any cap and the applied effect.

Recalculate on definition/modifier/socket revision changes, not per shot or frame. Cache by `(InstanceId, Revision, DefinitionVersion, StatsRulesVersion)`; ammo changes do not recalculate max stats. Bind server Tool objects to IDs in a private lookup and verify actual custody, active player, equipped slot and materialization generation on combat requests. Client-visible GUID/stat attributes are mirrors. Continue current unmodified behavior outside Scavenger.

Shrinking capacity never grants or silently destroys ammunition. For the safe-area workstation, unload to compatible packs if the configured policy supports it and capacity permits; otherwise refuse the operation until ammo is consumed/unloaded. Never auto-fill on increased capacity, respawn or socket changes. Implement this policy before enabling magazine modifiers.

## 5. Gem and socket architecture

### Definitions and identity

Create `GemConfig`, `SocketConfig` and a pure shared modifier resolver. A gem definition has `Id`, immutable `Version`, `QualityTiers`, equipment/socket tags, modifier templates, exclusivity/stack groups and economy policy. Quality tiers are gem-specific IDs (for example Chipped, Polished, Pristine), distinct from equipment rarity; their numeric effects and weights require balance approval.

Loose gems are uniquely identified records: `SchemaVersion`, `InstanceId`, `DefinitionId`, `DefinitionVersion`, `QualityId`, rolled `Values` if applicable, `Revision`, ownership/location and bounded origin. A fixed-value quality needs only its immutable definition/quality reference. Installed records retain the **same** gem ID and quality; insertion does not generate another roll. Existing `C.Items.gem` remains salvage and cannot be inserted.

Socket capacity is rolled at equipment creation, bounded by rarity and definition. Each stable socket specifies a type/tag policy; gem compatibility requires the conjunction of equipment capability, socket type, gem quality restrictions, mutual exclusions, host-wide stack limits and total power budget. A generic weapon socket is sufficient initially. Locked/future sockets are explicit UI states, never inferred from a missing array entry. Socket expansion and rerolling are deferred operations with separate future policies.

### Workstation transaction

Initial workstation use is limited to a valid safe-area station, alive and not spectating, outside an active deployment, with the profile lease healthy and no firing/reload in progress. This is a **new access rule**, not the existing supply-market buy rule.

1. Server inspection returns compatible actions and rejection reasons. Client chooses host ID, gem ID, socket ID and operation only.
2. Preview validates custody, revisions, access, capacity, compatibility and Cash/material availability; server calculates before/after stats and an exact cost quote. Preview does not mutate, consume resources or expose random outcomes.
3. Commit supplies a server quote ID and operation correlation key. Server revalidates every dependency, access and lease, including wallet/inventory/host/gem revisions and rules version. Reject stale quotes with refresh data.
4. Atomically consume the loose gem and cost and embed that record in the host; removal atomically detaches it, charges cost and returns that same record to an allowed free inventory slot. Bump revisions, persist the aggregate and receipt, then acknowledge durable success.

Recommended removal policy: recover the unchanged gem for a configured Cash/material fee, with no chance roll or quality upgrade. Replacing a gem is either an explicit combined remove+insert operation with room for the returned gem, or two separately quoted operations; never overwrite/destroy it implicitly. If future removal destroys gems, require a distinct operation and explicit consequence in the quote.

`WorkstationConfig` supplies integer Cash/material cost formulas by operation, rarity, quality and socket state. No specific costs are justified yet. Costs must respect Cash overflow bounds and economic loop checks. A full destination rejects removal before payment. A failed or ambiguous save must not produce a free returned gem or refund followed by a later successful write.

## 6. Equipment ownership and extraction lifecycle

### Recommended initial policy

Preserve current protected permanent loadout behavior. Legacy/basic entitlements remain protected. Newly discovered equipment and socketable gems are **raid-unsecured until successful extraction**; equipping them, if enabled, does not protect them. After extraction, equipment enters persistent stash and can be selected for a protected, account-bound loadout on a subsequent raid. Moving a secured item into a raid backpack must not turn it into tradeable loot.

This conservative first release permits scavenging and death-bag recovery of new items without adding cross-profile transfers of already-persisted property. Permanent equipment trading, dropping secured gear, auction listings and loss-on-death secured loadouts are deferred until a durable escrow design exists. These are proposed product policies, not verified requirements; changing them requires revisiting persistence before implementation.

```mermaid
stateDiagram-v2
    [*] --> RoundContainer: server generates once
    RoundContainer --> RaidBackpack: validated take
    RaidBackpack --> RaidBackpack: equip or unequip retains risk
    RaidBackpack --> DeathBag: death or active departure
    DeathBag --> RaidBackpack: survivor takes same identity
    RaidBackpack --> ExtractPending: completed valid extraction
    ExtractPending --> PersistentStash: profile commit confirmed
    ExtractPending --> RecoveryPending: write outcome unknown
    RecoveryPending --> PersistentStash: receipt found on reload
    RecoveryPending --> [*]: no committed claim; raid loot forfeited
    PersistentStash --> ProtectedLoadout: safe-area selection
    ProtectedLoadout --> PersistentStash: safe-area deselection
    ProtectedLoadout --> ProtectedLoadout: death, departure or timeout
    PersistentStash --> [*]: durable NPC sale
    RoundContainer --> [*]: round cleanup
    DeathBag --> [*]: round cleanup
    RaidBackpack --> [*]: timeout
```

World container IDs and revisions are separate from item IDs. The same weapon retains its identity when the carrier changes; its holder/location revision changes. Round registry removal plus insertion into another round container remains a synchronous in-memory transfer. Persisted secured gear never enters those public round containers in the first release.

### Transition requirements

| Trigger | Required behavior |
| --- | --- |
| Chest or boss cache take | Reuse current round/alive/open-container/distance/sight/owner checks. Resolve item record by ID, check source/container revision and one-slot capacity, move once, notify all authorized viewers. Boss owner restrictions remain. |
| Carrying/equipping raid gear | One carried gear/gem occupies one shared slot, even when temporarily materialized/equipped. Installed gems occupy host sockets rather than extra backpack slots. Protected selected loadout is outside the 24-slot bag, matching current Tools; number of loadout slots is a separate explicit config decision. |
| Death | Remove raid Tool projections before `keepLoadout` can protect them. Use server `ProtectionPolicyId`, not parent or a generic `Equipped` flag. Transfer all eligible records, preserving rolls and loaded ammo, into a death bag after successful placement. |
| Drop placement failure | Keep records inaccessible in a forfeiture-pending round container and retry bounded placement using last safe position. Do not convert them into protected persistent items. At round cleanup apply explicit raid-forfeit policy. This closes the ambiguity of retaining a dead player's valuable new records indefinitely. |
| Manual Drop | Existing commodity discard stays unchanged. Equipment uses an explicit new operation, disabled initially or routed to a validated round bag. Destruction, if offered, has its own explicit confirmation and receipt. |
| Successful extraction | Freeze transferable raid records without yielding, mark player/claim pending and revoke Tool projections. Route existing commodities through current Cash/overflow-stash behavior; route gear and socketable gems to retained inventory. Commit retained IDs, commodity Cash, consumed raid references, tutorial/mission results and receipt as one profile operation. Show retained items separately from Cash earnings. |
| Stash capacity | Configure a bounded equipment/gem stash and check it before extraction can start. Reserve room for current carried retained items and prevent concurrent pickups/changes from invalidating the reservation during extraction, or cancel with a precise reason. No silent auto-sale/deletion or unlimited mailbox fallback. |
| Timeout or death during hold | Preserve current strict deadline/cancel rules. No promotion to persistent custody and no pending claim initiated after the deadline. A valid completion captured before the deadline may finish its durable write afterwards while the player is noninteractive; Results must not re-eliminate that pending extraction. |
| Departure/reconnect | Ordinary raid items follow current forfeiture/death-bag policy. Profile gear remains protected; pending commits reconcile by receipt. Reload only committed owned items; never restore a prior raid's unsecured records as protected gear. Do not grant another life from saved loadout state. |
| Shutdown/crash | Stop new commands, freeze extraction operations already accepted, drain the save worker within the shutdown window. Do not resurrect world containers on restart. Unextracted round-only discoveries can be lost under the explicit raid-forfeit policy; already acknowledged persistent changes must have receipts. |
| NPC equipment sale/purchase | Quote the **specific instance** and value; atomically update Cash, ownership and receipt. No sell-by-base-name ambiguity. Entitlement-backed baseline weapons are non-sellable/non-destructible initially; selling them while retaining a replacement entitlement would create a repeatable payout. Other eligible extracted instances may be sold. Existing weapon shop remains a basic-entitlement shop initially. Future randomized offers must be server-generated once per offer and survive purchase retries without rerolling. |

Tutorials currently use loot counts/value and mission thresholds; define new receipt fields `RetainedEquipmentCount`, `RetainedGemCount`, `CashLootCount`, `CashLootValue` and actual `CashEarned`. Decide deliberately whether equipment-only extraction satisfies existing objectives. Do not feed estimated gear value into Cash-earned missions accidentally.

## 7. Persistence, transactions and networking

### Aggregate persistence and failure model

Keep equipment, loose/installed gems, Cash, costs, entitlements and receipts in the **same leased player key** for the initial release. Add a monotonic profile-level `ProfileRevision` covering all durable writes, distinct from equipment inventory/item revisions. This permits an atomic workstation or NPC purchase/sale update. Do not introduce one DataStore key per item and assume separate player/world keys commit together. Roblox recommends aggregate player state and session locking for these consistency problems. [Roblox player data guidance](https://create.roblox.com/docs/cloud-services/data-stores/player-data-purchasing)

Replace independent equipment saves with a serialized profile mutation/save coordinator, extending `Profiles` and reducing Service's orchestration responsibilities. A proposed critical-operation protocol:

1. Verify profile loaded, session token and lease still valid, revisions/access and all resources. Acquire the profile's durable-mutation gate. Other inventory/Cash/claim commands return `Busy` rather than mutating through a yielding operation.
2. Build a deeply detached validated candidate plus durable operation ID/sequence and expected profile revision. Generate IDs/randomness **before** retryable DataStore callbacks. Stage changed items; do not expose useable pending rewards.
3. Submit one immutable aggregate snapshot through a single save worker. Transform checks session token, schema writer compatibility and expected profile revision; if the receipt already exists, return its committed result. Callback has no gameplay side effects, RNG or yields. A callback may be rerun.
4. Confirm the returned revision/operation receipt, then publish the candidate, unlock commands and send final success. Commit and receipt are inseparable. A retry reuses the exact candidate and operation ID, never repeats a debit or random roll.
5. On definite pre-write validation failure, discard staging without cost. On uncertain write outcome, freeze affected operations and reconcile via the same receipt/lease-aware update or next profile load. **Never refund, reinsert into a death bag, or retry with a new ID merely because a response failed.**

A lock in Luau prevents in-server interleaving; it does not make DataStore writes atomic across keys. Likewise, current `state.Saving` only serializes writes, not all state mutations. A full inventory/Cash operation coordinator and generation tracking are necessary for nested equipment state.

The worker serializes both critical commits and ordinary saves so an older snapshot cannot overwrite a later socket transaction. Track dirty generation versus last persisted generation; preserve unsaved changes made after a snapshot. Coalesce ammo/tutorial/UI preference saves rather than enqueueing one task per change. While a critical candidate is in flight, combat may update only a separate volatile ammo overlay; destructive reload/inventory consumption is gated. Merge that overlay into the next save after the receipt resolves. Workstation operations already require safe, quiescent combat; equipment purchase/sale should also be safe-area operations. Existing active supply-buy behavior needs an explicit coordinator adapter, without silently changing its rules.

Enforce a local lease deadline before **every** authoritative equipment mutation and before accepting another claim, with renewal headroom. Token mismatch or inability to renew freezes mutation; an expired old server must not continue handing out records while a new server loads the profile. Critical callbacks verify the current lock/expected revision, not merely cached ownership. Pending extraction records are excluded from the current generic `saveProfile` failure-drop path.

Loaded ammo remains a coalesced gameplay save for throughput, so crashes can roll recent ammo consumption back to the last snapshot. Document that bounded durability window; do not claim exact per-shot durability. Do not add ammo unloading/sale/conversion until its transactional policy prevents that window from becoming a repeatable Cash/item source. No acknowledged workstation or sale transaction may rely on that relaxed durability policy.

### Why initial policy avoids cross-profile duplication

Before extraction, a discovered item exists only in one server round registry. The extraction reducer removes it from transferable containers before any save can yield. A failed/uncertain claim never returns it to that registry. A crash ends that registry, and reconnect never reconstructs it. Secured items cannot enter another player's inventory in the initial policy. Thus profile A cannot restore a secured copy while profile B independently persists a public dropped copy.

If secured gear becomes transferable or raids become restartable, this argument no longer holds. Require a durable ownership/escrow state machine: prepare an immutable transfer ID, durably fence/revoke source custody, idempotently grant destination custody, finalize source tombstone and reconcile interruptions. Lock ordering prevents deadlocks; each callback verifies fencing and receipts. MemoryStore or a GUID alone is not durable transfer authority. Implement and fault-test that subsystem before enabling player trading or persisted-gear death drops.

### Storage validation and operating budgets

- Validate total item/gem/affix/socket counts, string lengths, IDs, revisions, ownership, finite numeric bounds, roll steps and immutable version references. Reject duplicate gem IDs anywhere in loose inventory/hosts; no host can install itself or reference another host's gem. Validate the complete graph before replacing live state.
- Preserve unsupported/newer records in a bounded quarantine and prevent their equip/trade/modification. Do not use the current `C.Items` filter to discard them. Invalid profile-level structure should fail closed with a recoverable diagnostic, not load empty defaults over paid items.
- Measure serialized profile size including existing fields, receipts and quarantine. Roblox currently documents 4,194,304 characters per key and read/write throughput constraints; `UpdateAsync` consumes both request budgets. Use conservative configurable application limits well below the platform maximum, check encoded size before commit, monitor budget/latency and bound retry queues with backoff/jitter. Do not persist full view DTOs or unbounded operation history. [Roblox DataStore limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)
- Keep stable session sequence/high-water markers when pruning receipts. Late retries from an expired session cannot create a new operation. Maintain durable extraction/migration dedupe markers for the period in which their source could be retried. Retention and max inventory limits are release configuration decisions, not arbitrary numbers embedded in service code.

### Networking and validation

Use dedicated versioned equipment actions or a namespaced action through the existing Scavenger transport; retain backward-compatible commodity payloads. Proposed commands: `InspectEquipment`, `PreviewModification`, `CommitModification`, `MoveEquipment`, `SelectLoadout`, and instance-specific `QuoteSale`/`CommitSale`. No client setter for rarity, rolls, owner, socket capacity, stats or prices.

Accept only small allowlisted request records with bounded depth/array/string lengths and finite values. Reject extra mutable-data fields rather than merging client tables. Validate player/profile/lease, status, station or open-container access, ownership, source context, revisions, capacity and currency on the server. Use per-player/action rate limits plus a total budget; prompt activation is also untrusted. This follows Roblox's boundary-validation guidance. [Securing the client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)

Send list summaries only for the player's inventories and authorized nearby/open containers. Inspection details are on demand; full stash lists are paged with bounded size and revision-aware cursors. Publish changed IDs/removals after commits, with aggregate version/sequence and a full resync path for gaps. Never broadcast every player's private inventory, roll seed, lease token, future loot or audit trail. Replicate only effective Tool attributes needed for legitimate firing/presentation to other gameplay clients. Network-byte ceilings/page sizes are measured configuration, not assumed from RemoteEvent limits.

## 8. Read-only UI contract, compatibility and migration

### Equipment presentation contract v1

This is a **projection**, not the persisted record. UI may cache/copy it for rendering but cannot write it back. `EquipmentProjection` on the server constructs new primitive-only tables. Shared client metadata may format/localize them; it cannot choose authoritative stats or action availability.

The separate UI architecture report, `Scavenger/EQUIPMENT_UI_ARCHITECTURE.md`, section 5, was read and reconciled against this proposal. It requests opaque identity/revision, comparison categories, ordered statistics and breakdowns, variable affixes, stable sockets and authoritative quotes. The mapping below supplies those consumer requirements; field signatures remain proposed until implementation review. Its safe fallback, explicit unknown-versus-empty distinction and check-result requirements are included here.

| Contract part | Proposed fields and semantics |
| --- | --- |
| Envelope | `ContractVersion`, `SnapshotSequence`, `InventoryRevision`, `RulesVersion`, `RequestId`; obsolete responses are discarded |
| Item summary | `ViewKind=Equipment`, `InstanceId`, `Revision`, `DefinitionId`, `DisplayName`, `Description`, `Icon`, `Rarity={Id,Label,DisplayOrder,PaletteKey}`, `EquipmentType`, `ComparisonCategory`, optional `EquippedSlotId`, `LocationLabel`, `RiskLabel`, `AffixCount`, `SocketCapacity`, `InstalledGemCount`, `Capabilities`; commodity/definition views have separate discriminants without fabricated instance IDs |
| Inspection | Summary plus `DetailStatus` (`Complete`, `Unavailable`, `Unsupported`), `EvaluationContextId`, ordered `Stats`, `Affixes`, `Sockets`, `Capabilities`, and optional authorized `Comparison`; no owner UserId or server custody tables required. Empty arrays mean known zero only when detail is complete |
| Stat row | `StatId`, `Label`, `BaseValue`, `EffectiveValue`, optional `TextValue`/`ConditionLabel`, `Unit`, `FormatId`, `ComparisonBasisId`, `BetterDirection` (`Higher`, `Lower`, `Neutral`), `SortOrder`, `Breakdown[]`, optional `CapNotice`; scalar/vector format explicit |
| Modifier breakdown | `SourceKind`, `SourceEntryId`, `SourceLabel`, `Operation`, `RolledValue`, `AppliedValue`, `ConditionLabel`; link effects to stable affix/socket rows |
| Affix row | Stable `EntryId`, `AffixId`, `Label`, `TierLabel`, ordered effect descriptions, public roll min/max/current and condition text; no arbitrary client code or private generation weights |
| Socket row | `SocketId`, `Index`, `State` (`Empty`, `Occupied`, `Locked`), `SocketTypeId`, compatibility summary, optional lock reason and inserted gem summary including stable gem identity/quality/effects. V1 has actual rolled sockets only; do not add phantom locked sockets beyond capacity |
| Owned gem | `InstanceId`, `Revision`, definition/display fields, `QualityId`, `QualityLabel`, effects, `AvailableCount=1`, eligible actions/reasons; unique records are used initially rather than authoritative stacks |
| Station capability | `StationSessionId`, permitted `Operations`, `AccessStatus`, eligibility reasons and authorized equipment/gem summaries; validity ends on leave/death/deployment/destruction, independently of marketplace tokens |
| Action capability | `ActionId`, `Enabled`, stable `ReasonCode`, readable `Reason`, optional `RequiresQuote`; advisory UI state, revalidated on command |
| Comparison | Reference item ID/revision/category and explicit none/incompatible state plus ordered server-computed stat deltas in the same evaluation context; only compare allowed categories, do not invent a universal equipment score |

Read requests use `{RequestId, InstanceId, ContextId}` and can only inspect owned items or records in the currently authorized container session. Return `NotFound`, `AccessDenied`, `Stale` or `Unavailable` with a safe refresh instruction. IDs learned through an old chest view do not grant permanent inspection rights.

Workstation exchange:

```text
Preview request:
  RequestId, HostInstanceId, ExpectedHostRevision, Operation,
  SocketId, GemInstanceId?, ExpectedGemRevision?, StationSessionId

Server quote:
  QuoteId, RequestId, ExpiresAtServerTime, HostInstanceId, HostRevision,
  InventoryRevision, WalletRevision, RulesVersion, Operation,
  Dependencies[], Costs[], ConsumedItems[], ReturnedItems[], DestinationRequirements[], ConsequenceText,
  BeforeView, AfterView, Allowed, ReasonCode

Commit request:
  RequestId, SessionId, Sequence, QuoteId

Result:
  RequestId, SessionId, Sequence, QuoteId, Status, ReasonCode, Message,
  CommittedOperationId?, ResultRevision?, InventoryRevision?, ChangedItems[], RemovedIds[],
  Wallet?, Receipt?, SaveStatus?, ResyncRequired

Check-result request:
  RequestId, SessionId, Sequence -- original operation key, no new commit
```

`Operation` denotes the allowlisted action; `CommittedOperationId` is the unique durable transaction identity. Use `Status=Pending|Succeeded|Rejected|RecoveryRequired`; only `Succeeded` confirms durable success. Server session IDs here are protocol nonces, **not profile lease tokens**. Quotes are scoped to the requesting player, host, socket, selected gem and exact dependencies, including material records. They expire on server time; UI countdowns are informational. A quote does not reserve scarce resources unless explicitly marked and held server-side. Commit rechecks access and all revisions. Check-result uses the original key and returns the same receipt/outcome, even after its workstation UI closes; unknown/expired outcomes require an authoritative resync and never become an automatic new commit. On reconnect, an owner-only receipt query resolves a known operation ID under the newly acquired profile lease.

Use the existing `Scavenger.Action` dispatcher with an `Equipment` namespace and separate `ActionResult.Equipment` result envelope. Add logical open/close-station and check-result operations alongside inspection/preview/commit; protocol details are implemented by the server adapter, never by card components. Treat projected text as plain text or escape it before RichText rendering. Missing IDs/revisions disable mutation; unsupported details render unavailable. UI report terminology maps equipment/gem reference to `InstanceId`, revision to `Revision`, calculation version to `RulesVersion` plus `EvaluationContextId`, action availability to `Capabilities`, and opaque commit key to `(SessionId, Sequence)`. Both reports leave numeric limits, Legendary color and product policies as explicit review decisions.

Quotes return exact before/after values for deterministic gem operations. Future random rerolls may preview cost and possible outcomes, never an actual sampled outcome that the player can decline and repeatedly fish for. Inspection/comparison never mutates items. Shared rarity colors and icons are presentation-only. UI workstation open state must integrate with existing firing/input/cursor guards, and all close/death/spectator transitions must release it.

### Backward-compatible rollout

1. Add optional versioned `Equipment` data without changing the store name, UserId keys, Cash, Classic Coins, `C.Items`, existing commodity stash or purchased supplies. Propose the next aggregate `Version=4` with `Equipment.SchemaVersion=1` and `ProfileRevision`; this is a migration plan, not a change performed here. New writers explicitly recognize future schema versions and refuse unsafe writes.
2. Convert each existing `OwnedWeapons=true` entry into one deterministic **migration mapping** to a newly allocated GUID basic Common instance with no affixes/sockets and protected/account binding. Mint one protected starter Deagle similarly. Persist mapping + items + migration marker together under the lease; repeat migration returns the same committed mapping. IDs are generated outside retried callbacks. Do not mint a new weapon every respawn/reconnect.
3. Move `WeaponAmmo[name]` to the mapped baseline item exactly once, preserving current quantities. For fresh profiles retain the existing one-time loaded starter policy; migration must not refill a returning player. Two new same-base items have separate ammo. Keep the base-name ammo-pack compatibility mapping.
4. Maintain legacy fields as derived compatibility mirrors while shop/Tool/hotbar adapters switch to IDs. Legacy entitlement flags continue to mean basic ownership, not possession of every variant. Never iterate those flags to clone another baseline after the instance materializer is enabled.
5. `LegacyWeaponIds` lets old shop UI keep its owned check while purchases atomically create a baseline item and entitlement. Rehydration is idempotent by instance ID/materialization generation. Mark baseline records as entitlement-backed through immutable server policy and disallow sale/destruction/drop; a missing migration target is a repair/quarantine condition, never a reason to mint another saleable copy. Keep original Tool names for Blaster assets; use a separate display name in UI.
6. Drain incompatible old servers before enabling any schema writers. Older `clean`/`Save` code can preserve unknown fields yet still debit Cash without updating equipment, or overwrite name-keyed ammo; unknown-field preservation alone is insufficient protection. Disable critical features on schema mismatch.
7. Test migration against copied/synthetic records in an isolated environment. Rollback disables new generation/workstation operations while retaining an equipment-aware reader/writer; reverting to Version-3-only code after records exist is unsafe. Do not delete new fields to roll back a feature.

Legacy commodity IDs remain transient. A temporary tagged view adapter distinguishes `Commodity`, `Equipment` and `SocketGem` entries; do not make `Ledger.ItemId` collapse equipment into aggregate counts. Keep `Unsecured` as a commodity-only compatibility projection, derive total occupancy from commodity records plus raid equipment/loose gems, and assert counts match records at every commit. `L.Value`, `L.Secure`, `Profiles.clean`, `DescribeInstances`, capacity checks and results must dispatch by item kind rather than treating a new equipment table as an old supply table.

## 9. Recommended implementation phases and acceptance gates

| Phase | Work | Required evidence before proceeding |
| --- | --- | --- |
| 0. Decisions/contracts | Agree risk/protection, loadout/stash limits, tier naming, extraction objective semantics, numeric release config and UI DTO/quote version | Reviewed contracts and config invariants; saved-place drift resolved separately by its owner |
| 1. Pure domain modules | Add versioned base definitions, rarity/affix/gem/socket registries, validator, generator, stat/value resolvers; no live drops | Seeded generation, invalid registry cases, finite bounds, no-effect filters, conflict/stack/power budgets, distribution after rejection, definition/template parity |
| 2. Profile identity/migration | Add deep serialization, profile coordinator/receipts, lease fencing, quarantine, legacy migration and instance ammo with feature flags off | Idempotent repeated migration, future-version handling, size bounds, same-server reconnect fencing, retry and commit-then-response-loss fault injection; existing Cash/supply/mission regressions |
| 3. Basic Tool adapter | Materialize Common baseline instances, identity-aware shop/respawn/hotbar; retain current mechanics | Two same-base instances survive equip/swap/respawn with different ammo; no extra refill; server cadence/reload validation; existing Classic, spectator, boss/bot behavior |
| 4. Raid discoveries/extraction | Enable limited test-source equipment/gems, shared capacity, death bags, extraction retention and private projections | Simultaneous take succeeds once; equipped raid loot still drops; placement failure; deadline/death/extraction/disconnect races; full stash; ambiguous save never returns claimed items to world |
| 5. Workstation | Deterministic insertion/removal and exact sale quotes, safe-area access, durable results | Replayed/stale/cross-player quotes rejected; full bag/insufficient funds; duplicate gem IDs; host removed mid-request; refund/consume correctness on every fault point |
| 6. UI/gameplay rollout | Integrate separate UI architecture, instrument distribution/DPS/economy/payloads, approve numeric policies, enable gradually | Actual Studio desktop/touch/gamepad layout/input, multiplayer contention and private payload tests; isolated published persistence/reconnect/shutdown tests; measured balance and budget headroom |
| Later | Conditional affixes, armor/player stats, socket expansion, secured-gear loss/trading | Separate scoped designs, combat semantics and durable escrow/fault tests before enabling |

Use existing `Scavenger/tests/run.py` Luau doubles for pure/state/transaction regression coverage and the existing read-only place-sync audit for export parity. Add meaningful property/conservation tests: every source identity is in exactly one location; insertion/removal conserves gem IDs; Cash changes equal quoted debits/credits; no callback retry changes rolled values; no committed operation pays twice. Exercise save failures at each transition, including an operation committed remotely whose response is lost. These future tests are requirements, not tests executed by this investigation.

## 10. Risks and unresolved decisions

| Risk / decision | Recommended resolution or release gate |
| --- | --- |
| Protected versus losable secured gear | Start with protected/account-bound persistent gear to preserve current expectations. Loss-on-death or trade is a larger economy/escrow change; require explicit product agreement. |
| Infinite progression inventory | Approve bounded equipment/gem stash and loadout-slot limits with UI; block collection/extraction appropriately rather than silently deleting or adding unlimited overflow. |
| Common versus neutral legacy display | Use explicit Common for migrated equipment only; preserve neutral fallback for old commodities lacking a rarity. |
| Legendary versus existing Mythic/Fabled | Keep equipment IDs separate; agree a Legendary palette entry and update fixtures deliberately. Do not rename mission tiers. |
| Weapon balance | Approve tier weights/counts/ranges, interaction ceilings and economic values using real MP5 rays, Sniper capacity and PvP/boss playtests. Current 600-RPM Sniper attribute is not sustained one-round/reload DPS. |
| Recoil/handling promises | Camera recoil is client-controlled; no-effect filters are necessary for zero-recoil bases. Handling affixes remain unavailable until a concrete mechanic exists. |
| Name-based assumptions | Audit every Tool clone, respawn, hotbar, ammo, animation/view-model and generic Tool-drop path before variants are usable. Preserve names as base identity only. |
| Crash/save uncertainty | Distinguish unextracted raid loss from acknowledged persistent progress. Receipts, immutable candidates, mutation fencing and no world rollback after ambiguous commits are mandatory. |
| Ammo durability/capacity reductions | Keep current coalesced-save limitation explicit. Defer unloading/conversion until durable anti-loop semantics exist; never auto-fill expanded magazines. |
| Objective value semantics | Decide whether retaining equipment completes collect/extract and value-threshold missions. Cash earned and retained estimated value must remain separate. |
| Rebalance/retired definitions | Preserve immutable roll definitions; apply explicit versioned migrations for stat changes. Unknown content stays quarantined, not rerolled. Decide whether future base rebalances affect existing gear before changing definitions. |
| Existing source drift | Two SchoolBot exports differ from the saved place. Do not hide this by running `sync_place.py --write` as part of architecture work. |
| Live persistence confidence | This investigation performed no live-save, multiplayer, physics or performance tests. Those are implementation acceptance gates, not assumptions. |

The implementation can begin with pure registries and an identity adapter once these contracts are reviewed. Enabling randomized drops should wait for the profile, extraction and ownership gates; otherwise new gear could be cashed out, merged by base name, accidentally protected on equip, or restored twice.
