# Spectator overhaul validation — 2026-10-21

The root `SOO Scavenger.rbxl` is synchronized with the exported sources. The
existing spectator state and camera owner were extended in place. Concurrent
randomized-spawn/private-extraction and selective death-drop changes were
preserved and included in the combined regression suite.

## Results

- **662 deterministic checks passed; 54 Luau files compiled.** The full runner
  executes actual exported modules with simulated Roblox services, scheduler,
  UI and input. [Machine-readable evidence](automated-results.json) records each
  check and source/executable hashes.
- Camera owner checks cover default free mode, head and root perspectives,
  immediate Watching names and username fallback, previous/next buttons and
  controller actions, death/extraction/departure fallback, streamed characters,
  camera replacement, FOV, prompt/HUD/input cleanup, responsive layout values,
  round changes and delayed first-person events.
- The actual flight module has 31 isolated checks for six-axis movement,
  smoothing, speed limits/boost, mouse/touch look, controller priority and
  processed-input interactions, focus loss and cleanup/reentry.
- Server checks cover no active-round respawn, early deployment death,
  unexpected external respawn containment, invisible/noninteractive body and
  original-property restoration, forged interactions, round completion,
  queue/deployment, economy and original death-drop/private-extraction behavior.
- Saved-place source check: **37 exports match; 1,803 instances**.
  [Preservation audit](place-preservation.json) compares original geometry and
  existing instance/property payloads with the pre-integration local snapshot.
- `git diff --check` passed after whitespace cleanup.

## Live Studio follow-up

A local server with **three actual client sessions** now verifies spectator
activation, no active respawn, death-bag creation, all six flight directions,
speed adjustment/boost, wall traversal, relative mouse look, mode switching,
target cycling/names, target death/disconnection fallback, server interaction
rejections, round cleanup and normal next-round deployment. Player1 was left
watching Player2 so the user could try F and the flight controls immediately.
See [live evidence and fixture limitations](studio-results.json).

The live run found a startup blocker in randomized deployment: broad mesh bounds
rejected every spawn. `DeploymentWorld` now uses actual collision geometry via
an invisible bounded `GetPartsInPart` probe, with cleanup on errors. The same
source was loaded into the running service and saved in the root place/open Edit
source. Real engine checks accepted three clear exterior starts and the interior
route; the fourth exterior correctly rejected the living player occupying it.
Two new deterministic regressions cover merged-mesh false positives and query
failure cleanup. A fresh cold start after this fix remains a follow-up check.

Test fixtures forced three participants, seeded one Copper Wire before deaths,
used direct server eliminations and briefly shortened transitions. Final
lifecycle tests used the existing round loop, and normal settings were restored.
Temporary QA scripts/probes were removed. Initial test-tool launch/round-race
errors and unrelated asset authorization warnings are recorded separately;
no spectator client gameplay exception was found.

Physical mobile/controller input, published servers, latency stress and exhaustive
exploit coverage remain unverified. Use the
[complete Studio checklist](../../../SPECTATOR.md#roblox-studio-validation).
Exact target camera aim, recoil, zoom and weapon viewmodels are not synchronized.
Free camera streaming is bounded and best-effort; constrained devices can still
show unloaded areas. See [Roblox streaming guidance](https://create.roblox.com/docs/workspace/streaming).

## Files changed for this feature

| Source | Purpose |
| --- | --- |
| `Service.luau` | Reuse authoritative spectator lifecycle; suppress active respawn; deployment death lock, body cleanup and trader guard |
| `SpectatorBody.luau` (new) | Server-only reversible body invisibility and interaction suppression |
| `SpectatorFlight.luau` (new) | Local smooth flight and keyboard/mouse/touch/controller input |
| `integrations/ServerScriptService.TDM.TDMServer.luau` | Classic spectator death/deployment lifecycle and body adapter |
| `integrations/StarterPlayer.StarterPlayerScripts.FirstPersonCameraClient.luau` | Existing camera owner, both modes, targets, HUD, streaming and restoration |
| `tests/spectator_runtime.luau` | Server lifecycle/security scenarios and revised no-respawn expectations |
| `tests/spectator_camera_runtime.luau` (new) | Shared camera owner transitions and UI callbacks |
| `tests/flight_runtime.luau` (new) | Actual flight math/input regression cases |
| `tests/spectator_body_runtime.luau` (new) | Body presentation/restoration cases |
| `tests/runtime.luau` | Register new server module in fixture; descendant events |
| `tests/run.py` | Include new regression fixtures |
| `tools/sync_place.py` | Register/install both spectator modules without rebuilding geometry |
| `DeploymentWorld.luau`, `tests/deployment_runtime.luau` | Exact collision clearance fix and regressions discovered during live testing |
| `SOO Scavenger.rbxl` | Saved-place source/module synchronization |
| `SPECTATOR.md`, root `README.md`, `TESTING.md`, this folder | Controls, limitations, validation instructions and evidence |

The shared workspace also contains other tasks' deployment, death-drop and
economy documentation/source changes; the table identifies spectator work only.

## Reproduce

With Python, Luau and the matching luau-compile executable installed:

```sh
python Scavenger/tests/run.py --luau /path/to/luau --report Scavenger/validation/2026-10-21/spectator/automated-results.json
python Scavenger/tools/sync_place.py
```

Install the existing `Scavenger/tools/requirements.txt` dependencies for the place
check. On restricted Windows hosts, set TEMP and TMP to a writable workspace
scratch folder before running the tests. No QA scripts are installed in the place.
