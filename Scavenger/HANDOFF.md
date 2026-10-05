# Scavenger migration checkpoint

Implemented directly in the existing deathschool classic school map. User requested a stopping point to shut down the laptop and migrate to cloud. Studio is stopped in Edit mode. No cloud publication was performed.

## Implemented
- Four starts: Northwest Walk (-300,-129.31,60), Southwest Walk (-300,-129.31,380), Northeast Parking (300,-130.67,60), Southeast Service Road (310,-130.67,370). All four had successful navigation paths into the school.
- 12 globally shared treasure chests and 2 medical cases placed on existing floors. Chests stay visibly open/empty until the next round. Perimeter, School, HighValue, and Medical loot tables are centralized in Config.luau.
- Unsecured inventory, shared recoverable death bags, preserved weapon loadouts, a secured stash, selling into the existing Coins/shop, and consumable healing supplies.
- Court Exit (-430,-130.67,260) and East Exit (330,-129.31,265). Start extraction with E, then remain inside for six seconds. Leaving or taking damage cancels. Securing is idempotent.
- Ten-minute rounds, one life, four participants per round; extra players wait and receive priority in following rounds. Living participants automatically secure loot at timeout. Extracted/eliminated players wait on the existing safe platform.
- HUD and inventory: E search/extract, V inventory, J heal, Y sell secured items at the safe area, B existing weapon shop.
- Seven valuables: Copper Wire 12, Pocket Watch 25, Vintage Camera 40, Silver Medal 55, Gold Chain 85, School Trophy 120, Cut Sapphire 180. Medical items: Field Bandage 8/30 healing and First Aid Kit 20/65 healing.
- Server-authoritative container claims, inventory changes, distance/line-of-sight checks, healing, selling, and extraction. Client requests cannot name arbitrary rewards.
- Published-server profile persistence with UpdateAsync session leases; Studio intentionally uses session-only data. Persistence has NOT been tested against live DataStores.

## Existing integrations
Preserved Blaster combat, StarterPack/weapon inventory, ShopServer/ShopClient, Coins, FirstPersonEvent, round-phase event, scoreboard settings, chat, and original Red/Blue spawn objects. ReplicatedStorage attribute GameMode="Scavenger" selects the new mode; original TDM source remains guarded in place. Disabled ToolDropSystem remains disabled. Original integration scripts are backed up in backup/.

Shop purchases and coins now survive Scavenger rounds; kill coin rewards are disabled for this mode. Purchased weapons are preserved during this server session. Weapon purchase ownership is not persisted across reconnects, matching the original shop's temporary ownership model; secured stash and Coins are persisted in the new profile.

## Test evidence and follow-up
Live keyboard E successfully looted a chest and displayed its open/empty state. Runtime harness passed 29 checks covering duplicate rejection, distant requests, death drops, preserved loadout, recovery, extraction cancellation on damage/movement, extraction/sale replay protection, timer securing, and ownership conservation. See qa-results.json and GameplayQA.server.luau.

The harness used one connected client and temporarily made that player an eligible survivor for death-bag recovery. Two-inventory ownership transfer was also tested in pure server logic. A real multi-client match remains necessary.

IMPORTANT: after the passing harness, an asynchronous existing Shop RoundPhase listener reset Coins. Fixed the real round-start call to skip reset in Scavenger; the previous synchronous test assertion had run before the event callback. This final fix still needs a fresh playtest with a delay after round transitions and a sale -> buy AK-47 -> death -> next-round retention test. Do not treat the old coin-survival assertion as conclusive.

Also fixed an existing ShopClient forward-reference error and protected a restricted scoreboard ping API call. Changed healing from H to J to avoid existing chat's H shortcut. These last small edits need a fresh playtest after migration.

Existing unrelated asset authorization failures affect sounds/animations. Existing SubPlaceKillTracker errors in this unpublished local place because it accesses DataStores immediately; Scavenger itself bypasses live persistence in Studio. Keys/vaults were intentionally deferred.

The implementation sources and integrations are saved locally. GameplayQA is a manual Studio-only harness and is NOT installed in the saved map. BuildMap is a one-time edit-mode builder and refuses to replace an existing ScavengerMap; do not rerun over manual placements. Scavenger-specific objects live under Workspace.ScavengerMap, ReplicatedStorage.Scavenger, ServerScriptService.Scavenger, and StarterPlayerScripts.ScavengerClient.

## Recommended next work
1. Open saved SOO Scavenger.rbxl and run a fresh playtest; verify delayed shop callbacks retain Coins and owned weapons.
2. Test with 2–4 real clients: unique starts, global chest contention, cross-player bag recovery, PvP/extracted protection, and round reset.
3. Verify published DataStore load/save, reconnect, session lease contention, and shutdown behavior before public release.
4. Review profile/save concurrency and economy balancing; add keys only after the main loop is stable.
