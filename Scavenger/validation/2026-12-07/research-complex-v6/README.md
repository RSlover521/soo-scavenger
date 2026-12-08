# Scavenger V6 interior quality pass

Six room collections are installed in the local [SOO Scavenger place](../../../../SOO%20Scavenger.rbxl). The [V5 Materials Atlas workshop](../research-complex-v5/README.md) remains the approved reference and was retained in place.

## Collections and Studio screenshots

| Collection | Furniture and equipment | Studio screenshot |
| --- | --- | --- |
| Materials laboratory | Ivory tubular benches with a lattice test station and a dedicated preparation jig, teal task chairs, a sample credenza, and a separate analysis desk | [Materials laboratory](materials-lab.jpg) |
| Systems laboratory | Steel-gray signal consoles, fader tracks, port banks, lit chassis, blue task seating, and transit cases | [Systems laboratory](systems-lab.jpg) |
| Technical library | Oak-and-steel stacks with varied reference volumes, green sled chairs, leather-inset reading tables with brass-stem lamps, and a catalog desk | [Technical library](technical-library.jpg) |
| Research administration | Oak intake desks with drawer pedestals and modesty panels, navy visitor seating, mail trays, and records cabinets | [Project intake](project-intake.jpg) |
| Conference room | Trestle-supported veneer table with cable slot and tabletop audio, six armchairs, meeting folios, and a functional-looking review display | [Design review](design-review.jpg) |
| Staff lounge | Rust sofa and loveseat, coffee service and stoneware, a low oak table, a planted corner, and a shaded floor lamp | [Staff commons](staff-commons.jpg) |

## Reused and improved assets

- Reused the V5 gas-lift chair, tubular worktop frames, monitor shells, analyzer, lattice specimen, planters, shelves, cabinet pulls, task-light construction, and material palette. Reused the installed ceiling fixtures, floor finishes, and acoustic panels. Existing overhead fixtures received room-specific color and brightness settings.
- Added sled chairs with an armrest option, inset reading tables, intake desks, a braced conference table and display, a signal console, a bench jig, coffee service, and a shaded floor lamp. The shared sofa builder now supports two- and three-seat versions with contrasting cushions.
- Replaced 57 legacy decorative models. Four old stack units and three workstations extended beyond the library floor finish. The replacement stacks and catalog desk sit within that finish. The staff planter also moved inside its room finish. Bench fittings now sit on their trays within the worktop edge, furniture bases align to the surveyed floor or mat elevation, and the conference worktop is continuous. The bake checks proposed furnishings against retained colliders and against collidable parts of neighboring furniture before swapping the collection in.

## Architectural findings

- The materials and systems labs each have a broad, floor-level opening with a partial partition above it. Legacy classroom-style tables and boards are visible across these openings and compete with the research-room identities. Deciding whether these bays are independent rooms or shared workspaces requires an architectural decision about the existing openings and adjoining spaces.
- The conference room shows a bright seam where its partition meets the upper ceiling surface. The workshop continues to show a floor-finish transition at its threshold and a ceiling-raft edge. These junctions call for review with the floor and ceiling assemblies.
- The earlier V5 audit recorded exact overlapping legacy furnishings outside the workshop. The V6 bake tested its own six collections against the existing geometry. The prior broader audit remains relevant to legacy areas beyond those rooms. [V5 audit](../research-complex-v5/README.md)

## Verification and performance

- Studio completed the Edit-mode preflight, initial install, and replacement bake against the installed place. The final bake returned zero collisions between proposed geometry and retained colliders or between separate furnishing assets and neighboring collidable furniture. The collision test permits flush contact at assembly seams. All 53 furniture or décor models passed a floor or mat elevation check within 0.025 studs.
- Studio signatures matched for 111 Lua sources, 35 prompts/remotes, and 3,343 reconstruction shell parts. The existing V5 prototype retained the same instance and 381 descendants. Luau compilation passed for all three source modules.
- The installed pass adds 1,185 anchored parts, including 87 colliders, three local furniture lights, and 11 distance-limited graphics surfaces. The 501-part library is the largest collection. Individual furniture models stream atomically and carry no runtime scripts or external mesh dependencies. Performance on physical mobile devices remains unmeasured.
- A desktop Studio playtest spawned a character and streamed every expected furniture part into the client in the technical library, conference room, and staff lounge. A fixed-camera library sample measured a 66.7 ms median and 68.0 ms 95th percentile with the collection present and temporarily detached on the test client. The identical cadence limits what this sample can establish about rendering cost.

## Rebuild and rollback

The source separates [asset construction](../../../tools/InteriorAssets.luau), [collection arrangements](../../../tools/InteriorCollections.luau), and the [Edit-mode bake](../../../tools/ResearchComplexV6.luau). Load them as sibling ModuleScripts named after their files. Require the bake in Edit mode to validate and install the collections. Set the bake ModuleScript's `AuditOnly` attribute before requiring it to return a fit report. Use fresh ModuleScripts for each run to avoid cached require results. The library also exposes an optional lower-density layout through the collection builder's `lowDetail` option.

To roll back a room, remove its `V6 Furnishings` model and move the corresponding children of `ServerStorage["V6 Interior Archive"]` back into the room. Restore the existing downlights from their `PreV6Brightness` and `PreV6Color` attributes and remove those attributes. Remove the emptied room backup folder and remove the archive folder after restoring the final room.
