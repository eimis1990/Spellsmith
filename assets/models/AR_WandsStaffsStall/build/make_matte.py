"""Generate orthographic reference crops and cleaned alpha mattes from the raw turnaround sheet.

Source: raw/2026-12-10-art-wands-staffs-market-stall.jpg (1024 x 576)
Outputs in ref/:
  turnaround.png
  front.png, matte_front.png   (380 x 410, axis_col=190.0, ground_row=395.0)
  side.png,  matte_side.png    (280 x 410, axis_col=160.25, ground_row=395.0)
  back.png,  matte_back.png    (380 x 410, axis_col=190.0, ground_row=395.0)

All three crops share the exact vertical window y=[90, 500) (height 410 px), ground row 395
(raw y=485) and subject crest row 16 (raw y=106), so subject height is 380 px (0.9268 of crop
height, ground_frac = 15 / 410 = 0.0366).

Run from assets/models/AR_WandsStaffsStall:
  python -I build/make_matte.py
"""
import os
from collections import deque
import numpy as np
from PIL import Image

RAW_PATH = os.path.join("..", "..", "..", "raw", "2026-12-10-art-wands-staffs-market-stall.jpg")

# Shared vertical window [Y0, Y1)
Y0, Y1 = 90, 500
CROPS = {
    "front": (11, Y0, 391, Y1),    # width 380, raw cx=201.0 -> axis_col=190.0
    "side":  (378, Y0, 658, Y1),   # width 280, raw mid-posts=538.25 -> axis_col=160.25
    "back":  (640, Y0, 1020, Y1),  # width 380, raw cx=830.0 -> axis_col=190.0
}


def make_clean_matte(rgb_im, bg_thresh=232, guide_margin=10):
    """Flood-fill exterior white/light-grey background (including faint dashed guide lines near
    borders) while preserving white/cream awning stripes inside the stall silhouette."""
    arr = np.array(rgb_im, dtype=np.int16)
    h, w, _ = arr.shape
    # A pixel is background-like if all channels are bright and nearly neutral grey/white.
    mn = arr.min(axis=2)
    mx = arr.max(axis=2)
    sat = mx - mn
    bg_like = (mn >= bg_thresh) & (sat <= 22)
    # Near the horizontal edges of each crop, dashed guide lines are slightly darker neutral grey
    # (rgb ~ 195..235, sat <= 14). Treat neutral grey >= 185 in the outer margin strips as bg_like.
    neutral_guide = (mn >= 180) & (sat <= 14)
    edge_zone = np.zeros((h, w), dtype=bool)
    edge_zone[:, :guide_margin] = True
    edge_zone[:, w - guide_margin:] = True
    edge_zone[:14, :] = True
    edge_zone[h - 14:, :] = True
    passable = bg_like | (neutral_guide & edge_zone)

    visited = np.zeros((h, w), dtype=bool)
    q = deque()
    for x in range(w):
        if passable[0, x]:
            visited[0, x] = True
            q.append((0, x))
        if passable[h - 1, x]:
            visited[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(h):
        if passable[y, 0] and not visited[y, 0]:
            visited[y, 0] = True
            q.append((y, 0))
        if passable[y, w - 1] and not visited[y, w - 1]:
            visited[y, w - 1] = True
            q.append((y, w - 1))

    # Also seed the interior window opening in the side view if completely white background
    # (flood-fill only handles connected exterior; detect pure white interior pockets > 246).
    while q:
        y, x = q.popleft()
        for ny, nx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
            if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and passable[ny, nx]:
                visited[ny, nx] = True
                q.append((ny, nx))

    # Also treat pure-white enclosed openings (like the open side pass-through window in Side view,
    # where RGB >= 247 and sat <= 8) as transparent background.
    pure_white_hole = (mn >= 247) & (sat <= 8)
    fg = (~visited) & (~pure_white_hole)
    # Remove tiny disconnected islands (dashed guide lines, specks < 80 px) via connected components.
    comp_seen = np.zeros((h, w), dtype=bool)
    clean_fg = np.zeros((h, w), dtype=bool)
    for sy in range(h):
        for sx in range(w):
            if fg[sy, sx] and not comp_seen[sy, sx]:
                comp = []
                cq = deque([(sy, sx)])
                comp_seen[sy, sx] = True
                while cq:
                    cy, cx = cq.popleft()
                    comp.append((cy, cx))
                    for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                        if 0 <= ny < h and 0 <= nx < w and fg[ny, nx] and not comp_seen[ny, nx]:
                            comp_seen[ny, nx] = True
                            cq.append((ny, nx))
                if len(comp) >= 80:
                    ys = [p[0] for p in comp]
                    # Drop thin horizontal dashed guide lines (height <= 3 px)
                    if (max(ys) - min(ys) + 1) <= 3:
                        continue
                    for cy, cx in comp:
                        clean_fg[cy, cx] = True
    alpha = (clean_fg.astype(np.uint8)) * 255
    out = rgb_im.convert("RGBA")
    out.putalpha(Image.fromarray(alpha, mode="L"))
    return out


def main():
    os.makedirs("ref", exist_ok=True)
    src = Image.open(RAW_PATH).convert("RGB")
    src.save("ref/turnaround.png")
    for name, box in CROPS.items():
        crop = src.crop(box)
        if name == "back":
            # Mask out the 4 px overlap of the Side view's rear eave tip at raw x=640..643
            arr = np.array(crop)
            arr[:, :10] = 255
            crop = Image.fromarray(arr)
        crop.save(f"ref/{name}.png")
        matte = make_clean_matte(crop, guide_margin=16 if name == "side" else 14)
        matte.save(f"ref/matte_{name}.png")
        bb = matte.split()[3].getbbox()
        print(f"{name}: size={crop.size}, matte_bbox={bb}, subj_h={bb[3]-bb[1] if bb else 0}")


if __name__ == "__main__":
    main()
