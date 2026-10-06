# Local Studio evidence, 2026-10-05

Tested Cloud main `54f8aae` in the root place. Real single-player Play and one
local server with four, then five, Roblox clients ran. Final Waiting-status
source fix followed these sessions; its regression is automated only so far.

## Files

- `initial-inspection.json`: initial root-place inventory/source summary.
- `place-preservation.json`: final comparison against Cloud commit 54f8aae;
  one Source chunk changed, all other 2,716 chunks byte-identical, 1,504 instances.
- `initial-output.txt`: initial Studio output including existing asset failures.
- `economy-retention.json`: 54 Coins, exactly one AK-47 and Deagle before death,
  five seconds after death and five seconds into the next round. JSON inside
  the `results` field is the raw Studio attribute string.
- `extraction-controlled.json`: eight passing controlled extraction/protection
  checks. These used an anchored runtime fixture; do not infer a complete
  movement/UI test or reward test from these alone.
- `multiplayer-results.json`: four distinct starts, one winning chest claim,
  PvP death/bag recovery, safe PvP, fifth-player Loading mismatch, replay result,
  timer securing and next-round reset/priority. Includes engine path queries,
  which are not proof of actual player traversal.
- `container-results.json`: raw batch of real client prompt interactions after
  runtime positioning. Its initial C12 failure is preserved; see follow-up below.
- `automated-results.json`: final deterministic suite, 55 checks / 18 compiled
  files. Its studio_executed=false describes that CLI run, not this whole pass.

## Follow-up observations and fixture limits

The first C12 approach was on its adjacent stairs. Repositioning to the +X
level-floor approach and using E succeeded; unsecured value rose to 1,164 in
that test inventory. No container or geometry fix was necessary. C09's initial
NoPath endpoint likewise had successful alternate approaches (+X, -X, +Z) and
was looted by an actual client. C06's server service interaction succeeded,
but the later real prompt attempt was invalid because that player was eliminated;
it remains a required prompt test as a living participant.

A real Humanoid MoveTo route downstairs from C12 computed 32 waypoints but
stalled at waypoint 22 near (-122.10018,-101.97405,233.62318). A return upstairs
route succeeded with 15 waypoints. Earlier navigation helper completion also
left the character about 65 studs from the requested C12 position. These are
unresolved automation/route observations; manually traverse before concluding
the school geometry is defective. No school geometry was edited.

Actual client input included keyboard E/V/J/Y/B, prompt InputHoldBegin/End for
the synchronized two-client contention fixture, and existing equipped Deagle
Tool:Activate calls aimed by the real client camera for PvP. Runtime teleports,
temporary scripts and shortened deadlines isolated scenarios. The safe-area
shooter and extraction timing fixture used anchoring. All fixtures were confined
to running test datamodels, not saved into the root place.

Court extraction secured a real inventory worth 129; sale/purchase left 54.
Multiplayer East extraction secured the recovered two Copper Wire worth 24.
The replay fixture sold this rightful 24 once, despite repeated requests.
Bag pickup initially required looking down so the real prompt was visible.

Landscape iPhone simulator viewport was approximately 750x361. Inventory scaled
to about 291x291; existing shop hid Scavenger HUD and displayed its scroll list.
Small text and notification overlap need review. No touch-device test was done.
J consumed both medical item types, but health regeneration prevented a clean
isolated measurement of each healing amount.

Initial broader extraction assertions included failures from uncontrolled
physics/stale baseline assumptions; they were not treated as game defects or a
passing suite. The saved controlled report is the later isolated experiment.
Requiring Service from the Studio plugin command context returned a separate
module cache, so genuine runtime state probes used temporary server Scripts.
An ImageButton.Text diagnostic also errored; it was not a game exception.
Reviewed multiplayer error output on the server and five clients contained no
non-asset gameplay errors at the sampled time; a complete trace was not retained.

No live DataStore, publication or lobby teleport was attempted. All local
profiles were session-only. See TESTING.md and HANDOFF.md for the remaining work.
