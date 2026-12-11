"""Shared measured dimensions (metres) for AR_WandsStaffsStall.

Every constant comes directly from raw/2026-12-10-art-wands-staffs-market-stall.jpg (1024 x 576)
at scale H = 5.04 m (= 18.0 Roblox studs at 0.28 m/stud), k = 5.04 / 380 = 0.013263158 m/px.
Axes: Blender metric, Z up, Front = -Y, Back = +Y, Right = +X, ground at Z = 0.
"""

K = 5.04 / 380.0          # metres per raw turnaround pixel
RAW_GROUND = 485.0        # raw pixel row of ground line (z = 0)
RAW_CX_FRONT = 201.0      # raw center column of Front view
RAW_MID_SIDE = 538.25     # raw midpoint between front & back post centers in Side view
RAW_CX_BACK = 830.0       # raw center column of Back view


def z_row(row):
    return (RAW_GROUND - row) * K


def x_front(col):
    return (col - RAW_CX_FRONT) * K


def y_side(col):
    return (col - RAW_MID_SIDE) * K


# Overall envelope
H_TOTAL = 5.040           # raw row 106 (crest peak)
Z_POST_TOP = z_row(131.0) # 4.695 m (outer front post caps & sign frame top)

# Corner posts (plumb vertical; balanced between Front 293 px and Back 284 px outer spans)
X_POST_OUTER = 1.930
X_POST_W = 0.305
X_POST_INNER = X_POST_OUTER - X_POST_W          # 1.625 m
X_POST_C = (X_POST_OUTER + X_POST_INNER) * 0.5  # 1.7775 m

Y_FRONT_OUTER = y_side(445.0)  # -1.237 m
Y_FRONT_INNER = y_side(467.0)  # -0.945 m
Y_FRONT_C = (Y_FRONT_OUTER + Y_FRONT_INNER) * 0.5  # -1.091 m
Y_POST_D = Y_FRONT_INNER - Y_FRONT_OUTER            # 0.292 m

Y_BACK_INNER = y_side(610.0)   # +0.952 m
Y_BACK_OUTER = y_side(631.0)   # +1.230 m
Y_BACK_C = (Y_BACK_INNER + Y_BACK_OUTER) * 0.5     # +1.091 m

# Mid-side posts (dividing open front bay from curtained rear bay)
Y_MID_FRONT = y_side(504.0)    # -0.454 m
Y_MID_BACK = y_side(518.0)     # -0.269 m
Y_MID_C = (Y_MID_FRONT + Y_MID_BACK) * 0.5         # -0.361 m
Y_MID_D = Y_MID_BACK - Y_MID_FRONT                 # 0.186 m

# Back center post
X_CENTER_POST_W = 0.210

# Counter & wainscot (refined from Front & Side diff: counter top at row 402, apron bottom at row 414)
Z_PLINTH_TOP = z_row(474.0)         # 0.146 m
Z_COUNTER_PANEL_TOP = z_row(422.0)  # 0.836 m
Z_COUNTER_APRON = z_row(414.0)      # 0.942 m (bottom of counter top overhang)
Z_COUNTER_TOP = z_row(402.0)        # 1.101 m (top surface of counter slab)
COUNTER_FRONT_RIM_Y = -0.680        # inner edge of front counter top (# inferred merchant well)
COUNTER_SIDE_RIM_X = 1.380          # inner edge of left/right counter tops (# inferred)
COUNTER_BACK_RIM_Y = 0.920          # inner edge of back counter rail (# inferred)

# Interior shelves (two U-shaped tiers)
Z_SHELF_1 = z_row(364.0)       # 1.605 m (lower shelf top)
Z_SHELF_2 = z_row(328.0)       # 2.082 m (upper shelf top)
SHELF_THICK = 0.085
SHELF_DEPTH = 0.390            # depth forward from back curtain & inward from side curtain (# inferred)

# Side & back header beams
Z_BEAM_BOT = z_row(261.0)      # 2.971 m
Z_BEAM_TOP = z_row(246.0)      # 3.170 m

# Sloped rear roof (Side view: front behind post y=-0.945 to back eave y=+1.376)
Y_ROOF_FRONT = Y_FRONT_INNER        # -0.945 m
Z_ROOF_FRONT_TOP = z_row(188.0)     # 3.939 m
Y_ROOF_BACK = y_side(642.0)         # +1.376 m (rear eave overhang)
Z_ROOF_BACK_TOP = z_row(241.0)      # 3.236 m
ROOF_DECK_THICK = 0.130             # upper roof slab + fascia
ROOF_RAFTER_DROP = 0.160            # lower sloped rafter beam depth below deck

# Sign board (Front view & Side view; crest aligned cleanly to Y_FRONT_OUTER - 0.04)
Z_SIGN_BOT = z_row(207.0)           # 3.687 m
Z_SIGN_TOP = z_row(134.0)           # 4.655 m
Z_SIGN_MID = (Z_SIGN_BOT + Z_SIGN_TOP) * 0.5  # 4.171 m
Y_SIGN_BACK = Y_FRONT_OUTER         # -1.237 m (flush on front posts)
Y_SIGN_FRONT = y_side(440.5)        # -1.296 m (main sign purple face)
X_SIGN_HALF = 1.910                 # spans between outer front posts
X_SIGN_PANEL_HALF = 1.410           # inner purple rectangle half-width
X_SIGN_DIAMOND = 1.565              # centers of left & right diamond emblems
Z_CREST_PEAK = H_TOTAL              # 5.040 m
Z_BOT_GEM_TIP = z_row(219.0)        # 3.528 m

# Front awning & valance (refined from Side diff: back tuck at row 214, slight sag)
Y_AWN_BACK = Y_FRONT_OUTER          # -1.237 m
Z_AWN_BACK = z_row(214.0)           # 3.594 m (matches Side view slope!)
Y_AWN_FRONT = y_side(396.0)         # -1.887 m (front awning rod / valance drop)
Z_AWN_FRONT = z_row(240.0)          # 3.249 m (awning rod height)
Z_VALANCE_TIP = z_row(276.0)        # 2.772 m (lowest valance pennant tip)
Z_VALANCE_NOTCH = z_row(261.0)      # 2.971 m (notch between scalloped tabs)
X_AWN_HALF = 1.970                  # awning fabric half-width
X_ROD_HALF = 2.155                  # horizontal awning rod incl. finials

# Hanging lanterns (refined from Front/Side/Back diff)
X_LANTERN = 2.095                   # center X of left/right lantern
Y_LANTERN = y_side(430.0)           # -1.436 m (hangs slightly forward of front post)
Z_LANTERN_BOT = z_row(302.0)        # 2.427 m (bottom finial tip)
Z_LANTERN_GLASS_BOT = z_row(291.0)  # 2.573 m
Z_LANTERN_GLASS_TOP = z_row(266.0)  # 2.905 m
Z_LANTERN_CAP_TOP = z_row(253.0)    # 3.077 m
Z_LANTERN_BRACKET = z_row(244.0)    # 3.196 m
LANTERN_W = 0.285                   # outer width of lantern cap
LANTERN_GLASS_W = 0.205             # glass body width
