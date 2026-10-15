# Commander triple-damage revision — 2026-10-14

The player reported that the heavy rifle was still too easy to survive. Current
damage is **48 per landed bullet**, exactly three times the previous 16. All
other weapon settings, boss HP, player weapons and rewards remain unchanged.

* Three hits defeat 100 HP; five defeat 200 HP before healing.
* A normal four-shot burst can deal 192 HP; the five-shot marked volley can deal
  240 HP. These are dangerous multi-hit attacks, with 0.8/1.8-second warnings.
* Normal bursts now sample the observed target position **after a shot**, aiming
  there for the following round. This keeps a complete shot interval of lag
  instead of perfectly tracking the player. An entire burst no longer shoots at
  the position from before its initial warning. The UI warns “RIFLE TRACKING —
  BREAK SIGHT.” The Phase 2 marked volley still locks its aim for all five rounds.
* Cover, nonzero spread, the 0.9-second detection reaction, 3.8-second reload,
  phase-transition break, territory and server validation remain in effect.

`automated-results.json` records **365** passing checks and **34** compiled Luau
files. New/updated checks verify exactly 48 real shot damage in the server combat
function, aim correction, retained reaction lag, fixed volley aim and unchanged
cover/reward/respawn/UI behavior. Existing player-gun damage still applies normally.

`BossLethalityQA.server.luau` is a new **disposable Play-only** single-client
fixture. It equips the existing free Deagle, anchors the player at 40 studs,
observes actual NPC damage, tests a temporary cover wall, then fully heals once
and lets the boss defeat the player naturally. It does not force shots, lower
player health or heal during the lethal observation. Existing health boosts
and regeneration remain enabled. Engine results are recorded separately in
`studio-results.json`; an anchored stationary test is not an evasive pistol clear.

All **seven live checks passed**. An actual engine hit removed 48 HP; cover blocked
further fire. After the one reset to full health, the stationary 200-HP account
was naturally defeated in five NPC hits over **5.11 seconds**, with regeneration
active. The empty round then ended and removed the boss. Studio was returned to
Edit and the Play-only fixture was discarded. The saved root place is synchronized.

The broader `BossGameplayQA.server.luau` now replenishes player health after
nonlethal hits to isolate its phase, loot and respawn checks under this more lethal
profile. That harness must not be used as a lethality or effective-DPS benchmark.
Neither QA script belongs in the saved or published game.

Only Config.Boss and BossService change in production. Setup remains automatic
in the root place; see [BOSS.md](../../../BOSS.md). Remeasure unassisted ordinary
and health-boosted solo/group runs, actual touch play and multiplayer. Three-times
damage is exact; overall fight difficulty also depends on movement, cover,
health boosts and the new delayed aim correction. No publication is performed.
