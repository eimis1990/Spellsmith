"""The textures of the mythic spells' big effects (wiki/entities/mythic-effects.md), drawn with numpy and Pillow.

    cd assets/vfx                                   (git-ignored working folder)
    python -I ../../tools/vfx/mythic_textures.py    -> out/mythic/<name>.png and out/mythic/sheet.jpg (a contact sheet)

Every image is white on transparent (straight alpha), tinted in the game (a Beam's Color, an ImageLabel's ImageColor3).
Two kinds:

  flow_*    for Beams (and fissure, a crack along one). They are drawn here 512 x 256 with the flow running left to
            right, tile along it, so they can scroll (Beam.TextureSpeed), and fade to nothing at the top and bottom,
            so a beam has soft sides. They are saved turned a quarter clockwise, 256 x 512: a Beam draws an image
            with its top at Attachment0 and its bottom at Attachment1, so the image's height runs along the beam and
            its width across it (seen in Studio on 2026-12-14; the first uploads had the flow along the image's
            width and drew sideways). A wall is a row of upright beams, a pillar one beam facing the camera, a cone a
            beam that widens.
  the rest  512 x 512, for images on the ground (a SurfaceGui on a thin part) or facing the camera (a BillboardGui).

Seeds are fixed: the same images every run. tools/vfx/upload_mythic.py uploads them.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path("out/mythic")
W, H = 512, 256
S = 512


def save(name, alpha, rgb=None):
    """alpha: float array 0..1 (H x W). White with that alpha, or rgb (H x W x 3, 0..1)."""
    a = np.clip(alpha, 0, 1)
    out = np.zeros((*a.shape, 4), dtype=np.uint8)
    out[..., :3] = 255 if rgb is None else np.clip(rgb, 0, 1) * 255
    out[..., 3] = (a * 255 + 0.5).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(OUT / f"{name}.png")
    return name


def save_flow(name, alpha):
    """A flow image, drawn with the flow from left to right, saved with it running from top to bottom: as a Beam
    draws it from Attachment0 to Attachment1."""
    return save(name, np.rot90(alpha, k=-1))


def noise(rng, gw, gh, w=W, h=H, tile_u=True):
    """Smooth value noise, w x h, from a gw x gh grid; tiles along U when tile_u."""
    grid = rng.random((gh, gw)).astype(np.float32)
    if tile_u:
        grid = np.concatenate([grid, grid, grid], axis=1)
        img = Image.fromarray((grid * 255).astype(np.uint8), "L").resize((w * 3, h), Image.BICUBIC)
        return np.asarray(img, dtype=np.float32)[:, w:w * 2] / 255
    img = Image.fromarray((grid * 255).astype(np.uint8), "L").resize((w, h), Image.BICUBIC)
    return np.asarray(img, dtype=np.float32) / 255


def fbm(rng, gw, gh, octaves=4, w=W, h=H, tile_u=True):
    total, amp, norm = np.zeros((h, w), dtype=np.float32), 1.0, 0.0
    for _ in range(octaves):
        total += noise(rng, gw, gh, w, h, tile_u) * amp
        norm += amp
        amp *= 0.5
        gw, gh = gw * 2, gh * 2
    return total / norm


def sides(power=1.0, h=H, w=W):
    """1 along the middle of a flow image, 0 at its top and bottom."""
    v = (np.arange(h, dtype=np.float32) + 0.5) / h
    return np.repeat((np.sin(np.pi * v) ** power)[:, None], w, axis=1)


def wrap_blur(a, radius):
    """Gaussian blur that wraps along U, so a flow image still tiles."""
    img = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), "L")
    wide = Image.new("L", (img.width * 3, img.height))
    for i in range(3):
        wide.paste(img, (img.width * i, 0))
    wide = wide.filter(ImageFilter.GaussianBlur(radius))
    return np.asarray(wide.crop((img.width, 0, img.width * 2, img.height)), dtype=np.float32) / 255


# ------------------------------------------------------------------ flows (for Beams)

def flow_soft():
    """Soft streaks of energy: the body of any beam or wall."""
    rng = np.random.default_rng(11)
    n = fbm(rng, 3, 14, 4)
    streaks = np.clip((n - 0.38) * 2.6, 0, 1) ** 1.3
    fine = np.clip((fbm(rng, 5, 40, 3) - 0.45) * 3.2, 0, 1)
    return save_flow("flow_soft", (0.25 + 0.75 * streaks + 0.35 * fine) * sides(1.1))


def flow_fire():
    """Flames: licks along the flow with a hot middle, ragged towards the sides."""
    rng = np.random.default_rng(12)
    n = fbm(rng, 4, 9, 5)
    warp = fbm(rng, 3, 5, 3)
    v = (np.arange(H, dtype=np.float32)[:, None] + 0.5) / H
    middle = 1 - np.abs(v - 0.5) * 2  # 1 in the middle, 0 at the sides
    ragged = np.clip(middle * 1.55 + (n - 0.5) * 1.5 + (warp - 0.5) * 0.7 - 0.28, 0, 1)
    licks = np.clip((fbm(rng, 6, 22, 3) - 0.4) * 3, 0, 1) * middle
    return save_flow("flow_fire", np.clip(ragged ** 1.4 + 0.5 * licks, 0, 1))


def flow_water():
    """Rushing water: long streaks of foam and scattered foam flecks."""
    rng = np.random.default_rng(13)
    streaks = np.clip((fbm(rng, 2, 18, 4) - 0.42) * 3.0, 0, 1)
    flecks = np.zeros((H, W), dtype=np.float32)
    for _ in range(170):
        x, y, r = rng.integers(0, W), rng.integers(22, H - 22), rng.uniform(1.5, 5)
        yy, xx = np.ogrid[:H, :W]
        dx = np.minimum(np.abs(xx - x), W - np.abs(xx - x))  # wraps along U
        flecks = np.maximum(flecks, np.clip(1 - ((dx / (r * 2.2)) ** 2 + ((yy - y) / r) ** 2), 0, 1))
    body = 0.34 + 0.4 * fbm(rng, 3, 6, 3)
    return save_flow("flow_water", np.clip(body + 0.7 * streaks + 0.8 * flecks, 0, 1) * sides(0.7))


def flow_light():
    """Shafts of light: thin bright lines along the flow in a soft glow."""
    rng = np.random.default_rng(14)
    a = np.zeros((H, W), dtype=np.float32)
    v = np.arange(H, dtype=np.float32)[:, None]
    u = np.arange(W, dtype=np.float32)[None, :]
    for _ in range(16):
        y, width, bright = rng.uniform(26, H - 26), rng.uniform(1.2, 5.5), rng.uniform(0.35, 1)
        phase, k = rng.uniform(0, 2 * math.pi), rng.integers(1, 4)
        along = 0.6 + 0.4 * np.sin(u / W * 2 * math.pi * k + phase)  # whole periods: tiles
        a += np.exp(-((v - y) / width) ** 2) * along * bright
    glow = sides(1.6) * 0.45
    return save_flow("flow_light", np.clip(a * 0.8 + glow, 0, 1) * sides(0.6))


def flow_wind():
    """Wind: sparse thin speed lines."""
    rng = np.random.default_rng(15)
    img = Image.new("L", (W * 3, H), 0)
    d = ImageDraw.Draw(img)
    for _ in range(46):
        x, y = rng.integers(0, W), rng.integers(20, H - 20)
        length, width = rng.integers(60, 260), int(rng.integers(1, 4))
        shade = int(rng.integers(120, 255))
        for k in range(3):
            d.line([(x + W * k, y), (x + W * k + length, y + rng.integers(-3, 4))], fill=shade, width=width)
            d.line([(x + W * k - W, y), (x + W * k - W + length, y)], fill=shade, width=width)
    a = np.asarray(img.filter(ImageFilter.GaussianBlur(1.3)).crop((W, 0, W * 2, H)), dtype=np.float32) / 255
    haze = (fbm(rng, 2, 10, 3) - 0.3) * 0.3
    return save_flow("flow_wind", np.clip(a * 1.3 + haze, 0, 1) * sides(0.8))


def flow_bolt():
    """Lightning: a jagged bolt along the flow with two forks and a halo. It starts and ends at the same height."""
    rng = np.random.default_rng(16)
    big = 3
    img = Image.new("L", (W * big, H * big), 0)
    d = ImageDraw.Draw(img)

    def jag(x0, y0, x1, y1, n, sway, width):
        pts = [(x0, y0)]
        for i in range(1, n):
            t = i / n
            pts.append((x0 + (x1 - x0) * t, y0 + (y1 - y0) * t + rng.uniform(-sway, sway)))
        pts.append((x1, y1))
        d.line([(x * big, y * big) for x, y in pts], fill=255, width=width * big, joint="curve")
        return pts

    main = jag(0, H / 2, W, H / 2, 15, 30, 5)
    for start in (3, 9):
        x, y = main[start]
        jag(x, y, x + rng.uniform(90, 160), y + rng.choice([-1, 1]) * rng.uniform(40, 70), 5, 10, 2)
    core = np.asarray(img.resize((W, H), Image.LANCZOS), dtype=np.float32) / 255
    halo = wrap_blur(core, 9) * 1.6 + wrap_blur(core, 26) * 1.2
    return save_flow("flow_bolt", np.clip(core + halo * 0.75, 0, 1) * sides(0.5))


def flow_dark():
    """Smoke: thick churning cloud, for dark beams and walls drawn unlit."""
    rng = np.random.default_rng(17)
    n = fbm(rng, 4, 6, 5)
    a = np.clip((n - 0.3) * 2.1, 0, 1)
    return save_flow("flow_dark", a * sides(0.9))


def fissure():
    """A crack along the flow: a jagged line with thin side cracks, for a split in the ground."""
    rng = np.random.default_rng(18)
    big = 3
    img = Image.new("L", (W * big, H * big), 0)
    d = ImageDraw.Draw(img)
    pts = [(0.0, H / 2)]
    for i in range(1, 22):
        pts.append((W * i / 22, H / 2 + rng.uniform(-26, 26)))
    pts.append((float(W), H / 2))
    for i in range(len(pts) - 1):
        width = int(rng.integers(7, 15))
        d.line([(pts[i][0] * big, pts[i][1] * big), (pts[i + 1][0] * big, pts[i + 1][1] * big)], fill=255, width=width * big)
    for i in range(2, 21, 2):
        x, y = pts[i]
        side = rng.choice([-1, 1])
        d.line([(x * big, y * big), ((x + rng.uniform(-30, 30)) * big, (y + side * rng.uniform(34, 80)) * big)], fill=220, width=3 * big)
    core = np.asarray(img.resize((W, H), Image.LANCZOS), dtype=np.float32) / 255
    return save_flow("fissure", np.clip(core + wrap_blur(core, 7) * 0.9, 0, 1) * sides(0.35))


def flow_briar():
    """Briars: two vines winding round each other along the flow, with thorns. It has no glow: it is drawn unlit."""
    rng = np.random.default_rng(19)
    big = 3
    img = Image.new("L", (W * big, H * big), 0)
    d = ImageDraw.Draw(img)
    turn = 2 * math.pi / W
    for phase, sway, thick in ((0.0, 44, 15), (math.pi, 38, 11)):
        pts = [(x, H / 2 + sway * math.sin(x * turn * 2 + phase) + 8 * math.sin(x * turn * 5 + phase * 1.7)) for x in range(0, W + 1, 4)]
        d.line([(x * big, y * big) for x, y in pts], fill=255, width=thick * big, joint="curve")  # whole periods: tiles
        for n, i in enumerate(range(6, len(pts) - 6, 9)):  # a thorn every 36 px, on alternate sides, leaning along the vine
            (x, y), (x2, y2) = pts[i], pts[i + 1]
            tx, ty = x2 - x, y2 - y
            norm = math.hypot(tx, ty) or 1
            tx, ty = tx / norm, ty / norm
            side = 1 if n % 2 == 0 else -1
            reach = rng.uniform(17, 30)
            tip = (x - ty * side * reach + tx * 9, y + tx * side * reach + ty * 9)
            d.polygon([((x - tx * 6) * big, (y - ty * 6) * big), ((x + tx * 6) * big, (y + ty * 6) * big),
                       (tip[0] * big, tip[1] * big)], fill=255)
    core = np.asarray(img.resize((W, H), Image.LANCZOS), dtype=np.float32) / 255
    return save_flow("flow_briar", core)


# ------------------------------------------------------------------ rounds (ground and camera-facing images)

def polar(size=S):
    c = (size - 1) / 2
    y, x = np.mgrid[:size, :size].astype(np.float32)
    dx, dy = (x - c) / c, (y - c) / c
    return np.hypot(dx, dy), np.arctan2(dy, dx), dx, dy


def glow():
    r, _, _, _ = polar()
    return save("glow", np.clip(np.exp(-(r * 2.6) ** 2) + 0.5 * np.exp(-(r * 1.25) ** 2) * (1 - r), 0, 1) * (r < 1))


def flare():
    """A four-pointed star of light with a soft heart."""
    r, _, dx, dy = polar()
    arm = lambda a, b: np.exp(-np.abs(a) * 3.2) * np.exp(-(b * 30) ** 2)
    star = np.maximum(arm(dx, dy), arm(dy, dx))
    small = lambda a, b: np.exp(-np.abs(a) * 7) * np.exp(-(b * 26) ** 2)
    d1, d2 = (dx + dy) / math.sqrt(2), (dx - dy) / math.sqrt(2)
    star = np.maximum(star, 0.6 * np.maximum(small(d1, d2), small(d2, d1)))
    heart = np.exp(-(r * 5) ** 2) + 0.4 * np.exp(-(r * 2.2) ** 2)
    return save("flare", np.clip(star * 1.2 + heart, 0, 1) * np.clip((1 - r) * 4, 0, 1))


def rays():
    """Rays bursting from a point: long and short, uneven, fading outward."""
    rng = np.random.default_rng(21)
    r, theta, _, _ = polar()
    a = np.zeros_like(r)
    for _ in range(54):
        angle, width = rng.uniform(-math.pi, math.pi), rng.uniform(0.012, 0.05)
        reach, bright = rng.uniform(0.45, 1.0), rng.uniform(0.4, 1)
        diff = np.abs((theta - angle + math.pi) % (2 * math.pi) - math.pi)
        a = np.maximum(a, np.exp(-(diff / width) ** 2) * np.clip(1 - r / reach, 0, 1) ** 0.7 * bright)
    return save("rays", np.clip(a + np.exp(-(r * 4.5) ** 2), 0, 1) * (r < 1))


def ring_sharp():
    r, _, _, _ = polar()
    line = np.exp(-((r - 0.9) / 0.014) ** 2)
    wake = np.exp(-((r - 0.86) / 0.07) ** 2) * 0.35 * (r < 0.9)
    return save("ring_sharp", np.clip(line + wake, 0, 1))


def ring_soft():
    """A thick shock ring: bright at its leading edge, a turbulent wake behind it."""
    rng = np.random.default_rng(22)
    r, theta, _, _ = polar()
    turb = fbm(rng, 10, 10, 4, S, S, tile_u=False)
    edge = np.exp(-((r - 0.86) / 0.045) ** 2)
    wake = np.clip((r - 0.45) / 0.41, 0, 1) ** 2.2 * (r < 0.86) * (0.35 + 0.65 * turb)
    return save("ring_soft", np.clip(edge + wake * 0.7, 0, 1))


def swirl():
    """Spiral arms closing on a middle: a black hole's disc, a storm seen from above."""
    rng = np.random.default_rng(23)
    r, theta, _, _ = polar()
    arms = 0.5 + 0.5 * np.cos(3 * theta + 7.5 * np.log(np.maximum(r, 0.02)))
    thin = 0.5 + 0.5 * np.cos(7 * theta + 13 * np.log(np.maximum(r, 0.02)) + 1.3)
    turb = fbm(rng, 8, 8, 4, S, S, tile_u=False)
    env = np.clip(1 - r, 0, 1) ** 0.6 * np.clip(r / 0.12, 0, 1)
    return save("swirl", np.clip((arms ** 2.4 * 0.95 + thin ** 4 * 0.5) * (0.6 + 0.4 * turb) * env * 1.3, 0, 1))


def burst():
    """A spiky star of an explosion, flat like a drawn impact: sharp points of uneven length."""
    rng = np.random.default_rng(24)
    big = 2
    img = Image.new("L", (S * big, S * big), 0)
    d = ImageDraw.Draw(img)
    c = S * big / 2
    n = 20
    pts = []
    for i in range(n * 2):
        angle = i / (n * 2) * 2 * math.pi + rng.uniform(-0.05, 0.05)
        radius = (rng.uniform(0.62, 0.98) if i % 2 == 0 else rng.uniform(0.24, 0.36)) * c
        pts.append((c + math.cos(angle) * radius, c + math.sin(angle) * radius))
    d.polygon(pts, fill=255)
    a = np.asarray(img.resize((S, S), Image.LANCZOS), dtype=np.float32) / 255
    r, _, _, _ = polar()
    return save("burst", a * (0.72 + 0.28 * np.clip(r / 0.5, 0, 1)))


def slash():
    """A crescent stroke: thick in the middle, tapering to points, soft on its inner side."""
    r, theta, dx, dy = polar()
    outer = 0.92
    width = 0.2 * np.clip(np.cos(theta * 0.78), 0, 1) ** 1.5  # widest at theta 0, gone by +-115 degrees
    inside = (r <= outer) & (r >= outer - width) & (np.abs(theta) < 2.0)
    depth = np.where(width > 1e-4, (outer - r) / np.maximum(width, 1e-4), 1)
    a = inside * (1 - depth ** 1.6 * 0.75)
    img = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(1.2))
    return save("slash", np.asarray(img, dtype=np.float32) / 255)


def spark():
    """A small hard-edged mote with a glow, for thrown sparks and stars."""
    r, _, _, _ = polar(128)
    a = np.clip(np.exp(-(r * 3.4) ** 2) * 1.4, 0, 1)
    out = np.zeros((128, 128, 4), dtype=np.uint8)
    out[..., :3] = 255
    out[..., 3] = (a * 255).astype(np.uint8)
    Image.fromarray(out, "RGBA").save(OUT / "spark.png")
    return "spark"


def sheet(names):
    cell_w, cell_h = 268, 300
    cols = 5
    rows = math.ceil(len(names) / cols)
    board = Image.new("RGB", (cols * cell_w, rows * cell_h), (26, 22, 40))
    d = ImageDraw.Draw(board)
    for i, name in enumerate(names):
        img = Image.open(OUT / f"{name}.png").convert("RGBA")
        img.thumbnail((256, 256), Image.LANCZOS)
        x, y = (i % cols) * cell_w + 6, (i // cols) * cell_h + 6
        board.paste(img, (x + (256 - img.width) // 2, y + (256 - img.height) // 2), img)
        d.text((x + 4, y + 262), name, fill=(255, 236, 190))
    board.save(OUT / "sheet.jpg", quality=90)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    made = [f() for f in (flow_soft, flow_fire, flow_water, flow_light, flow_wind, flow_bolt, flow_dark, flow_briar, fissure,
                          glow, flare, rays, ring_sharp, ring_soft, swirl, burst, slash, spark)]
    sheet(made)
    print("wrote", len(made), "textures to", OUT.resolve())
