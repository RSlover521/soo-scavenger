# Empty battlefield timer fix

The inspected exports, saved RBXL and open Studio Edit Service source matched
before this change. The existing death callback changes Active to Eliminated;
extraction changes it to Extracted, and disconnect detaches the state before
saving. However, those callbacks did not complete the phase. Only the lifecycle
coroutine counted Status == Active every 0.25 seconds. That count also treated a
dead/missing character with stale Active status as a survivor.

The current suite did not reproduce an ordinary death keeping Active running
for the entire ten minutes: the existing polling check already covers ordinary
status changes. The demonstrated failures were lack of immediate completion
and the nonzero Results countdown: EndRound reused Deadline for the ten-second
Results pause, and the client renders Deadline for every phase. The new last-death
regression failed against the original source before the fix.

Service now reevaluates existing state after elimination, successful extraction,
character removal (through elimination), disconnect detachment and save failure.
Only connected, living, current-round Active participants with usable state count.
The guard requires Active phase and at least one used spawn, so pending initial
deployment cannot prematurely finish the round. The scheduler uses the same
check as a fallback for missed callbacks; no participant registry was added.

All completions use EndRound, whose existing Phase guard changes to Results
before cleanup or reward processing. Deadline becomes 0 and is broadcast through
the existing remote and attributes. A private resultsDeadline preserves the
configured Results pause, followed by the existing Intermission/next-round flow.
The client already clamps Deadline to a nonnegative countdown; no client runtime
change was needed. Containers, extraction cancellation, loadouts, drops, rewards,
profile saves and next-round cleanup retain their existing paths.

Automated evidence is in automated-results.json: all 132 deterministic checks
pass and all 19 Luau files compile. The new checks cover last death, same-tick
deaths, repeat callbacks, partial/final extraction, partial/final disconnect,
yielding profile release, character reset, normal expiry, death/expiry contention,
stale dead state, delayed deployment, active save failure, Results duration,
next-round drop cleanup, server observer updates and actual client HUD callbacks.

place-preservation.json records the saved-place update. Only the embedded Service
source changed; all 1,504 instances and every non-Source chunk were preserved.
All 15 runtime exports match the saved place.

No fresh Studio Play, real multiplayer, networking or live persistence test was
performed for this fix. The existing open published-place Studio window remains
in Edit mode with its pre-fix Service source. Reopen the updated root RBXL for
testing; do not overwrite it by saving that older window onto the project file.

Fresh Studio regression: kill the final deployed player and verify Results 0:00
immediately, then the normal ten-second Results pause and fifteen-second
Intermission. Repeat with final extraction, disconnect and character reset, plus
two participants leaving together. Leave one survivor until normal timeout and
verify stash securing once. Check loot/loadout retention and next-round refill.
