# Scavenger school reconstruction

This report records the December 5 staging work. The December 6 cutover installed the replacement in `Workspace.School Reconstruction` and updated the live map proxy. [Studio cutover results](../../2026-12-06/school/studio-results.json)

The replacement is saved as native Roblox geometry under `ServerStorage.School Reconstruction` in [SOO Scavenger.rbxl](../../../../SOO%20Scavenger.rbxl). It uses the existing map coordinates. The live school is still the legacy import. Switching to the replacement requires separating school surfaces from the combined school and perimeter assets.

## Feature branch based on the Alderbank remaster

The published feature branch stages the same replacement on top of `origin/main` at `8fe7ae1`. Binary verification preserved all 2,139 original instances and their properties, including the playable `Workspace.AlderbankCampus` remaster and all 111 embedded scripts. The replacement remains in ServerStorage. Its geometry results below describe the isolated replacement. [Alderbank remaster](../../../MAP_REMASTER.md)

- Remaster place SHA-256 is `6f73dd3ae3551993f1b920227ab2620f202df6305cd6743275d32e1ae7ab8f02`. The branch place with the replacement staged is `140282b071a74e83c6bb6f4f5a817129db2764796600c7fde06bbe641c7affa6`.
- The remaster branch's deterministic suite passed 1,085 checks and compiled 89 Luau files. The read-only sync check found two pre-existing differences between source exports and embedded scripts in both the base and staged place, for `ServerScriptService.Scavenger.Service` and `ReplicatedStorage.Blaster.Scripts.BlasterController`. All embedded sources match the remaster base byte for byte.

## Original building audit

The audit used the root place on the selected `work` branch at `28cc8d0`. The local `origin/main` snapshot at `ab00c10` has the same transforms and embedded collision data for all 282 authored meshes under `Workspace.Model`. Both snapshots contain a merged map hierarchy. The planning documents report open stair traversal and clearance issues and require a current live walk from supported starts through loot to extraction. The performance plan calls for device and server frame-time measurements. [GDD SYS-002](https://github.com/RSlover521/soo-scavenger/blob/ab00c10431b33abc4949a4e78435439158ce851e/docs/planning/GDD.md) · [DRI-002 and DRI-035](https://github.com/RSlover521/soo-scavenger/blob/ab00c10431b33abc4949a4e78435439158ce851e/docs/planning/DRI.md) · [KPI-010, KPI-011 and KPI-023](https://github.com/RSlover521/soo-scavenger/blob/ab00c10431b33abc4949a4e78435439158ce851e/docs/planning/KPI.md)

- Six height sections located the north and south courts, west classrooms and wings, central halls, east annex, upper floors and roof. The collision slices showed interruptions along wall runs, offset geometry at several interfaces, and individual sections that rely on separate invisible colliders. The sampled collision data establishes the shell and routing constraints. It cannot establish which original wall interruptions were intended door and window openings. [Original collision sections](original-collision-sections.png)
- Six separate invisible barrier Parts occupy school openings at different elevations. Two `Workspace.Model.Mesh_218` instances use the same mesh asset and differ in position and collision behavior. Both were retained pending inspection of their rendered surfaces and intended uses.
- The imported hierarchy groups geometry by mesh and texture. All 282 world meshes use the same native Plastic material setting. Collision data shows that `Mesh_0.002` contains both school surfaces and geometry at the map boundary. Other examples include `Mesh_0.003`, `Mesh_0.005`, `Mesh_0.013` and the noncolliding `Mesh_2` visual mesh. Their bounds alone cannot isolate the school. Removing whole instances would remove or alter geometry elsewhere in the campus.
- The asset delivery host returned HTTP 403 from the Cloud network proxy. The saved place has collider data and external asset IDs, so this audit could inspect cached collision surfaces but could not obtain the original render triangles or textures for a precise split.

## Exterior and interior

| Area | Built in the replacement |
| --- | --- |
| Footprint | Central hall with three storeys, taller south wings and two-storey north and east wings. The two court openings and school approach levels remain recognizable. |
| Façades | Uniform 2.4-stud brick walls, concrete bases and slab bands, recessed glazed window frames, eight framed entrances, concrete steps, and covered north and south landings with supporting columns. |
| Floors and ceilings | Shared floor and ceiling slabs meet the walls and corridors. Openings in the upper decks are sized and guarded for the stairwells. The cross hall and north–south circulation have inset tile finishes. |
| Rooms | Plaster partitions form classrooms and wing corridors, with a library and gym in the east annex. Teaching boards, desks and shelving are limited to selected rooms. |
| Stairs and roof | Two switchback stairwells with landings and handrails. The west stair continues to a roof enclosure. Flat roofs have parapets, and the roof deck includes a mounting plate at the existing bell coordinates. |
| Lighting | Ceiling fixtures along circulation routes, with 50 shadowless point lights across the three storeys. |

No original instances were recreated or relocated. The stage adds replacement native Parts, lighting and folders. The different east annex envelope, room subdivisions and paired stair routes are design choices based on the audited layout and gameplay anchors. [Geometry source](../../../tools/school_geometry.py) · [Offline exterior and interior views](replacement-views.jpg)

## Dependencies

| Dependency | Preservation and replacement fit |
| --- | --- |
| Player deployment | The four perimeter starts, private `school-hall` candidate, escape point and legacy team spawn instances stay in their original positions. The staged ground hall uses the existing school spawn elevation. Private extraction instances and configuration were retained. |
| Loot and interactions | C07–C12 and M01–M02 retain their existing instance IDs, parents, transforms, attributes, tags, descendants and prompts. Staged floors are authored at the original treasure and medical support heights. C09 and C11 keep their aligned ground and second-floor hall placements. |
| Missions and school bots | Existing tutorial and objective code was retained. The newer branch's mission objectives use chest and extraction events. The staged plan gives the eight configured school bot homes space and floor support in the static grid. The active branch predates the bot and mission implementation. |
| Bell and legacy traversal | `SchoolBell` and its `Sound`, the old `Truss`, root-level school blockers and the additional textured Part remain in the live place. The replacement includes roof access and a bell mount. The legacy truss and blockers need disposition based on Studio traversal and visibility during cutover. |
| Map display | The separate `ReplicatedStorage.Scavenger.MapGeometry` proxy is retained. Its school portion needs to be updated with the final cutover so the minimap agrees with the playable building. |

## Verification

- The original is recoverable from Git at `28cc8d0`. The pre-edit SHA-256 is `0f522e3ca45c8e3e86f72f8d9ab6958075385f1f655d68c2dac257a69ce95ec3`. The staged place SHA-256 is `6f36a301bc859ac57fec6b7d3f385a42d52e2a37c16cc2834234fb196511a43c`.
- The binary readback verified all 1,808 original instances and their existing properties, all original paths and parents, and all sources. Lune 0.11.2 independently deserialized the updated place and read back 1,981 anchored Parts, 50 lights and 21 folders in the staged hierarchy. Export sync matched 41 existing scripts. A scratch build on the newer branch also preserved and read back all 1,821 original instances.
- **254 static geometry assertions passed.** They sampled shell continuity, ground and upper floor route connectivity, floor support, clearance around eight school bot homes and loot positions, each entrance approach, individual stair treads and landings, and the route from the west stair to the bell. The checks use an approximate floor grid and geometric solids. [Static geometry results](geometry-checks.json)
- Eight Blender views inspected both exterior sides, the north entrance, two halls, a classroom, the west stair and its roof entry. The views use the staged dimensions with offline lighting and materials. [Geometry review views](replacement-views.jpg)
- **765 deterministic gameplay checks passed** and **62 Luau files compiled** on the selected branch. This was the existing gameplay test suite using Roblox API doubles.
- The replacement uses anchored block Parts, one translucent pane per window and 50 shadowless lights. Collision and queries are enabled on solid architecture. Decorative overlays and fixtures use no collision or spatial queries. Geometry uses native materials and adds no unions, dependencies on uploaded assets or runtime builder.
- **Roblox Studio Play was unavailable in the selected Linux environment.** Playable collision, avatar stair traversal, pathfinding, ground tie-ins, loot prompts, spawn deployment, minimap alignment and performance remain unverified on the replacement. The staged Parts stay in ServerStorage, outside Workspace collision and client replication.

## Cutover and Studio acceptance

Isolate the original school surfaces in the editable map assets and retain the perimeter fragments in their current positions. Verify the six legacy blockers, the truss and the textured Part against the isolated map before removing or relocating them. Move the audited replacement into the playable map, update the school portion of the map proxy, and open the resulting place in Studio.

Walk the four perimeter approaches, the interior start's escape route, eight entrances, room doorways, both stairwells and the roof. Test existing loot and medical prompts in an active round, including upper-floor chests, and confirm personal extraction. On builds with school bots, verify that patrols spawn and stay walkable. Inspect all façades and both roof heights, including the legacy-to-new geometry seam. Use the Studio profiler and representative device runs to confirm the performance budgets.
