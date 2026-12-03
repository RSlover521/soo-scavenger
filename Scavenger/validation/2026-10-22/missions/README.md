# Guided mission validation — 2026-10-22

## Automated checks

`automated-results.json` records **936 passing runtime checks** and **69 Luau
files compiled**, including the existing gameplay, economy, marketplace, death
drop, deployment, spectator, onboarding, inventory and rarity suites.

New mission tests execute real `Missions`, `MissionConfig`, `Service`, `Profiles`
and `MissionUI` sources with isolated Roblox API doubles. They cover:

- All five starters and exact 7,750 total payout; every rarity boundary, no Fabled.
- First search advances two missions; three distinct searches complete Treasure
  Hunter; reopening and tutorial replay do not duplicate the event.
- Confirmed extraction/loot/exact threshold progress, no accumulation of smaller
  runs, empty successful runs for Explorer, failed/timer/duplicate rejection.
- Premature, malformed, forged-ID, repeated, concurrent and overflow claims.
- Claim lock before saving, delayed success acknowledgement, and frozen failed
  sessions that cannot attempt another payout.
- Actual profile snapshot/reconnect with cash and claim together; no write,
  response lost after commit, all responses lost after commit, lease expiry,
  rejoin and retry. No partial cash/claim pair or duplicate payout occurred.
- Preservation of tutorial, stash, objectives, unknown fields and future receipts.
- Tracker selection/hiding persistence; tutorial/replay priority; modal/fire/
  cursor cleanup; server-only request arguments and click coalescing.
- Authored panel/tracker bounds at 1280×662, 800×550, 320×510, 750×323, 568×262,
  480×320; tracker clearance from navigation and its minimize button.

Reproduction (Python 3 plus matching Luau/luau-compile):

```text
python Scavenger/tests/run.py --luau /path/to/luau --report Scavenger/validation/2026-10-22/missions/automated-results.json
python Scavenger/tools/sync_place.py
git diff --check
```

The automated harness does not simulate actual rendering, touch hardware,
physics, remote replication, Roblox DataStore availability or real networking.

## Studio and place preservation

`studio-results.json` records a fresh real-engine mission pass in the user's open
**Scavenger new ver** place. It includes actual first-chest E-hold progress,
eligible Claim Reward button activation, duplicate/premature remote rejection,
controlled extraction/cancellation/value tests, tutorial replay and desktop plus
iPhone 17 Pro landscape presentation. Inventories and extraction positions were
controlled Play-only fixtures; the normal Extract remote and server countdown
remained in use. This is not an unassisted traversal or multiplayer certification.

Confirmed smaller extraction values 900 + 1,600 + 3,200 = 5,700 left Careful
Scavenger incomplete. A later single 24,000 extraction completed it. All five
claims ended with 29,700 loot Cash + 7,750 mission Cash = **37,450 Cash**, with
every claim flag true after repeated remote bursts. Studio data is session-only.

The game uses `LandscapeSensor` orientation. At the iPhone simulator's 750×323
safe GUI viewport, all mission description/reward labels reported fitting text,
the last row's actions were reachable by scrolling, and the final tracker fit
clear of navigation, map, summary and its minimize control. The final tracker
bottom was 251px versus navigation top 267px; detail top 199px versus minimize
bottom 197px. Portrait bounds were tested only with deterministic UI APIs.
Physical touch/gamepad hardware remains untested. Existing unrelated asset
permission/type warnings were observed and not changed.

`studio-preservation.json` verifies all **452 original Workspace BaseParts**
retain exact transforms, sizes and anchored states. All 99 prior script sources
remain present; only expected mission integration sources changed, and three
modules were added. No unexpected source changes or Play fixtures remain.
Studio is stopped in Edit with its default viewport restored. The in-memory
Studio place contains the edits and should be saved normally before closing.

`place-preservation.json` verifies the saved local root place preserved all
**1,809 prior instances/properties** and added only three ModuleScripts, for
**1,812 instances**. All **45 mapped source exports** match. `git diff --check`
passed. Onboarding and rarity were coordinated with their active chats and their
uncommitted work preserved. No map rebuild, repository reset, Roblox publication
or production profile access occurred.

## Required manual validation before release

Use a private published test experience and a separate test DataStore name:

1. Earn and claim a reward, reconnect, and verify progress/Cash/claim preference.
2. Disconnect during the save and race a second server's join; verify the lease
   prevents competing writers. Repeat during shutdown and transient write failure.
3. Repeat tutorial review/skip after claiming; no completed mission can pay again.
4. On real touch hardware, open Missions, scroll all five cards, claim, track and
   hide/show tracking; check safe insets, mobile combat and extraction controls.
5. Use multiple actual clients to recheck shared chest contention, death drops,
   boss loot, private extraction, marketplace and existing inventory together.

These checks are not claimed as passed by deterministic tests or by a single
Studio session. Studio profiles intentionally remain session-only.
