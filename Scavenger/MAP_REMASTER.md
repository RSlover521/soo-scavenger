# Alderbank campus remaster

This report describes the earlier remaster. For the current Alderbank Research & Technology identity, see the [Game Design Document](../docs/planning/GDD.md#world-and-environment).

The baked environment is in `SOO Scavenger.rbxl`. `RemasterCampus.luau` is the Studio Edit-mode recipe for the original place. The remastered place opens with the geometry installed.

## Audit and reconstruction

The campus uses 282 imported meshes. Many share a texture atlas and combine façades, windows, interiors, paths, and collision across several wings. Studio review covered the main block, annex, field house, both courts, north arcade, parking and service lanes, perimeter fence, roof access, and indoor landings. The main issues were flat roof and wall edges, repeated window bays, bare lawn pylons, inconsistent apron finishes, and holes in the north arcade surfaces. GDD SYS-002 and DRI-002 also record concerns about the C12 stair route and interior clearance.

- Rebuilt the main block roofline with coping, a precast cornice, masonry piers, and continuous sills. Gave the annex and field house distinct eaves and fitted five roof service units. Kept the existing ladder opening in the coping.
- Rebuilt the central arcade fascia and column finishes, added soffit lights, and installed wayfinding for the courts, pavilion, field house, and west stair. Replaced the inherited central dedication and bust visuals with an Alderbank sculpture on the existing plinth.
- Patched two north arcade floor voids and supported the broken East Walk cache landing edge. Added visual stair nosings, promenade and drainage details, boundary coping, and courtyard planting. Dressed selected existing lawn pylons as trees.
- Refinished the isolated roof and asphalt meshes and standardized the added masonry, paving, metal, wood, and landscape finishes. Set afternoon sun, raised ambient fill, added light haze and grading, and disabled depth of field.

## Preservation and performance

The disk comparison confirmed all 111 saved script sources and the existing instance hierarchy. It also matched 1,711 checked gameplay properties on the Scavenger map, legacy starts, waiting platform, boundaries, and environmental objects. Existing imported mesh collision settings matched the backup. The central sculpture reuses the original obstacle footprint. Loot, extraction, and spawn transforms were preserved.

The remaster adds 290 anchored static parts across eight sections. Four carry collision and queries for the repaired walking surfaces. The rest have collision, touch, and queries disabled. The added geometry is opaque, and four short-range lights have shadows disabled. Streaming remains enabled.

## Verification and remaining work

- Passed 1,085 deterministic checks and compiled 89 Luau files. In Studio, all five deployment starts passed the existing validation, both extraction anchors resolved, and pathfinding returned routes for each start to a cache and its eligible exits. Floor probes confirmed support on the repaired surfaces.
- In Studio, an active client opened C06 with the actual Search prompt and took an item after assisted placement on the level-floor approach. A walking fixture then took the original west stair flight from the C12 level down to the ground floor. The automatic downhill route still chose an invalid shortcut across a guardrail. The marked stair entrance is the verified walking route.
- On the saved build, a single client deployed at the east-north start, walked across the site to its assigned Court Exit, and completed extraction through the actual prompt. This run exercised the exit with an empty backpack. The C06 pickup was checked in an earlier run before the landing repair.
- Some inherited interior textures, façade seams, and perimeter props remain visibly older than the new surfaces. The imported asset-rights decision remains open under DRI-023.
- A local Studio render sample measured 68.1 ms at p95 across 240 frames. The session had no comparable baseline or target-device sample, so it provides no evidence that the project meets its device performance budget. Representative desktop and mobile profiling, unassisted C06 access, and multiplayer release acceptance remain open.
