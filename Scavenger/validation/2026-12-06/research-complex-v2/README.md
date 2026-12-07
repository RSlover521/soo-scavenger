# Alderbank Applied Research Centre

The remaster is baked into [SOO Scavenger.rbxl](../../../../SOO%20Scavenger.rbxl). It uses the December 6 integrated reconstruction as its base and keeps the three-storey footprint, two stairwells, rooftop access, red brick, and court approaches. The fictional facility uses Alderbank branding and room-level wayfinding.

## Audit and recovery

The audit compared the saved place, the original collision sections, the staged reconstruction views, and matched Roblox Studio Play views. The earlier cutover had already built the slabs, stairs, window frames, and perimeter seams. Its school rooms still contained placeholder desks and closed shelf blocks. Interior lighting relied on isolated ceiling fixtures, exposed slab finishes, and low ambient fill. The saved place also showed overlapping concrete and paving in the courts, coplanar façade trim and slabs, and a third-floor lobby finish running into the exterior wall.

- [Pre-remaster place](before.rbxl) has SHA-256 `bc9b7ac23054f46677561d9c1a5d35600946242ae679272574bfd2786f03a568`. Open it directly in Studio or copy it over the project place to restore the December 6 baseline.
- [Reconstruction audit and reference views](../school/studio-results.json) and [prior staging report](../../2026-12-05/school/README.md) describe the retained structures and legacy mesh fragments.

## Modular environment architecture

| Location | Responsibility |
| --- | --- |
| [ResearchComplexV2.luau](../../../tools/ResearchComplexV2.luau) | Studio Edit-mode recipe. Defines the centralized finish palette, reusable furniture assemblies, room placements, façade treatments, and lighting. Run it against the integrated place to build the same fit-out. |
| `Workspace.School Reconstruction` | The existing native shell, slabs, accessible routes, and roof. V2 adjusts the built-in material finishes and selected visual seams in place. |
| `Workspace.School Reconstruction.Research Complex V2` | The baked window details, signage, and room groups organized by floor. Furniture assemblies use anchored native Parts and atomic streaming at the model level. |
| `Lighting` | Afternoon exterior light, neutral interior fill, warm downlights, light haze, and muted grading. |

- The ground-floor technical library has open stacks, book spines, archive boxes, a reading area, three computer workstations, a carpet inset, and suspended fixtures.
- The materials and systems laboratories use different bench layouts with monitors, instruments, sample trays, filing storage, and a project board. The second-floor workshop uses a smaller bench and computer layout.
- Administration, the staff lounge, and the third-floor conference room use coordinated oak furniture, upholstered teal seating, wall panels, filing cabinets, and room signs. The halls and east gallery add benches, vending machines, waste bins, and planters. The restroom has ceramic fixtures, stalls, and a wash station.
- Native Roblox materials provide the texture. Window mullions, court-side hoods, cream trim, and the dark roof carry the same palette across the façades. Small nonstructural details have collision, touch, spatial queries, and shadows disabled. Only furniture bodies, supports, and dividers that physically occupy walking space use collision.

## Before and after

The paired views are direct Roblox Studio Play captures at matched camera positions. HUD and camera changes were limited to the disposable Play client.

- [North court and technical library](entry-and-library.jpg)
- [Materials lab, administration, and central hall](workspaces-and-hall.jpg)

## Geometry and compatibility QA

- Separated the faces of the cream slab bands from their underlying slabs, shortened the third-floor south lobby finish to meet the wall, and made three overlapping court support slabs invisible while keeping their support behavior. Studio comparison shows clean paving at the north entrance. Refit the library door trim and replaced flush lights that overlapped the new suspended rows.
- Roblox Studio Play returned **49 successful no-jump paths** covering all eight entrances, both stairs in both directions, the roof and bell, furnished rooms, nine cache approaches, and two extractions. All five deployment candidates passed the existing deployment validator. Both extraction anchors resolved.
- **21 R15 walks passed** in Studio with jumping disabled. The route fixtures covered the eight entrances, both stairwells, roof access, and library, lab, and conference aisles. At the nine checked cache approaches, the floor ray hit support, the line to the target was clear, and the prompt was present.
- The engine query found no exact coincident parts and no furniture collisions with existing walls or fixtures in the sampled build. The 23 reported overlap contacts are furniture plinths touching the existing 0.035-stud hall finish. The comparison includes the court, library, lab, office, and central hall. The staff lounge, restroom, and conference suite were also inspected in Studio Play. [Studio geometry results](studio-geometry.json)
- The binary comparison confirmed **111 identical embedded script sources** and no differences across the checked paths, transforms, collision flags, and streaming fields of **1,655 instances** outside the remaster scope. The deterministic suite passed **1,085 checks** and compiled **90 Luau files**. [Saved-place comparison](place-preservation.json)

## Performance

The saved school hierarchy grew from **2,051 to 3,316 descendants**. The fit-out contains 1,092 Parts, 114 furniture and fixture models, 28 sign faces, and 16 shadowless downlights. Streaming stayed enabled. All V2 art uses native Roblox instances and materials.

| Matched library view | Median frame | 95th-percentile frame | Average FPS |
| --- | ---: | ---: | ---: |
| Baseline | 19.2 ms | 24.2 ms | 51.8 |
| V2 initial saved-place sample | 23.3 ms | 32.8 ms | 40.4 |
| V2 repeat 1 | 22.9 ms | 29.3 ms | 42.7 |
| V2 repeat 2 | 29.6 ms | 38.0 ms | 33.4 |

Each row is 180 client `RenderStepped` frames at 1148 × 584 using one local Studio client and automatic graphics quality. The remaster was slower in this view, with one repeat above the 33 ms frame-time target. A temporary Soft lighting trial measured 33.3 ms at p95, within the variation of the Realistic samples. The saved place uses Realistic lighting. Mobile, multiplayer, and full-map performance remain unverified. [Frame samples](studio-performance.json)

## Remaining release verification

- Profile an ordinary match on representative desktop and mobile hardware at low and higher graphics settings. Include all three levels, both courts, streaming transitions, and the new library.
- Run a full multiplayer round with player-driven loot prompts, inventory transfer, and assigned extraction. This pass verified the cache approaches and deployment checks in Studio and used controlled walk fixtures.
- Check all external mesh asset permissions against the release experience. V2 adds no uploaded meshes. The perimeter continues to use the assets from the December 6 cutover.
