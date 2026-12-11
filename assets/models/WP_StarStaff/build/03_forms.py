"""
Phase 3, forms and delivery meshes: every part from the brief, faceted star and gems, bevelled
gold, the two glowing rings, split into one object per material (one Roblox MeshPart each).
Deletes the phase 2 blockout. Re-runnable:

  blender -b --python build/03_forms.py -- --master WP_StarStaff_master.blend

This prop has no sculpt: the LOW meshes are modelled directly with real bevels (hard-surface
weapon route in references/categories.md), so there is no HIGH-to-LOW bake.
"""
import os, sys, math, argparse
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy, bmesh
import _template as T
import staff_parts as S

T.PHASE = "03_forms"
T.OWNER_TAG = "phase:" + T.PHASE
NAME = "WP_StarStaff"


# MATERIALS (colours sampled on the reference, brief: MATERIALS; linear values)

def mat(name, srgb, rough, metal, emit=0.0):
    lin = tuple(((c / 255) / 12.92) if c / 255 <= 0.04045 else (((c / 255) + 0.055) / 1.055) ** 2.4 for c in srgb)
    m = T.material(name, lin + (1,), rough, metal)
    bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    if emit > 0:
        bsdf.inputs["Emission Color"].default_value = lin + (1,)
        bsdf.inputs["Emission Strength"].default_value = emit
    m.diffuse_color = lin + (1,)          # viewport / workbench colour
    m["srgb"] = list(srgb)
    m["roblox"] = "Neon" if emit > 0 else "Metal"
    return m


def materials():
    return dict(
        gold=mat("MAT_Gold", (236, 160, 70), 0.25, 1.0),
        crystal=mat("MAT_Crystal", (105, 30, 235), 0.15, 0.0, 0.12),
        facets=mat("MAT_StarFacets", (130, 60, 235), 0.20, 0.0, 0.1),
        core=mat("MAT_StarCore", (255, 240, 190), 0.20, 0.0, 4.0),
        ring=mat("MAT_RingGlow", (255, 190, 90), 0.30, 0.0, 3.0),
    )


def cleanup_and_triangulate(ob):
    """Merge the coincident vertices the bevel leaves at thin tips, drop zero-area faces, and lock
    the triangulation (the delivery is triangles; Roblox triangulates anyway)."""
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-6)
    bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="BEAUTY", ngon_method="BEAUTY")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()


def make(part, fill, material, origin=None, bevel=None):
    bm = bmesh.new()
    fill(bm)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    name = "%s_%s_LOD0" % (NAME, part)
    ob = T.new_mesh_object(name, bm, "LOW")
    if bevel:
        b = T.bevel(ob, width=bevel[0], segments=bevel[1], angle_limit=30, harden=False)
        b.use_clamp_overlap = True
        T.apply_all_modifiers(ob)
    cleanup_and_triangulate(ob)
    T.shade_smooth(ob, math.radians(30))
    T.assign(ob, material)
    if origin is not None:
        T.set_origin(ob, origin)
    return ob


# PARTS

def gold(bm):
    for mir in (False, True):
        mp = (lambda p: S.mirror_px(p)) if mir else (lambda p: p)
        S.add_ridged_rows(bm, S.HORN_ROWS, S.HORN_EDGE, S.HORN_RIDGE, mirror=mir)
        S.add_plate(bm, S.poly(mp(S.HORN_FOOT)), S.D_HORN_FOOT)
        for (pts, ws), d in ((S.CROWN_RIB, S.D_RIB), (S.LOW_RIB, S.D_RIB),
                             (S.HOOK, S.D_HOOK), (S.HOOK_ARM_UP, S.D_ARM), (S.HOOK_LINK, S.D_ARM)):
            S.add_plate(bm, S.band(mp(pts), ws), d)
        S.add_plate(bm, S.poly(mp(S.CROWN_LEAF)), S.D_LEAF)
        S.add_plate(bm, S.poly(mp(S.HOLDER_LEAF)), S.D_LEAF)
    S.add_lathe(bm, S.lathe_px(S.CRYSTAL_CUP), 8)
    S.add_plate(bm, S.poly(S.CROWN_FRAME), S.D_CROWN_FRAME)
    S.add_plate(bm, S.poly(S.MID_FRAME), S.D_MID_FRAME)
    S.add_plate(bm, S.poly(S.LOW_FRAME), S.D_LOW_FRAME)
    S.add_plate(bm, S.poly(S.HOLDER_V), S.D_HOLDER)
    for c in S.COLLARS_TOP + S.COLLARS_LOW:
        S.add_lathe(bm, S.lathe_px(c), 8)


def gem_plate(bm, px, edge, apex):
    loop = S.poly(px)
    cx = sum(p[0] for p in loop) / len(loop)
    cz = sum(p[1] for p in loop) / len(loop)
    S.add_faceted(bm, loop, edge, apex, (cx, cz))


def crystal(bm):
    S.add_lathe(bm, S.lathe_px(S.CRYSTAL), 6, 30, ysc=S.CRYSTAL_YSC)
    S.add_lathe(bm, S.lathe_px(S.CROWN_CUP), 8, ysc=S.CUP_YSC)      # flattened so the frame and gem stay in front
    for mir in (False, True):
        bar = S.mirror_px(S.HORN_BAR) if mir else S.HORN_BAR
        S.add_plate(bm, S.poly(bar), S.D_BAR, yc=0.004)
        g = S.HORN_GEM
        col = 2 * S.AXIS_COL - g["col"] if mir else g["col"]
        S.add_octa(bm, (S.X(col), 0, S.Z(g["mid"])), g["half"] * S.K, g["half"] * S.K * 0.75,
                   (g["mid"] - g["top"]) * S.K, (g["bot"] - g["mid"]) * S.K)
    gem_plate(bm, S.CROWN_GEM, 0.026, 0.040)       # frame half depth 0.032: the gem stands 8 mm proud, # inferred
    s = S.SHAFT
    S.add_lathe(bm, [(s["r"] * S.K, S.Z(s["top"])), (s["r"] * S.K, S.Z(s["bot"]))], 16)
    gem_plate(bm, S.MID_GEM, 0.018, 0.033)
    S.add_lathe(bm, S.lathe_px(S.LOW_CUP), 8, ysc=S.CUP_YSC)
    gem_plate(bm, S.LOW_GEM, 0.021, 0.036)
    S.add_lathe(bm, S.lathe_px(S.SPIKE), 6, 30, ysc=S.CRYSTAL_YSC)


SC = S.STAR_C


def star_frame(bm):
    loop = S.star_outline(SC[0], SC[1], S.STAR_TIPS, S.STAR_VALLEYS)
    S.add_faceted(bm, loop, S.STAR_EDGE, S.STAR_APEX, S.P(*SC))


def star_facets(bm):
    # 0.86 of the rim star; edge and apex set so its faces sit 1-2 mm above the rim's everywhere
    loop = S.star_outline(SC[0], SC[1], S.STAR_TIPS, S.STAR_VALLEYS, scale=0.86)
    S.add_faceted(bm, loop, 0.012, 0.030, S.P(*SC))


def star_core(bm):
    tips = [(0, 78), (45, 34), (90, 76), (135, 30), (180, 76), (225, 30), (270, 76), (315, 34)]   # bright 4-point core
    valleys = [(a + 22.5, 14) for a in range(0, 360, 45)]
    loop = S.star_outline(SC[0], SC[1], tips, valleys)
    S.add_faceted(bm, loop, 0.020, 0.042, S.P(*SC))


def c_arcs(bm, r, steps=40):
    """The two C-shaped washers of a ring: left from the back tip round the side to the front tip,
    right mirrored. Radial width W peaks at the side and tapers to points at both tips."""
    centre = S.P(*r["centre"])
    left = (r["back_tip"], r["front_tip"])
    right = (180 - r["front_tip"], 180 - r["back_tip"])
    for a0, a1 in (right, left):
        S.add_ring_band(bm, centre, r["R"] * S.K, a0, a1,
                        lambda phi, u: r["h"] * S.K * (0.35 + 0.65 * math.sin(math.pi * u) ** 0.5),
                        lambda phi, u: r["W"] * S.K * math.sin(math.pi * u) ** 0.6,
                        r["tilt"], steps=steps)


def star_ring(bm):
    c_arcs(bm, S.STAR_RING)
    h = S.STAR_HALO                       # the thin glow line through the side gems
    S.add_ring_band(bm, S.P(*h["centre"]), h["R"] * S.K, -90 + h["front_gap"], 270 - h["front_gap"],
                    lambda phi, u: h["h"] * S.K, h["t"] * S.K, h["tilt"], steps=96)


def star_ring_gems(bm):
    r, g = S.STAR_HALO, S.STAR_RING_GEM
    centre = S.P(*r["centre"])
    for phi in (0, 180):
        p = S.ring_point(centre, r["R"] * S.K, phi, r["tilt"])
        S.add_octa(bm, p, g["half_x"] * S.K, 8 * S.K, g["half_z"] * S.K, g["half_z"] * S.K)


def crystal_ring(bm):
    c_arcs(bm, S.CRYSTAL_RING)


def top_gem(bm):
    g = S.TOP_GEM
    S.add_octa(bm, (S.X(g["col"]), 0, S.Z(g["mid"])), g["half"] * S.K, g["half"] * S.K * 0.8,
               (g["mid"] - g["top"]) * S.K, (g["bot"] - g["mid"]) * S.K)


def build(scene, args):
    T.clear_owned("phase:02_blockout")
    M = materials()
    star_c = (0, 0, S.Z(SC[1]))
    parts = [
        make("Gold", gold, M["gold"], bevel=(0.0025, 1)),
        make("Crystal", crystal, M["crystal"]),
        make("StarFrame", star_frame, M["gold"], origin=star_c, bevel=(0.0015, 1)),
        make("StarFacets", star_facets, M["facets"], origin=star_c),
        make("StarCore", star_core, M["core"], origin=star_c),
        make("StarRing", star_ring, M["ring"], origin=(0, 0, S.Z(S.STAR_HALO["centre"][1]))),
        make("StarRingGems", star_ring_gems, M["crystal"], origin=(0, 0, S.Z(S.STAR_HALO["centre"][1]))),
        make("CrystalRing", crystal_ring, M["ring"], origin=(0, 0, S.Z(S.CRYSTAL_RING["centre"][1]))),
        make("TopGem", top_gem, M["crystal"], origin=(0, 0, S.Z(S.TOP_GEM["mid"]))),
    ]
    for ob in parts:
        T.smart_uv(ob, angle=66.0, margin=0.01, seams_from_sharp=False)
    # sockets: local +Y along the staff toward the star, +Z toward the reference's viewer (-Y)
    up = (math.radians(90), 0, 0)
    body = parts[0]                       # the gold body: static, so both sockets follow it
    T.socket("SOCKET_grip", (0, 0, S.Z(745)), parent=body, rotation=up, size=0.08, inferred=True)  # upper shaft, # inferred
    T.socket("SOCKET_tip", star_c, parent=body, rotation=up, size=0.08, role="spell origin, star centre")
    tris = 0
    for ob in parts:
        n = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        tris += n
        T.log("%-32s %6d tris" % (ob.name, n))
    T.log("total tris", tris)


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--master", required=True)
    a = p.parse_args(T.argv_after_dashes())
    scene = T.open_master(a.master)
    T.clear_owned()
    build(scene, a)
    T.save_master(a.master)
    T.log("saved", a.master)
