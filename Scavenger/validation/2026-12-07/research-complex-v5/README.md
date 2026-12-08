# Materials Atlas workshop prototype

Installed in the existing second-floor Project workshop in `SOO Scavenger.rbxl`. This is the only room using V5. The room keeps its existing floor finish, ceiling raft, suspended lights, and doorway sign. The previous nine furniture and decoration models are held in `ServerStorage.V5 Project Workshop Archive`.

## Studio screenshots

- [Before](workshop-before.jpg)
- [Workshop overview](materials-atlas-overview.jpg)
- [Analysis station and sample wall](materials-atlas-workstation.jpg)
- [Preparation bench and adjacent circulation](materials-atlas-preparation.jpg)

The fictional workspace follows a materials-testing workflow. One bench has a lattice specimen, an analyzer, and a task lamp. A separate bench has a fittings tray and assembly notes. The analysis station combines dual displays, a mounted project board, material coupons, and labeled case storage. Tubular frames, contoured fabric chairs, and rounded planters use native geometry and shared finishes.

## Reusable collections

| Collection | Arrangement | Distinguishing assets |
| --- | --- | --- |
| Research | MaterialsAtlas, Compact | Instrument benches, sample stations, task lights, and test displays |
| Technical library | Reference | Book stacks, green upholstery, and an oak reading table |
| Administration | Office | Intake desk, correspondence tray, credenza, and noticeboard |
| Conference | Review | Round review table, teal chairs, and a wall-mounted briefing board |
| Staff lounge | Conversation | Rust fabric sofas, low oak table, and warm lighting |
| Equipment storage | Equipment | Open metal shelving, transit cases, and cabinets |
| Exhibition | Materials | Cylindrical display plinths, lattice specimens, and a project wall |

[InteriorAssets](../../../tools/InteriorAssets.luau) builds individual assets. [InteriorCollections](../../../tools/InteriorCollections.luau) composes them relative to a floor-level origin. Its `build(collection, arrangement, origin, options)` returns a detached model and accepts finish, accent, upholstery, and light overrides. The `lowDetail` option omits explicitly optional placements. Survey the floor, wall, ceiling, and door approaches before positioning a collection in another room.

[ResearchComplexV5](../../../tools/ResearchComplexV5.luau) is the workshop-specific installation. To rebuild it in Studio Edit mode, place those three files in a temporary folder as sibling ModuleScripts with the same names as their files, then require `ResearchComplexV5`. A rebuild replaces only the V5 model and retains the original archive. To restore the old decor, remove the V5 model and move the archive's children back into `Workspace["School Reconstruction"]["Research Complex V2"]["Second Floor"]["Project workshop"]`, then remove the empty archive.

## Verification and remaining work

- Studio built all seven collections. The installed room passed actual collision-geometry checks against existing colliders and clearance checks at all three mapped door approaches. Its furniture had no cross-asset collision between collidable parts.
- The archived workshop had two matching lab bench setups. V5 gives the work areas separate analysis, instrumentation, and preparation roles. The audit also found 48 exact transform-and-size duplicate matches in legacy furnishings outside the prototype. These include shared worktops and reading-room furniture.
- The workshop uses 263 anchored parts with 12 colliders, four distance-limited surface graphics, three shadowless lights, atomic streaming, and no runtime scripts. Existing furnishings in the audited fit-out contained no reusable mesh assets. V5 uses native geometry with no external asset IDs. Device frame times and mobile rendering still need measurement.
- The other six room types were checked as detached builds. Their architectural fit and visual results in the live map require a separate review after approval.

## Architecture outside the furnishing pass

The workshop retains the existing open connection toward the neighboring training areas, a visible floor-finish transition at the doorway, and a visible seam at the edge of the existing ceiling raft. The local art pass preserved those boundaries and left the underlying architecture and legacy overlaps for separate review.
