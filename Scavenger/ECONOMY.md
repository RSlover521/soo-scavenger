# Scavenger economy — 2026-10-09

Scavenger Cash is independent of Classic Coins. Prices and starting cash live in
`Config.luau`: `Items[*].Value` and `Economy`. Starting cash is 0. The existing
free Deagle remains the entry loadout. No new items, shops, spawn rates, rarity
tiers, backpack upgrades or weapon mechanics were introduced.

## Repository findings and final prices

Before this change, Service loaded the Scavenger profile's `Coins` into the shared
player attribute, extraction moved carried counts to a persistent secured stash,
and selling credited Coins. The shared shop charged 75 / 125 / 225 Coins, retained
Scavenger weapons across rounds but lost ownership on reconnect, and awarded no
kill currency in Scavenger. Classic awarded 25 Coins per kill and reset its Coins
and ownership each round. The separate global kill leaderboard tracks points,
not spendable currency; it is unchanged. Room reporting, combat and scoreboards
do not add other currency paths. All embedded scripts were searched for Coins,
prices and DataStore use in addition to reviewing exported sources.

The actual repository had Copper Wire at **12**, rather than the prompt's example
of 10. It now sells for exactly **900 Scavenger Cash**.

| Item (existing ID) | Previous value | Scavenger Cash | Reason |
| --- | ---: | ---: | --- |
| Field Bandage (`bandage`) | 8 | 300 | Common, 80% of medical rolls; +30 healing competes with sale value |
| Copper Wire (`copper`) | 12 | 900 | Common useful component; perimeter-only source |
| Pocket Watch (`watch`) | 25 | 1,600 | Common collectible in the perimeter and facility |
| First Aid Kit (`medkit`) | 20 | 1,800 | 20% of medical rolls; valuable +65 healing alternative |
| Vintage Camera (`camera`) | 40 | 3,200 | Less common perimeter electronics; also facility loot |
| Silver Medal (`medal`) | 55 | 4,800 | Facility/high-value collectible |
| Gold Chain (`chain`) | 85 | 7,500 | 10% of facility rolls, more available upstairs |
| Research Award (`trophy`) | 120 | 12,000 | Upstairs-only valuable, 30% of high-value rolls |
| Cut Sapphire (`gem`) | 180 | 24,000 | Upstairs-only rare prize, 10% of high-value rolls |

See [weapon rarity pricing](WEAPON_RARITY.md) for all tiers.

| Weapon | Classic price, unchanged | Rare reference in STASH Cash | Role |
| --- | ---: | ---: | --- |
| Starting Deagle | Free starting tool | Free starting tool | Entry weapon; no duplicate purchase option |
| AK-47 | 75 | 50,000 | Mid-tier automatic rifle, 10 damage, 600 RPM, 30-round magazine |
| MP5 | 125 | 65,000 | Stronger sustained fire: 3 damage **per ray**, 4 rays, 800 RPM, 30 rounds |
| Sniper | 225 | 150,000 | Scoped 100-damage shot; one-round magazine and 2.5-second reload |

Saved-place templates and a read-only inspection of the existing Studio Edit
templates confirmed the weapon catalog, four-ray MP5 and free Deagle. All three
shop templates have range 1,000 and spread 0; price differences reflect their
other advantages. Scavenger shop stats now use actual template attributes,
including rays per shot and RPM. Classic's original catalog text is preserved.

There are no purchasable medical items or other equipment in this repository.
The two medical loot values above are their extraction/sale prices, not new shop
prices. There is no existing purchasable basic weapon to reprice into 15–30k;
the free Deagle lets new players make their first runs without buying a weapon.

## Progression assumptions

Existing settings are unchanged: 600-second rounds, up to four participants,
24 one-item backpack slots, 1.2-second chest inspection, six-second extraction,
15-second intermission and ten-second Results pause. The map contains 34 rolls:
six perimeter chests with two rolls, four facility chests with three, two upstairs
chests with three and two medical cases with two. Loot is shared, not per player.

Using the actual weighted distributions, `sum(weight * value) / sum(weight)`:

| Table | Expected value per item | Per container | Containers | Expected map supply |
| --- | ---: | ---: | ---: | ---: |
| Perimeter | 1,455 | 2,910 | 6 | 17,460 |
| Facility (`School` table) | 3,330 | 9,990 | 4 | 39,960 |
| HighValue | 10,365 | 31,095 | 2 | 62,190 |
| Medical | 600 | 1,200 | 2 | 2,400 |
| Total | | | 14 | **122,010** |

A cautious seven-item run through two perimeter chests plus one facility chest
averages **15,810** before contested chests, healing, drops or death. From zero,
ceil(price / expected haul) gives 4 successful runs for AK-47, 5 for MP5 and 10
for Sniper. Visiting only two perimeter chests averages 5,820: 9 / 12 / 26 runs.
Adding one upstairs chest to the seven-item route gives a risky ten-item haul
averaging 46,905: 2 / 2 / 4 runs. High-value loot is intentionally a major reward
for risking the upper floors instead of repeating the perimeter route.

For the ordinary 15,810 route, an assumed 60% successful extraction rate gives
9,486 cash per attempted run, or approximately 5.3 / 6.9 / 15.8 attempts for the
three weapons. If every attempt lasts the full round plus pauses, those estimates
are about 55 / 71 / 165 minutes. Earlier extraction and earlier elimination reduce
time spent in that run, but extracted players still wait for the shared round.
These are analytical planning estimates, **not measured player averages**.

An equal four-player share of all map supply would be 30,502.5 each, before losses;
that is a ceiling-style supply estimate, not an assumed ordinary haul. A full
24-slot bag can hold most of the valuable map supply, but not all 34 items. One
Sapphire pays 26.7 times one Copper Wire; selective looting/drop decisions matter.
Consumed medical items and permanently discarded items have zero payout.

No real extraction rates, chest-route timings, population mix or engagement data
were available. Playtest 1/2/4-player servers: low-population players can collect
far more of the shared supply. A rare concentrated upstairs haul may buy equipment
faster; one ordinary seven-item extraction cannot buy the Sniper. The retained
starter Deagle is strong, and permanent purchased ownership means there are no
recurring equipment-loss costs. After all three weapons are owned there is no new
cash sink; adding content or sinks is future design work, not invented here.

## Reward, purchase and persistence behavior

- Successful extraction completed before the server's 600-second deadline awards
  Cash for only carried scavenged loot, using server Config values. Loot is detached
  once and is not also deposited into sellable stash. Timeout eliminates all
  remaining scavengers through the existing death-eligible inventory rules and
  awards no Cash. Ordinary death leaves recoverable unsecured loot for survivors;
  round cleanup removes remaining bags. Disconnect forfeits carried loot.
- Existing secured stash remains safe and can be sold at the safe area at the new
  values. There is no second sale for automatically paid loot. The safe-area sign,
  HUD, chest/backpack rows, compact totals, shop prices and balance counters say
  Scavenger Cash. The shop is still usable by a living, ready player during a round.
- The authoritative balance and owned weapons live in server Service state.
  `ScavengerCash` is only a replicated display attribute. Remote purchase requests
  contain a weapon name; loot requests contain server-issued identities. Clients
  cannot supply values, cash deltas, prices or ownership.
- Purchases validate readiness, alive character, current state, catalog price,
  sufficient cash, existing ownership, template and backpack. Delivery, ownership
  and deduction do not yield. Failed delivery costs nothing. Each weapon charges
  once, and ownership is stored with the balance to prevent reconnect rebuy/loss.
- Economy mutations request an immediate save. Existing serialized saves,
  three-attempt retries, 60-second autosaves, per-join lease tokens, disconnect
  release and shutdown handling remain. Failed saves freeze gameplay/purchases
  and disconnect the player. This cannot guarantee recovery of unsaved progress
  after a DataStore outage or process crash.
- At the maximum exact-integer cash balance (9,007,199,254,740,991), an extraction
  retains unpaid loot in stash; selling rejects overflow without consuming it.

## Additive migration and deployment

The DataStore name stays **SOO_Scavenger_v1** and UserId keys stay unchanged.
Schema Version 2 adds `ScavengerCash` (0 only when absent) and `OwnedWeapons`.
Valid existing new balances load unchanged. Corrupt new cash fails closed rather
than resetting the stored balance. Secured counts use the existing sanitization.
The original `Coins` field and unrelated fields are copied verbatim through load
and save; neither the Coins attribute nor the legacy stored field funds the new
balance. No historic mixed Coins are converted because their earning provenance
cannot be established. The field is retained for future explicit migration policy.

No production data was read or changed. Studio remains session-only and does not
access the Scavenger live DataStore. Previously purchased session-only weapons
were never stored and cannot be reconstructed; new purchases persist.

**Deploy these scripts together and drain/restart old Scavenger servers before
allowing reconnects.** The older profile writer discards unknown fields and would
remove the added cash/ownership fields if used after migration. Do not roll back
to that writer after Version 2 data has been created. Lease fencing protects
competing sessions, but cannot make an old schema implementation forward-compatible.
Classic requires no price, profile or economy migration.

## Validation

`validation/2026-10-09/economy/automated-results.json` records the final source
hashes and test results: **162 passing checks and 20 compiled Luau files**.
Tests execute real modules and both client scripts with
deterministic Roblox doubles: economy isolation, all weapon prices, malicious
inputs/display attributes, pickup/drop/heal conservation, automatic payout and
sale replays, overflow preservation, corrupt balance rejection, v1 migration,
save/release contention, stale leases, reconnect cash/ownership, Classic prices,
kill rewards/reset and currency labels. Existing multiplayer-state and round-timer
regressions remain in the suite.

The root RBXL is synchronized by the source-only tool; all authored instances and
non-Source chunks remain intact. The open Studio Edit session has **not** been
updated or published by this task. Reopen the root file to use this revision.
Fresh engine UI/gameplay, real multiplayer and published persistence tests remain
pending; see the current section in TESTING.md.
