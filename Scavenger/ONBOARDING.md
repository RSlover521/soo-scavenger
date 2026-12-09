# First scavenging experience

The existing round, inventory, marketplace and extraction services now drive a
small private objective panel. No map geometry, spawn weights, loot rolls,
prices, cash-out formula, combat requirements or spectator rules were changed.
The root place embeds the exported scripts; do not rebuild the map or use the
historical handoff ZIP. Existing uncommitted deployment/death-drop/spectator
work was retained.

## Tutorial and recovery

1. **Find:** first eligible deployment welcomes the player and asks them to find
   and search a chest. Interaction guidance follows keyboard, touch or gamepad.
2. **Collect:** a validated chest inspection teaches selecting **Take**. Opening
   or closing a chest does not count as collecting. Only a successful inventory
   transfer advances this stage; capacity and distance rules remain enforced.
3. **Risk:** a real pickup displays its existing item value and explains unsecured
   loot. The player can extract now or search the facility for higher rewards and
   greater danger. No combat is required.
4. **Extract:** the same compact panel asks the player to reach their assigned
   green marker, using the existing Map controls. Risk and navigation share the
   `Extract` milestone to avoid a timed or acknowledgement-based progression gate.
   If that player loses or consumes their loot, the objective asks them to collect
   again while preserving what they already learned.
5. **Success:** validated extraction with at least one scavenged item completes
   the tutorial. Results show actual loot value, Cash paid, item count, retained
   purchased supplies and any configured objective bonuses. Extraction must finish
   before the 10-minute server deadline. Global toxic gas eliminates everyone left
   at timeout, including players in buildings, underground or mid-extraction.

Empty extraction earns zero and leaves the tutorial incomplete. Death retains
the learned milestone and existing spectator flow. Round timeout, reconnect and
late joining never grant tutorial completion or additional participation.
Late joiners wait for the next eligible deployment. Successful extraction may
leave the player spectating until the current round ends; Market follows the
existing availability rules.

## Persistence and authority

`Profiles` adds `Tutorial` and `Objectives` to the existing DataStore record and
lease-protected snapshot alongside Cash, owned weapons, stash and supplies.
Unknown existing fields are retained. Missing or invalid tutorial data resumes
safely at Find. Tutorial milestones and one-time objective completion save when
earned; departure and periodic saves use the same existing path. Studio profiles
remain session-only. Live-service durability still requires published testing.
Drain older servers when deploying the new schema: their older profile writer
does not know to update the new fields alongside currency mutations.

Clients may request only **Skip** or **Replay**; stage, progress, reward and
completion requests are ignored. Skip persists a separate skipped flag. Replay
uses transient review state and never erases earned completion. Repeated review
requests do not enqueue profile writes. Guidance remains optional and never
blocks deployment. After completion, a concise core-loop reminder remains.

Open Help with **F1**, gamepad **D-pad Up**, or the touch **Help** button. Close
with its button, Escape or gamepad B. Its scrollable basics contain Skip and
Replay. Help releases the cursor and blocks weapon firing. Results release the
cursor once spectating ends; **N / Open Market** uses the existing market, and
Escape/B dismisses the receipt. Normal chest/map controls remain unchanged.

All progress hooks run after existing server validation. The payload is sent
privately to its player. It contains no spawn assignments, occupancy, opponent
locations or other players' extraction destinations. No tutorial world markers
are created. Only the existing personal extraction presentation is used.

## Optional objectives and rewards

`ObjectiveConfig.luau` owns three one-time milestones:

| ID | Requirement in one round | Default extra Cash |
| --- | --- | --- |
| SearchThree | Inspect three distinct normal chests | 0 |
| CollectThree | Successfully take three distinct normal chest items | 0 |
| ExtractLoot | Use assigned extraction with at least one scavenged item | 0 |

They award visible completion recognition by default, preserving current economy
balances. They do not form a repeatable quest or currency-farming system. Partial
round counters reset on deployment; completed milestones persist. Reopening the
same chest, replaying a pickup, recovering death bags, boss caches, purchases,
empty extraction and timeout elimination cannot farm these objectives.

An optional `RewardCash` per definition can be configured from 0 to 750 (the
existing bandage price). Completion flags and Cash commit synchronously and save
in one existing profile transaction. There is no claim remote. A cash-limit
overflow leaves a positive reward pending rather than truncating it or consuming
its completion flag. Test balance before enabling bonuses. Keep IDs stable;
changing IDs creates new one-time claims.

## Economy and pacing findings

Existing item rows already show real sell values and the backpack total. The new
`CarriedLootValue` excludes purchased supplies and matches the actual extraction
payable bag. Results reuse the existing ledger payout, never a second payout.
At the Cash limit the existing economy keeps loot in stash; results distinguish
secured value from Cash earned. Cash becomes ammo/medical supplies through the
results Market button or existing **N / Market** control after spectating ends.
The weapon shop remains **B**.

Affordable supply choices exist: Deagle ammo costs 600 Cash and a bandage 750;
the lowest valuable, Copper Wire, is 900. Weapon purchases begin at 50,000 Cash,
so a first successful perimeter run teaches supplies before weapons. No new
equipment or arbitrary prices were added.

All four authored exterior starts have a perimeter chest approximately 35 studs
away in the configured map. A read-only inspection of the open Studio place
confirmed the nearby chest placements. This is a distance assessment, not a
fresh collision/pathfinding test. Chests are shared and may already be empty;
there is no guaranteed personal loot or navigation arrow revealing valuables.
The rare interior facility start, opposite-side exit and ten-minute timeout are preserved.
If unassisted testers still wander, first adjust chest silhouette/visibility or
local signposting on existing approaches after measuring their routes. Do not
move hidden spawns, reveal occupancy or rebuild the facility automatically.

## Files authored or extended for this task

- Tutorial policy/persistence: `Tutorial.luau`, `Profiles.luau`.
- Objective policy/configuration: `Objectives.luau`, `ObjectiveConfig.luau`.
- Gameplay hooks and confirmed results: `Service.luau`.
- UI: `OnboardingUI.luau`, `Client.client.luau`,
  `integrations/StarterPlayer.StarterPlayerScripts.MapClient.luau` and the
  Help-open shooting guard in
  `integrations/ReplicatedStorage.Blaster.Scripts.BlasterController.luau`.
  The existing MarketplaceUI request bridge is reused without changes.
- Validation: `tests/tutorial_runtime.luau`, `tests/objectives_runtime.luau`,
  `tests/onboarding_runtime.luau`, `tests/onboarding_ui_runtime.luau`, existing
  `tests/runtime.luau`, `tests/client_runtime.luau`, `tests/run.py`.
- Packaging: `tools/sync_place.py`, `SOO Scavenger.rbxl`.
- Handoff: this document, README/HANDOFF/TESTING links and
  `validation/2026-10-21/onboarding/` evidence.

## Roblox Studio validation checklist

Use the current root place in a separate fresh Studio session. Do not overwrite
another developer's open place. Do not install historical QA scripts in a saved
or published game. Use two or more clients for privacy and spectator checks.

1. Fresh session/profile: deploy and read the welcome, mission and single Find
   objective. Discover a real chest without developer guidance; time the journey.
2. Open a chest by pressing E, tapping the touch prompt or pressing gamepad X. Check Collect guidance
   appears inside the loot window and normal item values remain readable.
3. Close without taking. Reopen; the stage stays Collect. Take one item and check
   its value, completion feedback and risk/extraction guidance after closing.
4. Fill the backpack; rejected pickups must not advance progress or consume loot.
   Try a stale item from a shared chest with a second player.
5. Choose continued scavenging or extraction. Check M / Map / gamepad Y shows
   only the local assigned green extraction marker. Try the other exit; the
   server must reject it. No enemy/spawn/tutorial loot markers should appear.
6. Start extraction, leave the zone, then take damage. Both must cancel. Complete
   the full existing countdown and compare results with exact inventory and Cash
   deltas. Repeated requests must grant no further Cash.
7. Extract with purchased supplies plus loot. Supplies stay in the backpack;
   carried loot value and Cash earned exclude their purchase/resale value.
8. Extract with no loot. Check zero earnings, clear feedback and resumable tutorial.
   Complete tutorial only on a later real loot extraction.
9. Die before a chest, after opening without taking, and after taking. Verify
   original death bag, loadout protection and spectator controls. Next deployment
   should resume; an empty returning backpack must be prompted to collect again.
10. Let the round expire before extraction completes. Check global toxic-gas
    elimination, lost unsecured loot, protected inventory and zero payout;
    tutorial progress must resume next round without granting completion.
11. Join mid-round. Verify waiting/spectator behavior, no extra life, no assigned
    marker and normal tutorial when selected in a later round.
12. Use Help, Skip and Replay. Skip must survive a save/rejoin. Replay must not
    erase completed tutorial or completed objectives. Normal rounds stay joinable.
13. Disconnect mid-tutorial. In an isolated published test environment, reconnect
    and verify milestone, completed/skipped state, Cash, supplies and objective
    claims persist together under the existing profile lease. Exercise save
    failure/stale lease paths without production profile data.
14. Inspect three different chests and take three items. Reopen one chest many
    times, retry stale pickups, recover drops and claim boss loot. Only eligible
    unique normal chest actions count; one-time milestones never pay twice.
15. Send malformed Tutorial stage/complete/reward payloads and invented claim
    actions. No progress or Cash should change. Repeated Replay must not save.
16. Finish extraction while another player survives. Check results and spectator
    controls coexist; Market explains waiting, then opens after spectating ends.
    Buy an affordable supply and verify actual server debit and inventory capacity.
17. Check desktop, 320px portrait and short phone landscape, with boss bar,
    inventory, full map, marketplace and weapon shop. Read text, scroll Help,
    select Skip/Replay, dismiss results and restore the original first-person
    cursor. Check keyboard, gamepad and touch on real hardware.
18. In a disposable isolated Cash-limit fixture, extract with loot and verify
    zero Cash paid, stash retained and honest results. Restore all fixtures.

## Next playtest

Use new players without coaching. Record seconds to understand the mission,
discover a chest, take an item and identify the assigned exit. Ask them to explain
what death risks and what extraction earns before they move on. Observe whether
they choose another chest or extraction and whether they can buy one useful
supply afterwards. Test both an empty shared chest and a failed first round.
Measure phone readability and optional objective interest before adding more
quests, rewards, map changes or tutorial interruptions.
