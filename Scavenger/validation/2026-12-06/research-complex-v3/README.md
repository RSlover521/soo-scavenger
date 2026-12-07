# Alderbank interior geometry correction V3

The [south entry follow-up](south-entry-clearance/README.md) records the later correction to both ground-floor south-wing approaches and verifies the current saved place.

The correction is baked into [SOO Scavenger.rbxl](../../../../SOO%20Scavenger.rbxl). It follows the installed V2 footprint and room layout. The audit used the saved place, the authored wall and stair dimensions, the documented legacy collision sections, and Studio views from all three floors. [V2 handoff](../research-complex-v2/README.md) · [Reconstruction audit](../../2026-12-05/school/README.md)

## Walls and room boundaries

- The central cross-hall partitions stopped short of some concrete piers and overlapped others. The wall ends now meet all four pier faces on each floor. The existing acoustic panels sit against those faces.
- On the ground and second floors, stepped wall runs at the east gallery left open seams at both corridor edges. New returns connect the runs at their existing offset. At the north wing junctions, ceiling-height bulkheads tie the partition ends into the wing walls and define the existing broad passages.
- Two ground-floor south partitions ended in front of exterior entries. Headers now complete the wall lines above the entries, leaving the existing cross-passages open below.
- Seven façade windows met interior partitions. Their mullions now form full-depth closures at the partition lines, and the glazing terminates at those closures. The brick surround, sill, head, and outer aperture stay in place.

## Doorways and openings

- The east-side cross-hall doorway was split by the perpendicular partition. Its existing frame shifted seven studs west. The south-wing doorway near the z=331 partition shifted 5.5 studs south for clearance. Both repairs apply on all three floors.
- The northwest wing partition and its existing doorway moved 2.5 studs clear of the exterior entry jamb. Sixty previously untrimmed room openings now have jambs and headers using the existing dark metal finish. The library, administration, and conference surrounds remain in place.

## Staircases and landings

- The west portals and lower east portals now span the paired flight centerlines. The third-floor east portal aligns with its arrival flight. The west roof portal aligns with the upper flight, and the roof enclosure sides meet the shaft edges.
- The verified tread runs, risers, half landings, slab cutouts, and floor elevations were retained. Guard ends now meet the rear guards, and lower rails fill the gaps below the existing sloped handrails.

## Assets and gameplay dependencies

The pass resized or repositioned existing wall sections, frames, window mullions and panes, guard ends, stair signs, and nearby acoustic panels. It added 219 native Parts for the fitted frames, returns, bulkheads, rails, and glazing splits. The place comparison found all 4,980 original instance identifiers at their original paths and classes, and all 111 embedded script sources matched. The furniture and lighting were retained. The comparison also covered 2,828 instances outside the edited geometry and fit-out details, with no differences in the checked properties.

The place retains its existing inventory, economy, missions, player data, UI, networking, and interaction scripts. Studio resolved all five deployment candidates and both extraction anchors. In nine cache approaches, the supporting floor, prompt, and line of sight were present. [Saved-place comparison](place-preservation.json)

## Visual QA

Studio viewport inspection covered the ground-floor west stair, north wing and south entries, second-floor east gallery and workshop, third-floor conference boundary and east landing, and west roof exit. The checked rooms and hall views showed the retained furnishings and working light fixtures. [Ground-floor west stair](ground-west-stair.jpg) · [Second-floor workshop](second-workshop.jpg) · [Third-floor east stair](third-east-stair.jpg) · [South-wing crossover](south-wing-crossover.jpg)

## Collision and functionality QA

| Check | Result |
| --- | --- |
| Avatar-sized collision volume at interior and roof openings | 102 clear |
| Sampled room and corridor floor and ceiling checks | 51 paired samples passed |
| Stair geometry | 120 treads, five half landings, and five arrival surfaces verified |
| Controlled R15 walks with jumping disabled | 16 passed, including both directions on all five stair connections and both corrected south-side doorways on every floor |
| No-jump pathfinding | 49 routes passed, including eight exterior entries, stair routes, furnished rooms, cache approaches, and extraction |
| Furniture checks | No wall or fixture contacts. The 23 reported contacts were against the existing thin hall floor finish. |
| Lighting | 62 enabled interior light sources across the three floors |
| Deterministic gameplay suite | 1,085 checks passed and 91 Luau files compiled |

[Roblox Studio Play results](studio-results.json)

## Remaining limitations

The legacy collision sections establish the wing outlines and circulation but leave the precise original subdivision of the broad north-wing openings uncertain. V3 retains the installed passage widths there. The local playtest covered geometry and deployment, cache, and extraction approach checks. Full multiplayer rounds, live data stores, and device performance were outside this run.

To rebake the correction on the installed V2 place, run the [V3 Studio recipe](../../../tools/ResearchComplexV3.luau) in Edit mode. The updated place stores the corrected native geometry directly.
