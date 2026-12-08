"""Small closed meshes for the wand kit. Design dimensions use half-stud increments."""
from math import atan2, cos, pi, sin, tau

import bmesh
import bpy
from mathutils import Vector

UNIT = .5
GRIP_HEIGHT = .82


class Assembly:
    def __init__(self, tier, x, finishes):
        self.tier = tier
        self.prefix = f"W{tier:02d}"
        self.material = finishes
        self.collection = bpy.data.collections.new(f"{self.prefix} | Wand {tier}")
        bpy.context.scene.collection.children.link(self.collection)
        self.root = self.object("Grip pivot", None)
        self.root.empty_display_type = "PLAIN_AXES"
        self.root.empty_display_size = .08
        self.root.location = (x * UNIT, 0, GRIP_HEIGHT * UNIT)
        self.origins = {self.root: Vector((0, 0, GRIP_HEIGHT))}

    def object(self, name, data):
        obj = bpy.data.objects.new(f"{self.prefix} • {name}", data)
        self.collection.objects.link(obj)
        return obj

    def attach(self, obj, origin, parent):
        parent = parent or self.root
        self.origins[obj] = Vector(origin)
        obj.parent = parent
        obj.location = (Vector(origin) - self.origins[parent]) * UNIT
        return obj

    def joint(self, name, origin):
        obj = self.object(name, None)
        obj.empty_display_type = "CIRCLE"
        obj.empty_display_size = .045
        return self.attach(obj, origin, None)

    def mesh(self, name, vertices, faces, materials, indices=None, uvs=None, parent=None, origin=None):
        center = Vector(origin) if origin is not None else sum((Vector(v) for v in vertices), Vector()) / len(vertices)
        data = bpy.data.meshes.new(f"{self.prefix} {name}")
        data.from_pydata([(Vector(v) - center) * UNIT for v in vertices], [], faces)
        data.update()
        for mat in materials:
            data.materials.append(self.material[mat] if isinstance(mat, str) else mat)
        if indices is not None:
            data.polygons.foreach_set("material_index", indices)
        uv = data.uv_layers.new(name="Finish UV")
        for p in data.polygons:
            for j, k in enumerate(p.loop_indices):
                if uvs is None:
                    x, y, z = vertices[data.loops[k].vertex_index]
                    coord = (x + .4 * y, z + .3 * y)
                else:
                    coord = uvs[p.index][j]
                uv.data[k].uv = coord
        bm = bmesh.new()
        bm.from_mesh(data)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        bm.to_mesh(data)
        bm.free()
        return self.attach(self.object(name, data), center, parent)

    def sweep(self, name, rings, materials, slot=None, vertical=None, **options):
        sides = len(rings[0])
        verts = [point for ring in rings for point in ring]
        faces = [tuple(reversed(range(sides)))]
        indices = [0]
        circle_uv = [(.5 + .48 * cos(tau * i / sides), .5 + .48 * sin(tau * i / sides)) for i in range(sides)]
        uvs = [circle_uv[::-1]]
        # Ring seams need two UV coordinates at the same vertex so wood grain wraps.
        for j in range(len(rings) - 1):
            v0, v1 = vertical[j:j + 2] if vertical is not None else (j / (len(rings)-1), (j+1) / (len(rings)-1))
            for i in range(sides):
                a, b = sides * j + i, sides * j + (i + 1) % sides
                faces.append((a, b, b + sides, a + sides))
                indices.append(slot(j, i) if slot else 0)
                uvs.append([(i / sides, v0), ((i + 1) / sides, v0),
                            ((i + 1) / sides, v1), (i / sides, v1)])
        faces.append(tuple(range(len(verts) - sides, len(verts))))
        indices.append(0)
        uvs.append(circle_uv)
        return self.mesh(name, verts, faces, materials, indices, uvs, **options)

    def lathe(self, name, profile, materials, sides=12, center=(0, 0), slot=None, angle=.13):
        rings = [[(center[0] + r * cos(tau * i / sides + angle),
                   center[1] + r * sin(tau * i / sides + angle), z) for i in range(sides)] for z, r in profile]
        return self.sweep(name, rings, materials, slot, vertical=[z for z, r in profile])

    def wood(self, name, stations, sides=9):
        rings = []
        for j, (x, y, z, radius) in enumerate(stations):
            ring = []
            for i in range(sides):
                a = tau * i / sides + .17 + .075 * sin(j * .85)
                r = radius * (1 + .058 * sin(3 * a + j * .57) + .032 * cos(5 * a - j * .27))
                ring.append((x + r * cos(a), y + r * sin(a), z))
            rings.append(ring)
        return self.sweep(name, rings, ["wood"], vertical=[s[2] * .36 for s in stations])

    def collar(self, name, z, radius, height, center=(0, 0)):
        rows = [(0, .86), (.10, .93), (.22, 1), (.30, 1), (.34, .976),
                (.70, .976), (.74, 1), (.84, 1), (1, .87)]
        return self.lathe(name, [(z + h * height, r * radius) for h, r in rows],
                          ["gold", "goldhi", "antique"], center=center,
                          slot=lambda j, i: [2, 0, 1, 2, 0, 1, 0, 1][j])

    def gold_ring(self, name, center, section, sides=16):
        """Revolve a closed section, including the bore. Each row colors its outgoing face."""
        x, y, z = center
        verts = []
        faces = []
        slots = []
        for j, (dz, radius, material) in enumerate(section):
            for i in range(sides):
                angle = tau * (i + .5) / sides
                verts.append((x + radius * cos(angle), y + radius * sin(angle), z + dz))
                next_row = (j + 1) % len(section)
                next_side = (i + 1) % sides
                faces.append((j*sides+i, j*sides+next_side, next_row*sides+next_side, next_row*sides+i))
                slots.append(material)
        return self.mesh(name, verts, faces, ["gold", "goldhi", "antique"], slots, origin=center)

    def leather(self, bottom, top, radius, turns):
        self.lathe("Grip • leather underwrap", [(bottom, radius * .97), (bottom + .04, radius),
                   (top - .04, radius), (top, radius * .97)], ["leather"], sides=20)
        thickness = (top - bottom) / (turns + .83)
        profile = [(-.44, -.009), (-.46, .003), (-.37, .016), (-.29, .021),
                   (.27, .019), (.43, .013), (.46, .002), (.42, -.009)]
        rings = []
        steps = int(turns * 34)
        for k in range(steps + 1):
            fraction = k / steps
            a = fraction * tau * turns + .7
            center = bottom + .43 * thickness + (top - bottom - .86 * thickness) * fraction
            ring = []
            for offset, dr in profile:
                r = radius + dr + .003 * sin(a * 2 + fraction * 6)
                ring.append((r * cos(a), r * sin(a), center + offset * thickness))
            rings.append(ring)
        self.sweep("Grip • spiral leather binding", rings, ["leather", "welt"],
                   lambda j, i: 1 if i in (0, 6, 7) else 0,
                   vertical=[k / 34 for k in range(steps + 1)])

    def blade(self, name, stations, materials, slot=None, parent=None):
        """A ridged goldsmith's section swept along an x/z silhouette."""
        rings = []
        for k, (x, y, z, halfwidth, depth) in enumerate(stations):
            start, end = stations[max(0, k - 1)], stations[min(len(stations)-1, k + 1)]
            angle = atan2(end[2] - start[2], end[0] - start[0])
            nx, nz = -sin(angle), cos(angle)
            section = [(1, -.20), (.72, -.68), (-.07, -1), (-.87, -.53), (-1, -.12),
                       (-.85, .58), (0, .82), (.83, .55)]
            rings.append([(x + nx * halfwidth * a, y + depth * b, z + nz * halfwidth * a)
                          for a, b in section])
        return self.sweep(name, rings, materials, slot, parent=parent)

    def relief(self, name, x, y, z, outline, depth, materials, parent=None, facets=None):
        """Front and back cut to a central ridge, with a bevel around the girdle."""
        n = len(outline)
        vertices = [(x + dx, y, z + dz) for dx, dz in outline]
        vertices += [(x + .935 * dx, y - depth * .24, z + .935 * dz) for dx, dz in outline]
        vertices += [(x, y - depth, z), (x, y + depth * .55, z)]
        faces, indices = [], []
        for i in range(n):
            j = (i + 1) % n
            faces += [(i, j, n+j, n+i), (n+i, n+j, 2*n), (j, i, 2*n+1)]
            indices += [min(1, len(materials)-1), facets[i % len(facets)] if facets else 0, 0]
        width = max(abs(dx) for dx, dz in outline)
        height = max(abs(dz) for dx, dz in outline)
        uvs = [[(.5 + (vertices[k][0]-x)/(2*width), .5 + (vertices[k][2]-z)/(2*height)) for k in face]
               for face in faces]
        return self.mesh(name, vertices, faces, materials, indices, uvs, parent=parent, origin=(x, y, z))

    def diamond_plate(self, name, x, y, z, w, h, depth, mats, parent=None):
        return self.relief(name, x, y, z, [(0, h), (w, 0), (0, -h), (-w, 0)],
                           depth, mats, parent, [0, min(2, len(mats)-1), 0, min(1, len(mats)-1)])

    def star(self, name, x, y, z, w, h, depth, mats, parent=None):
        outline = [(w * cos(pi/2 - i*pi/4) * (.38 if i % 2 else 1),
                    h * sin(pi/2 - i*pi/4) * (.38 if i % 2 else 1)) for i in range(8)]
        return self.relief(name, x, y, z, outline, depth, mats, parent,
                           [1, 0, 0, 2, 0, 1, 1, 0] if len(mats) >= 3 else None)

    def jewel(self, name, xyz, radius, height, mats, parent=None):
        """Hexagonal amethyst, with a step at the girdle and alternating kite facets."""
        x, y, center = xyz
        sides = 6
        verts = [(x, y, center - height/2)]
        for dz, r, turn in [(-.235, .72, .04), (.105, 1, 0), (.145, .975, 0)]:
            for i in range(sides):
                a = tau * i / sides - pi/2 + .22 + turn
                verts.append((x + radius * r * cos(a), y + radius * r * sin(a), center + dz * height))
        top = len(verts)
        verts.append((x, y, center + height/2))
        faces, indices = [], []
        for i in range(sides):
            j = (i + 1) % sides
            a, b = 1 + i, 1 + j
            faces += [(0, b, a), (a, b, b+sides, a+sides),
                      (a+sides, b+sides, b+2*sides, a+2*sides), (a+2*sides, b+2*sides, top)]
            indices += [[2, 1, 0, 3, 5, 0][i], [0, 3, 5, 1, 0, 2][i],
                        [2, 0, 4, 1, 2, 4][i], [2, 1, 5, 0, 2, 4][i]]
        uvs = []
        for i in range(sides):
            uvs += [[(.5,0), (1,.265), (0,.265)],
                    [(0,.265), (1,.265), (1,.605), (0,.605)],
                    [(0,.605), (1,.605), (1,.645), (0,.645)],
                    [(0,.645), (1,.645), (.5,1)]]
        return self.mesh(name, verts, faces, mats, indices, uvs, parent=parent, origin=xyz)
