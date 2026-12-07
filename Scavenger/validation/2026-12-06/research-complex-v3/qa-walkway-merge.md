# QA walkway merge

The merge uses the current V3 place as its base and integrates the walkability edits from `School Reconstruction QA.rbxl`. It uses the QA northwest tread width, south medical ledge infill, and C06 and M02 positions. The east cache was lowered 1.36 studs so it sits on the paving at its new location.

The QA copy had a wall across the northwest entrance and omitted the east cache landing and several court supports. The merge keeps V3's northwest doorway, stairs, south entrance repairs, and courts. The existing east landing was extended across both edges of the steps after floor probes located unsupported patches there.

## Studio verification

- All 8,040 floor support probes passed across the east landing seam, medical ledge, and northwest treads.
- Seven no-jump R15 walks passed, including both sides of the east landing, the medical ledge, the northwest stairs, the two south entries, and the east cache paving.
- All 49 no-jump pathfinding checks passed. Both moved caches had floor support, a clear approach and a search prompt. Five deployment candidates and both extraction anchors resolved.
- The saved-place comparison preserved all 5,203 existing instance identifiers and all 111 script sources. The merge added one native Part.

[Studio and preservation results](qa-walkway-merge.json) · [Studio Edit recipe](../../../tools/MergeSchoolQAWalkways.luau)
