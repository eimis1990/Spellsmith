"""Phase 3: Detailed architectural forms, carved woodwork, gold ornaments, 3D lettering,
8-stripe awning & roof canopy, pleated curtains, shelves, hanging lanterns, sockets & colliders
for AR_WandsStaffsStall.

Run:
  blender -b --factory-startup --python build/03_forms.py -- --master AR_WandsStaffsStall_master.blend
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
import stall_ornaments as O

PHASE = "03_forms"
OWNER = "phase:" + PHASE
PREFIX = "AR_WandsStaffsStall_"


def finish_mesh(name, bm, col, box_uv_scale=0.5, weld=True, n_mats=1):
    if weld:
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
    # Remove any degenerate zero-area faces
    deg = [f for f in bm.faces if f.calc_area() < 1e-8]
    if deg:
        bmesh.ops.delete(bm, geom=deg, context="FACES")
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    # Assign clean world-scaled box-projected UVs immediately so texel density is uniform
    uv_layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for lp in f.loops:
            co = lp.vert.co
            if az >= ax and az >= ay:
                u, v = co.x * box_uv_scale, co.y * box_uv_scale
            elif ay >= ax:
                u, v = co.x * box_uv_scale, co.z * box_uv_scale
            else:
                u, v = co.y * box_uv_scale, co.z * box_uv_scale
            lp[uv_layer].uv = (u, v)

    me = bpy.data.meshes.new(name)
    # Pre-allocate material slots BEFORE bm.to_mesh so material_index > 0 is preserved!
    for _ in range(n_mats):
        me.materials.append(None)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    col.objects.link(ob)
    ob["owner"] = OWNER
    return ob


def build_timber_frame(low_col):
    bm = bmesh.new()

    # 1. Four main corner posts with chamfered shafts, plinth collars, and stepped caps
    for sx in (-1, 1):
        px = sx * D.X_POST_C
        # Front tall post
        O.add_box(bm, px, D.Y_FRONT_C, (D.Z_POST_TOP - 0.14) * 0.5, D.X_POST_W, D.Y_POST_D, D.Z_POST_TOP - 0.14, bevel=0.022)
        # Subtle recessed vertical flutes/grooves on front post upper & lower sections
        O.add_box(bm, px, D.Y_FRONT_C, 0.08, D.X_POST_W + 0.045, D.Y_POST_D + 0.045, 0.16, bevel=0.015)
        # Stepped flared capital at top of front post (matches Front/Side/Back cap overhang)
        O.add_box(bm, px, D.Y_FRONT_C, D.Z_POST_TOP - 0.16, D.X_POST_W + 0.06, D.Y_POST_D + 0.06, 0.07, bevel=0.012)
        O.add_box(bm, px, D.Y_FRONT_C, D.Z_POST_TOP - 0.065, D.X_POST_W + 0.15, D.Y_POST_D + 0.14, 0.13, bevel=0.018)

        # Back corner post (ground to roof underside)
        back_h = D.Z_BEAM_TOP + 0.14
        O.add_box(bm, px, D.Y_BACK_C, back_h * 0.5, D.X_POST_W, D.Y_POST_D, back_h, bevel=0.022)
        O.add_box(bm, px, D.Y_BACK_C, 0.08, D.X_POST_W + 0.045, D.Y_POST_D + 0.045, 0.16, bevel=0.015)

        # Mid-side post (counter top up to sloped roof rafter)
        mid_t = (D.Y_MID_C - D.Y_ROOF_FRONT) / (D.Y_ROOF_BACK - D.Y_ROOF_FRONT)
        mid_top = D.Z_ROOF_FRONT_TOP + mid_t * (D.Z_ROOF_BACK_TOP - D.Z_ROOF_FRONT_TOP) - 0.10
        O.add_box(bm, px, D.Y_MID_C, (D.Z_COUNTER_TOP + mid_top) * 0.5,
                  0.22, D.Y_MID_D, mid_top - D.Z_COUNTER_TOP, bevel=0.016)

        # Side horizontal header beam (with top & bottom moulding edge)
        O.add_box(bm, px, (D.Y_FRONT_C + D.Y_BACK_C) * 0.5,
                  (D.Z_BEAM_BOT + D.Z_BEAM_TOP) * 0.5,
                  0.26, D.Y_BACK_OUTER - D.Y_FRONT_OUTER + 0.02, D.Z_BEAM_TOP - D.Z_BEAM_BOT, bevel=0.018)

        # Side diagonal knee braces (front open window corner + rear corner)
        O.add_beam(bm, (px, D.Y_FRONT_INNER - 0.03, D.Z_BEAM_BOT - 0.56),
                   (px, D.Y_MID_FRONT + 0.03, D.Z_BEAM_BOT + 0.03), 0.16, 0.14, bevel=0.014)
        O.add_beam(bm, (px, D.Y_BACK_INNER + 0.03, D.Z_BEAM_BOT - 0.58),
                   (px, D.Y_BACK_INNER - 0.56, D.Z_BEAM_BOT + 0.03), 0.16, 0.14, bevel=0.014)

        # Front awning diagonal timber support struts (clearly visible in Side view!)
        O.add_beam(bm, (px, D.Y_FRONT_OUTER + 0.02, D.Z_AWN_FRONT - 0.44),
                   (px, D.Y_AWN_FRONT + 0.06, D.Z_AWN_FRONT - 0.02), 0.11, 0.11, bevel=0.010)

        # Sloped roof side rafters (upper fascia + lower purlin beam, matching Side diff!)
        O.add_beam(bm, (px, D.Y_ROOF_FRONT - 0.02, D.Z_ROOF_FRONT_TOP - D.ROOF_DECK_THICK * 0.5),
                   (px, D.Y_ROOF_BACK, D.Z_ROOF_BACK_TOP - D.ROOF_DECK_THICK * 0.5),
                   0.29, D.ROOF_DECK_THICK, bevel=0.018)
        O.add_beam(bm, (px, D.Y_ROOF_FRONT - 0.02, D.Z_ROOF_FRONT_TOP - D.ROOF_DECK_THICK - D.ROOF_RAFTER_DROP * 0.52),
                   (px, D.Y_ROOF_BACK - 0.06, D.Z_ROOF_BACK_TOP - D.ROOF_DECK_THICK - D.ROOF_RAFTER_DROP * 0.52),
                   0.22, D.ROOF_RAFTER_DROP, bevel=0.014)
        # Rear eave decorative end moulding block (Side view rightmost cap)
        O.add_box(bm, px, D.Y_ROOF_BACK + 0.02, D.Z_ROOF_BACK_TOP - 0.13, 0.30, 0.11, 0.24, bevel=0.016)

    # 2. Back center vertical post + T-shaped carved top corbel (visible from BOTH Front interior & Back!)
    O.add_box(bm, 0.0, D.Y_BACK_C, (D.Z_COUNTER_TOP + D.Z_BEAM_TOP) * 0.5,
              D.X_CENTER_POST_W, 0.22, D.Z_BEAM_TOP - D.Z_COUNTER_TOP, bevel=0.016)
    # T-corbel capital under the back header beam
    O.add_box(bm, 0.0, D.Y_BACK_C, D.Z_BEAM_BOT - 0.04, 0.44, 0.26, 0.11, bevel=0.014)
    O.add_box(bm, 0.0, D.Y_BACK_C, D.Z_BEAM_BOT - 0.14, 0.28, 0.24, 0.12, bevel=0.012)

    # Back horizontal header beam & 4 back diagonal knee braces
    O.add_box(bm, 0.0, D.Y_BACK_C, (D.Z_BEAM_BOT + D.Z_BEAM_TOP) * 0.5,
              D.X_POST_OUTER * 2.0, 0.25, D.Z_BEAM_TOP - D.Z_BEAM_BOT, bevel=0.018)
    for sx in (-1, 1):
        # Outer back corner brace
        O.add_beam(bm, (sx * D.X_POST_INNER, D.Y_BACK_C, D.Z_BEAM_BOT - 0.62),
                   (sx * (D.X_POST_INNER - 0.58), D.Y_BACK_C, D.Z_BEAM_BOT + 0.03), 0.16, 0.15, bevel=0.014)
        # Inner center-post brace
        O.add_beam(bm, (sx * 0.08, D.Y_BACK_C, D.Z_BEAM_BOT - 0.62),
                   (sx * 0.66, D.Y_BACK_C, D.Z_BEAM_BOT + 0.03), 0.16, 0.15, bevel=0.014)

    # 3. Sloped roof rafters (5 interior rafters) + timber roof deck planks
    roof_len = math.hypot(D.Y_ROOF_BACK - D.Y_ROOF_FRONT, D.Z_ROOF_BACK_TOP - D.Z_ROOF_FRONT_TOP)
    roof_pitch = math.atan2(D.Z_ROOF_BACK_TOP - D.Z_ROOF_FRONT_TOP, D.Y_ROOF_BACK - D.Y_ROOF_FRONT)
    for rx in (-1.20, -0.60, 0.0, 0.60, 1.20):
        O.add_beam(bm, (rx, D.Y_ROOF_FRONT, D.Z_ROOF_FRONT_TOP - D.ROOF_DECK_THICK - 0.07),
                   (rx, D.Y_ROOF_BACK - 0.05, D.Z_ROOF_BACK_TOP - D.ROOF_DECK_THICK - 0.07),
                   0.13, 0.14, bevel=0.010)
    # Main timber roof deck slab
    O.add_box(bm, 0.0, (D.Y_ROOF_FRONT + D.Y_ROOF_BACK) * 0.5,
              (D.Z_ROOF_FRONT_TOP + D.Z_ROOF_BACK_TOP) * 0.5 - D.ROOF_DECK_THICK * 0.5,
              D.X_POST_OUTER * 2.0 + 0.04, roof_len, D.ROOF_DECK_THICK,
              rot=(roof_pitch, 0.0, 0.0), bevel=0.014)
    # Rear eave lip timber beam
    O.add_box(bm, 0.0, D.Y_ROOF_BACK - 0.02, D.Z_ROOF_BACK_TOP - 0.11,
              D.X_POST_OUTER * 2.0 + 0.08, 0.12, 0.18, bevel=0.014)

    # 4. Sign timber backing wall (clearly visible in Back view above the sloped roof!)
    # Horizontal tongue-and-groove planks
    n_planks = 5
    z0, z1 = D.Z_SIGN_BOT, D.Z_SIGN_TOP - 0.06
    ph = (z1 - z0) / n_planks
    for i in range(n_planks):
        zp = z0 + (i + 0.5) * ph
        # Top plank slightly narrowed at outer corners to show subtle stepped gable shoulders (Back view!)
        w = D.X_POST_INNER * 2.0 + 0.08 if i < n_planks - 1 else D.X_POST_INNER * 2.0 - 0.24
        O.add_box(bm, 0.0, D.Y_FRONT_C, zp, w, 0.18, ph - 0.008, bevel=0.008)
    # Top moulding rail across back of sign wall
    O.add_box(bm, 0.0, D.Y_FRONT_C + 0.02, D.Z_SIGN_TOP - 0.05, D.X_POST_INNER * 2.0 - 0.20, 0.22, 0.11, bevel=0.014)
    # Scrolled corner shoulders joining top rail to outer posts
    for sx in (-1, 1):
        O.add_box(bm, sx * (D.X_POST_INNER - 0.08), D.Y_FRONT_C + 0.01, D.Z_SIGN_TOP - 0.18,
                  0.22, 0.20, 0.20, rot=(0.0, sx * 0.55, 0.0), bevel=0.012)
    # 3 vertical framing battens on the back of the sign wall (matches Back view!)
    for bx in (-0.98, 0.0, 0.98):
        O.add_box(bm, bx, D.Y_FRONT_INNER - 0.01, (D.Z_SIGN_BOT + D.Z_SIGN_TOP) * 0.5,
                  0.13, 0.08, D.Z_SIGN_TOP - D.Z_SIGN_BOT - 0.06, bevel=0.010)
    # Horizontal timber rail behind lower edge of sign (above roof ridge)
    O.add_box(bm, 0.0, D.Y_FRONT_INNER - 0.01, D.Z_ROOF_FRONT_TOP + 0.06,
              D.X_POST_INNER * 2.0 + 0.04, 0.12, 0.12, bevel=0.010)

    return finish_mesh(PREFIX + "TimberFrame_LOD0", bm, low_col)


def build_counter(low_col):
    bm = bmesh.new()

    # 1. Stepped ground plinth running around all 4 sides between posts
    O.add_box(bm, 0.0, D.Y_FRONT_C - 0.04, D.Z_PLINTH_TOP * 0.5, D.X_POST_INNER * 2.0 + 0.08, 0.34, D.Z_PLINTH_TOP, bevel=0.014)
    O.add_box(bm, 0.0, D.Y_BACK_C + 0.02, D.Z_PLINTH_TOP * 0.5, D.X_POST_INNER * 2.0 + 0.08, 0.32, D.Z_PLINTH_TOP, bevel=0.014)
    for sx in (-1, 1):
        O.add_box(bm, sx * D.X_POST_C, 0.0, D.Z_PLINTH_TOP * 0.5, 0.32, D.Y_BACK_INNER - D.Y_FRONT_INNER + 0.12, D.Z_PLINTH_TOP, bevel=0.014)

    # 2. Front counter body & 3 framed bays
    body_h = D.Z_COUNTER_APRON - D.Z_PLINTH_TOP
    body_z = D.Z_PLINTH_TOP + body_h * 0.5
    # Core front cabinet box (sits inside front posts, extends back to COUNTER_FRONT_RIM_Y)
    front_d = D.COUNTER_FRONT_RIM_Y - (D.Y_FRONT_OUTER + 0.08)
    O.add_box(bm, 0.0, (D.Y_FRONT_OUTER + 0.08 + D.COUNTER_FRONT_RIM_Y) * 0.5, body_z,
              D.X_POST_INNER * 2.0 + 0.04, front_d, body_h, bevel=0.012)

    # Two vertical front bay divider stiles & top/bottom horizontal rails on front face
    fy = D.Y_FRONT_OUTER + 0.05
    for sx in (-1, 1):
        O.add_box(bm, sx * 0.62, fy, body_z, 0.13, 0.10, body_h + 0.02, bevel=0.010)
    O.add_box(bm, 0.0, fy, D.Z_COUNTER_APRON - 0.055, D.X_POST_INNER * 2.0 + 0.04, 0.11, 0.11, bevel=0.010)
    O.add_box(bm, 0.0, fy, D.Z_PLINTH_TOP + 0.045, D.X_POST_INNER * 2.0 + 0.04, 0.10, 0.09, bevel=0.010)

    # Vertical recessed plank grooves in Left & Right front bays
    for sx in (-1, 1):
        bx0 = sx * 1.15
        for dx in (-0.34, -0.17, 0.0, 0.17, 0.34):
            O.add_box(bm, bx0 + dx, fy + 0.035, body_z, 0.155, 0.04, body_h - 0.16, bevel=0.006)
        # Bevelled wood frame around each outer bay
        for dz in (-body_h * 0.5 + 0.09, body_h * 0.5 - 0.09):
            O.add_box(bm, bx0, fy - 0.005, body_z + dz, 0.90, 0.06, 0.06, bevel=0.008)
        for dx in (-0.43, 0.43):
            O.add_box(bm, bx0 + dx, fy - 0.005, body_z, 0.06, 0.06, body_h - 0.12, bevel=0.008)

    # 3. Left & right side wainscot walls (vertical recessed planks, matching Side view!)
    side_len = D.Y_BACK_INNER - D.Y_FRONT_INNER
    for sx in (-1, 1):
        # Solid side backing wall
        O.add_box(bm, sx * (D.X_POST_C - 0.08), 0.0, body_z,
                  0.36, side_len + 0.06, body_h, bevel=0.012)
        # Top & bottom horizontal side rails
        O.add_box(bm, sx * (D.X_POST_OUTER - 0.04), 0.0, D.Z_COUNTER_APRON - 0.05,
                  0.10, side_len + 0.04, 0.10, bevel=0.010)
        O.add_box(bm, sx * (D.X_POST_OUTER - 0.04), 0.0, D.Z_PLINTH_TOP + 0.045,
                  0.10, side_len + 0.04, 0.09, bevel=0.010)
        # 8 vertical side wainscot planks
        n_sp = 8
        sp_w = side_len / n_sp
        for i in range(n_sp):
            py = D.Y_FRONT_INNER + (i + 0.5) * sp_w
            O.add_box(bm, sx * (D.X_POST_OUTER - 0.05), py, body_z,
                      0.06, sp_w - 0.014, body_h - 0.16, bevel=0.007)

    # 4. Back wainscot wall (vertical recessed planks, matching Back view!)
    O.add_box(bm, 0.0, D.Y_BACK_C - 0.03, body_z, D.X_POST_INNER * 2.0 + 0.06, 0.24, body_h, bevel=0.012)
    O.add_box(bm, 0.0, D.Y_BACK_OUTER - 0.04, D.Z_COUNTER_APRON - 0.05, D.X_POST_INNER * 2.0 + 0.04, 0.10, 0.10, bevel=0.010)
    O.add_box(bm, 0.0, D.Y_BACK_OUTER - 0.04, D.Z_PLINTH_TOP + 0.045, D.X_POST_INNER * 2.0 + 0.04, 0.10, 0.09, bevel=0.010)
    n_bp = 14
    bp_w = (D.X_POST_INNER * 2.0) / n_bp
    for i in range(n_bp):
        px = -D.X_POST_INNER + (i + 0.5) * bp_w
        O.add_box(bm, px, D.Y_BACK_OUTER - 0.05, body_z, bp_w - 0.014, 0.06, body_h - 0.16, bevel=0.007)

    # 5. Thick bevelled U-shaped Counter Top slab with recessed inner merchant standing well!
    top_h = D.Z_COUNTER_TOP - D.Z_COUNTER_APRON
    top_z = D.Z_COUNTER_APRON + top_h * 0.5
    # Under-lip apron moulding around front & sides
    O.add_box(bm, 0.0, (D.Y_FRONT_OUTER - 0.04 + D.COUNTER_FRONT_RIM_Y) * 0.5, D.Z_COUNTER_APRON + 0.025,
              D.X_POST_INNER * 2.0 + 0.08, D.COUNTER_FRONT_RIM_Y - D.Y_FRONT_OUTER + 0.04, 0.06, bevel=0.010)
    # Front counter slab
    O.add_box(bm, 0.0, (D.Y_FRONT_OUTER - 0.06 + D.COUNTER_FRONT_RIM_Y) * 0.5, top_z + 0.01,
              D.X_POST_INNER * 2.0 + 0.10, D.COUNTER_FRONT_RIM_Y - D.Y_FRONT_OUTER + 0.08, top_h, bevel=0.020)
    # Left & right side counter slabs
    for sx in (-1, 1):
        cx = sx * ((D.X_POST_OUTER + 0.03 + D.COUNTER_SIDE_RIM_X) * 0.5)
        cw = D.X_POST_OUTER + 0.03 - D.COUNTER_SIDE_RIM_X
        O.add_box(bm, cx, (D.COUNTER_FRONT_RIM_Y + D.COUNTER_BACK_RIM_Y) * 0.5, top_z + 0.01,
                  cw, D.COUNTER_BACK_RIM_Y - D.COUNTER_FRONT_RIM_Y + 0.04, top_h, bevel=0.020)
    # Back counter rail cap
    O.add_box(bm, 0.0, (D.COUNTER_BACK_RIM_Y + D.Y_BACK_OUTER + 0.02) * 0.5, top_z + 0.01,
              D.X_POST_INNER * 2.0 + 0.10, D.Y_BACK_OUTER + 0.02 - D.COUNTER_BACK_RIM_Y, top_h, bevel=0.018)

    # Subtle wood interior well floor deck (at z = 0.04 so merchant has a solid stall floor)
    O.add_box(bm, 0.0, (D.COUNTER_FRONT_RIM_Y + D.COUNTER_BACK_RIM_Y) * 0.5, 0.04,
              D.COUNTER_SIDE_RIM_X * 2.0 + 0.08, D.COUNTER_BACK_RIM_Y - D.COUNTER_FRONT_RIM_Y + 0.08, 0.08, bevel=0.008)

    return finish_mesh(PREFIX + "Counter_LOD0", bm, low_col)


def build_shelves(low_col):
    bm = bmesh.new()
    for zs in (D.Z_SHELF_1, D.Z_SHELF_2):
        # Back shelf plank
        O.add_box(bm, 0.0, D.Y_BACK_INNER - D.SHELF_DEPTH * 0.5, zs - D.SHELF_THICK * 0.5,
                  D.X_POST_INNER * 2.0 - 0.02, D.SHELF_DEPTH, D.SHELF_THICK, bevel=0.012)
        # Left & right side return shelf planks (from mid-side post back to back shelf)
        side_y0 = D.Y_MID_BACK - 0.02
        side_y1 = D.Y_BACK_INNER - D.SHELF_DEPTH + 0.04
        for sx in (-1, 1):
            O.add_box(bm, sx * (D.X_POST_INNER - D.SHELF_DEPTH * 0.5), (side_y0 + side_y1) * 0.5,
                      zs - D.SHELF_THICK * 0.5, D.SHELF_DEPTH, side_y1 - side_y0, D.SHELF_THICK, bevel=0.012)
            # Small carved triangular timber corbels under side shelves
            for cy in (side_y0 + 0.12, side_y1 - 0.10):
                O.add_beam(bm, (sx * (D.X_POST_INNER - 0.02), cy, zs - D.SHELF_THICK - 0.14),
                           (sx * (D.X_POST_INNER - D.SHELF_DEPTH + 0.05), cy, zs - D.SHELF_THICK + 0.01),
                           0.05, 0.06, bevel=0.006)
        # Corbels under back shelf
        for bx in (-1.20, -0.55, 0.0, 0.55, 1.20):
            O.add_beam(bm, (bx, D.Y_BACK_INNER - 0.02, zs - D.SHELF_THICK - 0.14),
                       (bx, D.Y_BACK_INNER - D.SHELF_DEPTH + 0.05, zs - D.SHELF_THICK + 0.01),
                       0.06, 0.06, bevel=0.006)

    return finish_mesh(PREFIX + "Shelves_LOD0", bm, low_col)


def build_sign_board(low_col):
    """Deep royal purple enamel panels: main sign board, side diamond insets, and center counter panel."""
    bm = bmesh.new()
    # Main rectangular purple sign board
    O.add_box(bm, 0.0, (D.Y_SIGN_BACK + D.Y_SIGN_FRONT) * 0.5, D.Z_SIGN_MID,
              D.X_SIGN_PANEL_HALF * 2.0 + 0.18, D.Y_SIGN_BACK - D.Y_SIGN_FRONT, D.Z_SIGN_TOP - D.Z_SIGN_BOT - 0.10,
              bevel=0.016)
    # Left & right purple diamond backing plates inside the side diamond emblems
    for sx in (-1, 1):
        O.add_diamond_plate(bm, sx * D.X_SIGN_DIAMOND, D.Y_SIGN_FRONT + 0.02, D.Z_SIGN_MID,
                            0.36, 0.45, 0.055, facing="-Y")
    # Center counter royal purple enamel bay panel
    body_h = D.Z_COUNTER_APRON - D.Z_PLINTH_TOP
    body_z = D.Z_PLINTH_TOP + body_h * 0.5
    O.add_box(bm, 0.0, D.Y_FRONT_OUTER + 0.075, body_z, 1.06, 0.05, body_h - 0.16, bevel=0.008)
    # Center counter purple diamond plate
    O.add_diamond_plate(bm, 0.0, D.Y_FRONT_OUTER + 0.045, body_z, 0.34, 0.28, 0.04, facing="-Y")

    return finish_mesh(PREFIX + "SignBoard_LOD0", bm, low_col)


def build_sign_text(low_col):
    """3D extruded & bevelled serif 'Wands & Staffs' lettering."""
    ob = O.build_sign_text_object(
        PREFIX + "SignText_LOD0",
        "Wands & Staffs",
        cx=0.0,
        y_front=D.Y_SIGN_FRONT - 0.004,
        cz=D.Z_SIGN_MID + 0.01,
        target_width=2.26,
        target_height=0.45,
        col=low_col,
    )
    ob["owner"] = OWNER
    # Generate clean planar front UVs on text mesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    uv_layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        for lp in f.loops:
            lp[uv_layer].uv = (lp.vert.co.x * 0.5, lp.vert.co.z * 0.5)
    bm.to_mesh(ob.data)
    bm.free()
    return ob


def build_gold_trim(low_col):
    """All antique sculpted gold framing, baroque scroll crest, counter filigree, post plaques,
    foot corner brackets, awning rod + finials, valance trim, and hanging charms."""
    bm = bmesh.new()
    yf = D.Y_SIGN_FRONT - 0.015  # sign trim relief plane

    # 1. Sign board moulded gold perimeter frame (top, bottom, inner step)
    frame_w = D.X_SIGN_PANEL_HALF * 2.0 + 0.24
    O.add_box(bm, 0.0, yf + 0.01, D.Z_SIGN_TOP - 0.035, frame_w, 0.085, 0.085, bevel=0.016)
    O.add_box(bm, 0.0, yf + 0.01, D.Z_SIGN_BOT + 0.035, frame_w, 0.085, 0.085, bevel=0.016)
    # Inner thin gold fillet border inside purple sign panel
    O.add_box(bm, 0.0, yf - 0.005, D.Z_SIGN_TOP - 0.11, frame_w - 0.34, 0.03, 0.025, bevel=0.005)
    O.add_box(bm, 0.0, yf - 0.005, D.Z_SIGN_BOT + 0.11, frame_w - 0.34, 0.03, 0.025, bevel=0.005)

    # 2. Left & Right layered diamond gold frames on sign board + corner scroll flourishes
    for sx in (-1, 1):
        # Outer bevelled gold diamond frame
        O.add_diamond_frame(bm, sx * D.X_SIGN_DIAMOND, yf + 0.035, D.Z_SIGN_MID,
                            0.42, 0.51, 0.075, 0.085, facing="-Y")
        # Inner delicate gold diamond rim
        O.add_diamond_frame(bm, sx * D.X_SIGN_DIAMOND, yf - 0.02, D.Z_SIGN_MID,
                            0.30, 0.37, 0.030, 0.035, facing="-Y")
        # Gold corner beads on diamond points
        for dx, dz in ((0, 0.51), (0, -0.51), (sx * 0.42, 0), (-sx * 0.42, 0)):
            O.add_sphere(bm, sx * D.X_SIGN_DIAMOND + dx, yf - 0.03, D.Z_SIGN_MID + dz, 0.038, 0.032, 0.038)
        # Delicate S-scroll flourishes curling from top & bottom of inner sign corners
        for sz in (-1, 1):
            pts = [
                (sx * 1.18, D.Z_SIGN_MID + sz * 0.36),
                (sx * 1.04, D.Z_SIGN_MID + sz * 0.38),
                (sx * 0.94, D.Z_SIGN_MID + sz * 0.31),
                (sx * 0.99, D.Z_SIGN_MID + sz * 0.25),
            ]
            O.add_baroque_scroll(bm, pts, yf - 0.018, 0.024, 0.012)

    # 3. Top Central Baroque Scrollwork Crest (peaks at Z_CREST_PEAK = 5.040 m!)
    y_crest = D.Y_FRONT_OUTER + 0.01  # aligned cleanly with Side view crest plane!
    # Central pointed diamond bezel holding the top amethyst gem
    O.add_diamond_frame(bm, 0.0, y_crest + 0.02, D.Z_SIGN_TOP + 0.14, 0.16, 0.23, 0.048, 0.085, facing="-Y")
    O.add_sphere(bm, 0.0, y_crest - 0.01, D.Z_CREST_PEAK - 0.035, 0.036, 0.036, 0.048)
    # Symmetrical double S-scrolls flowing left and right along top of sign (clean sculpted curves, no blocky backing!)
    for sx in (-1, 1):
        # Inner tall volute curling up beside the central gem
        s1 = [
            (sx * 0.11, D.Z_SIGN_TOP + 0.24),
            (sx * 0.22, D.Z_SIGN_TOP + 0.28),
            (sx * 0.33, D.Z_SIGN_TOP + 0.21),
            (sx * 0.30, D.Z_SIGN_TOP + 0.10),
            (sx * 0.21, D.Z_SIGN_TOP + 0.12),
            (sx * 0.23, D.Z_SIGN_TOP + 0.18),
        ]
        O.add_baroque_scroll(bm, s1, y_crest, 0.038, 0.020)
        # Main sweeping baroque S-wave scroll outward to sign shoulder
        s2 = [
            (sx * 0.16, D.Z_SIGN_TOP + 0.03),
            (sx * 0.36, D.Z_SIGN_TOP + 0.17),
            (sx * 0.52, D.Z_SIGN_TOP + 0.15),
            (sx * 0.64, D.Z_SIGN_TOP + 0.05),
            (sx * 0.78, D.Z_SIGN_TOP + 0.01),
        ]
        O.add_baroque_scroll(bm, s2, y_crest, 0.042, 0.018)
        # Outer counter-curl leaf flourish
        s3 = [
            (sx * 0.42, D.Z_SIGN_TOP + 0.04),
            (sx * 0.56, D.Z_SIGN_TOP + 0.12),
            (sx * 0.67, D.Z_SIGN_TOP + 0.09),
            (sx * 0.63, D.Z_SIGN_TOP + 0.03),
        ]
        O.add_baroque_scroll(bm, s3, y_crest, 0.026, 0.014)
        # Small sculpted finial leaf bead between inner & outer scrolls
        O.add_sphere(bm, sx * 0.43, y_crest - 0.01, D.Z_SIGN_TOP + 0.19, 0.032, 0.028, 0.038)

    # 4. Bottom Central Hanging Diamond Bezel (below sign center, overlapping awning top)
    O.add_diamond_frame(bm, 0.0, yf + 0.02, D.Z_SIGN_BOT + 0.01, 0.17, 0.19, 0.045, 0.075, facing="-Y")

    # 5. Front Counter Ornate Filigree (3 bays)
    body_h = D.Z_COUNTER_APRON - D.Z_PLINTH_TOP
    body_z = D.Z_PLINTH_TOP + body_h * 0.5
    cfy = D.Y_FRONT_OUTER + 0.015
    # Center bay: ornate gold outer rectangle + corner scrolls + layered central diamond bezel
    O.add_box(bm, 0.0, cfy + 0.02, body_z + body_h * 0.5 - 0.09, 1.04, 0.04, 0.032, bevel=0.006)
    O.add_box(bm, 0.0, cfy + 0.02, body_z - body_h * 0.5 + 0.09, 1.04, 0.04, 0.032, bevel=0.006)
    for sx in (-1, 1):
        O.add_box(bm, sx * 0.51, cfy + 0.02, body_z, 0.032, 0.04, body_h - 0.18, bevel=0.006)
    O.add_diamond_frame(bm, 0.0, cfy + 0.025, body_z, 0.38, 0.31, 0.055, 0.065, facing="-Y")
    O.add_diamond_frame(bm, 0.0, cfy - 0.015, body_z, 0.26, 0.21, 0.024, 0.030, facing="-Y")
    # Center bay corner filigree arcs
    for sx in (-1, 1):
        for sz in (-1, 1):
            pts = [
                (sx * 0.46, body_z + sz * 0.14),
                (sx * 0.44, body_z + sz * 0.24),
                (sx * 0.32, body_z + sz * 0.26),
            ]
            O.add_baroque_scroll(bm, pts, cfy + 0.01, 0.018, 0.012)

    # Left & Right bays: horizontal gold filigree crossbar, arched border, center diamond bezel
    for sx in (-1, 1):
        bx = sx * 1.15
        O.add_box(bm, bx, cfy + 0.018, body_z, 0.84, 0.032, 0.028, bevel=0.006)
        O.add_diamond_frame(bm, bx, cfy + 0.022, body_z, 0.14, 0.15, 0.034, 0.050, facing="-Y")
        for dx in (-1, 1):
            for dz in (-1, 1):
                pts = [
                    (bx + dx * 0.40, body_z + dz * 0.04),
                    (bx + dx * 0.38, body_z + dz * 0.20),
                    (bx + dx * 0.20, body_z + dz * 0.24),
                ]
                O.add_baroque_scroll(bm, pts, cfy + 0.015, 0.016, 0.010)

    # 6. Ornate Gold Corner Foot Brackets on ALL FOUR corner posts (visible in Front, Side, Back!)
    for sx in (-1, 1):
        for sy, py_post in ((-1, D.Y_FRONT_C), (1, D.Y_BACK_C)):
            px_post = sx * D.X_POST_C
            # Wrapped ornate gold boot around bottom 0.34 m of post
            O.add_box(bm, px_post, py_post, 0.17, D.X_POST_W + 0.06, D.Y_POST_D + 0.06, 0.34, bevel=0.016)
            # Raised corner filigree crest rising to a Gothic point on front/back and side faces
            face_y = D.Y_FRONT_OUTER - 0.025 if sy == -1 else D.Y_BACK_OUTER + 0.025
            O.add_diamond_frame(bm, px_post, face_y, 0.37, 0.11, 0.16, 0.032, 0.045, facing="-Y" if sy == -1 else "+Y")
            face_x = sx * (D.X_POST_OUTER + 0.025)
            # Side face diamond finial
            O.add_box(bm, face_x, py_post, 0.36, 0.045, 0.16, 0.18, rot=(math.pi / 4.0, 0.0, 0.0), bevel=0.008)

    # 7. Front Post Vertical Triple-Gem Diamond Plaques (clearly visible in Front & Side views!)
    z_plaque = D.z_row(336.0)  # 1.976 m
    for sx in (-1, 1):
        px_post = sx * D.X_POST_C
        # Ornate gold collar wrap around post (matches Side view gold band at y=320..355!)
        O.add_box(bm, px_post, D.Y_FRONT_C, z_plaque, D.X_POST_W + 0.045, D.Y_POST_D + 0.04, 0.42, bevel=0.014)
        # Elongated vertical gold diamond plaque on front face
        O.add_diamond_frame(bm, px_post, D.Y_FRONT_OUTER - 0.01, z_plaque, 0.145, 0.44, 0.036, 0.055, facing="-Y")
        # Inner scroll finial tips top & bottom of plaque
        for sz in (-1, 1):
            O.add_sphere(bm, px_post, D.Y_FRONT_OUTER - 0.035, z_plaque + sz * 0.45, 0.026, 0.024, 0.034)

    # 8. Horizontal Awning Rod + Turned Finials + Valance Gold Trim Piping
    O.add_cylinder(bm, 0.0, D.Y_AWN_FRONT, D.Z_AWN_FRONT, 0.040, 0.040, D.X_ROD_HALF * 2.0 - 0.14,
                   segs=12, rot=(0.0, math.pi / 2.0, 0.0))
    for sx in (-1, 1):
        # Turned collar + finial ball + tip at both ends of awning rod
        O.add_cylinder(bm, sx * (D.X_ROD_HALF - 0.09), D.Y_AWN_FRONT, D.Z_AWN_FRONT, 0.062, 0.054, 0.06,
                       segs=12, rot=(0.0, math.pi / 2.0, 0.0))
        O.add_sphere(bm, sx * (D.X_ROD_HALF - 0.02), D.Y_AWN_FRONT, D.Z_AWN_FRONT, 0.058, 0.048, 0.048)
        O.add_cylinder(bm, sx * (D.X_ROD_HALF + 0.045), D.Y_AWN_FRONT, D.Z_AWN_FRONT, 0.032, 0.006, 0.075,
                       segs=10, rot=(0.0, sx * math.pi / 2.0, 0.0))

    # Valance scalloped gold edge piping & tiny diamond stud on each of the 8 tabs
    tab_w = (D.X_AWN_HALF * 2.0) / 8.0
    vy = D.Y_AWN_FRONT + 0.015
    for i in range(8):
        x0 = -D.X_AWN_HALF + i * tab_w
        xm = x0 + tab_w * 0.5
        x1 = x0 + tab_w
        pts_hem = [
            (x0, vy, D.Z_VALANCE_NOTCH),
            (x0 + tab_w * 0.25, vy - 0.015, (D.Z_VALANCE_NOTCH + D.Z_VALANCE_TIP) * 0.52),
            (xm, vy - 0.025, D.Z_VALANCE_TIP),
            (x0 + tab_w * 0.75, vy - 0.015, (D.Z_VALANCE_NOTCH + D.Z_VALANCE_TIP) * 0.52),
            (x1, vy, D.Z_VALANCE_NOTCH),
        ]
        O.add_tube(bm, pts_hem, 0.012, segs=6)
        # Small gold diamond emblem near center of each valance tab
        O.add_diamond_plate(bm, xm, vy - 0.020, (D.Z_VALANCE_NOTCH + D.Z_VALANCE_TIP) * 0.5 + 0.04,
                            0.036, 0.048, 0.014, facing="-Y")

    # 9. Hanging Celestial Charms under the front awning (Front & Side views!)
    # Right side: chain + crescent moon + small star + hanging crystal drop
    rx_ch = D.x_front(319.0)  # +1.565 m
    ry_ch = D.Y_AWN_FRONT + 0.14  # matches Side view charm x=405!
    O.add_cylinder(bm, rx_ch, ry_ch, 2.86, 0.008, 0.008, 0.32, segs=6)
    O.add_crescent_moon(bm, rx_ch, ry_ch, 2.62, radius=0.092, thickness=0.018, rot_z=0.15)
    O.add_cylinder(bm, rx_ch, ry_ch, 2.43, 0.007, 0.007, 0.20, segs=6)
    # Center-right smaller hanging crescent charm
    cx_ch = D.x_front(238.0)  # +0.491 m
    O.add_cylinder(bm, cx_ch, ry_ch + 0.06, 2.90, 0.007, 0.007, 0.22, segs=6)
    O.add_crescent_moon(bm, cx_ch, ry_ch + 0.06, 2.76, radius=0.055, thickness=0.012, rot_z=-0.2)
    # Left small hanging charm
    lx_ch = D.x_front(84.0)   # -1.552 m
    O.add_cylinder(bm, lx_ch, ry_ch, 2.90, 0.007, 0.007, 0.20, segs=6)
    O.add_sphere(bm, lx_ch, ry_ch, 2.78, 0.028, 0.028, 0.042)

    return finish_mesh(PREFIX + "GoldTrim_LOD0", bm, low_col)


def build_gems_and_stars(low_col):
    """Multi-material mesh: mat 0 = faceted amethyst gems, mat 1 = luminous 4-point gold stars."""
    bm = bmesh.new()
    yf = D.Y_SIGN_FRONT - 0.035

    # --- MAT 0: Faceted Violet Amethyst Gems ---
    # 1. Top baroque crest central gem
    O.add_faceted_gem(bm, 0.0, D.Y_FRONT_OUTER - 0.02, D.Z_SIGN_TOP + 0.14, 0.11, 0.065, 0.17, facing="-Y", mat_idx=0)
    # 2. Bottom sign center hanging diamond gem
    O.add_faceted_gem(bm, 0.0, yf, D.Z_SIGN_BOT + 0.01, 0.12, 0.06, 0.14, facing="-Y", mat_idx=0)
    # 3. Front post vertical triple-gem plaques (3 stacked gems per post)
    z_plaque = D.z_row(336.0)
    for sx in (-1, 1):
        px = sx * D.X_POST_C
        O.add_faceted_gem(bm, px, D.Y_FRONT_OUTER - 0.05, z_plaque, 0.095, 0.05, 0.14, facing="-Y", mat_idx=0)
        for sz in (-1, 1):
            O.add_faceted_gem(bm, px, D.Y_FRONT_OUTER - 0.045, z_plaque + sz * 0.22, 0.062, 0.04, 0.095, facing="-Y", mat_idx=0)
    # 4. Left & right counter bay center gems
    body_h = D.Z_COUNTER_APRON - D.Z_PLINTH_TOP
    body_z = D.Z_PLINTH_TOP + body_h * 0.5
    for sx in (-1, 1):
        O.add_faceted_gem(bm, sx * 1.15, D.Y_FRONT_OUTER - 0.015, body_z, 0.095, 0.048, 0.11, facing="-Y", mat_idx=0)
    # 5. Four corner post foot bracket finial gems (front & back faces)
    for sx in (-1, 1):
        for sy, fy_g in ((-1, D.Y_FRONT_OUTER - 0.055), (1, D.Y_BACK_OUTER + 0.055)):
            O.add_faceted_gem(bm, sx * D.X_POST_C, fy_g, 0.37, 0.072, 0.042, 0.11,
                              facing="-Y" if sy == -1 else "+Y", mat_idx=0)
    # 6. Hanging right-side crystal drop below crescent moon
    rx_ch = D.x_front(319.0)
    ry_ch = D.Y_AWN_FRONT + 0.14
    O.add_faceted_gem(bm, rx_ch, ry_ch, 2.26, 0.042, 0.042, 0.11, facing="-Y", mat_idx=0)

    # --- MAT 1: Luminous Gold 4-Point Stars ---
    # 1. Left & right sign diamond stars
    for sx in (-1, 1):
        O.add_four_point_star(bm, sx * D.X_SIGN_DIAMOND, yf - 0.01, D.Z_SIGN_MID,
                              0.24, 0.30, 0.050, facing="-Y", inner_ratio=0.26, mat_idx=1)
    # 2. Counter center diamond star
    O.add_four_point_star(bm, 0.0, D.Y_FRONT_OUTER - 0.025, body_z,
                          0.21, 0.18, 0.045, facing="-Y", inner_ratio=0.26, mat_idx=1)

    return finish_mesh(PREFIX + "GemsAndStars_LOD0", bm, low_col, n_mats=2)


def build_awning(low_col):
    """8 alternating Cream (mat 0) and Royal Purple (mat 1) cloth stripes:
    - Front sloped draped awning + 8 scalloped pointed valance tabs
    - Rear sloped roof canopy cloth draping cleanly over the rear roof eave."""
    bm = bmesh.new()
    n_stripes = 8
    stripe_w = (D.X_AWN_HALF * 2.0) / n_stripes

    # 1. Front sloped awning (with subtle realistic downward drape curve + scalloped valance tabs)
    seam = 0.0005  # keeps adjacent closed cloth stripes distinct with 0 doubled verts & 0 non-manifold seams
    for i in range(n_stripes):
        mat_idx = i % 2  # 0 = Cream (white), 1 = Purple -> starts White on left!
        x0 = -D.X_AWN_HALF + i * stripe_w + seam
        sw_in = stripe_w - 2.0 * seam
        # Build 7 rows along slope + 5 rows down valance tab, 5 columns across each stripe
        u_steps = 4
        # Sloped roof portion of front awning
        slope_rows = 6
        grid_slope = []
        for r in range(slope_rows):
            t = r / (slope_rows - 1)
            y = D.Y_AWN_BACK + t * (D.Y_AWN_FRONT - D.Y_AWN_BACK)
            # Gentle catenary fabric sag in the middle of the awning slope
            sag = -0.055 * math.sin(t * math.pi)
            z = D.Z_AWN_BACK + t * (D.Z_AWN_FRONT - D.Z_AWN_BACK) + sag + 0.035
            row = []
            for c in range(u_steps + 1):
                u = c / u_steps
                x = x0 + u * sw_in
                # Slight pillowy billow per stripe
                puff = 0.018 * math.sin(u * math.pi) * math.sin(t * math.pi)
                row.append(Vector((x, y, z + puff)))
            grid_slope.append(row)
        O.add_cloth_grid(bm, grid_slope, thickness=0.028, mat_idx=mat_idx, smooth=True)

        # Hanging scalloped ogee-pointed valance tab
        val_rows = 4
        grid_val = []
        for r in range(val_rows):
            t = r / (val_rows - 1)
            row = []
            for c in range(u_steps + 1):
                u = c / u_steps
                x = x0 + u * sw_in
                # Ogee / pointed scallop bottom profile: highest at u=0,1 (NOTCH), lowest at u=0.5 (TIP)
                # Use smooth pointed bell curve: 1 - |2u - 1|^1.35
                point_shape = 1.0 - (abs(2.0 * u - 1.0) ** 1.35)
                z_bot = D.Z_VALANCE_NOTCH + point_shape * (D.Z_VALANCE_TIP - D.Z_VALANCE_NOTCH)
                z = (D.Z_AWN_FRONT + 0.02) + t * (z_bot - (D.Z_AWN_FRONT + 0.02))
                # Gentle forward curve over rod, slight drape sway
                y = D.Y_AWN_FRONT + 0.025 - 0.022 * math.sin(u * math.pi) * t
                row.append(Vector((x, y, z)))
            grid_val.append(row)
        O.add_cloth_grid(bm, grid_val, thickness=0.024, mat_idx=mat_idx, smooth=True)

    # 1b. Side awning end flaps / gussets (left = cream, right = purple; matches Side view silhouette!)
    for sx, m_side in ((-1, 0), (1, 1)):
        x_side = sx * (D.X_AWN_HALF - 0.015)
        grid_side = []
        for r in range(4):
            tv = r / 3.0
            row = []
            for c in range(5):
                tu = c / 4.0
                y = D.Y_AWN_BACK + tu * (D.Y_AWN_FRONT - D.Y_AWN_BACK)
                z_top = D.Z_AWN_BACK + tu * (D.Z_AWN_FRONT - D.Z_AWN_BACK) - 0.055 * math.sin(tu * math.pi) + 0.03
                # Bottom edge slopes down from front post to awning tip (matching diagonal strut in Side view!)
                z_bot = (D.Z_AWN_FRONT - 0.10) + (1.0 - tu) * 0.14
                z = z_top + tv * (z_bot - z_top)
                row.append(Vector((x_side, y, z)))
            grid_side.append(row)
        O.add_cloth_grid(bm, grid_side, thickness=0.024, mat_idx=m_side, smooth=True)

    # 2. Rear sloped roof striped canopy cloth (clearly visible in Back view y=188..258!)
    rear_w = D.X_POST_INNER * 2.0 + 0.14
    r_stripe_w = rear_w / n_stripes
    for i in range(n_stripes):
        # Back view looking from +Y (left to right in Back image is +X to -X):
        # Let left-of-back (+X) start Cream, alternating Cream/Purple just like Back view!
        mat_idx = (n_stripes - 1 - i) % 2
        x0 = -rear_w * 0.5 + i * r_stripe_w + seam
        rsw_in = r_stripe_w - 2.0 * seam
        u_steps = 4
        rows = 6
        grid_roof = []
        for r in range(rows):
            t = r / (rows - 1)
            # Runs from behind sign wall (Y_ROOF_FRONT) over rear eave (Y_ROOF_BACK + 0.04) and drapes down slightly
            if r < rows - 1:
                tr = r / (rows - 2)
                y = D.Y_ROOF_FRONT + 0.04 + tr * (D.Y_ROOF_BACK + 0.02 - (D.Y_ROOF_FRONT + 0.04))
                z = D.Z_ROOF_FRONT_TOP + 0.025 + tr * (D.Z_ROOF_BACK_TOP - D.Z_ROOF_FRONT_TOP)
            else:
                # Short overhanging cloth hem draping over rear eave!
                y = D.Y_ROOF_BACK + 0.04
                z = D.Z_ROOF_BACK_TOP - 0.22
            row = []
            for c in range(u_steps + 1):
                u = c / u_steps
                x = x0 + u * rsw_in
                wavy = -0.04 * math.sin(u * math.pi) if r == rows - 1 else 0.012 * math.sin(u * math.pi)
                row.append(Vector((x, y, z + wavy)))
            grid_roof.append(row)
        O.add_cloth_grid(bm, grid_roof, thickness=0.026, mat_idx=mat_idx, smooth=True)

    return finish_mesh(PREFIX + "Awning_LOD0", bm, low_col, weld=False, n_mats=2)


def build_back_curtain(low_col):
    """Pleated striped vertical cloth curtains across the back wall and back half of left/right sides."""
    bm = bmesh.new()
    z_bot = D.Z_COUNTER_TOP - 0.06
    z_top = D.Z_BEAM_BOT + 0.06
    seam = 0.0005

    # 1. Back wall pleated curtain (8 alternating Cream & Purple stripes matching Front & Back views!)
    n_stripes = 8
    w_tot = D.X_POST_INNER * 2.0 + 0.08
    sw = w_tot / n_stripes
    for i in range(n_stripes):
        mat_idx = (n_stripes - 1 - i) % 2  # matches Back view stripe rhythm!
        x0 = -w_tot * 0.5 + i * sw + seam
        sw_in = sw - 2.0 * seam
        u_steps = 4
        v_steps = 6
        grid = []
        for r in range(v_steps):
            tv = r / (v_steps - 1)
            z = z_bot + tv * (z_top - z_bot)
            row = []
            for c in range(u_steps + 1):
                tu = c / u_steps
                x = x0 + tu * sw_in
                # Soft vertical drapery pleats (tucked cleanly inside back frame, clear of shelves!)
                pleat = 0.036 * math.sin((i + tu) * math.pi * 2.0) * (0.35 + 0.65 * math.sin(tv * math.pi))
                y = D.Y_BACK_INNER + 0.105 + pleat
                row.append(Vector((x, y, z)))
            grid.append(row)
        O.add_cloth_grid(bm, grid, thickness=0.025, mat_idx=mat_idx, smooth=True)

    # 2. Rear-side curtains (left & right, spanning between mid-side post and back corner post)
    side_y0 = D.Y_MID_BACK - 0.02
    side_y1 = D.Y_BACK_INNER + 0.08
    side_len = side_y1 - side_y0
    n_side = 4
    ssw = side_len / n_side
    for sx in (-1, 1):
        for i in range(n_side):
            mat_idx = (i + 1) % 2  # starts Purple next to mid-post, alternating Cream/Purple (matches Side view!)
            y0 = side_y0 + i * ssw + seam
            ssw_in = ssw - 2.0 * seam
            u_steps = 3
            v_steps = 6
            grid = []
            for r in range(v_steps):
                tv = r / (v_steps - 1)
                z = z_bot + tv * (z_top - z_bot)
                row = []
                for c in range(u_steps + 1):
                    tu = c / u_steps
                    y = y0 + tu * ssw_in
                    pleat = 0.028 * math.sin((i + tu) * math.pi * 2.0) * (0.35 + 0.65 * math.sin(tv * math.pi))
                    x = sx * (D.X_POST_INNER + 0.105 + pleat)
                    row.append(Vector((x, y, z)))
                grid.append(row)
            O.add_cloth_grid(bm, grid, thickness=0.024, mat_idx=mat_idx, smooth=True)

    return finish_mesh(PREFIX + "BackCurtain_LOD0", bm, low_col, weld=False, n_mats=2)


def build_lanterns(low_col):
    """Two ornate wrought-iron hanging lanterns + separate glowing amber glass cores."""
    bm_iron = bmesh.new()
    bm_glass = bmesh.new()

    for sx in (-1, 1):
        lx = sx * D.X_LANTERN
        ly = D.Y_LANTERN

        # 1. Wall mounting plate on outer front post
        O.add_box(bm_iron, sx * (D.X_POST_OUTER + 0.015), D.Y_FRONT_C, D.Z_LANTERN_BRACKET - 0.10,
                  0.04, 0.14, 0.42, bevel=0.008)
        # 2. Curved top wrought-iron hook arm from front post out & forward to lantern top
        arm_pts = [
            (sx * D.X_POST_OUTER, D.Y_FRONT_C, D.Z_LANTERN_BRACKET - 0.04),
            (sx * (D.X_POST_OUTER + 0.10), (D.Y_FRONT_C + ly) * 0.5, D.Z_LANTERN_BRACKET + 0.03),
            (lx, ly, D.Z_LANTERN_BRACKET - 0.01),
            (lx, ly, D.Z_LANTERN_CAP_TOP + 0.06),
        ]
        O.add_tube(bm_iron, arm_pts, [0.022, 0.020, 0.018, 0.014], segs=8)
        # Decorative lower S-scroll bracket strut under arm
        scroll_pts = [
            (sx * D.X_POST_OUTER, D.Y_FRONT_C, D.Z_LANTERN_BRACKET - 0.28),
            (sx * (D.X_POST_OUTER + 0.09), (D.Y_FRONT_C + ly) * 0.45, D.Z_LANTERN_BRACKET - 0.16),
            (sx * (D.X_POST_OUTER + 0.15), (D.Y_FRONT_C + ly) * 0.75, D.Z_LANTERN_BRACKET - 0.04),
            (sx * (D.X_POST_OUTER + 0.11), (D.Y_FRONT_C + ly) * 0.65, D.Z_LANTERN_BRACKET - 0.09),
        ]
        O.add_tube(bm_iron, scroll_pts, 0.014, segs=6)
        # Hanging ring loop
        O.add_cylinder(bm_iron, lx, ly, D.Z_LANTERN_CAP_TOP + 0.055, 0.032, 0.032, 0.016,
                       segs=10, rot=(math.pi / 2.0, 0.0, 0.0))

        # 3. Stepped pagoda wrought-iron cap & top finial spire
        O.add_cylinder(bm_iron, lx, ly, D.Z_LANTERN_CAP_TOP + 0.01, 0.042, 0.012, 0.075, segs=4, rot=(0, 0, math.pi / 4.0), smooth=False)
        O.add_cylinder(bm_iron, lx, ly, (D.Z_LANTERN_GLASS_TOP + D.Z_LANTERN_CAP_TOP) * 0.5 + 0.015,
                       D.LANTERN_W * 0.72, D.LANTERN_W * 0.24, D.Z_LANTERN_CAP_TOP - D.Z_LANTERN_GLASS_TOP,
                       segs=4, rot=(0, 0, math.pi / 4.0), smooth=False)
        # Overhanging square eave rim
        O.add_box(bm_iron, lx, ly, D.Z_LANTERN_GLASS_TOP + 0.015, D.LANTERN_W + 0.03, D.LANTERN_W + 0.03, 0.032, bevel=0.006)

        # 4. Tapered 4-sided lantern cage (4 corner mullions + mid horizontal band + top/bottom frames)
        w_top = D.LANTERN_GLASS_W * 0.52
        w_bot = D.LANTERN_GLASS_W * 0.42
        for dx in (-1, 1):
            for dy in (-1, 1):
                O.add_beam(bm_iron,
                           (lx + dx * w_bot, ly + dy * w_bot, D.Z_LANTERN_GLASS_BOT),
                           (lx + dx * w_top, ly + dy * w_top, D.Z_LANTERN_GLASS_TOP),
                           0.022, 0.022, bevel=0.004)
        # Horizontal lattice mid-bar and vertical center muntin on each face
        z_mid = (D.Z_LANTERN_GLASS_BOT + D.Z_LANTERN_GLASS_TOP) * 0.5
        w_mid = (w_top + w_bot) * 0.5
        O.add_box(bm_iron, lx, ly, z_mid, w_mid * 2.06, w_mid * 2.06, 0.018, bevel=0.003)
        for dx in (-1, 1):
            O.add_beam(bm_iron, (lx + dx * w_bot, ly, D.Z_LANTERN_GLASS_BOT),
                       (lx + dx * w_top, ly, D.Z_LANTERN_GLASS_TOP), 0.014, 0.014, bevel=0.002)
        for dy in (-1, 1):
            O.add_beam(bm_iron, (lx, ly + dy * w_bot, D.Z_LANTERN_GLASS_BOT),
                       (lx, ly + dy * w_top, D.Z_LANTERN_GLASS_TOP), 0.014, 0.014, bevel=0.002)

        # 5. Tapered wrought-iron base cup & bottom finial spike
        O.add_box(bm_iron, lx, ly, D.Z_LANTERN_GLASS_BOT - 0.015, w_bot * 2.15, w_bot * 2.15, 0.032, bevel=0.006)
        O.add_cylinder(bm_iron, lx, ly, (D.Z_LANTERN_BOT + 0.05 + D.Z_LANTERN_GLASS_BOT) * 0.5,
                       0.028, w_bot * 1.38, D.Z_LANTERN_GLASS_BOT - (D.Z_LANTERN_BOT + 0.05),
                       segs=4, rot=(0, 0, math.pi / 4.0), smooth=False)
        O.add_cylinder(bm_iron, lx, ly, D.Z_LANTERN_BOT + 0.032, 0.006, 0.024, 0.065, segs=6)

        # 6. Warm Glowing Amber Glass Core (separate MeshPart!)
        O.add_cylinder(bm_glass, lx, ly, z_mid,
                       w_bot * 1.30, w_top * 1.30, D.Z_LANTERN_GLASS_TOP - D.Z_LANTERN_GLASS_BOT - 0.01,
                       segs=4, rot=(0, 0, math.pi / 4.0), smooth=False)

    ob_iron = finish_mesh(PREFIX + "Lanterns_LOD0", bm_iron, low_col)
    ob_glass = finish_mesh(PREFIX + "LanternGlass_LOD0", bm_glass, low_col)
    return ob_iron, ob_glass


def build_sockets(sock_col, parent_ob):
    """Attachment sockets (+Y forward of attachment, +Z up), parented to the main timber frame."""
    defs = {
        "SOCKET_merchant": (0.0, 0.12, 0.08),
        "SOCKET_counter_display": (0.0, (D.Y_FRONT_OUTER + D.COUNTER_FRONT_RIM_Y) * 0.5, D.Z_COUNTER_TOP),
        "SOCKET_sign": (0.0, D.Y_SIGN_FRONT - 0.02, D.Z_SIGN_MID),
        "SOCKET_lantern_L": (-D.X_LANTERN, D.Y_LANTERN, (D.Z_LANTERN_GLASS_BOT + D.Z_LANTERN_GLASS_TOP) * 0.5),
        "SOCKET_lantern_R": (D.X_LANTERN, D.Y_LANTERN, (D.Z_LANTERN_GLASS_BOT + D.Z_LANTERN_GLASS_TOP) * 0.5),
    }
    for name, loc in defs.items():
        ob = bpy.data.objects.new(name, None)
        ob.empty_display_type = "ARROWS"
        ob.empty_display_size = 0.25
        ob.location = loc
        ob.parent = parent_ob
        ob["owner"] = OWNER
        sock_col.objects.link(ob)


def build_colliders(col_col):
    """Simple closed convex collision prisms for Roblox / game engine."""
    boxes = [
        ("COL_counter_front", (0.0, (D.Y_FRONT_OUTER + D.COUNTER_FRONT_RIM_Y) * 0.5, D.Z_COUNTER_TOP * 0.5),
         (D.X_POST_OUTER * 2.0, D.COUNTER_FRONT_RIM_Y - D.Y_FRONT_OUTER, D.Z_COUNTER_TOP)),
        ("COL_counter_L", (-D.X_POST_C, 0.0, D.Z_COUNTER_TOP * 0.5),
         (0.55, D.Y_BACK_OUTER - D.Y_FRONT_OUTER, D.Z_COUNTER_TOP)),
        ("COL_counter_R", (D.X_POST_C, 0.0, D.Z_COUNTER_TOP * 0.5),
         (0.55, D.Y_BACK_OUTER - D.Y_FRONT_OUTER, D.Z_COUNTER_TOP)),
        ("COL_back_wall", (0.0, D.Y_BACK_C, D.Z_BEAM_TOP * 0.5),
         (D.X_POST_OUTER * 2.0, 0.34, D.Z_BEAM_TOP)),
        ("COL_post_FL", (-D.X_POST_C, D.Y_FRONT_C, D.Z_POST_TOP * 0.5), (0.34, 0.34, D.Z_POST_TOP)),
        ("COL_post_FR", (D.X_POST_C, D.Y_FRONT_C, D.Z_POST_TOP * 0.5), (0.34, 0.34, D.Z_POST_TOP)),
        ("COL_roof", (0.0, (D.Y_AWN_FRONT + D.Y_ROOF_BACK) * 0.5, 3.60),
         (D.X_POST_OUTER * 2.0, D.Y_ROOF_BACK - D.Y_AWN_FRONT, 0.70)),
    ]
    for name, loc, sz in boxes:
        bm = bmesh.new()
        O.add_box(bm, loc[0], loc[1], loc[2], sz[0], sz[1], sz[2])
        ob = finish_mesh(name, bm, col_col)
        ob.display_type = "WIRE"
        ob.hide_render = True


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--master", required=True)
    a = p.parse_args(T.argv_after_dashes())
    T.open_master(a.master)
    low = T.col("LOW")
    socks = T.col("SOCKETS")
    cols = T.col("COLLISION")
    T.clear_owned("phase:02_blockout")
    T.clear_owned(OWNER)

    obs = [
        build_timber_frame(low),
        build_counter(low),
        build_shelves(low),
        build_sign_board(low),
        build_sign_text(low),
        build_gold_trim(low),
        build_gems_and_stars(low),
        build_awning(low),
        build_back_curtain(low),
        *build_lanterns(low),
    ]
    build_sockets(socks, obs[0])
    build_colliders(cols)

    total_tris = 0
    for ob in obs:
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        total_tris += tris
        print(f"  {ob.name:42s} tris={tris:6d}  verts={len(ob.data.vertices):6d}")
    print(f"FORMS COMPLETE: {len(obs)} meshes, {total_tris} total tris")
    T.save_master(a.master)


if __name__ == "__main__":
    main()
