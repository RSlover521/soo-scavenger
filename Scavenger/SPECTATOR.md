# Spectator system

The existing round managers own participation through `SOOSpectating` and
`SOOSpectateEligible`. The existing `FirstPersonCameraClient` remains the only
spectator camera render owner. `SpectatorFlight` supplies local flight movement;
`SpectatorBody` hides and disables retained spectator characters on the server.
Death drops and private randomized deployment remain in their existing services.

Eliminated players stay eliminated until the round ends. Extracted players and
Scavenger players waiting for the next deployment can also spectate under the
existing rules. Spectating starts in **Free-Roam**. The camera is detached,
Scriptable, smooth, and passes through walls without moving a character.

**Player Perspective** follows an eligible survivor's replicated head, with a
root-based fallback. This is a first-person approximation: the target's actual
camera pitch, recoil, FOV, scopes, private HUD and weapon viewmodel are not
synchronized. No additional aim/camera-orientation remote is introduced. The
overlay says `SPECTATOR MODE` and `Watching [DisplayName]`, with username fallback.
Target loss selects another survivor or returns to Free-Roam when none remain.

## Controls

| Action | Desktop | Controller | Touch |
| --- | --- | --- | --- |
| Move | W / A / S / D | Left stick | Direction buttons |
| Look | Hold right mouse and drag | Right stick | Drag the world look area |
| Ascend / descend | Space / Ctrl | A / B | Up / Down |
| Boost | Shift | Left stick click | Fast button |
| Adjust base speed | + / − | L3 provides boost | Onscreen speed buttons |
| Switch mode | F or HUD mode button | D-pad up or HUD | HUD mode button |
| Previous / next target | Left / right arrows or HUD | D-pad left / right | Previous / Next |

Flight speed is bounded. Release right mouse to use HUD buttons. Keyboard input
does not move the camera while typing. Losing window focus releases held flight
inputs. Returning to Free-Roam preserves the last camera position at the switch.

The compact bottom overlay uses SOO's Gotham typography, pale text, dark green
panel and mint indicator. Gameplay HUD, hotbar, movement and proximity prompts
are suppressed during spectating, then restored with the normal camera on exit.
Session target, render and input connections are removed at exit.

Server validation rejects spectator attacks, reloads, looting, healing, item
actions, extraction and purchases. A client camera or attribute change cannot
grant participation. The target streaming remote carries only an eligible user
ID or nil. Free-Roam requests nearby streamed content locally at a bounded rate;
requests do not guarantee availability on low-memory devices. See Roblox's
[streaming guidance](https://create.roblox.com/docs/workspace/streaming) and
[camera API](https://create.roblox.com/docs/reference/engine/classes/Camera).
The spectator HUD receives no spawn allocations or another player's extraction.

## Roblox Studio validation

Open the saved root `SOO Scavenger.rbxl` in a fresh Studio session. Do not overwrite
it from an older open session. Use Start Server with 3–4 actual clients and a
separate test experience for published-service checks.

1. Die carrying scavenged loot while two others survive. Confirm one death drop,
   preserved protected supplies/loadout, automatic Free-Roam HUD, and no respawn
   before Results. Another survivor must still recover the death drop normally.
2. Move forward/back, strafe and rise/fall; fly through a wall. Hold Shift and
   adjust speed to both limits. Rotate with right mouse, release it and click HUD.
   Hold movement while opening chat or changing window focus; confirm no stuck
   flight input. Check movement at different frame rates.
3. Switch to Player Perspective. Confirm the exact `Watching [DisplayName]` text,
   both cycle directions, and the head view without head/accessory obstruction.
   Switch back to Free-Roam and confirm smooth movement resumes at that location.
4. Kill, extract, reset and disconnect the watched player in separate runs. The
   old name must disappear immediately; another living participant is selected,
   or Free-Roam remains available with no targets. An unstreamed target must show
   loading and recover when its character arrives. Join a late waiting client.
5. From a spectator client attempt attack, reload, equip, chest/death-drop/NPC
   prompts, inventory Take/Drop/Heal, market purchase/sale and extraction. Test
   forged remote requests as well as UI input. No inventory, cash, health,
   ownership or round participation may change. Only living users interact.
6. End via final death, final extraction, disconnect and timer. Check Results,
   lobby movement, cursor, prompts, HUD and own camera. Start the next round;
   previously eliminated users should deploy normally without duplicate input
   handlers. Repeat several rounds and test death during deployment/loading.
7. Use phone portrait/landscape emulation, a short viewport, a long display name
   and an attached controller. Verify every advertised control, multi-touch
   move/look, button reachability, gamepad focus and unchanged normal controls
   after exit. Physical touch/controller hardware remains the final check.
8. Retest randomized player count, distinct spawn assignments, private per-player
   extraction and normal extraction rewards. Inspect spectator network payloads:
   there must be no allocation table or another player's private exit metadata.
   Explore distant map areas with streaming enabled and under constrained memory.
9. Repeat lifecycle and combat restrictions in Classic mode, including team
   selection denial after elimination and original kill/Coins scoring.

Automated deterministic tests cover real exported modules with simulated Roblox
APIs. A subsequent three-client local Studio run verifies the core spectator
flows, movement, wall traversal, mouse look, target loss and round restoration;
see [live evidence and fixture limits](validation/2026-10-21/spectator/studio-results.json).
Live testing also fixed merged-mesh spawn clearance in `DeploymentWorld`.
Physical mobile/controller hardware, published-server behavior and a fresh cold
start after the spawn fix remain follow-up checks.
