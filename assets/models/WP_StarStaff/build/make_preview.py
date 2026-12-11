"""Preview sheet for review: the reference beside the 10_present.py renders, written to preview.jpg.
Run from the asset folder after 10_present.py:  python -I build/make_preview.py"""
from PIL import Image
ref = Image.open("ref/concept_front.png").convert("RGB")
f = Image.open("review/present_front.png").convert("RGB")
t = Image.open("review/present_threequarter.png").convert("RGB")
h = f.height
ref = ref.resize((int(ref.width * h / ref.height), h))
sheet = Image.new("RGB", (ref.width + f.width + t.width + 40, h + 20), (20, 10, 40))
x = 10
for im in (ref, f, t):
    sheet.paste(im, (x, 10))
    x += im.width + 10
sheet.save("preview.jpg", quality=88)
print("preview.jpg", sheet.size)
