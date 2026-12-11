"""Reference files for the gates, regenerated from the owner's image in raw/:
raw/2026-12-08-art-star-staff.webp -> ref/concept_front.png (unchanged pixels, PNG) and the cleaned
front matte ref/matte_front.png (alpha).
Object = max(R, G) > 110 or B > 175 (gold, crystal, glow-free); inside the shaft and the two cups
the shadowed violet (B > 130) counts too. Background and glow haze have B under 130.
Run: python -I build/make_matte.py   (from the asset folder)"""
import os
from PIL import Image, ImageFilter
os.makedirs("ref", exist_ok=True)
Image.open(os.path.join("..", "..", "..", "raw", "2026-12-08-art-star-staff.webp")).convert("RGB").save("ref/concept_front.png")
im = Image.open("ref/concept_front.png").convert("RGB")
w, h = im.size
px = im.load()
m = Image.new("L", (w, h), 0)
mp = m.load()
ZONES = [(486, 539, 650, 1112), (450, 575, 500, 600), (468, 557, 1165, 1245)]   # shaft, crown cup, lower cup
for y in range(h):
    for x in range(w):
        r, g, b = px[x, y]
        on = max(r, g) > 110 or b > 175
        if not on and b > 130:
            on = any(x0 <= x <= x1 and y0 <= y <= y1 for x0, x1, y0, y1 in ZONES)
        if on:
            mp[x, y] = 255
m = m.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3))
out = im.convert("RGBA")
out.putalpha(m)
out.save("ref/matte_front.png")
print("matte bbox", m.getbbox())
