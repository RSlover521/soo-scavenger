"""Authored school architecture in the existing Scavenger world coordinates."""
from dataclasses import dataclass
from math import atan2, hypot


GROUND = -125.2415
LEVELS = (GROUND, -105.8413, -86.4411, -68.7411)
COURT = -129.3115
WALL = 2.4
SLAB = 1.35

# Coordinates are xmin, xmax, zmin, zmax. Adjacent wings share slab edges.
CORE = (-284, 48, 136, 291)
NORTH_WEST = (-272, -175, 74, 136)
NORTH_EAST = (-64, 94, 74, 136)
SOUTH_WEST = (-284, -176, 291, 402)
SOUTH_EAST = (-64, 48, 291, 402)
SOUTH_LOBBY = (-152, -74, 291, 320)
EAST_CONNECTOR = (48, 94, 136, 154)
EAST_WING = (48, 270, 154, 375)
EAST_LOBBY = (270, 315, 200, 260)
LOWER = (CORE, NORTH_WEST, NORTH_EAST, SOUTH_WEST, SOUTH_EAST, SOUTH_LOBBY,
         EAST_CONNECTOR, EAST_WING, EAST_LOBBY)
UPPER = (CORE, SOUTH_WEST, SOUTH_EAST)
STAIRS = ((-270, 257), (12, 257))
STAIR_SHAFT_DEPTH = 32

FINISHES = {
    'brick': (848, (126, 73, 61)),
    'base': (816, (102, 104, 99)),
    'concrete': (816, (178, 172, 153)),
    'wall': (2310, (211, 209, 189)),
    'green': (272, (77, 111, 104)),
    'floor': (816, (162, 164, 150)),
    'hall': (2306, (130, 149, 143)),
    'roof': (1376, (65, 71, 73)),
    'metal': (1088, (49, 63, 64)),
    'glass': (1568, (125, 158, 166)),
    'oak': (512, (153, 126, 89)),
    'board': (272, (48, 75, 66)),
    'light': (288, (239, 233, 203)),
}


@dataclass(frozen=True)
class Part:
    group: str
    name: str
    center: tuple
    size: tuple
    finish: str
    collide: bool = True
    transparency: float = 0.0
    pitch: float = 0.0
    light: bool = False


def outside_edges(rectangles):
    """Return merged segments around the union of the aligned floor plates."""
    xcuts = sorted({a for x, u, _, _ in rectangles for a in (x, u)})
    zcuts = sorted({a for _, _, z, v in rectangles for a in (z, v)})
    cells = {(i, j) for i, (x, u) in enumerate(zip(xcuts, xcuts[1:]))
             for j, (z, v) in enumerate(zip(zcuts, zcuts[1:]))
             if any(a <= x < u <= b and c <= z < v <= d for a, b, c, d in rectangles)}
    runs = {}
    for i, j in sorted(cells):
        for di, dj, axis, fixed, start, end, inward in (
            (0, -1, 'X', zcuts[j], xcuts[i], xcuts[i + 1], 1),
            (0, 1, 'X', zcuts[j + 1], xcuts[i], xcuts[i + 1], -1),
            (-1, 0, 'Z', xcuts[i], zcuts[j], zcuts[j + 1], 1),
            (1, 0, 'Z', xcuts[i + 1], zcuts[j], zcuts[j + 1], -1),
        ):
            if (i + di, j + dj) not in cells:
                runs.setdefault((axis, fixed, inward), []).append((start, end))
    result = []
    for (axis, fixed, inward), spans in sorted(runs.items()):
        start, end = sorted(spans)[0]
        for a, b in sorted(spans)[1:]:
            if a == end:
                end = b
            else:
                result.append((axis, fixed, start, end, inward))
                start, end = a, b
        result.append((axis, fixed, start, end, inward))
    return result


def cut_rectangle(rect, hole):
    a, b, c, d = rect
    x, u, z, v = hole
    x, u, z, v = max(x, a), min(u, b), max(z, c), min(v, d)
    if x >= u or z >= v:
        return [rect]
    return [(i, j, k, l) for i, j, k, l in
            [(a, x, c, d), (u, b, c, d), (x, u, c, z), (x, u, v, d)] if i < j and k < l]


def build():
    parts = []

    def box(group, name, x, u, lo, hi, z, v, finish, **options):
        assert u > x and hi > lo and v > z, (name, (x, u, lo, hi, z, v))
        parts.append(Part(group, name, ((x + u) / 2, (lo + hi) / 2, (z + v) / 2),
                          (u - x, hi - lo, v - z), finish, **options))

    def strip(group, name, axis, fixed, a, b, lo, hi, thick, finish, **options):
        if b - a <= 0.001 or hi - lo <= 0.001:
            return
        s, t = fixed - thick / 2, fixed + thick / 2
        if axis == 'X':
            box(group, name, a, b, lo, hi, s, t, finish, **options)
        else:
            box(group, name, s, t, lo, hi, a, b, finish, **options)

    def slab(group, name, rect, bottom, top, finish, openings=()):
        rects = [rect]
        for hole in openings:
            rects = [area for r in rects for area in cut_rectangle(r, hole)]
        for a, b, c, d in rects:
            box(group, name, a, b, bottom, top, c, d, finish)

    def banded_wall(group, axis, fixed, a, b, bottom, top, thickness, finish, openings):
        # Use whole horizontal bands for sills and headers. Divide only the bands
        # that actually intersect a window or door opening.
        breaks = sorted({bottom, top, *(y for _, _, lo, hi, _ in openings for y in (lo, hi))})
        active_runs = {}
        for lo, hi in zip(breaks, breaks[1:]):
            cursor = a
            spans = []
            for left, right, sill, head, _ in openings:
                if sill <= lo and hi <= head:
                    spans.append((cursor, left))
                    cursor = right
            spans.append((cursor, b))
            spans = {span for span in spans if span[1] - span[0] > 0.001}
            for span in sorted(active_runs.keys() - spans):
                strip(group, 'Wall', axis, fixed, *span, active_runs.pop(span), lo, thickness, finish)
            for span in sorted(spans - active_runs.keys()):
                active_runs[span] = lo
        for span, lo in sorted(active_runs.items()):
            strip(group, 'Wall', axis, fixed, *span, lo, top, thickness, finish)

    def trim_convex_corners(axis, boundary, a, b, inward, edges, thickness):
        if axis != 'Z':
            return a, b
        # Horizontal runs span convex corners. The vertical runs terminate
        # against the corresponding inner face.
        for end, step in ((a, 1), (b, -1)):
            if any(line == 'X' and y == end and sign == step
                   and ((left <= boundary < right) if inward > 0 else (left < boundary <= right))
                   for line, y, left, right, sign in edges):
                if step == 1:
                    a += thickness
                else:
                    b -= thickness
        return a, b

    def facade(rectangles, floor):
        base, upper = LEVELS[floor:floor + 2]
        group = ('Ground Floor', 'Second Floor', 'Third Floor')[floor] + '/Exterior'
        edges = outside_edges(rectangles)
        entrances = {
            ('X', 74): ((-227, 12), (12, 12)),
            ('X', 136): ((-115, 24),),
            ('X', 320): ((-112, 22),),
            ('X', 402): ((-227, 14), (-8, 14)),
            ('Z', -284): ((233, 16),),
            ('Z', 315): ((231, 18),),
        }
        for axis, boundary, edge_a, edge_b, inward in edges:
            a, b = trim_convex_corners(axis, boundary, edge_a, edge_b, inward, edges, WALL)
            fixed = boundary + inward * WALL / 2
            doors = []
            if floor == 0:
                for at, width in entrances.get((axis, boundary), ()):
                    if a + 3 <= at - width / 2 and at + width / 2 <= b - 3:
                        doors.append((at - width / 2, at + width / 2, base, base + 11.6, 'door'))

            windows = []
            cursor = a
            for start, end in [(d[0], d[1]) for d in doors] + [(b, b)]:
                length = start - cursor
                count = int(length / 35)
                for i in range(count):
                    step = length / count
                    center = cursor + (i + 0.5) * step
                    width = min(21.0, step - 9.0)
                    windows.append((center - width / 2, center + width / 2,
                                    base + 5.7, base + 12.8, 'window'))
                cursor = end
            openings = sorted(doors + windows)
            banded_wall(group, axis, fixed, a, b, base, upper - SLAB, WALL, 'brick', openings)
            plinth_spans = list(zip([edge_a] + [r for _, r, *_ in doors],
                                    [l for l, *_ in doors] + [edge_b]))
            for s, t in plinth_spans if floor == 0 else ():
                strip(group, 'Concrete base', axis, boundary - inward * .07, s, t,
                      base, base + 3.9, .30, 'base', collide=False)
            strip(group, 'Concrete slab edge', axis, boundary - inward * .08, edge_a, edge_b,
                  upper - SLAB, upper, .30, 'concrete', collide=False)
            for left, right, sill, head, kind in openings:
                jamb = 0.43 if kind == 'window' else 0.66
                strip(group, 'Frame head', axis, fixed, left, right, head - jamb, head,
                      WALL + 0.12, 'metal')
                for s, t in ((left, left + jamb), (right - jamb, right)):
                    strip(group, 'Frame jamb', axis, fixed, s, t, sill, head - jamb, WALL, 'metal')
                if kind == 'window':
                    strip(group, 'Concrete sill', axis, fixed, left + jamb, right - jamb,
                          sill, sill + 0.37, WALL + 0.46, 'concrete')
                    strip(group, 'Glazing', axis, fixed, left + jamb, right - jamb,
                          sill + 0.37, head - jamb, 0.28, 'glass', transparency=0.28)
                else:
                    # A stationary, open leaf sits alongside the jamb and leaves
                    # the middle of each original circulation route clear.
                    s, t = left + 0.74, left + 1.02
                    if axis == 'X':
                        box(group, 'Open entry door', s, t, base + .1, base + 9.4,
                            min(boundary, boundary + inward * 4), max(boundary, boundary + inward * 4), 'green')
                    else:
                        box(group, 'Open entry door',
                            min(boundary, boundary + inward * 4), max(boundary, boundary + inward * 4),
                            base + .1, base + 9.4, s, t, 'green')
            if floor == 0:
                for left, right, _, _, _ in doors:
                    entry_landing(axis, boundary, inward, left, right)

    def entry_landing(axis, boundary, inward, left, right):
        for i in range(5):
            vertical = COURT + (GROUND - COURT) * (i + 1) / 5
            a = boundary - inward * (10 - i * 2)
            b = a + inward * 2
            strip('Entrances', 'Approach step', axis, (a + b) / 2, left - 1, right + 1,
                  COURT - .3, vertical, 2, 'concrete')

    def partition(group, floor, label, axis, at, a, b, doors=()):
        base, upper = LEVELS[floor:floor + 2]
        top = upper - SLAB
        open_spans = [(x - w/2, x + w/2, base, base + 10.5, 'door') for x, w in doors]
        banded_wall(group, axis, at, a, b, base, top, 1.15, 'wall', open_spans)
        for left, right, _, head, _ in open_spans if at in (210, 251) else ():
            for s, t in ((left, left + .32), (right - .32, right)):
                strip(group, label + ' jamb', axis, at, s, t, base, head, 1.21, 'metal')
            strip(group, label + ' header', axis, at, left + .32, right - .32, head - .32,
                  head, 1.24, 'metal')

    def tread(group, name, x, u, top, z, v, depth):
        box(group, name, x, u, top - depth, top, z, v, 'concrete')

    def stair(x, z, floor, top_floor):
        group = 'Stairwells'
        base, top = LEVELS[floor:floor + 2]
        run = 1.75
        risers = 12
        flight = run * risers
        back = z + STAIR_SHAFT_DEPTH
        mid = (base + top) / 2
        lower_x, upper_x = x, x + 10
        for i in range(risers):
            p, q = z + i * run, z + (i + 1) * run
            first = base + (mid - base) * (i + 1) / risers
            second = mid + (top - mid) * (i + 1) / risers
            tread(group, 'Lower flight tread', lower_x, lower_x + 9, first, p, q, 1.3)
            tread(group, 'Upper flight tread', upper_x, upper_x + 9, second, z + flight - (i + 1) * run,
                  z + flight - i * run, 1.3)
        tread(group, 'Half landing', x, x + 19, mid, z + flight, back, SLAB)
        for side in (x + .22, x + 8.79, x + 10.22, x + 18.79):
            up = lower_x < side < lower_x + 9
            start, end = (base, mid) if up else (top, mid)
            rail_z = z + flight / 2
            rail_y = (start + end) / 2 + 3.65
            rail_length = hypot(flight, end - start)
            parts.append(Part(group, 'Sloped stair railing', (side, rail_y, rail_z),
                              (.34, .43, rail_length), 'metal',
                              pitch=atan2(start - end, flight)))
            for t in (0, 0.5, 1):
                center_z = z + t * flight
                center_y = start + (end - start) * t
                box(group, 'Railing upright', side - .20, side + .20, center_y - .25,
                    center_y + 3.85, center_z - .19, center_z + .19, 'metal')
        guard(group, 'X', back - .2, x, x + 19, mid)
        guard(group, 'Z', x + .2, z + flight, back - .2, mid)
        guard(group, 'Z', x + 18.8, z + flight, back - .2, mid)
        # Guard the edges of the hole at the upper level. Arrival is the front
        # edge of the upper flight; the lower-flight half gets a guard.
        if floor + 1 == top_floor:
            guard(group, 'X', z + .15, lower_x, lower_x + 9, top)
        guard(group, 'X', back - .15, x, x + 19, top)
        guard(group, 'Z', x + .15, z, back, top)
        guard(group, 'Z', x + 18.85, z, back, top)

    def guard(group, axis, fixed, start, end, base):
        strip(group, 'Solid guard', axis, fixed, start, end, base, base + 3.55, .34, 'green')
        strip(group, 'Guardrail cap', axis, fixed, start, end, base + 3.55, base + 3.82, .48, 'metal')

    def canopy(name, x, u, z, v, approach_z):
        box('Entrances', name, x, u, GROUND + 12.1, GROUND + 13.4, z, v, 'concrete')
        box('Entrances', 'Dark metal fascia', x, u, GROUND + 12.85, GROUND + 13.6,
            approach_z - .18, approach_z + .18, 'metal', collide=False)
        for c in (x + 2.25, u - 2.25):
            box('Entrances', 'Concrete canopy column', c - 1.25, c + 1.25, COURT,
                GROUND + 12.1, approach_z - 1.2, approach_z + 1.2, 'concrete')

    holes = tuple((x, x + 19, z, z + STAIR_SHAFT_DEPTH) for x, z in STAIRS)
    for area in LOWER:
        slab('Ground Floor/Structure', 'Foundation slab', area, -131.0, GROUND, 'floor')
        slab('Second Floor/Structure', 'Floor and ceiling slab', area, LEVELS[1] - SLAB,
             LEVELS[1], 'floor', holes)
        slab('Third Floor/Structure' if area in UPPER else 'Roofs', 'Third floor or lower roof slab',
             area, LEVELS[2] - SLAB, LEVELS[2], 'floor' if area in UPPER else 'roof', holes)
    for area in UPPER:
        slab('Roofs', 'Upper roof and ceiling slab', area, LEVELS[3] - SLAB, LEVELS[3],
             'roof', (holes[0],))

    for floor, plate in enumerate((LOWER, LOWER, UPPER)):
        facade(plate, floor)
        base, top = LEVELS[floor:floor + 2]
        group = ('Ground Floor', 'Second Floor', 'Third Floor')[floor]
        south_partition_end = 391.6 if floor == 0 else 399.6
        # Preserve the east-west cross hall and the central north-south spine.
        for axis, at, a, b, doors, label in (
            ('X', 210, -281.6, -146, ((-251, 10), (-209, 11), (-161, 9)), 'North classroom'),
            ('X', 210, -78, 45.6, ((-63, 12), (-13, 11), (28, 10)), 'North classroom'),
            ('X', 251, -281.6, -147, ((-257, 13), (-205, 11), (-160, 10)), 'West stair and classrooms'),
            ('X', 251, -75, 45.6, ((-57, 10), (-10, 11), (25, 14)), 'East stair and classrooms'),
            ('Z', -228, 138.4, 209.425, ((167, 9),), 'West classroom'),
            ('Z', -172, 138.4, 209.425, ((168, 10),), 'West classroom'),
            ('Z', -26, 138.4, 209.425, ((174, 9),), 'East classroom'),
            ('Z', -225, 251.575, south_partition_end, ((274, 10), (330, 11), (380, 10)), 'West wing'),
            ('Z', -8, 251.575, south_partition_end, ((289, 10), (333, 12), (374, 10)), 'South wing'),
            ('X', 326, -281.6, -225.575, ((-255, 11),), 'West wing'),
            ('X', 358, -224.425, -178.4, ((-192, 10),), 'West wing'),
            ('X', 331, -61.6, -8.575, ((-40, 10),), 'South wing'),
            ('X', 358, -7.425, 45.6, ((24, 11),), 'South wing'),
        ):
            partition(group + '/Interior walls', floor, label, axis, at, a, b, doors)
        if floor < 2:
            for axis, at, a, b, doors, label in (
                ('Z', -222, 76.4, 138.4, ((105, 10),), 'North west wing'),
                ('Z', 19, 76.4, 138.4, ((112, 11),), 'North east wing'),
                ('X', 200, 48, 267.6, ((76, 12), (170, 14), (223, 11)), 'East classrooms'),
                ('X', 256, 48, 267.6, ((80, 12), (142, 13), (228, 16)), 'Library and gym'),
                ('Z', 127, 156.4, 199.425, ((176, 10),), 'East classrooms'),
                ('Z', 195, 156.4, 199.425, ((176, 10),), 'East classrooms'),
                ('Z', 165, 256.575, 372.6, ((278, 13), (339, 13)), 'Library and gym'),
                ('X', 328, 50.4, 164.425, ((113, 13),), 'Library'),
            ):
                partition(group + '/Interior walls', floor, label, axis, at, a, b, doors)
        # Corridors have one contrasting inset floor finish and paired ceiling rows.
        ceiling = top - SLAB
        slab(group + '/Structure', 'Cross hall flooring', (-280.6, 45.6, 211.0, 250.0), base, base + .035, 'hall')
        slab(group + '/Structure', 'North lobby flooring', (-145.4, -78.6, 138.4, 211.0), base, base + .035, 'hall')
        slab(group + '/Structure', 'South lobby flooring', (-145.4, -78.6, 250.0, 290.0), base, base + .035, 'hall')
        if floor < 2:
            slab(group + '/Structure', 'East hall flooring', (45.6, 267.6, 201, 255), base, base + .035, 'hall')
        lights = [(x, 231) for x in (-263, -219, -168, -115, -61, -9, 34)]
        lights.extend([(-114, 164), (-114, 274), (-253, 318), (-28, 319), (-253, 378), (-27, 378),
                       (-208, 172), (27, 171)])
        if floor < 2:
            lights.extend([(-250, 106), (-190, 106), (-28, 106), (50, 106),
                           (72, 232), (115, 232), (157, 232), (202, 232), (244, 232),
                           (291, 232), (103, 292), (218, 303), (217, 346)])
        for i, (x, z) in enumerate(lights):
            box(group + '/Lighting', 'Ceiling luminaire', x - 5, x + 5, ceiling - .36, ceiling,
                z - 1.35, z + 1.35, 'light', collide=False, light=i < 9 or i % 2 == 1)
        for x in (-144, -78):
            for z in (209, 251):
                box(group + '/Structure', 'Concrete hall pier', x - 1, x + 1, base, ceiling,
                    z - 1, z + 1, 'concrete')

    for x, z in STAIRS:
        top_floor = 3 if x == STAIRS[0][0] else 2
        for floor in range(top_floor):
            stair(x, z, floor, top_floor)

    # Covered arrival platforms and wide door approaches face the two retained
    # courtyard cache and spawn groups.
    canopy('North entrance canopy', -134, -96, 119, 136, 120.4)
    canopy('South entrance canopy', -129, -95, 320, 337, 335.6)
    slab('Entrances', 'North court landing', (-158, -99, 103, 126), COURT - 1, COURT, 'concrete')
    slab('Entrances', 'South court landing', (-160, -101, 330, 364), COURT - 1, COURT, 'concrete')
    slab('Entrances', 'North aid landing', (-175, -161, 103, 117), COURT - 1, COURT, 'concrete')
    slab('Entrances', 'South aid landing', (-176, -163, 349, 361), COURT - 1, -127.9549, 'concrete')
    # Small transition to the south medical ledge, beside the west wing.
    for i in range(2):
        slab('Entrances', 'Medical landing step', (-163 + i * 1.85, -163 + (i + 1) * 1.85, 350, 360),
             COURT - .25, -127.9549 - (i + 1) * .60, 'concrete')

    roof = LEVELS[3]
    banded_wall('Roofs', 'X', 254.75, -271, -250, roof, roof + 11.9, 1.5,
                'brick', [(-259.4, -250.9, roof, roof + 10.2, 'door')])
    roof_stair_back = STAIRS[0][1] + STAIR_SHAFT_DEPTH
    strip('Roofs', 'Roof stair enclosure', 'X', roof_stair_back + 1.25, -271, -250, roof, roof + 11.9, 1.5, 'brick')
    for x in (-270.25, -250.75):
        strip('Roofs', 'Roof stair enclosure', 'Z', x, 255.5, roof_stair_back + .5, roof, roof + 11.9, 1.5, 'brick')
    slab('Roofs', 'Roof stair canopy', (-271.6, -249.4, 253.4, roof_stair_back + 2.6), roof + 11.9,
         roof + 13.2, 'roof')
    slab('Roofs', 'Bell mounting plate', (-117.2, -112.8, 248.8, 251.2),
         roof, -68.70081, 'concrete')

    # The highest deck has railings on every exposed edge, including the
    # existing bell position. Lower roofs get continuous concrete coping.
    lower_edges, upper_edges = outside_edges(LOWER), outside_edges(UPPER)
    for axis, boundary, a, b, inward in lower_edges:
        if any(line == axis and fixed == boundary and l <= a and r >= b
               for line, fixed, l, r, _ in upper_edges):
            continue
        # Split copings where the shorter boundary of an upper floor shares
        # the lower roof edge.
        a, b = trim_convex_corners(axis, boundary, a, b, inward, lower_edges, 1.38)
        spans = [(a, b)]
        for line, fixed, left, right, _ in upper_edges:
            if line != axis or fixed != boundary:
                continue
            spans = [(k, l) for s, t in spans for k, l in
                     ((s, min(t, left)), (max(s, right), t)) if k < l]
        for a, b in spans:
            strip('Roofs', 'Lower parapet', axis, boundary + inward * .69, a, b,
                  LEVELS[2], LEVELS[2] + 3.2, 1.38, 'concrete')
    for axis, boundary, a, b, inward in upper_edges:
        a, b = trim_convex_corners(axis, boundary, a, b, inward, upper_edges, 1.44)
        strip('Roofs', 'Upper parapet', axis, boundary + inward * .72, a, b, LEVELS[3],
              LEVELS[3] + 3.7, 1.44, 'concrete')

    # Restrained furnishing away from cache approaches and AI home positions.
    for group, base in (('Ground Floor/Furnishings', GROUND), ('Second Floor/Furnishings', LEVELS[1])):
        for x, z in ((-217, 138.61), (-188, 138.61), (27, 138.61), (98, 256.785), (213, 256.785)):
            box(group, 'Teaching board', x - 5.5, x + 5.5, base + 4.2, base + 8.6,
                z - .21, z + .21, 'board', collide=False)
            box(group, 'Desk worktop', x - 4.4, x + 4.4, base + 3.2, base + 3.65,
                z + 4, z + 7.7, 'oak')
            for offset in (-3.7, 3.7):
                box(group, 'Desk pedestal', x + offset - .37, x + offset + .37,
                    base, base + 3.2, z + 4.4, z + 7.3, 'metal')
        for z in (273, 299, 326):
            box(group, 'Library shelving', 156.5, 160, base, base + 7.2, z - 6, z + 6, 'oak')
    return parts
