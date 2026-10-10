# Manual looting and backpack validation — 2026-10-09

- `automated-results.json`: 108 passing checks; all 19 Luau files compile with
  Luau 0.722. Records hashes of the tested sources and both test harnesses.
- `place-preservation.json`: all 15 runtime exports match the saved RBXL. Only
  Config, Ledger, Service and Client sources changed; all 1,504 instances and
  2,714 non-Source chunks were retained. The baseline is the existing on-disk
  place at the beginning of this task, including its preexisting local changes.
- `TESTING.md` describes how to rerun the checks and the fresh Studio checklist.
- `studio-before-chest-ui-fix.json`: backup of the open Studio place's old mapped
  scripts before installing the tested runtime with user authorization.
- `studio-chest-ui-results.json`: actual fresh single-client Play checks of E-hold
  opening, selective Take, Drop, empty chest state, mouse restoration and final
  rendered window/footer bounds. Includes temporary fixture and scope limits.

The deterministic tests execute the real server modules and client script.
They cover opening without collection, duplicate-instance identity, selective
transfer, shared-view updates, competing pickup requests, last-slot contention,
capacity rejection without deletion, Drop ownership/replay checks, inactive and
malformed requests, range/line of sight, stale round IDs, healing/death recovery,
extraction payout after discarding, existing round/shop/profile behavior, actual
remote/prompt callbacks, empty/full client views, the Drop-to-Take transition,
mouse restoration and authored portrait/landscape layout sizes.

These are simulated Roblox APIs. Authored-size assertions do not prove actual
layout/rendering, touch behavior, physics, networking or engine event scheduling.
The initial read-only Studio inspection found old implementation sources. During
the authorized follow-up, those scripts were updated and single-client Play was
tested. The final window fits Roblox's usable GUI area, including its footer.
Studio is back in Edit mode; no publication occurred. Real multiplayer, touch
hardware, live DataStore and teleport validation remain pending. Older evidence
folders remain historical.
