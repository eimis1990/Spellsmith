"""Cuts every generated sheet into the final GUI images in out/ and writes out/manifest.json
(name -> size and 9-slice margins), which build_assets_module.py turns into UIAssets.luau.
Run from assets/ui/ (git-ignored working folder), e.g. `cd assets/ui; python ../../tools/ui_art/process_all.py`."""
import sys
from pathlib import Path
import json

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).parent))
from process import components, fit, glow, grid, key_green, preview, symmetric, trim

manifest = {}


def save(name, im, slice_margins=None):
    im.save(f"out/{name}.png", optimize=True)
    manifest[name] = {"w": im.width, "h": im.height}
    if slice_margins:
        manifest[name]["slice"] = [int(v) for v in slice_margins]


def inset_grid(path, rows, cols, inset=0.035):
    """Grid cells cut a little inside their borders, so faint cell lines in a sheet are left out."""
    sheet = key_green(Image.open(path))
    w, h = sheet.width / cols, sheet.height / rows
    dx, dy = w * inset, h * inset
    return [[trim(sheet.crop((int(c * w + dx), int(r * h + dy), int((c + 1) * w - dx), int((r + 1) * h - dy)))) for c in range(cols)] for r in range(rows)]


# ---------------------------------------------------------------- icons
def icons(path, names, size=256, pad=0.08, halo=True, pads=None):
    cells = inset_grid(path, 3, 3)
    for r in range(3):
        for c in range(3):
            name = names[r][c]
            if not name:
                continue
            p = (pads or {}).get(name, pad)
            im = fit(cells[r][c], size, p)
            if halo and name not in ("icon_mouse", "icon_lock", "icon_check", "icon_dash"):
                im = glow(im, 0.04, 0.45)
            save(name, im)


icons("gen/sheet_runes_v1.png", [["rune_fire", "rune_frost", "rune_lightning"], ["rune_projectile", "rune_burst", "rune_vortex"], ["rune_none", "rune_chain", "rune_echo"]],
      pads={"rune_none": 0.22})
icons("gen/sheet_hud_icons.png", [["icon_heart", "icon_mana", "icon_spellbook"], ["icon_runes", "icon_quests", "icon_dash"], ["icon_wand", "icon_mouse", "icon_lock"]], halo=False)
icons("gen/sheet_forge_icons.png", [["icon_drop", "icon_stopwatch", "icon_check"], ["cat_element", "cat_behavior", "cat_modifier"], ["orn_sparkle", "orn_gem", "orn_crest"]], halo=False)
icons("gen/sheet_spell_icons.png", [["spell_fire_projectile", "spell_frost_projectile", "spell_lightning_projectile"],
                                    ["spell_fire_burst", "spell_frost_burst", "spell_lightning_burst"],
                                    ["spell_fire_vortex", "spell_frost_vortex", "spell_lightning_vortex"]], pad=0.04, halo=False)

# ---------------------------------------------------------------- square frames (fixed aspect: stretched, not sliced)
cells = inset_grid("gen/sheet_square_frames.png", 3, 3, 0.02)
square = [["frame_button_square", "frame_close", "frame_octagon"], ["frame_tile", "frame_tile_gold", "frame_slot"], ["frame_badge", "frame_dash", "frame_portrait_ring"]]
for r in range(3):
    for c in range(3):
        name = square[r][c]
        im = cells[r][c]
        if name != "frame_tile_gold":
            im = symmetric(im, "x")
        im = fit(im, 256 if name != "frame_badge" else 128, 0.0)
        save(name, im, [0.3 * im.width] * 4 if name == "frame_button_square" else None)


# ---------------------------------------------------------------- wide frames (9-slice)
def stack(path, names, max_w):
    sheet = key_green(Image.open(path))
    boxes = components(sheet)
    boxes.sort(key=lambda b: b[1])
    assert len(boxes) == len(names), (path, boxes)
    out = {}
    for name, box in zip(names, boxes):
        im = trim(sheet.crop((box[0] - 6, box[1] - 6, box[2] + 6, box[3] + 6)))
        im = symmetric(im, "x")
        scale = min(1, max_w / im.width)
        im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
        out[name] = im
    return out


f = stack("gen/stack_forge_buttons.png", ["frame_button_gold", "frame_button_purple", "frame_statbox", "frame_rune"], 512)
for name, im in f.items():
    h = im.height
    m = {"frame_button_gold": 0.42, "frame_button_purple": 0.42, "frame_statbox": 0.36, "frame_rune": 0.36}[name] * h
    save(name, im, [m, m, m, m])

f = stack("gen/stack_hud_plates.png", ["frame_level", "frame_bar", "frame_hotbar", "frame_title"], 768)
for name, im in f.items():
    h = im.height
    if name == "frame_bar":
        save(name, im, [0.55 * h, 0.46 * h, 0.55 * h, 0.46 * h])
    elif name == "frame_title":
        save(name, im, [0.62 * h, 0.4 * h, 0.62 * h, 0.4 * h])
    elif name == "frame_hotbar":
        save(name, im, [0.22 * h] * 4)
    else:
        save(name, im, [0.42 * h] * 4)

w = key_green(Image.open("gen/window_forge.png"))
w = symmetric(symmetric(trim(w), "x"), "y")
scale = 1024 / w.width
w = w.resize((1024, round(w.height * scale)), Image.LANCZOS)
save("frame_window", w, [52, 52, 52, 52])


# ---------------------------------------------------------------- procedural soft glow (tinted in Roblox with ImageColor3)
def soft_glow(size=256, radius=40, blur=26):
    im = Image.new("L", (size, size), 0)
    ImageDraw.Draw(im).rounded_rectangle((blur * 2, blur * 2, size - blur * 2, size - blur * 2), radius=radius, fill=255)
    im = im.filter(ImageFilter.GaussianBlur(blur))
    out = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    out.putalpha(im)
    return out


save("glow_soft", soft_glow(), [96, 96, 96, 96])

# round glow for circular buttons and the selected hotbar slot icon
g = Image.new("L", (256, 256), 0)
ImageDraw.Draw(g).ellipse((56, 56, 200, 200), fill=255)
g = g.filter(ImageFilter.GaussianBlur(28))
rg = Image.new("RGBA", (256, 256), (255, 255, 255, 0))
rg.putalpha(g)
save("glow_round", rg)

json.dump(manifest, open("out/manifest.json", "w"), indent=1)
names = sorted(manifest)
preview([f"out/{n}.png" for n in names], "out/_preview_all.png")
print(len(manifest), "images")
for n in names:
    print(n, manifest[n])


# ---------------------------------------------------------------- finishing passes (run after the main cut)
def strong_despill(name):
    im = Image.open(f"out/{name}.png").convert("RGBA")
    a = np.asarray(im).astype(np.float32)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    soft = al < 245
    a[..., 1] = np.where(soft, np.minimum(g, np.minimum(r, b)), g)
    Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGBA").save(f"out/{name}.png", optimize=True)


for n in ("spell_lightning_burst", "spell_lightning_projectile", "spell_lightning_vortex", "rune_lightning"):
    strong_despill(n)

# spell preview illustrations: 768 wide with softly faded edges so they melt into the forge panel
import glob
from pathlib import Path
for path in sorted(glob.glob("gen/preview/*.png")):
    key = Path(path).stem
    im = Image.open(path).convert("RGB").resize((768, 429), Image.LANCZOS)
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((10, 10, im.width - 10, im.height - 10), radius=26, fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(9))
    out = im.convert("RGBA")
    out.putalpha(mask)
    name = "preview_" + key.lower()
    save(name, out)

json.dump(manifest, open("out/manifest.json", "w"), indent=1)
print(len(manifest), "images in manifest")

# ---------------------------------------------------------------- selected states + play triangle (added after the first upload)
sel = stack("gen/stack_selected.png", ["frame_rune_selected", "frame_slot_selected"], 512)
im = sel["frame_rune_selected"]
save("frame_rune_selected", im, [0.3 * im.height] * 4)
save("frame_slot_selected", fit(sel["frame_slot_selected"], 256, 0.0))
tri = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
ImageDraw.Draw(tri).polygon([(150, 96), (150, 416), (430, 256)], fill=(255, 255, 255, 255))
tri = tri.filter(ImageFilter.GaussianBlur(10)).point(lambda v: v)
al = tri.getchannel("A").point(lambda v: 255 if v > 128 else int(v * 2 * (v / 255)))
tri.putalpha(al)
save("icon_play", tri.resize((128, 128), Image.LANCZOS))
json.dump(manifest, open("out/manifest.json", "w"), indent=1)
print(len(manifest), "images in manifest")
