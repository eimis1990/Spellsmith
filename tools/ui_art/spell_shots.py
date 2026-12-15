"""A ready spell's market painting and hotbar icon cut from a shot of the spell in the game, for spells that have no
painted art (the ten mythic spells of 2026-12-14, made while the fal.ai account was out of credit; see
wiki/concepts/gui-art.md). Run from assets/ui/ (git-ignored working folder):

    cd assets/ui
    python ../../tools/ui_art/spell_shots.py            # every spell in SHOTS
    python ../../tools/ui_art/spell_shots.py Tsunami    # that one again

It reads ready-spells/shots/<SpellId>.jpg (the frame with the effect) and <SpellId>_before.jpg (the same view before
the cast), and writes, like the first ten spells' art: ready-spells/masters/<SpellId>.png (the 16:9 cut),
ready-spells/paintings/spell_<id>.png (768 x 429 with the soft rounded edge), ready-spells/icons/icon_<id>.png
(256 x 256), copies of both in out/, their sizes in out/manifest.json, and ready-spells/review_shots.jpg to look at.
The two frames are compared to find the effect; the ground away from it is dimmed a little (more for the icon), so the
effect reads at the hotbar's 42 px. It never uploads: tools/ui_art/upload_all.py does, then build_assets_module.py.

How the shots were taken (a playtest in the Battle Arena, HUD hidden, the caster at (-3060, 3.3, 78) facing +X, a
still camera held from a render step, the Studio MCP's video_capture, one frame cut out with ffmpeg): SHOTS gives each
spell's camera, where it looked, where the spell was aimed and how long after the cast the frame is.
"""
import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

READY = Path("ready-spells")
SHOTS_DIR = READY / "shots"
OUT = Path("out")
PAINTING = (768, 429)
ICON = 256
SMALL = 42  # the hotbar's size, for the review sheet

# paint: the 16:9 cut's middle and width; icon: the square cut's middle and side (pixels of the 3824 x 1680 frame).
# camera, look, aim: studs in the place; after: about how many seconds after the spell was cast the frame is (the
# cast itself comes 0.75 s after the key, the invoke's length).
TARGET = (-3022, 0, 76)  # a clear patch of grass between the stage and the long wall
AHEAD = (-2960, 0, 78)  # straight down the lane from the caster
SHOTS = {
    "DragonsBreath": dict(paint=(1250, 850, 2400), icon=(1150, 850, 1300), camera=(-3004, 5, 62), look=(-3044, 5, 78), aim=AHEAD, after=1.1),
    "GlacialLance": dict(paint=(1250, 900, 2500), icon=(1300, 850, 1300), camera=(-2998, 6, 64), look=(-3040, 5, 78), aim=AHEAD, after=0.75),
    "ThunderCage": dict(paint=(1930, 780, 2700), icon=(1930, 760, 1500), camera=(-3052, 4, 82), look=(-3022, 10, 76), aim=TARGET, after=0.45),
    "Worldbreaker": dict(paint=(1150, 850, 2300), icon=(780, 850, 1450), camera=(-3000, 6, 60), look=(-3044, 7, 78), aim=AHEAD, after=0.7),
    "TempestAscendant": dict(paint=(1900, 840, 2987), icon=(1900, 780, 1500), camera=(-3036, 4, 108), look=(-3060, 25, 78), aim=(-3020, 0, 78), after=0.7),
    "Tsunami": dict(paint=(2400, 800, 2700), icon=(2250, 640, 1280), camera=(-2996, 4, 80), look=(-3040, 9, 78), aim=AHEAD, after=0.65),
    "BriarheartEruption": dict(paint=(1950, 840, 2987), icon=(1950, 800, 1560), camera=(-2982, 4, 70), look=(-3022, 13, 76), aim=TARGET, after=1.8),
    "AstralBarrage": dict(paint=(1500, 800, 2700), icon=(1500, 700, 1300), camera=(-3012, 4, 62), look=(-3050, 15, 78), aim=(-3000, 0, 78), after=0.7),
    "Singularity": dict(paint=(1900, 900, 2700), icon=(1900, 800, 1150), camera=(-3056, 4, 84), look=(-3022, 8, 76), aim=TARGET, after=2.15),
    "HeavensVerdict": dict(paint=(1900, 840, 2987), icon=(1920, 800, 1560), camera=(-3076, 4, 92), look=(-3022, 28, 76), aim=TARGET, after=0.75),
}


def edge_alpha():
    """The first ten paintings' alpha: a rounded rectangle 5 px in, radius 15, blurred by 5."""
    w, h = PAINTING
    mask = Image.new("L", PAINTING, 0)
    ImageDraw.Draw(mask).rounded_rectangle((5, 5, w - 6, h - 6), radius=15, fill=255)
    return mask.filter(ImageFilter.GaussianBlur(5))


def box(cx, cy, w, h, W, H):
    w, h = min(w, W), min(h, H)
    x0 = min(max(cx - w / 2, 0), W - w)
    y0 = min(max(cy - h / 2, 0), H - h)
    return (round(x0), round(y0), round(x0 + w), round(y0 + h))


def cut(spell):
    spec = SHOTS[spell]
    shot = Image.open(SHOTS_DIR / f"{spell}.jpg").convert("RGB")
    before = Image.open(SHOTS_DIR / f"{spell}_before.jpg").convert("RGB")
    W, H = shot.size
    a = np.asarray(shot, dtype=np.float32)
    diff = np.abs(a - np.asarray(before, dtype=np.float32)).mean(axis=2)
    soft = np.asarray(Image.fromarray(np.clip(diff, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(26)), dtype=np.float32)
    glow = np.clip(soft / max(soft.max() * 0.22, 12.0), 0, 1)[..., None]  # 1 where the effect is, 0 away from it

    def graded(dim, colour):
        im = Image.fromarray(np.clip(a * (dim + (1 - dim) * glow), 0, 255).astype(np.uint8))
        return ImageEnhance.Color(im).enhance(colour)

    cx, cy, width = spec["paint"]
    width = min(width, W, H * 16 / 9)
    master = graded(0.78, 1.08).crop(box(cx, cy, width, width * 9 / 16, W, H))
    painting = master.resize(PAINTING, Image.LANCZOS).convert("RGBA")
    painting.putalpha(edge_alpha())
    cx, cy, side = spec["icon"]
    icon = graded(0.6, 1.15).crop(box(cx, cy, side, side, W, H)).resize((ICON, ICON), Image.LANCZOS)
    low = spell.lower()
    for sub in ("masters", "paintings", "icons"):
        (READY / sub).mkdir(parents=True, exist_ok=True)
    master.save(READY / "masters" / f"{spell}.png")
    painting.save(READY / "paintings" / f"spell_{low}.png")
    icon.save(READY / "icons" / f"icon_{low}.png")
    shutil.copyfile(READY / "paintings" / f"spell_{low}.png", OUT / f"spell_{low}.png")
    shutil.copyfile(READY / "icons" / f"icon_{low}.png", OUT / f"icon_{low}.png")
    print(spell, shot.size, "->", master.size, painting.size, painting.mode, icon.size, icon.mode, flush=True)
    return painting, icon


def review():
    """Two columns: each painting on the market's dark ground, its icon as uploaded, and the icon at hotbar size."""
    show_h = ICON
    show_w = round(PAINTING[0] * show_h / PAINTING[1])
    gap, pad, label_h = 14, 22, 40
    cell_w = show_w + gap + ICON + gap + SMALL
    cols = 2
    spells = [s for s in SHOTS if (READY / "paintings" / f"spell_{s.lower()}.png").exists()]
    rows = (len(spells) + cols - 1) // cols
    sheet = Image.new("RGB", (pad + cols * (cell_w + pad * 2) - pad, pad + rows * (show_h + label_h + 10)), (22, 22, 30))
    draw = ImageDraw.Draw(sheet)
    try:
        font = ImageFont.truetype("arial.ttf", 22)
    except OSError:
        font = ImageFont.load_default()
    for i, spell in enumerate(spells):
        low = spell.lower()
        x = pad + (i % cols) * (cell_w + pad * 2)
        y = pad + (i // cols) * (show_h + label_h + 10)
        painting = Image.open(READY / "paintings" / f"spell_{low}.png").convert("RGBA").resize((show_w, show_h), Image.LANCZOS)
        icon = Image.open(READY / "icons" / f"icon_{low}.png").convert("RGB")
        sheet.paste(painting, (x, y), painting)
        sheet.paste(icon, (x + show_w + gap, y))
        sheet.paste(icon.resize((SMALL, SMALL), Image.LANCZOS), (x + show_w + gap + ICON + gap, y + (ICON - SMALL) // 2))
        draw.text((x, y + show_h + 4), spell, font=font, fill=(236, 236, 242))
    path = READY / "review_shots.jpg"
    sheet.save(path, quality=92)
    print(path, sheet.size)


if __name__ == "__main__":
    names = sys.argv[1:] or list(SHOTS)
    unknown = [n for n in names if n not in SHOTS]
    if unknown:
        raise SystemExit(f"no shot listed for: {unknown}")
    manifest_path = OUT / "manifest.json"
    manifest = json.loads(manifest_path.read_text())
    for name in names:
        painting, icon = cut(name)
        manifest[f"spell_{name.lower()}"] = {"w": painting.width, "h": painting.height}
        manifest[f"icon_{name.lower()}"] = {"w": icon.width, "h": icon.height}
    manifest_path.write_text(json.dumps(manifest, indent=1))  # as the other tools write it
    print(len(manifest), "names in", manifest_path)
    review()
