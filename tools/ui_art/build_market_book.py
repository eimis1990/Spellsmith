"""Extract the owner's market sheets into a book spread and padded Roblox sprite atlases.
Run from the repo root after copying the original sheets to assets/ui/market-book/source/.
"""
import json
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageEnhance, ImageFilter

ROOT = Path("assets/ui/market-book")
SOURCE = ROOT / "source"
OUT = ROOT / "out"
OUT.mkdir(parents=True, exist_ok=True)
RESAMPLE = Image.Resampling.LANCZOS
base = "Gemini_Generated_Image_ywqw53ywqw53ywqw"
library = Image.open(SOURCE / (base + ".jpeg")).convert("RGB")
book = Image.open(SOURCE / (base + " (2).png")).convert("RGB")
controls = Image.open(SOURCE / (base + " (1).png")).convert("RGB")
ornaments = Image.open(SOURCE / (base + ".png")).convert("RGB")


def extract(sheet, box, title=False):
    """The sheets have a grey matte. Saturated edges seed a foreground mask."""
    img = sheet.crop(box)
    rgb = np.asarray(img)
    hsv = cv2.cvtColor(rgb, cv2.COLOR_RGB2HSV)
    if title:
        gold = rgb[:, :, 0].astype(float) - rgb[:, :, 2]
        alpha = np.clip((gold - 35) * 9, 0, 255).astype("uint8")
    else:
        mask = np.where(hsv[:, :, 1] > 51, cv2.GC_PR_FGD, cv2.GC_PR_BGD).astype("uint8")
        mask[:2] = mask[-2:] = mask[:, :2] = mask[:, -2:] = cv2.GC_BGD
        models = [np.zeros((1, 65), np.float64) for _ in range(2)]
        cv2.grabCut(rgb, mask, None, *models, 3, cv2.GC_INIT_WITH_MASK)
        alpha = ((mask % 2) * 255).astype("uint8")
    if not title and box[0] not in (722, 481):
        contours, _ = cv2.findContours(alpha, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
        cv2.drawContours(alpha, contours, -1, 255, cv2.FILLED)
    img.putalpha(Image.fromarray(alpha).filter(ImageFilter.GaussianBlur(0.55)))
    return img


library = ImageEnhance.Brightness(library.filter(ImageFilter.GaussianBlur(5))).enhance(0.59)
library.resize((1024, 576), RESAMPLE).save(OUT / "library.png")
spread = extract(book, (138, 262, 2674, 1474))
for i, name in enumerate(("bookLeft", "bookRight")):
    spread.crop((1268*i, 0, 1268*(i+1), 1212)).resize((1024, 979), RESAMPLE).save(OUT / (name + ".png"))

sprites = {}
def sprite(name, sheet, box, size, title=False):
    sprites[name] = extract(sheet, box, title).resize(size, RESAMPLE)

# The approved title and tab rail have already been typeset on the layout proof.
proof = Image.open(SOURCE / "Gemini_Generated_Image_gbn9ovgbn9ovgbn9.jpeg").convert("RGB")
lettering = proof.crop((282, 64, 833, 265))
rgb = np.asarray(lettering).astype(float)
lettering.putalpha(Image.fromarray(np.uint8(np.clip((rgb[:,:,0]-42)*1.6, 0, 255))))
sprites["title"] = lettering
rail = proof.crop((845, 207, 2029, 254))
rail_rgb = np.asarray(rail).astype(float)
rail.putalpha(Image.fromarray(np.uint8(np.clip((rail_rgb[:,:,0]-rail_rgb[:,:,2]-8)*12,0,255))))
# Only its edge and end caps are visible under the tabs.
sprites["rail"] = rail.resize((600, 24), RESAMPLE)
sprites["capitalB"] = proof.crop((1825, 416, 1927, 520))
sprite("selectedTab", controls, (240, 110, 783, 422), (264, 149))
sprite("tab", controls, (866, 106, 1354, 424), (253, 142))
sprite("wallet", controls, (1442, 148, 2123, 364), (287, 91))
sprite("close", controls, (2208, 126, 2465, 385), (105, 106))
for name, box in (("chosen", (99, 489, 902, 717)), ("normal", (958, 485, 1765, 718)),
                  ("locked", (1815, 482, 2627, 722))):
    sprite(name, controls, box, (553, 90))
for name, box in (("buy", (467, 777, 1320, 1008)), ("disabled", (1400, 777, 2255, 1008))):
    sprite(name, controls, box, (611, 156))
sprite("stats", controls, (938, 1059, 1783, 1472), (602, 383))
# The stat labels determine the number of rules. Replace the two sheet rules with blank parchment.
stats = sprites["stats"]
for y in (141, 239):
    stats.paste(stats.crop((42, y-13, 565, y-4)), (42, y-4))
sprite("seal", ornaments, (1144, 690, 1578, 1120), (89, 88))
sprite("lock", ornaments, (722, 712, 997, 1095), (62, 86))
sprite("flourish", ornaments, (1814, 1214, 2624, 1435), (341, 46))
for name, box in (("Damage", (116, 1189, 379, 1460)), ("Cooldown", (481, 1185, 683, 1466)),
                  ("Mana", (831, 1186, 998, 1464)), ("Runes", (1121, 1196, 1375, 1458))):
    sprite(name, ornaments, box, (48, 52))

# The silver blade is close to the matte colour. Keep its silhouette explicitly.
from PIL import ImageDraw
blade = ornaments.crop((116, 1189, 379, 1460))
mask = Image.new("L", blade.size)
outline = [(127,1440),(130,1414),(161,1407),(179,1385),(196,1361),(171,1340),(155,1342),
           (151,1330),(158,1316),(176,1316),(186,1336),(199,1339),(208,1324),(219,1322),
           (292,1225),(365,1201),(344,1270),(245,1358),(241,1375),(227,1383),(240,1394),
           (265,1396),(267,1413),(253,1421),(235,1411),(225,1389),(205,1381),(171,1420),(162,1446),(140,1447)]
ImageDraw.Draw(mask).polygon([(x-116,y-1189) for x,y in outline], fill=255)
blade.putalpha(mask)
sprites["Damage"] = blade.resize((48,52),RESAMPLE)

atlas = Image.new("RGBA", (1024, 1024))
rects = {}
page = x = y = height = 0
for name, img in sorted(sprites.items(), key=lambda item: -item[1].height):
    w, h = img.size
    if x + w + 4 > 1024:
        x, y, height = 0, y + height + 4, 0
    if y + h + 4 > 1024:
        atlas.save(OUT / f"atlas{page}.png")
        atlas = Image.new("RGBA", (1024, 1024))
        page += 1
        x = y = height = 0
    atlas.paste(img, (x+2, y+2))
    rects[name] = [f"atlas{page}", x+2, y+2, w, h]
    x += w+4
    height = max(height, h)
atlas.save(OUT / f"atlas{page}.png")
(OUT / "rects.json").write_text(json.dumps(rects, indent=2))
