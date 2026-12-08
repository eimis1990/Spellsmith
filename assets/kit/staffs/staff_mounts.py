"""Fitted pommels and the sculpted lower shoulders of the Astral Compass.

All dimensions use the staff sheet's front elevation. Positive depth faces the viewer.
"""
from mathutils import Vector
from mathutils.geometry import tessellate_polygon


def pommel(w, *, crest, joint, shoulder, waist, lower, heel, gem_top, gem_waist,
           gem_bottom, gem_width, neck_top, two_tone=False):
    """Build the neck and frame on a common seam, with an open seat through both faces."""
    x = w.center
    # Trace the right half clockwise from the centre of the neck to the flat heel.
    # Each tuple gives horizontal offset, sheet height and position along the edge of the opening.
    rim = [
        (0, crest, 0), (*joint, .57), (*shoulder, .82),
        (*waist, 1), (*lower, .79), (*heel, .10), (0, heel[1] + 1, 0),
    ]
    half = len(rim) - 1
    rim += [(-dx, y, f) for dx, y, f in reversed(rim[1:half])]
    count = len(rim)
    vertices, faces, slots = [], [], []

    def ring(points):
        start = len(vertices)
        vertices.extend(points)
        return list(range(start, len(vertices)))

    def face(indices, material):
        faces.append(indices)
        slots.append(material)

    def sector(i):
        # The upper flanks form the gold band on IV. Its lower heel and neck show plum metal.
        k = min(i, count - i - 1)
        return int(two_tone and k not in (1, 2, 3))

    def band(a, b):
        for i in range(count):
            j = (i + 1) % count
            face((a[i], a[j], b[j], b[i]), sector(i))

    # Both bodies share only the girdle line. The bore opens out toward the faces.
    def aperture(i, lateral, vertical):
        dx, _, fraction = rim[i]
        upper = min(i, count-i) <= 3
        tip = gem_top - vertical if upper else gem_bottom + vertical
        height = tip + (gem_waist-tip)*fraction
        span = (gem_width + lateral)*fraction
        return x + (span if dx >= 0 else -span), height

    def face_depth(dx, y):
        slope = .36 if y < waist[1] else -.16
        return 24 + slope*(y-waist[1]) - .24*abs(dx)

    bearing = ring([(*aperture(i, 0, 0), 0) for i in range(count)])
    skins = []
    for side in (-1, 1):
        outside = ring([(x+dx, y, side*face_depth(dx, y)) for dx,y,_ in rim])
        surround = [aperture(i, 2.4, 2.8) for i in range(count)]
        bevel = ring([(px, y, side*face_depth(px-x, y)) for px,y in surround])
        mouth = [aperture(i, .55, .65) for i in range(count)]
        lip = ring([(px, y, side*(face_depth(px-x, y)-2.4)) for px,y in mouth])
        band(outside, bevel)
        band(bevel, lip)
        band(lip, bearing)
        skins.append(outside)

    back, front = skins
    # The frame and tang meet edge to edge, including the diagonals either side of the crest.
    for i in range(1, count-1):
        j = i+1
        face((back[i], back[j], front[j], front[i]), sector(i))
    bottom_neck = [front[0], front[1], back[1], back[0], back[-1], front[-1]]
    width = joint[0] * .88
    top_neck = ring([(x+dx, neck_top, d) for dx,d in
                     [(0, 15), (width, 8), (width, -8), (0, -15), (-width, -8), (-width, 8)]])
    for i in range(6):
        j = (i+1) % 6
        face((bottom_neck[i], bottom_neck[j], top_neck[j], top_neck[i]), 1)
    face(top_neck, 1)
    w.solid("Pommel • socket and setting", vertices, faces, ["gold", "plum"], slots)

    diamond_in_seat(w, "Pommel • seated diamond", x, gem_waist, gem_width,
                    gem_top, gem_bottom, 0, 31, 31)


def diamond_in_seat(w, name, x, waist, width, top, bottom, depth, crown, pavilion):
    """A closed, two-sided brilliant kite. The setting bears on its middle girdle."""
    kite = [(0, top-waist), (width, 0), (0, bottom-waist), (-width, 0)]
    points = []
    for scale, dz in [(.37, -pavilion), (.985, -3), (1, 0), (.985, 3), (.37, crown)]:
        points.extend((x+dx*scale, waist+dy*scale, depth+dz) for dx,dy in kite)
    facets = [(3, 2, 1, 0), (16, 17, 18, 19)]
    for row in range(4):
        for i in range(4):
            j = (i+1) % 4
            facets.append((4*row+i, 4*row+j, 4*row+4+j, 4*row+4+i))
    w.solid(name, points, facets, ["gem"])


def compass_clasp(w):
    # The stone sits ahead of the wine-coloured undergallery. Only the metal back of
    # the clasp reaches the gallery and the neck. Its rear face remains open to the light.
    x, y = w.center, 351
    outline = [(0,-57), (46,0), (0,64), (-46,0)]
    seat = [(0,-33), (25,0), (0,39), (-25,0)]
    points = []
    profiles = [(outline,9,1), (outline,23,1), (seat,42,1.035),
                (seat,32,1), (seat,18,1.05)]
    for loop, depth, scale in profiles:
        points.extend((x+dx*scale, y+dy*scale, depth) for dx,dy in loop)
    faces = [(4*j+i, 4*j+(i+1)%4, 4*((j+1)%5)+(i+1)%4, 4*((j+1)%5)+i)
             for j in range(5) for i in range(4)]
    w.solid("Throat • gold clasp", points, faces, ["gold"])
    diamond_in_seat(w, "Throat • seated diamond", x, y, 25, y-33, y+39, 32, 24, 13)


def compass_shoulders(w, curve):
    # The scalloped lower edge runs into the inner curve of the gold crescent.
    # It stops there, leaving a window of background on either side of the central neck.
    scallop = curve([(1392, 361), (1423, 359), (1444, 385), (1455.5, 418)], samples=10)
    ridge = curve([(1394, 344), (1425, 343), (1448, 368), (1459, 402)], samples=10)
    edge = [(1374, 240), (1334, 281), (1337, 304), (1354, 293), (1371, 362)] + scallop
    edge += [(1461, 410), (1470, 369), (1454, 335), (1417, 305), (1390, 248)]
    bevel = [(1370, 254), (1336, 282), (1339, 298), (1374, 275), (1387, 344)] + ridge
    bevel += [(1460, 397), (1460, 370), (1448, 342), (1410, 311), (1384, 258)]

    # Each band has a broad chisel-cut end and two longitudinal faces meeting at a ridge.
    outside = curve([(1405, 309), (1435, 306), (1461, 318), (1474, 346),
                     (1484, 365), (1486, 385), (1479, 406),
                     (1475, 424), (1467, 436), (1459.2, 444)], samples=18)
    inside = curve([(1385, 327), (1415, 326), (1439, 341), (1453, 364),
                    (1464, 384), (1462, 402), (1454, 418),
                    (1455, 429), (1457, 439), (1458, 443.4)], samples=18)

    for sign, label in [(1, "left"), (-1, "right")]:
        def mirror(x):
            return w.center + sign*(x-w.center)

        n = len(edge)
        points = [(mirror(x), y, depth) for profile, depth in
                  [(bevel, -17), (edge, -8), (edge, 5), (bevel, 17)] for x,y in profile]
        faces = [(j*n+i, j*n+(i+1)%n, (j+1)*n+(i+1)%n, (j+1)*n+i)
                 for j in range(3) for i in range(n)]
        triangles = tessellate_polygon([[Vector((x, y, 0)) for x,y in bevel]])
        faces.extend(triangles)
        # Fold the arrowhead into the cheek itself. The concave crease runs from
        # the notch toward the gold crescent and dies underneath its squared brow.
        new_points = [(1397, 318, 24), (1387, 326, 7)]
        points.extend((mirror(x), y, d) for x,y,d in new_points)
        crest, valley = n, n+1
        face_xy = bevel + [(x,y) for x,y,_ in new_points]
        panels = [[0, 1, 2, 3], [0, 3, crest, n-2, n-1], [3, valley, crest],
                  [*range(3, n-1), crest, valley]]
        for panel in panels:
            contour = [Vector((*face_xy[i], 0)) for i in panel]
            for tri in tessellate_polygon([contour]):
                faces.append(tuple(3*n+panel[i] for i in tri))
        w.solid("Notched violet shoulder • "+label, points, faces, ["violet"])

        sections = []
        for p,q in zip(outside, inside, strict=True):
            thickness = min(11, (Vector(p)-Vector(q)).length*.55)
            # The ridge sits toward the concave edge and turns from a bright gold brow
            # into a darker return as the blade curves downward.
            section = []
            for f, h in [(0,.14), (.055,.38), (.70,1), (.965,.28), (1,.08),
                         (1,-.28), (.76,-.60), (.12,-.64), (0,-.30)]:
                section.append((mirror(p[0]+(q[0]-p[0])*f), p[1]+(q[1]-p[1])*f,
                                17 + h*thickness))
            sections.append(section)
        blade = w.rings("Gold crescent • "+label, sections, ["gold"])
        # Smooth along the polished arc. Keep the chisel end and longitudinal ridges crisp.
        sides = len(sections[0])
        for poly in blade.data.polygons:
            poly.use_smooth = len(poly.vertices) == 4
        for mesh_edge in blade.data.edges:
            a,b = mesh_edge.vertices
            mesh_edge.use_edge_sharp = a//sides != b//sides
