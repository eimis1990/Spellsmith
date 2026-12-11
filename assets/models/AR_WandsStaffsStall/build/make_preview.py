"""Build the committed review sheet preview.jpg:
Top row: Reference orthographic turnaround (Front, Side, Back)
Bottom row: Headless Blender Cycles renders (Front, Side, Back, Three-Quarter Hero)

Run from assets/models/AR_WandsStaffsStall:
  python -I build/make_preview.py
"""
from PIL import Image, ImageDraw

ref = Image.open("ref/turnaround.png").convert("RGB")
f = Image.open("review/present_front.png").convert("RGB")
s = Image.open("review/present_side.png").convert("RGB")
b = Image.open("review/present_back.png").convert("RGB")
tq = Image.open("review/present_threequarter.png").convert("RGB")

# Scale bottom row to uniform height 540
h_bot = 540
bot_ims = []
for im in (f, s, b, tq):
    w = int(im.width * h_bot / im.height)
    bot_ims.append(im.resize((w, h_bot), Image.LANCZOS))

pad = 16
row_w = sum(im.width for im in bot_ims) + pad * (len(bot_ims) + 1)

# Scale reference turnaround cleanly to fit top row width (centered)
ref_h = min(560, int(ref.height * (row_w - 2 * pad) / ref.width))
ref_w = int(ref.width * ref_h / ref.height)
ref_s = ref.resize((ref_w, ref_h), Image.LANCZOS)

total_h = ref_h + h_bot + pad * 3 + 36
sheet = Image.new("RGB", (row_w, total_h), (242, 240, 238))
draw = ImageDraw.Draw(sheet)

# Top row: reference turnaround
sheet.paste(ref_s, ((row_w - ref_w) // 2, pad))
draw.text((pad, ref_h + pad + 6), "BLENDER 3D MODEL RENDERS - FRONT / SIDE / BACK / THREE-QUARTER (AR_WandsStaffsStall, 25,332 tris, 5.04 m / 18 studs)", fill=(55, 45, 58))

# Bottom row: Blender renders
x = pad
y_bot = ref_h + pad * 2 + 28
for im in bot_ims:
    sheet.paste(im, (x, y_bot))
    x += im.width + pad

sheet.save("preview.jpg", quality=90)
print("preview.jpg", sheet.size)
