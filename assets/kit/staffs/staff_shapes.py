"""Closed staff meshes authored in the front elevation of the owner's drawing.

A point is (sheet x, sheet y, depth toward viewer). One pixel is .008 model units.
Every free stone is built around its own centre before its vertical spin is applied.
"""
from math import cos, pi, sin, tau

import bpy
from mathutils import Vector

from geometry import Assembly, UNIT
from staff_finishes import diamond_finish

SCALE = .008
BASELINE = 849
GRIP_LINE = 600
FRAMES = 192


class Staff(Assembly):
    def __init__(self, number, title, x, finishes):
        self.tier = number
        self.prefix = f"S{number:02d}"
        self.material = finishes
        self.center = x
        self.collection = bpy.data.collections.new(f"{self.prefix} | {title}")
        bpy.context.scene.collection.children.link(self.collection)
        self.root = self.object("Grip pivot", None)
        self.root.empty_display_size = .08
        self.origins = {self.root: Vector(self.point(x, GRIP_LINE, 0))}
        self.root.location = ((x-885)*SCALE, 0, (BASELINE-GRIP_LINE)*SCALE)

    def point(self, x, y, depth):
        unit = SCALE / UNIT
        return ((x-self.center)*unit, -depth*unit, (BASELINE-y)*unit)

    def solid(self, name, points, faces, mats, indices=None, pivot=None):
        if "gem" in mats:
            depths = [p[2] for p in points]
            thickness = (max(depths) - min(depths)) * SCALE
            mats = [diamond_finish(self.material[m], thickness) for m in mats]
        return self.mesh(name, [self.point(*p) for p in points], faces, mats, indices,
                         origin=self.point(*pivot) if pivot else None)

    def rings(self, name, sections, mats, slot=None, vertical=None):
        return self.sweep(name, [[self.point(*p) for p in row] for row in sections],
                          mats, slot, vertical)

    def spindle(self, name, x, rows, material, sides=10, depth=0, depth_scale=1):
        sections = []
        for y, radius in rows:
            sections.append([(x + radius*cos(tau*i/sides+.20), y, depth + depth_scale*radius*sin(tau*i/sides+.20))
                             for i in range(sides)])
        return self.rings(name, sections, [material], vertical=[y/175 for y, _ in rows])

    def cuff(self, name, x, y, radius, height, material="gold"):
        return self.spindle(name, x, [(y+height*h, radius*r) for h,r in
                            [(-.5,.80),(-.28,1),(.20,1),(.5,.82)]], material)

    def helix(self, name, x, bottom, top, radius, turns, width, material, underwrap=False):
        slant = .36 if underwrap else 0
        if underwrap:
            rows = []
            for y in (bottom, top):
                rows.append([(x+(radius-1.6)*cos(tau*i/28), y-slant*radius*cos(tau*i/28),
                              (radius-1.6)*sin(tau*i/28)) for i in range(28)])
            self.rings(name+" • underwrap", rows, ["hide"])
        sections, uv_height = [], []
        count = round(turns*42)
        for k in range(count+1):
            t = k/count
            a = -tau*turns*t - pi*.48
            yc = bottom + (top-bottom)*t - slant*radius*cos(a)
            section = []
            backing = -2 if underwrap else -11
            for h,dr in [(-.50,backing),(-.50,.6),(-.40,2.1),(.34,2.4),(.5,.9),(.5,backing)]:
                r = radius+dr
                section.append((x+r*cos(a), yc+h*width, r*sin(a)))
            sections.append(section)
            uv_height.append(t*turns*1.35)
        self.rings(name, sections, [material, "edge" if underwrap else material],
                   lambda j,i: int(i in (0,4,5)), uv_height)

    def strip(self, name, outer, inner, depth, material, offset=0):
        """Bevel around both borders. The wide front plane follows the drawn silhouette."""
        sections = []
        for p,q in zip(outer, inner, strict=True):
            local_depth = min(depth, max(.6, .84 * (Vector(p)-Vector(q)).length))
            section = []
            for f, d in [(0,.45),(.16,.91),(.64,1),(.88,.90),(1,.42),
                         (1,-.42),(.84,-.92),(.34,-1),(.12,-.91),(0,-.45)]:
                section.append((p[0]+(q[0]-p[0])*f, p[1]+(q[1]-p[1])*f, offset+d*local_depth))
            sections.append(section)
        self.rings(name, sections, [material])

    def annulus(self, name, x, y, outer, inner, depth, material, start=0, end=360, offset=0):
        full = end-start==360
        count = max(4, round((end-start)/6))
        section = [(outer,-.51),(outer,.47),(outer-2,.78),(outer-5,1),
                   (inner+4,.91),(inner+1,.72),(inner,.45),(inner,-.51),
                   (inner+4,-.92),(outer-4,-1)]
        rows = []
        for i in range(count if full else count+1):
            a = (start+(end-start)*i/count)*pi/180
            rows.append([(x+r*cos(a), y-r*sin(a), offset+depth*d) for r,d in section])
        if not full:
            return self.rings(name, rows, [material])
        points = [p for row in rows for p in row]
        n = len(section)
        faces = [(j*n+i,j*n+(i+1)%n,((j+1)%count)*n+(i+1)%n,((j+1)%count)*n+i)
                 for j in range(count) for i in range(n)]
        return self.solid(name, points, faces, [material])

    def lozenge(self, name, x, y, w, top, bottom, depth, material, offset=0, center_y=None):
        outline = [(x,y-top),(x+w,y),(x,y+bottom),(x-w,y)]
        return self.plate(name, outline, (x, y if center_y is None else center_y), depth, material, offset)

    def plate(self, name, outline, center, depth, material, offset=0):
        x,y = center
        n = len(outline)
        points = [(a,b,offset+d*depth) for d in (-.17,.17) for a,b in outline]
        points += [(x,y,offset-depth),(x,y,offset+depth)]
        faces = []
        for i in range(n):
            j = (i+1)%n
            faces += [(i,j,n+j,n+i),(i,2*n,j),(n+i,n+j,2*n+1)]
        return self.solid(name, points, faces, [material])

    def bezel(self, name, x, y, w, top, bottom, depth, offset=0, material="gold",
              opening=.56, opening_vertical=None):
        """A gold frame with an actual bore and a two-sided, step-cut diamond."""
        outline = [(0,-top),(w,0),(0,bottom),(-w,0)]
        vt, vb = opening_vertical or (opening, opening)
        aperture = [(0,-top*vt),(w*opening,0),(0,bottom*vb),(-w*opening,0)]
        def scaled(r):
            return [(a*r,b*r) for a,b in outline]
        sections = [(outline,-.20),(outline,.20),(scaled(.85),.77),(aperture,.98),
                    (aperture,-.98),(scaled(.85),-.77)]
        points = [(x+dx,y+dy,offset+d*depth) for path,d in sections for dx,dy in path]
        faces = [(4*j+i,4*j+(i+1)%4,4*((j+1)%6)+(i+1)%4,4*((j+1)%6)+i)
                 for j in range(6) for i in range(4)]
        self.solid(name+" • bezel", points, faces, [material])
        points = []
        for r,d in [(.41,-1.62),(1.003,-.99),(1.003,.99),(.41,1.62)]:
            points += [(x+dx*r,y+dy*r,offset+d*depth) for dx,dy in aperture]
        faces = [(3,2,1,0),(12,13,14,15)]
        for j in range(3):
            for i in range(4):
                k = (i+1)%4
                faces.append((j*4+i,j*4+k,j*4+4+k,j*4+4+i))
        self.solid(name+" • inset diamond", points, faces, ["gem"])

    def chevron(self, name, x, y, radius, height, material):
        # The sleeve follows the shaft all the way around. Its lower edge dips on both faces.
        count = 12
        profile = [(radius-4,-height/2),(radius,-height/2+3),(radius,height/2-3),
                   (radius-4,height/2),(radius-7,height/2-1),(radius-7,-height/2+1)]
        points = []
        for rad,dy in profile:
            for i in range(count):
                a = tau*i/count
                points.append((x+rad*cos(a), y+dy+25*(1-abs(cos(a))),rad*sin(a)))
        faces = [(j*count+i,j*count+(i+1)%count,((j+1)%6)*count+(i+1)%count,
                  ((j+1)%6)*count+i) for j in range(6) for i in range(count)]
        self.solid(name, points, faces, [material])

    def crystal(self, name, x, y, width, height, cut="lozenge", lean=0, depth=0, spin=False):
        # The round rose cuts have offset latitude rings so their facets catch light in motion.
        if cut=="rose":
            sides = 10
            profile = [(-.82,.57,.45),(-.48,.88,0),(0,1,.48),(.47,.89,0),(.82,.59,.48)]
        elif cut=="drop":
            sides = 6
            profile = [(-.82,.60,0),(-.58,.95,0),(-.12,1,0),(.38,.60,.05)]
        elif cut=="shard":
            sides = 6
            profile = [(-.58,.78,0),(.02,1,.10),(.72,.74,.05)]
        else:
            sides = 6
            profile = [(-.38,.68,.05),(-.025,.99,0),(.025,1,0),(.52,.56,.14)]
        a = lean*pi/180
        def p(dx,dy,d):
            return (x+dx*cos(a)-dy*sin(a),y+dx*sin(a)+dy*cos(a),depth+d)
        points = [p(0,-height/2,0)]
        for dz, radius, phase in profile:
            for i in range(sides):
                angle = tau*(i+phase)/sides + .11
                r = width/2*radius
                points.append(p(r*cos(angle),dz*height/2,r*sin(angle)))
        end = len(points)
        points.append(p(0,height/2,0))
        faces, slots = [], []
        for i in range(sides):
            nxt = (i+1)%sides
            faces.append((0,1+i,1+nxt))
            slots.append(int(i%4==0))
            for j in range(len(profile)-1):
                u=1+j*sides+i
                v=1+j*sides+nxt
                if cut=="rose":
                    faces += [(u,v,v+sides),(u,v+sides,u+sides)]
                    slots += [int((i+j)%7==0),0]
                else:
                    faces.append((u,v,v+sides,u+sides))
                    slots.append(int(j==2 and i%3==0))
            faces.append((end,end-sides+nxt,end-sides+i))
            slots.append(0)
        obj = self.solid(name, points, faces, ["gem","light"], slots, (x,y,depth))
        if spin:
            from wand_library import animate
            animate(obj, "rotation_euler", 2, [(1,0),(FRAMES+1,tau)])
        return obj
