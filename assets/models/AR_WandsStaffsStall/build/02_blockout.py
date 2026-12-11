"""Phase 2: Blockout of AR_WandsStaffsStall (primary architectural masses for silhouette gate).

Run:
  blender -b --factory-startup --python build/02_blockout.py -- --master AR_WandsStaffsStall_master.blend
"""
import os
import sys
import math
import argparse

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import bmesh
from mathutils import Vector, Matrix, Euler
import _template as T
import stall_dims as D

OWNED_PREFIX = "AR_WandsStaffsStall_"


def add_box(bm, cx, cy, cz, sx, sy, sz, rot=(0.0, 0.0, 0.0)):
    ret = bmesh.ops.create_cube(bm, size=1.0)
    verts = ret["verts"]
    mat = Matrix.Translation((cx, cy, cz)) @ Euler(rot, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((sx, sy, sz, 1.0))
    bmesh.ops.transform(bm, matrix=mat, verts=verts)
    return verts


def add_beam(bm, p0, p1, wx, wz):
    """Rectangular beam from p0 to p1 with cross-section wx (local X) x wz (local Z)."""
    v0, v1 = Vector(p0), Vector(p1)
    d = v1 - v0
    length = d.length
    mid = (v0 + v1) * 0.5
    q = d.normalized().to_track_quat("Y", "Z")
    ret = bmesh.ops.create_cube(bm, size=1.0)
    verts = ret["verts"]
    mat = Matrix.Translation(mid) @ q.to_matrix().to_4x4() @ Matrix.Diagonal((wx, length, wz, 1.0))
    bmesh.ops.transform(bm, matrix=mat, verts=verts)
    return verts


def commit_bm(name, bm, col):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    col.objects.link(ob)
    ob["owner"] = "phase:02_blockout"
    return ob


def build_blockout(low_col):
    # 1. Timber frame (posts, caps, beams, braces, rafters, sign backing)
    bm = bmesh.new()
    for sx in (-1, 1):
        # Front tall posts (ground to Z_POST_TOP)
        add_box(bm, sx * D.X_POST_C, D.Y_FRONT_C, D.Z_POST_TOP * 0.5, D.X_POST_W, D.Y_POST_D, D.Z_POST_TOP)
        # Front post cap
        add_box(bm, sx * D.X_POST_C, D.Y_FRONT_C, D.Z_POST_TOP - 0.075, D.X_POST_W + 0.16, D.Y_POST_D + 0.14, 0.15)
        # Back posts (ground to roof underside)
        back_post_h = D.Z_BEAM_TOP + 0.10
        add_box(bm, sx * D.X_POST_C, D.Y_BACK_C, back_post_h * 0.5, D.X_POST_W, D.Y_POST_D, back_post_h)
        # Mid-side post (counter top up to roof rafter)
        mid_t = (D.Y_MID_C - D.Y_ROOF_FRONT) / (D.Y_ROOF_BACK - D.Y_ROOF_FRONT)
        mid_top = D.Z_ROOF_FRONT_TOP + mid_t * (D.Z_ROOF_BACK_TOP - D.Z_ROOF_FRONT_TOP) - 0.10
        add_box(bm, sx * D.X_POST_C, D.Y_MID_C, (D.Z_COUNTER_TOP + mid_top) * 0.5, 0.22, D.Y_MID_D, mid_top - D.Z_COUNTER_TOP)
        # Side horizontal header beam
        add_box(bm, sx * D.X_POST_C, (D.Y_FRONT_C + D.Y_BACK_C) * 0.5,
                (D.Z_BEAM_BOT + D.Z_BEAM_TOP) * 0.5, 0.26, D.Y_BACK_OUTER - D.Y_FRONT_OUTER, D.Z_BEAM_TOP - D.Z_BEAM_BOT)
        # Side diagonal knee braces (front open window top-front, back top-back)
        add_beam(bm, (sx * D.X_POST_C, D.Y_FRONT_INNER - 0.04, D.Z_BEAM_BOT - 0.52),
                 (sx * D.X_POST_C, D.Y_MID_FRONT + 0.04, D.Z_BEAM_BOT + 0.04), 0.16, 0.14)
        add_beam(bm, (sx * D.X_POST_C, D.Y_BACK_INNER + 0.04, D.Z_BEAM_BOT - 0.58),
                 (sx * D.X_POST_C, D.Y_BACK_INNER - 0.56, D.Z_BEAM_BOT + 0.04), 0.16, 0.14)
        # Side sloped roof rafter beam
        add_beam(bm, (sx * D.X_POST_C, D.Y_ROOF_FRONT - 0.04, D.Z_ROOF_FRONT_TOP - 0.09),
                 (sx * D.X_POST_C, D.Y_ROOF_BACK, D.Z_ROOF_BACK_TOP - 0.09), 0.28, D.ROOF_THICK)

    # Back center post & back header beam & 4 back braces
    add_box(bm, 0.0, D.Y_BACK_C, (D.Z_COUNTER_TOP + D.Z_BEAM_TOP) * 0.5, D.X_CENTER_POST_W, 0.22, D.Z_BEAM_TOP - D.Z_COUNTER_TOP)
    add_box(bm, 0.0, D.Y_BACK_C, (D.Z_BEAM_BOT + D.Z_BEAM_TOP) * 0.5, D.X_POST_OUTER * 2.0, 0.24, D.Z_BEAM_TOP - D.Z_BEAM_BOT)
    for sx in (-1, 1):
        add_beam(bm, (sx * D.X_POST_INNER, D.Y_BACK_C, D.Z_BEAM_BOT - 0.62),
                 (sx * (D.X_POST_INNER - 0.58), D.Y_BACK_C, D.Z_BEAM_BOT + 0.04), 0.16, 0.14)
        add_beam(bm, (sx * 0.08, D.Y_BACK_C, D.Z_BEAM_BOT - 0.62),
                 (sx * 0.66, D.Y_BACK_C, D.Z_BEAM_BOT + 0.04), 0.16, 0.14)

    # Sloped roof deck spanning across width
    roof_len = math.hypot(D.Y_ROOF_BACK - D.Y_ROOF_FRONT, D.Z_ROOF_BACK_TOP - D.Z_ROOF_FRONT_TOP)
    roof_pitch = math.atan2(D.Z_ROOF_BACK_TOP - D.Z_ROOF_FRONT_TOP, D.Y_ROOF_BACK - D.Y_ROOF_FRONT)
    add_box(bm, 0.0, (D.Y_ROOF_FRONT + D.Y_ROOF_BACK) * 0.5,
            (D.Z_ROOF_FRONT_TOP + D.Z_ROOF_BACK_TOP) * 0.5 - D.ROOF_THICK * 0.5,
            D.X_POST_OUTER * 2.0 + 0.06, roof_len, D.ROOF_THICK, rot=(roof_pitch, 0.0, 0.0))

    # Sign wooden backing wall between front posts (visible in Back view above roof)
    add_box(bm, 0.0, D.Y_FRONT_C, (D.Z_SIGN_BOT + D.Z_SIGN_TOP) * 0.5,
            D.X_POST_INNER * 2.0 + 0.08, 0.20, D.Z_SIGN_TOP - D.Z_SIGN_BOT)

    commit_bm(OWNED_PREFIX + "TimberFrame_LOD0", bm, low_col)

    # 2. Counter (waist-high closed base around U-well)
    bm = bmesh.new()
    # Front counter wall & overhanging top
    add_box(bm, 0.0, (D.Y_FRONT_OUTER + D.COUNTER_FRONT_RIM_Y) * 0.5, D.Z_COUNTER_TOP * 0.5,
            D.X_POST_OUTER * 2.0 - 0.04, D.COUNTER_FRONT_RIM_Y - D.Y_FRONT_OUTER, D.Z_COUNTER_TOP)
    # Left & right side counter walls
    for sx in (-1, 1):
        add_box(bm, sx * (D.X_POST_OUTER - 0.28), (D.Y_FRONT_INNER + D.Y_BACK_INNER) * 0.5, D.Z_COUNTER_TOP * 0.5,
                0.52, D.Y_BACK_INNER - D.Y_FRONT_INNER + 0.24, D.Z_COUNTER_TOP)
    # Back wainscot base
    add_box(bm, 0.0, D.Y_BACK_C - 0.02, D.Z_COUNTER_TOP * 0.5,
            D.X_POST_OUTER * 2.0 - 0.08, 0.30, D.Z_COUNTER_TOP)
    commit_bm(OWNED_PREFIX + "Counter_LOD0", bm, low_col)

    # 3. Shelves (2 interior U-shaped tiers)
    bm = bmesh.new()
    for zs in (D.Z_SHELF_1, D.Z_SHELF_2):
        add_box(bm, 0.0, D.Y_BACK_INNER - D.SHELF_DEPTH * 0.5, zs - D.SHELF_THICK * 0.5,
                D.X_POST_INNER * 2.0, D.SHELF_DEPTH, D.SHELF_THICK)
        for sx in (-1, 1):
            add_box(bm, sx * (D.X_POST_INNER - D.SHELF_DEPTH * 0.5),
                    (D.Y_MID_BACK + D.Y_BACK_INNER) * 0.5, zs - D.SHELF_THICK * 0.5,
                    D.SHELF_DEPTH, D.Y_BACK_INNER - D.Y_MID_BACK, D.SHELF_THICK)
    commit_bm(OWNED_PREFIX + "Shelves_LOD0", bm, low_col)

    # 4. Sign board & top crest rough silhouette
    bm = bmesh.new()
    add_box(bm, 0.0, (D.Y_SIGN_BACK + D.Y_SIGN_FRONT) * 0.5, D.Z_SIGN_MID,
            D.X_SIGN_HALF * 2.0, D.Y_SIGN_BACK - D.Y_SIGN_FRONT, D.Z_SIGN_TOP - D.Z_SIGN_BOT)
    # Top crest triangle/trapezoid mass
    add_box(bm, 0.0, (D.Y_SIGN_BACK + D.Y_SIGN_FRONT) * 0.5, (D.Z_SIGN_TOP + D.Z_CREST_PEAK) * 0.5 - 0.04,
            1.20, 0.12, (D.Z_CREST_PEAK - D.Z_SIGN_TOP) * 0.65)
    add_box(bm, 0.0, (D.Y_SIGN_BACK + D.Y_SIGN_FRONT) * 0.5, D.Z_CREST_PEAK - 0.14,
            0.34, 0.12, 0.28)
    commit_bm(OWNED_PREFIX + "SignBoard_LOD0", bm, low_col)

    # 5. Front awning + valance + rod + rear roof cloth drape
    bm = bmesh.new()
    awn_len = math.hypot(D.Y_AWN_FRONT - D.Y_AWN_BACK, D.Z_AWN_FRONT - D.Z_AWN_BACK)
    awn_pitch = math.atan2(D.Z_AWN_BACK - D.Z_AWN_FRONT, D.Y_AWN_BACK - D.Y_AWN_FRONT)
    add_box(bm, 0.0, (D.Y_AWN_BACK + D.Y_AWN_FRONT) * 0.5, (D.Z_AWN_BACK + D.Z_AWN_FRONT) * 0.5,
            D.X_AWN_HALF * 2.0, awn_len, 0.08, rot=(awn_pitch, 0.0, 0.0))
    # Awning horizontal rod
    add_box(bm, 0.0, D.Y_AWN_FRONT, D.Z_AWN_FRONT, D.X_ROD_HALF * 2.0, 0.09, 0.09)
    # Valance skirt (8 scalloped pointed tabs)
    tab_w = (D.X_AWN_HALF * 2.0) / 8.0
    for i in range(8):
        cx = -D.X_AWN_HALF + (i + 0.5) * tab_w
        add_box(bm, cx, D.Y_AWN_FRONT + 0.03, (D.Z_AWN_FRONT + D.Z_VALANCE_NOTCH) * 0.5,
                tab_w * 0.96, 0.05, D.Z_AWN_FRONT - D.Z_VALANCE_NOTCH)
        # Pointed tip
        add_box(bm, cx, D.Y_AWN_FRONT + 0.03, (D.Z_VALANCE_NOTCH + D.Z_VALANCE_TIP) * 0.5,
                tab_w * 0.45, 0.05, D.Z_VALANCE_NOTCH - D.Z_VALANCE_TIP)
    commit_bm(OWNED_PREFIX + "Awning_LOD0", bm, low_col)

    # 6. Back & rear-side curtains
    bm = bmesh.new()
    curt_h = D.Z_BEAM_BOT - D.Z_COUNTER_TOP + 0.14
    curt_z = D.Z_COUNTER_TOP + curt_h * 0.5 - 0.04
    add_box(bm, 0.0, D.Y_BACK_INNER + 0.06, curt_z, D.X_POST_INNER * 2.0 + 0.12, 0.08, curt_h)
    for sx in (-1, 1):
        add_box(bm, sx * (D.X_POST_INNER + 0.06), (D.Y_MID_BACK + D.Y_BACK_INNER) * 0.5, curt_z,
                0.08, D.Y_BACK_INNER - D.Y_MID_BACK + 0.08, curt_h)
    commit_bm(OWNED_PREFIX + "BackCurtain_LOD0", bm, low_col)

    # 7. Two hanging lanterns
    bm = bmesh.new()
    for sx in (-1, 1):
        # Bracket
        add_box(bm, sx * (D.X_POST_OUTER + 0.10), D.Y_LANTERN, D.Z_LANTERN_BRACKET, 0.24, 0.06, 0.06)
        # Cap
        add_box(bm, sx * D.X_LANTERN, D.Y_LANTERN, (D.Z_LANTERN_GLASS_TOP + D.Z_LANTERN_CAP_TOP) * 0.5,
                D.LANTERN_W, D.LANTERN_W, D.Z_LANTERN_CAP_TOP - D.Z_LANTERN_GLASS_TOP)
        # Body
        add_box(bm, sx * D.X_LANTERN, D.Y_LANTERN, (D.Z_LANTERN_GLASS_BOT + D.Z_LANTERN_GLASS_TOP) * 0.5,
                D.LANTERN_GLASS_W, D.LANTERN_GLASS_W, D.Z_LANTERN_GLASS_TOP - D.Z_LANTERN_GLASS_BOT)
        # Bottom base & finial
        add_box(bm, sx * D.X_LANTERN, D.Y_LANTERN, (D.Z_LANTERN_BOT + D.Z_LANTERN_GLASS_BOT) * 0.5,
                D.LANTERN_GLASS_W * 0.75, D.LANTERN_GLASS_W * 0.75, D.Z_LANTERN_GLASS_BOT - D.Z_LANTERN_BOT)
    commit_bm(OWNED_PREFIX + "Lanterns_LOD0", bm, low_col)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--master", required=True)
    a = p.parse_args(T.argv_after_dashes())
    T.open_master(a.master)
    low = T.col("LOW")
    T.clear_owned("phase:02_blockout")
    T.clear_owned("phase:03_forms")
    build_blockout(low)
    T.save_master(a.master)
    print("BLOCKOUT COMPLETE")


if __name__ == "__main__":
    main()
