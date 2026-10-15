# Commander heavy-rifle tuning — 2026-10-14

Requested follow-up: the boss was too easy, especially with the free pistol.
This revision increases offensive pressure while preserving the initial 2,600 HP,
player weapon balance, loot rules and existing combat integration.

| Parameter | Before | Now |
| --- | ---: | ---: |
| Rifle damage per landed round | 8 | 16 |
| Normal burst | 3 rounds / 24 damage | 4 rounds / 64 damage |
| Spread | 3.5° | 1.8° |
| Range | 115 studs | 130 studs |
| Magazine | 18 | 24 |
| Phase 1 / Phase 2 pause | 2.4 / 2 seconds | 2 / 1.6 seconds |
| Normal aim warning | 0.65 seconds | 0.8 seconds |
| Volley cooldown / spread | 16 seconds / 2.5° | 14 seconds / 1.2° |

The heavy rifle is also visibly upgraded with a stock, magazine, extended barrel
and sight made from local parts. No imported assets or player weapon scripts
were added. The model identifies its loadout with BossWeapon.

Seven landed rounds now defeat an ordinary 100-HP player, versus thirteen before.
Standing exposed with a pistol is much more dangerous. A full marked volley is
80 damage; it retains its 1.8-second fixed-aim warning. The normal warning was
lengthened slightly to compensate for the stronger burst, and the 3.8-second
reload is retained as a healing/punish window. Cover still blocks actual bullets.
HP remains unchanged, so purchased weapons do not face extra encounter padding.

`automated-results.json` records **363** passing deterministic checks and **33**
compiled Luau files, including exact 16-HP damage through the actual server
shot function, magazine reset, telegraphs, cover, phase, reward and respawn
regressions. Engine observations for this revision are recorded separately in
`studio-results.json`. The earlier boss directory remains historical evidence
for the original tuning; its 8-damage and 18-round observations are not current.

All **17 live single-client encounter checks passed** with this loadout. In the
initial 12-second stationary fixture, the 200-HP character reached about 102 HP;
the earlier recorded run reached 184 HP. These are individual randomized runs
with regeneration, not a controlled damage benchmark. The reload measured 3.80
seconds, cover blocked damage, and phases, reward pickup and respawn passed.
`place-preservation.json` confirms that only the three intended runtime sources
changed in the saved place; all 1,508 instances and all non-Source chunks remain
identical to the pre-tuning checkpoint. Studio was returned to Edit, fixtures
discarded, and no publication performed.

The single-client Studio fixture uses an anchored/teleported 2×-health account,
a partially spent magazine, artificial boss damage, temporary cover and shortened
respawn. It heals between stages so the stronger boss cannot invalidate later
lifecycle checks through accumulated fixture damage. These tests establish combat
and lifecycle behavior; they are not a measured pistol-only or geared solo clear.

Required follow-up: unassisted 100-HP pistol, AK-47, MP5 and Sniper runs, two/four
real clients and ordinary health versus health-boosted accounts. Record survival,
cover use, medicine consumption and kill duration. Pistol difficulty and overall
fairness still require those player runs. There is no special pistol damage
resistance and no nerf to the free Deagle.

See [BOSS.md](../../../BOSS.md) for setup and configuration. Runtime changes in
this follow-up are limited to Config.Boss, BossService's weapon label/telegraph
and BossRig's rifle parts; tests, QA harness and documentation were updated too.
