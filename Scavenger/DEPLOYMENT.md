# Randomized deployment and personal extraction

Each round draws a feasible participant count before selecting players. The
existing oldest-participation queue selects the participants; random order breaks
ties. Unselected players retain their priority and wait/spectate until the next
round. A late join cannot expand the chosen population or replace a consumed
start. One living scavenger keeps the round running and can loot and extract.
Extraction must finish before the 600-second deadline; global toxic gas eliminates
anyone left at timeout, with no loot payout and no protection from location.

## Balance

Edit `ReplicatedStorage.Scavenger.Config.SpawnSettings` (export:
`Config.luau`). Defaults:

| Setting | Default | Meaning |
| --- | --- | --- |
| `PlayerCountWeights` | `{[1]=5,[2]=20,[3]=50,[4]=25}` | Relative weights for feasible counts |
| `InteriorSpawnChance` | `0.05` | Independent round chance to replace one exterior assignment |
| `InteriorExtractionMinDistance` | `180` studs | Minimum travel from an interior start to an exterior exit |
| `InteriorLootMinDistance` | `30` studs | Minimum distance from an interior start to any loot container |
| `HideSpawnMarkers` | `true` | Required privacy invariant; disabling fails initialization |
| `PersonalExtractionMarkers` | `true` | Required privacy invariant; disabling fails initialization |
| `MaxPlayersPerRound` | `4` | Existing round capacity, outside `SpawnSettings` |
| `SpawnSafetyDistance` | `65` studs | Existing minimum separation between deployed starts |

Only positive finite weights for integers from one through the minimum of ready
players, valid exterior capacity and round capacity participate in the draw.
With two available players, the weights normalize to **20% one / 80% two**.
With one ready player, one is the only feasible count and has **100%** conditional
probability. The 5% solo frequency applies when all four counts are feasible.
Zero feasible weighted counts leaves the server in Intermission. No player is
fabricated and no fairness priority is consumed by a failed plan.

## Locations and allocation

`ServerScriptService.Scavenger.DeploymentConfig` holds private start metadata:
unique `Id`, `Position`, `Yaw`, `Region`, `Interior`, and `Enabled`. Existing
exterior transforms are read from the preserved legacy `Start1`–`Start4` parts
in **ServerStorage**, through explicit `LegacyName` metadata. There is no
position-index or alternating-side allocation rule. New starts can omit
`LegacyName` and use their configured transform directly.

Valid exterior candidates are shuffled and selected without replacement. Both
same-side and opposite-side deployments are possible. Overlapping/too-close
candidates cannot expand capacity. Disabled, obstructed or unsupported candidates,
and candidates without a suitable extraction, do not count toward capacity.
Duplicate IDs are ignored. The interior facility candidate is validated for a supported
footprint, character clearance, distance from containers, and a computed walkable
route to `EscapePosition`. That route is a safety check; players are free to take
any route. Conservative spatial checks fail closed.

An independent 5% roll can replace exactly one chosen exterior slot with one
valid interior candidate. Participant count stays fixed. Multiple interior
candidates are supported, with a maximum of one used per round. Invalid interior
candidates leave the exterior plan intact. No activation, count, start name or
allocation is announced.

## Extractions and privacy

Extraction definitions use stable IDs, enabled status and region metadata. Their
existing physical models are found by `Id` or explicit `LegacyName`, preserving
manual placements. Add an authored model with `Pad`, `Beacon` and
`Beacon.Extract`, then add its definition to extend the system. West starts use
East exits and East starts use West exits through `OppositeRegions`; configure
new opposite-region mappings as the map expands. Interior starts can use any
enabled exterior exit at least the configured minimum distance away.

Among eligible exits, assignment chooses randomly from those least used in this
server. Provisional assignments consider the other selections in the same plan;
usage is committed only for deployed players. Counts reset with the server.

Private server state stores each player's assigned zone. Each player's existing
Update snapshot contains only their own exit's ID, name, position and round, or
`false` outside active participation. It contains no start, allocation or count.
Spawn coordinate lists have moved out of replicated Config. Legacy spawn pads
and their labels are reparented to ServerStorage in the saved place and migrated
there at initialization for older places. The existing map registry rejects
starts and extraction objects, including public tags and metadata overrides.

`ExtractionPresentation` creates one local map proxy, beacon, label and prompt
from that private snapshot. The existing minimap and world-map canvas display
that same proxy. Public extraction anchors stay invisible/inactive on the server;
no shared effect changes with assignments. Spectating, elimination, extraction,
character removal and round completion remove the local presentation. Spectator
camera targets never supply extraction data. Normal spectator viewing remains.

The local prompt sends only `Extract`. The server selects the stored destination,
ignoring supplied destination arguments, and checks assignment identity,
membership of the current map, disabled state, phase/deadline, live participant
state, distance, line of sight and pad bounds. Those checks run throughout the
existing six-second channel and again when payout commits. Damage and movement
still cancel extraction. Assignments/channels are cleared on round end and
departure. Marker hiding supplies no authorization.

## Changed files

| Files | Purpose |
| --- | --- |
| `Deployment.luau`, `DeploymentConfig.luau`, `DeploymentWorld.luau` | Server policy, private metadata and map validation |
| `Service.luau`, `Config.luau` | Lifecycle, fairness integration, assignment validation and balance |
| `ExtractionPresentation.luau`, `Client.client.luau` | Personal map/physical effects and private HUD wording |
| `MapConfig.luau`, `MapCoordinates.luau` | Export existing map modules; remove spawn symbol and add privacy filter |
| `integrations/ServerScriptService.Scavenger.MapRegistry.luau` | Export existing registry and prevent private location publication |
| `integrations/StarterPlayer.StarterPlayerScripts.MapClient.luau` | Preserve current map UI, show personal exit only, remove spawn legend |
| `BuildMap.luau`, `GameplayQA.server.luau`, `DeploymentQA.server.luau` | Future generator privacy and optional Studio validation fixtures |
| `tests/deployment_runtime.luau`, `tests/runtime.luau`, `tests/client_runtime.luau`, `tests/spectator_runtime.luau`, `tests/run.py` | Deterministic feature and integrated regression checks |
| `tools/sync_place.py`, `tools/validate_deployment_place.py`, root `SOO Scavenger.rbxl` | Install modules/sources, privatize legacy pads and verify preservation of existing map properties |
| `.gitignore`, `README.md`, `TESTING.md`, this document and `validation/2026-10-21/deployment/` | Temporary-tool exclusion, instructions and evidence |

The workspace also contains concurrent death-bag/spectator edits. They are
preserved and included in combined checks; their extra files are outside this
feature's change list. Loot values, prices and persistence schema are unchanged
by the deployment feature.

## Validation and release limits

See `validation/2026-10-21/deployment/README.md` for executed results. The CLI runs
the actual exported modules with deterministic Roblox API doubles. It cannot
validate real imported collision, navigation, replication, streaming or rendering.
The authored interior candidate must pass the real Studio geometry probe before
release; an invalid candidate remains unavailable rather than spawning unsafely.

Required Studio pass (open the updated root RBXL; do not rerun BuildMap):

1. Run the disposable `DeploymentQA.server.luau` as a temporary server Script
   during Play. Confirm four exterior starts and at least one interior candidate
   pass the real engine checks. Remove the fixture afterwards.
2. In a disposable session, force each count with `PlayerCountWeights={[n]=1}`
   before the next round. Use 1–5 real clients. Verify distinct starts, queue
   priority and no count/start announcements or symbols. A solo must be able to
   loot and extract; one remaining survivor must keep the normal timer.
3. Set `InteriorSpawnChance=1` temporarily to test the hall start. Walk out
   without teleporting, inspect clearance/nearby loot/sightlines and reach either
   distant exit. Test `0` as well. Restore default `0.05` and count weights.
4. Compare two clients' minimaps, world maps, world beacons and prompts. Each
   shows only its own assigned exit. Visit the other exit and confirm no payout;
   forged requests must still use the server assignment. Check damage, movement,
   walls, exact deadline and disabled/removed zones during extraction.
5. Kill, extract, reset and disconnect clients while others remain. Join during
   Active and while characters/profile loads are pending. Verify waiting priority,
   spectator camera/control behavior, absence of inherited target markers and
   clean transitions across multiple rounds. Include streaming and touch screens.
6. Exercise shared chests, medical items, inventory, death bags, marketplace,
   NPC/boss combat/rewards and timeout elimination. Test persistence/reconnect/leases
   and lobby teleport in a private test experience with separate test data.

No engine playtest, publication or live persistence result is implied by CLI
success. Probability and map pacing still need real multiplayer balance testing.
