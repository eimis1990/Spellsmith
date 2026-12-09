"""Cut the owner's two HUD sheets into padded Roblox atlases. Run from the repo root."""
import json
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageFilter

ROOT = Path("assets/ui/hud")
OUT = ROOT / "out"
OUT.mkdir(parents=True, exist_ok=True)
BASE = "Gemini_Generated_Image_8quavo8quavo8qua"
panels, buttons = [Image.open(ROOT / "source" / (BASE + suffix)).convert("RGB")
                   for suffix in (".png", " (1).png")]
sprites = {}

def cut(sheet, box, hole=None):
    image = sheet.crop(box)
    rgb = np.asarray(image)
    sat = cv2.cvtColor(rgb, cv2.COLOR_RGB2HSV)[:, :, 1]
    mask = np.where(sat > 52, cv2.GC_PR_FGD, cv2.GC_PR_BGD).astype("uint8")
    mask[:2] = mask[-2:] = mask[:, :2] = mask[:, -2:] = cv2.GC_BGD
    if hole:
        x, y = hole[0]-box[0], hole[1]-box[1]
        cv2.circle(mask, (x, y), 30, cv2.GC_BGD, -1)
    models = [np.zeros((1, 65), np.float64) for _ in range(2)]
    cv2.grabCut(rgb, mask, None, *models, 4, cv2.GC_INIT_WITH_MASK)
    foreground = (mask % 2 * 255).astype("uint8")
    contours, _ = cv2.findContours(foreground, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    alpha = np.zeros_like(foreground)
    cv2.drawContours(alpha, [max(contours, key=cv2.contourArea)], -1, 255, cv2.FILLED)
    if hole:
        _, components = cv2.connectedComponents(255-foreground)
        interior = components[y, x]
        assert interior != 0 and interior != components[0, 0]
        alpha[components == interior] = 0
    image.putalpha(Image.fromarray(alpha).filter(ImageFilter.GaussianBlur(0.55)))
    return image

def put(name, image, width):
    sprites[name] = image.resize((width, round(image.height*width/image.width)), Image.Resampling.LANCZOS)

for key, box, width, hole in [
    ("portrait",(67,55,441,516),230,(250,235)), ("nameplate",(484,67,1718,428),315,None),
    ("scroll",(1763,85,2657,422),580,None), ("compass",(1202,514,1997,1438),325,(1599,1041)),
    ("wallet",(2074,549,2646,726),300,None), ("parchment",(2104,819,2629,1157),300,None)]:
    put(key, cut(panels, box, hole), width)

# Each pair shares a bezel. Clip the full sprite over its empty counterpart at runtime.
for key, box, width in [("HP",(124,805,1064,938),510), ("MP",(124,965,1064,1096),480),
                         ("XP",(146,1127,1044,1211),380)]:
    full = cut(panels, box)
    rgb = np.asarray(full.convert("RGB")).copy()
    hsv = cv2.cvtColor(rgb, cv2.COLOR_RGB2HSV)
    if key == "XP":
        # The supplied sample is partially filled. Extend the material across the chamber.
        region = np.zeros(rgb.shape[:2], np.uint8)
        cv2.fillConvexPoly(region, np.int32([(44,41),(53,25),(850,25),(857,41),(850,57),(53,57)]),255)
        empty = np.repeat(rgb[:,655:656,:], rgb.shape[1], axis=1)
        gold = np.repeat(rgb[:,335:336,:], rgb.shape[1], axis=1)
        full_rgb = rgb.copy()
        full_rgb[region>0] = gold[region>0]
        filled = Image.fromarray(full_rgb)
        filled.putalpha(full.getchannel("A"))
        full = filled
    else:
        hue = hsv[:,:,0]
        region = (hue < 12) | (hue > 165) if key == "HP" else (hue > 83) & (hue < 131)
        region[:, :67] = region[:, -65:] = False
        empty = np.clip(rgb.mean(axis=2)[:,:,None] * np.array([.32,.23,.17]), 0, 255)
    rgb[region>0] = empty[region>0]
    track = Image.fromarray(rgb)
    track.putalpha(full.getchannel("A"))
    put(key+"Empty", track, width)
    put(key+"Full", full, width)

for key, box, width in [
    ("wand",(954,24,1768,401),520), ("staff",(830,407,1892,785),680),
    ("menu",(397,831,723,1161),145), ("selected",(933,833,1261,1159),142),
    ("dash",(1440,814,1811,1185),200), ("cast",(1973,811,2347,1183),160),
    ("Spellbook",(178,1226,458,1478),92), ("Runes",(614,1228,862,1477),88),
    ("Quests",(1039,1232,1273,1475),88), ("heart",(1446,1236,1698,1469),60),
    ("mana",(1921,1230,2053,1478),40), ("plus",(2291,1238,2522,1470),68)]:
    put(key, cut(buttons, box), width)

atlas = Image.new("RGBA", (1024, 1024))
rects = {}
page = x = y = height = 0
for name, image in sorted(sprites.items(), key=lambda item: -item[1].height):
    w, h = image.size
    if x+w+4 > 1024:
        x, y, height = 0, y+height+4, 0
    if y+h+4 > 1024:
        atlas.save(OUT / f"hud{page}.png")
        atlas = Image.new("RGBA", (1024,1024))
        page += 1
        x = y = height = 0
    atlas.paste(image, (x+2, y+2))
    rects[name] = [page, x+2, y+2, w, h]
    x += w+4
    height = max(height,h)
atlas.save(OUT / f"hud{page}.png")
(OUT / "rects.json").write_text(json.dumps(rects, indent=2))
