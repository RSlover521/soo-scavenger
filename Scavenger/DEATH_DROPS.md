# Selective player death drops

During an active Scavenger round, a participant's eligible backpack contents move
into a public bag near their death. Hold the normal search prompt to open the
existing Loot/Backpack window. Take selects one instance, and unselected items
remain available to other survivors. There is no map marker or announcement.

## Existing systems reused

`Service.States[player].Unsecured` contains slot counts; `BackpackItems` indexes
the same carried inventory by server-issued instance ID. They are two views of
one inventory. `Ledger.TakeInstance`, capacity checks, chest sessions, remotes,
item presentation, and the client's existing two-panel window are reused.
Medical and treasure chests still roll their original tables and remain
inspectable when empty. Player bags disappear when emptied.

`Secured` is the existing independent stash. `OwnedWeapons`, `WeaponAmmo`,
physical loadout Tools, and profile leases retain their existing roles. No new
inventory, profile format, equipment penalty, or UI is introduced.

## Eligibility and equipment protection

`Ledger.DeathItems` selects authoritative `BackpackItems` records.
`Ledger.DeathEligible` excludes records with `Purchased`, `Persistent`,
`Protected`, `Equipped`, or `Secured` set. Eligibility never uses item category:
an ordinary bandage can drop while a purchased bandage of the same type stays.
Partial ammunition keeps its actual units and provenance when reloaded or moved.

Current equippable weapons are Roblox Tools managed outside `BackpackItems`.
Existing `keepLoadout` moves those Tools from both Character and Backpack to the
server loadout, and `restoreLoadout` returns them after respawn. Consequently,
equipping/unequipping never makes a weapon eligible for this feature. Loaded
ammunition and purchased weapon ownership are untouched. There is no separate
scavenging armor/equipment-slot system in this revision. The per-record exclusion
flags also protect equipment if later server code represents it in the backpack;
clients cannot set those flags through the inventory remote. No extra equipment
tracking is required for the current representation.

Purchased supplies remain in the same backpack on death/departure and continue
through the existing purchased-item save/restore flow. This intentionally
supersedes the old marketplace behavior that dropped purchases on death.
Ordinary scavenged supplies remain eligible. Secured stash never enters a bag.

## Ownership and shared containers

Placement and inventory commit do not yield. The world object is created first;
`Ledger.CommitDeathItems` validates every selected identity/count before removing
any original record. Failure to find a safe position retains the original
inventory. A repeated death callback cannot transfer the same records again.

Player bags register in the same `contents` table as chests, with `Kind`, the
current round, a unique container ID, and the original item IDs. Their prompt
calls `Service.Loot`; `Service.Pickup` is a compatibility alias that also opens
the selective window for player bags. Owner-only Commander caches retain their
existing recovery behavior.

Every Take validates alive/active/non-spectating state, round/deadline, open
session, model existence, distance, line of sight, instance existence and free
slots. Clients supply only identities. Removal/insertion is the existing
non-yielding server transaction; competing or replayed claims for an instance
can succeed only once. Container IDs prevent old requests targeting a later bag
even if the same item is scavenged again. All current viewers receive remaining
contents, or `Container=false` when the bag is removed.

An empty bag, round end, next-round reset, external destruction, or server
shutdown detaches its registry/hold state and removes its world prompt. The
existing client closes the Loot view and restores input when a container goes
away; a manually selected Backpack view stays usable. Player departure clears
their viewer/hold references while public bags remain for other survivors.
Phase changes freeze transfers before cleanup. A pending death observed during
Results forfeits only eligible records under the existing death-loss rule and
never creates an inaccessible Results bag.

## Placement and limits

`DropWorld` reuses the anchored gold fabric bag. It tries 17 bounded nearby
locations, checks floor slope, footprint support, standing space and direct
access, then tries the last valid in-map player position. Queries exclude the
dead character and other bags. Actual collision overlap avoids false rejection
from the facility's large hollow mesh bounding boxes. The invisible query probe
is destroyed before the placement function returns, including query errors.
See the [Roblox spatial-query contract](https://create.roblox.com/docs/reference/engine/classes/WorldRoot#GetPartsInPart).

If every candidate fails, no items are removed and no unreachable bag is spawned.
Ordinary retained loot remains subject to the existing next-round reset;
this is not new persistent recovery storage. Stairs, slopes, moving bodies,
Terrain and mesh collision fidelity still require real Studio validation.
No physics, navigation markers, extraction assignments or spawn allocation are
added by this feature.

## Modified files

- `Ledger.luau`: per-record eligibility and atomic death ownership commit.
- `Service.luau`: shared bag containers, selective transfers, provenance retention,
  viewer synchronization and lifecycle cleanup.
- `DropWorld.luau`: bag placement, static visual and normal search prompt.
- `Client.client.luau`: neutral Loot wording in the existing chest interface.
- `tools/sync_place.py`: install/synchronize the new server module.
- `tests/runtime.luau`, `tests/marketplace_runtime.luau`,
  `tests/client_runtime.luau`, `tests/death_drop_runtime.luau`, `tests/run.py`:
  updated fixtures and deterministic regression coverage.
- `GameplayQA.server.luau`: selective death-bag recovery in the optional Studio harness.
- `SOO Scavenger.rbxl`: synchronized runtime exports and required modules.
- `README.md`, `TESTING.md`, `HANDOFF.md`, `MARKETPLACE.md` and validation evidence:
  current behavior and remaining checks.

The workspace already contained unsynchronized spawn/extraction development,
including Service dependencies on Deployment modules absent from the saved
place. Saved-place synchronization uses the existing exporter to include those
current exports/dependencies and its existing private-spawn migration. Concurrent
spectator development also added dependencies during integration. This
feature does not edit spawn allocation, extraction assignment, map geometry,
Classic combat, boss logic, prices, loot tables, or profile schemas. The saved
pre-sync place is retained at `.scratch/death-drops-before.rbxl` locally.

## Validation

The recorded combined run passed 660 deterministic checks and compiled 54 Luau
files. Run:

```text
python Scavenger/tests/run.py --luau /path/to/luau --report Scavenger/validation/2026-10-21/death-drops/automated-results.json
```

The report records actual checks and source hashes. These execute real exported
Luau against deterministic Roblox API doubles; they do not certify physics,
replication timing, rendering, touch, or live persistence. See the current
[validation evidence](validation/2026-10-21/death-drops/README.md).

### Required Studio pass

1. Cold-open the root place. Start a local server with at least three clients;
   keep a second survivor active while testing drops. Verify deployment and
   assigned extraction still work. Do not install BuildMap over the authored facility.
2. Search both a treasure chest and a medical chest. Verify individual Take,
   icons/names/descriptions/values, capacity feedback, closing, and input restore
   on desktop and touch layouts. Confirm an empty chest stays searchable.
3. Die first with no backpack loot, then with one ordinary item, then several
   valuables/medical supplies/ammo. Verify each eligible instance leaves the
   victim once and appears in a bag near the death location.
4. Repeat while holding a purchased weapon, with another Tool unequipped,
   purchased supplies/partly used ammo, secured stash, and any existing avatar
   gear. Confirm original loadout restoration, loaded rounds, ownership and
   protected supply quantities across respawn and the following round.
5. Have two survivors inspect the same bag. Each should see the same remaining
   instances. Take one, leave one, then race for the last item. Confirm only one
   player receives it, both windows update, and the empty bag/prompt disappear.
6. Fill a survivor's 24 slots. Attempt a Take; the item must remain and feedback
   must explain capacity. Free one slot and take exactly one item. Attempt stale
   or forged IDs, moving out of range/behind a wall, and taking as a spectator.
7. Test a viewer disconnect, the victim disconnecting, external bag removal,
   and round end while two windows are open. Verify windows close safely, old
   requests fail, no prompts/records remain, and the next round has fresh chests.
8. Die by a wall, under cover, on stairs, by a ledge, and in the void. Check bag
   access/last-position fallback, no global marker, and no leftover query probe.
9. Recheck spectator transitions, extraction cash-out, marketplace purchases,
   secured-stash sale, owner-only Commander rewards, and Classic mode. In a
   private published test with disposable profile data, reconnect after a death
   to verify purchases, secured stash, cash and loaded rounds persist once.
