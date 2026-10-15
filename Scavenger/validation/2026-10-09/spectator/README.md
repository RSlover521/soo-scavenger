# SOO 2 — spectator implementation — 2026-10-09

The authoritative file modified is
`C:\Users\wxinc\OneDrive\Documents\ChatGPT\SOO Roblox Game Project\SOO Scavenger.rbxl`.
The root README identifies this saved place as authoritative. Historical ZIP,
backups and the published/Team Create Studio session were not edited. The two
connected local-file Studio windows were already in Play and were left untouched.
Reopen the saved root RBXL to load this revision; saving an older open session
could overwrite the new sources.

## Architecture inspected and reused

Scavenger Bootstrap initializes Service, whose States table, Participated/RoundId,
Status, used starts, Phase and Deadline own participation. Death/character removal
calls eliminate/Drop/keepLoadout; Secure handles extraction and timeout payout;
onCharacter restores loadout and protects the safe platform. StartRound deploys
from the existing priority queue; EndRound excludes completed players. LeaveRoom
uses the existing lobby teleport with retry handling. Ledger, Profiles and Config
remain unchanged.

Classic is the existing TDMServer: team selection, score broadcasts, intermission,
round countdown, results, five-second respawn and LeaveRoom teleport. It previously
allowed repeated combat respawns and had no one-life participant status. TDMServer
now owns a small status table in that same manager. Dead players retain their team,
respawn safely and sit out the current round. The existing results/round loop,
team scoring, durations, Coins rewards and shop reset remain. No Classic extraction
handler exists in this project. Classic's first team pick during a running round
remains allowed; Scavenger retains available-start joins before its cutoff.

The existing FirstPersonCameraClient only locked first person. The separate
LocalScript auto-equips on first person/scroll, and inv mobile owns the custom
hotbar. These now respect spectating. There was no existing spectator overlay.
The place has StreamingEnabled=true and PlayerSee makes characters persistent.

## Implemented behavior

- Server managers derive `SOOSpectating` and `SOOSpectateEligible`. These are
  replicated display/eligibility mirrors, not client-controlled participation.
  Scavenger preserves Eliminated/Extracted/Waiting and legitimate extraction
  rewards. A per-round latch locks capacity/cutoff-blocked Waiting players out
  until the next round, retaining existing queue priority.
- Only living deployed players can be targets. Previous/Next Activated buttons
  work with mouse/touch; left/right arrows switch unless typing or processed by UI.
  Stable Roblox Custom third person uses a 14-stud distance and supports orbiting.
  The overlay includes SPECTATING, display name, timer, a loading state and a
  no-active-players message. Zero targets use a neutral Scriptable lobby view.
- Target death, extraction, character loss and departure remove/reselect targets.
  A temporarily missing streamed character retains its eligible selection and
  shows loading. This avoids a deadlock where no root means no streaming request.
- The existing FirstPersonEvent accepts a spectator target UserId on its server
  side solely for streaming. Each manager validates spectator status and a living
  current participant, rejects self/arbitrary/malformed targets and sets
  ReplicationFocus to that participant's root. It never grants participation.
  Focus is cleared on target loss, spectator exit, round end and disconnect.
  This follows Roblox's [server-side replication focus guidance](https://create.roblox.com/docs/workspace/streaming).
- Spectator bodies stay on the existing safe platform with protection and an
  anchored root. Server containment, combat/fall/reload guards, shop denial,
  Classic team-selection denial and existing loot/heal/extraction validation
  prevent gameplay interaction. Legacy stash selling waits until Results.
  Earned extraction Cash and purchased ownership are preserved; watching pays
  nothing. Values, prices, supply, profile schema and balance are unchanged.
- Inventory/shop modals close before the deferred camera session captures UI and
  mouse state. Gameplay HUD/hotbar/blaster/touch controls hide; StatBoard/lobby
  exit and Classic round results remain accessible. Camera-specific target,
  input and render listeners disconnect at exit. Original HUD enabled states,
  mouse, zoom and controls restore, and camera returns to the local humanoid.
  Between characters a noninteractive local camera marker detaches stale targets.
  Delayed first-person events, respawn and rapid enter/exit are guarded.

## Embedded scripts changed

| Place path | Change |
| --- | --- |
| ServerScriptService.Scavenger.Service | Derive spectator/target state, join lock, safe body, streaming validation and cleanup; reject purchase/sale while watching |
| ServerScriptService.TDM.TDMServer | One-life spectator state in existing Classic round manager, safe respawn, eligible targets, streaming, team guard and empty-round completion |
| StarterPlayer.StarterPlayerScripts.FirstPersonCameraClient | Shared spectator camera, overlay, touch/keyboard controls and restoration |
| StarterPlayer.StarterPlayerScripts.ScavengerClient | Close inventory and suppress spectator actions |
| StarterPlayer.StarterPlayerScripts.ShopClient | Close shop and suppress spectator opening/purchases |
| StarterPlayer.StarterPlayerScripts.LocalScript | Suppress automatic/scroll equip while watching |
| StarterPlayer.StarterPlayerScripts.inv mobile | Suppress hotbar equip while watching |
| ServerScriptService.Shop.ShopServer | Reject spectator purchases/kill awards |
| ReplicatedStorage.Blaster.Utility.canPlayerDamageHumanoid | Reject spectator attackers/targets and inactive Classic participants |
| ServerScriptService.Blaster.Scripts.Blaster.validateShot | Reject spectator shots/inactive Classic participants |
| ServerScriptService.Blaster.Scripts.Blaster.validateReload | Reject spectator reloads |
| ServerScriptService.FallDmg | Reject spectator fall reports |

The overlay and local camera marker are created at runtime. No saved GUI, geometry,
spawns, terrain or instance properties were added/edited. Source exports live in
`Scavenger/` and `Scavenger/integrations/` and are embedded in the saved RBXL.

## Tests performed

`automated-results.json` records **264 passing deterministic checks**, with all
**25 Luau files compiled** using CLI 0.722. The actual server/client source runs
against Roblox API doubles. The original regression suite covers loot contention,
capacity, extraction/replay, timer survival, empty-round completion, disconnect,
loadout, Cash/Coins, ownership, profile leases and modal/UI callbacks. New tests
exercise both managers and the shared camera: death/extraction spectating, lobby
respawn, capacity/cutoff joins, target switching/removal, zero targets, streaming
validation, hostile inventory/shop/shot/reload/fall/team requests, reward retention,
last death/disconnect, subsequent deployment, stale events and listener cleanup.
Classic scheduler fixtures shorten only test timings. UI callbacks and authored
44-pixel buttons are checked; the tests do not render Roblox fonts or simulate
networking/physics/touch hardware.

`place-preservation.json` records exactly **12 changed embedded scripts**. All
**19 mapped exports** match the saved place. All **1,504 saved instances** and
**2,714 non-Source chunks** are preserved; non-Source chunks are byte-identical.

Reproduce with Python and a matching luau/luau-compile pair:

```powershell
python -m pip install -r Scavenger/tools/requirements.txt
python Scavenger/tests/run.py --luau /path/to/luau.exe --report Scavenger/validation/2026-10-09/spectator/automated-results.json
python Scavenger/tools/sync_place.py
```

## Required manual Roblox Studio tests

No fresh Studio Play, real multiplayer, render/device emulation, published
teleport or live persistence test was run for this revision. The existing open
Play sessions were not changed. Use a fresh root RBXL session with 3–4 clients.
Use a disposable test copy with GameMode=Classic **before starting Play** for the
Classic branch; live mode switching is not supported.

1. Kill one participant with others alive. Confirm immediate overlay, safe respawn,
   third-person view, no weapon/viewmodel/hotbar and unchanged surviving players.
2. Extract with carried loot while others remain. Confirm existing payout exactly
   once, protected lobby body, spectator entry, retained Cash/weapon ownership and
   no second payout from waiting, Sell, timeout or an extraction replay.
3. Cycle multiple targets via buttons and arrows. Test actual desktop mouse and
   portrait/landscape phone/touch, readable long display names and 44-pixel controls.
   Confirm normal active-player cameras are unaffected.
4. Kill, extract and disconnect the currently watched target. Observe replacement
   selection and world streaming from the distant lobby (including different sides
   of school, interiors and rapid target changes). Verify no lasting blank scenery.
5. Finish all participants by death/extraction, including mixed outcomes and the
   final living player's extraction. Confirm round ends, Results timer=0, neutral
   view/restoration, no spectator count blocking and only legitimate rewards.
6. Join a full Scavenger round and join after cutoff with empty starts. Confirm
   Waiting spectator and next-round priority; no deployment in that same round.
   Also verify normal available-start joins before cutoff. In Classic, preserve
   first team pick joining; an eliminated player's SelectTeam replay must fail.
7. Let the normal timer expire while spectating. Confirm Results/StatBoard and lobby
   leave still work, all target/input hooks and streaming focus clear, original
   HUD/mouse restore and camera belongs to the local character.
8. Start the next round with a dead spectator still waiting on respawn. Confirm
   correct spawn, unanchored body, first person, usable movement/weapon controls and
   no duplicate overlay. Reset characters and test rapid round transitions.
9. Attempt gameplay requests as a spectator, including equipped weapon Shoot/Reload,
   FallDamageEvent, inventory Take/Drop/Heal/Sell, BuyWeapon, prompts and SelectTeam.
   Confirm no damage, collection, Cash/Coins debit, delivery, reward or combat entry.
10. Run complete Classic and Scavenger transitions, spectator disconnects and final
    participant disconnects. Verify original Classic score/25-Coin award, Scavenger
    ownership/economy, lobby teleport retries and no stale camera into next round.
    Published teleport/persistence requires a private test experience and separate
    test DataStore; do not use production data for fixtures.
