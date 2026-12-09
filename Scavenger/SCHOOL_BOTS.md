# Hostile patrols at Alderbank

This replaces the former harmless ambient NPC implementation. Its five modules,
bootstrap call, invulnerability and ambient-only combat guards are removed.
The saved place reuses those five ModuleScript identities under SchoolBot names;
no unrelated instance is deleted, renamed or reparented. No ambient manager runs
alongside the hostile manager.

## Balance and configuration

Edit `SchoolBotConfig.luau` / ServerScriptService.Scavenger.SchoolBotConfig.

| Setting | Initial value |
| --- | --- |
| Target population / hard cap | 6 / 8 |
| Health | 80 HP |
| Melee damage / cooldown | 5 / 1.8 seconds |
| Melee range / wind-up | 4 studs / 0.4 seconds |
| Detection / maximum home pursuit | 30 / 50 studs |
| Patrol / chase speed | 8 / 10 studs per second |
| Alert reaction / lost-sight timeout | 0.8 / 4 seconds |
| Total chase limit | 20 seconds |
| Round grace / new-bot grace | 12 / 5 seconds |
| Spawn interval / replacement delay | 3 / 60 seconds |
| Successful spawns per slot per round | At most 3, including the initial bot |

Population=0 or Enabled=false disables bots. Each configured area receives at
most one bot, and the population cannot exceed eight. Lowering population removes
excess bots. Spawn budgets reset for a new round; there is no client control for
configuring population or requesting spawns.

The inspected weapons deal 35 damage per Deagle shot, 10 per AK-47 shot,
3 per MP5 ray with four rays per shot, and 100 per sniper shot. An 80-HP bot
therefore takes three Deagle hits, eight AK hits, seven complete MP5 hits if all
four rays connect, or one sniper hit. The commander remains 2,600 base HP and
48 damage per rifle hit; its service, scaling and reward code are unchanged.

The place has existing MaxHealth boosts, including the 2x health pass. It contains
no identifiable standalone armor damage-reduction system. Bot attacks use the
same server-side `Humanoid:TakeDamage` operation as existing weapon and boss damage,
preserving health boosts, health listeners and ForceFields. No armor attributes,
reduction percentages or replacement damage rules were invented. A separate
armor reduction cannot be engine-validated until such a system exists.

## State machine and combat authority

IDLE → PATROL → ALERT → CHASE → ATTACK → RETURN.

Bots pause between short patrol routes in their assigned room/hallway. Detection
selects the nearest eligible living participant with line of sight. ALERT gives
the player a short reaction window. CHASE uses pathfinding, follows a target only
on the assigned floor and within 50 studs of home, and gives up after sustained
lost sight, an escaped target, a changed character or the total chase timeout.
RETURN walks home before resuming idle/patrol; an unreachable return is removed
after 15 seconds instead of teleporting through geometry.

Only active participants in the current authoritative round qualify. Dead,
eliminated, extracted, waiting, save-failed, closing and spectating players are
excluded, including the same-round spectator latch. Anchored contained characters
and ForceField-protected characters are ineligible. The existing private spawn,
extraction, death-drop and spectator systems retain ownership of player state.

ATTACK is melee with a wind-up, not touch damage. At impact the server checks
round/deadline, current character and humanoid identity, health, range, protection
and a fresh collision raycast. Walls with CanQuery=false are still checked through
RespectCanCollide. A swing is consumed before TakeDamage, and a fixed next-attack
time prevents repeated callbacks or overlapping hits. No NPC attack remote exists.

Existing weapon argument, timestamp, ammo, shot and tag validation runs before
the new server damage bridge. The bridge accepts only registered living facility
bots and eligible active shooters. Bots are marked SOOSchoolBot on both Model and
Humanoid, have queryable bodies, and do not receive an invulnerability ForceField.
They do not carry the Target collection tag used by the old target resurrector,
and never have SOOBoss or the commander HUD/reward identity.

## Placement, access and navigation

Eight configured ground-floor homes were inspected against the existing facility.
Only the first six are enabled by the default population. The north-hall home is
at (-66, -125.2415, 170): Play testing found that the former x=-70 point failed
the exact furniture-clearance check. No map geometry was moved to accommodate it.

Spawn placement checks center/corner floor support and an exact collision probe,
which matters for the facility's merged meshes. It skips occupied or unsuitable
homes rather than forcing a spawn inside furniture. A new bot requires 32 studs
of clearance from all player characters. All player starts have 38-stud protected
zones, chest/trader anchors 13 studs, extraction pads 35 studs, and the commander
territory plus a small margin is excluded. All path segments avoid these zones.
Players inside these protected zones are not targeted. This deliberately keeps
tutorial chest interactions and extraction clear of regular-bot pressure.

Patrol paths stay inside a small square around home. Chase and return paths may
leave that square but remain in the 50-stud home circle on the same floor. Points
on other floors and routes through protected anchors are rejected. Floor-height
engine waypoints are raycast back onto the expected floor and converted to root
height for movement and arrival checks. Only walking routes are accepted.

NoCollisionConstraints allow players to pass through bots, including replacement
characters and newly added accessories. Removed character parts release their
constraints immediately. Bot self-collision is disabled, but player collision
groups and all existing map collision rules are preserved.

## Rewards, cleanup and performance

Regular bots drop **nothing**: no Cash, Coins, valuables, common items or mission
progress. Their weapon hits do not emit Tagged or Eliminated reward events.
Defensive exclusions in Scavenger/Classic counters, Classic coin rewards and the
global kill tracker also reject a mistakenly emitted facility-bot elimination.
Chest loot tables, rarity probabilities, mission definitions and boss loot are
unchanged. Killing bots still consumes ordinary ammunition.

AI updates run every 0.25 seconds and scans every 0.75 seconds. Only one path
computation can be outstanding globally. Requests are separated by 0.5 seconds
globally and 2 seconds per bot, with rotating update priority. Paths are never
recomputed every frame. Goal clearance probes are gated by that same request
budget. Patrol selection has at most four candidate samples per decision.

Blocked-forward waypoints, 3-second lack of progress, 4-second waypoint timeouts,
failed routes and 6-second solver timeouts stop movement and back off. Repeated
failures remove a bot after three attempts. Results from outdated jobs cannot
attach after state changes or removal. Death/removal destroys the rig, constraints
and path, cancels pending tasks, disconnects listeners, and unregisters its humanoid.
Round end clears the population; manager shutdown also stops its update thread and
player bindings. `SchoolBotService.Instance.Stats` exposes bounded activity counters.

## Changed files and validation

- Added SchoolBotConfig, SchoolBotPolicy, SchoolBotWorld, SchoolBotRig and
  SchoolBotService; removed AmbientConfig/Policy/World/Rig/Service.
- Bootstrap.server.luau initializes the hostile manager.
- Service.luau has only a facility-bot exclusion in its kill-count listener.
- Five integrations: canPlayerDamageHumanoid, Blaster server script, ShopServer,
  SubPlaceKillTracker and TDMServer receive narrow bot damage/reward handling.
- tools/sync_place.py registers the replacement modules and migrates their names;
  tools/validate_school_bot_place.py verifies preservation of unrelated place data.
- tests/school_bot_runtime.luau and tests/run.py add behavioral/regression checks.
- SOO Scavenger.rbxl contains the replacement. This guide and dated validation
  evidence are new. Other tasks' pre-existing changes remain in the shared checkout.

See `validation/2026-10-22/school-bots/` for the actual tests and limitations.
No publishing or production profile access is performed. Studio Play profiles
are session-only.

Before release, run a real 2–4-client session with full inventory, map, chest,
extraction, death-drop, boss and spectator flows. Compare Script Performance or
MicroProfiler with population 0, 6 and 8. Confirm replicated movement, concurrent
target selection, accessory/respawn pass-through, wall protection, ordinary weapon
kills and zero bot rewards. Test any future real armor reducer through its normal
server damage path. Single-client Play measurements and deterministic player
fixtures do not certify multiplayer load or armor that is absent from the place.
