"""
Phase 2, blockout: the primary masses only, flat plates and plain lathes, no bevels, facets,
rings, leaves or small gems. Re-runnable:

  blender -b --python build/02_blockout.py -- --master WP_StarStaff_master.blend

03_forms.py deletes these objects when it builds the delivery meshes.
"""
import os, sys, argparse
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bmesh
import _template as T
import staff_parts as S

T.PHASE = "02_blockout"
T.OWNER_TAG = "phase:" + T.PHASE


def obj(name, fill):
    bm = bmesh.new()
    fill(bm)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = T.new_mesh_object("BLK_" + name, bm, "LOW")
    T.assign(ob, T.material("clay", (0.6, 0.6, 0.6, 1), 0.6))
    return ob


def build(scene, args):
    sc, sr = S.STAR_C
    obj("Star", lambda bm: S.add_plate(bm, S.star_outline(sc, sr, S.STAR_TIPS, S.STAR_VALLEYS), 2 * S.STAR_EDGE))

    def top_gem(bm):
        g = S.TOP_GEM
        S.add_octa(bm, (S.X(g["col"]), 0, S.Z(g["mid"])), g["half"] * S.K, g["half"] * S.K * 0.8,
                   (g["mid"] - g["top"]) * S.K, (g["bot"] - g["mid"]) * S.K)
    obj("TopGem", top_gem)

    def horns(bm):
        for mir in (False, True):
            rows = [(r, 2 * S.AXIS_COL - rr, 2 * S.AXIS_COL - l) for r, l, rr in S.HORN_ROWS] if mir else S.HORN_ROWS
            S.add_plate(bm, S.rows_outline(rows), 2 * S.HORN_RIDGE)
    obj("Horns", horns)

    obj("Crystal", lambda bm: S.add_lathe(bm, S.lathe_px(S.CRYSTAL), 6, 30, ysc=S.CRYSTAL_YSC))

    def crown(bm):
        S.add_lathe(bm, S.lathe_px(S.CROWN_CUP), 8)
        S.add_plate(bm, S.poly(S.CROWN_FRAME), S.D_CROWN_FRAME)
        for c in S.COLLARS_TOP:
            S.add_lathe(bm, S.lathe_px(c), 8)
    obj("Crown", crown)

    def shaft(bm):
        s = S.SHAFT
        S.add_lathe(bm, [(s["r"] * S.K, S.Z(s["top"])), (s["r"] * S.K, S.Z(s["bot"]))], 16)
        S.add_plate(bm, S.poly(S.MID_FRAME), S.D_MID_FRAME)
    obj("Shaft", shaft)

    def lower(bm):
        for c in S.COLLARS_LOW:
            S.add_lathe(bm, S.lathe_px(c), 8)
        S.add_lathe(bm, S.lathe_px(S.LOW_CUP), 8)
        S.add_plate(bm, S.poly(S.LOW_FRAME), S.D_LOW_FRAME)
        for mir in (False, True):
            p = S.mirror_px(S.HOOK[0]) if mir else S.HOOK[0]
            S.add_plate(bm, S.band(p, S.HOOK[1]), S.D_HOOK)
    obj("Lower", lower)

    obj("Spike", lambda bm: S.add_lathe(bm, S.lathe_px(S.SPIKE), 6, 30, ysc=S.CRYSTAL_YSC))
    T.log("blockout objects", len([o for o in scene.objects if o.get("owner") == T.OWNER_TAG]))


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--master", required=True)
    a = p.parse_args(T.argv_after_dashes())
    scene = T.open_master(a.master)
    T.clear_owned()
    build(scene, a)
    T.save_master(a.master)
    T.log("saved", a.master)
