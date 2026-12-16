"""The enchant auras' images (wiki/concepts/gear-and-enchanting.md), since 2026-12-16, at the owner's word: auras
that "feel smooth and clean ... premium and polished" and stretch along the whole item. All white on transparent,
tinted in the game by each item's own colour (EnchantAura.luau), and soft at every edge, so nothing in them flickers.

    cd assets/vfx                                       (git-ignored working folder)
    python -I ../../tools/vfx/enchant_textures.py       -> out/enchant/*.png, sheet.jpg, flame.gif

soft    256 x 256  a round glow with no hard middle: the sheath of light that hugs an item, many overlapping
flame   1024 x 1024  a 4 x 4 flipbook of one calm flame tongue over its life (a OneShot emitter plays it once per
                     particle): it grows from a bud, licks upward swaying gently, then lifts off, thins and fades
ribbon  64 x 512   a soft band with a bright thread, for the curved Beams that spiral round an item: a Beam runs an
                   image's height along itself and its width across, so the band runs down the image
streak  256 x 256  a thin soft upright streak, fading at both ends, in a square (particles are square; Squash
                   stretches it taller): the light rising from an Ascended (+20) item
The four-pointed flare and the small mote are the mythic spells' (tools/vfx/mythic_textures.py, MythicAssets.luau).
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

OUT = Path("out/enchant")
RNG = np.random.default_rng(1216)


def save(name, alpha):
    alpha = np.clip(alpha, 0, 1)
    rgba = np.zeros(alpha.shape + (4,), dtype=np.uint8)
    rgba[..., :3] = 255
    rgba[..., 3] = np.round(alpha * 255).astype(np.uint8)
    Image.fromarray(rgba, "RGBA").save(OUT / f"{name}.png")
    return alpha


def smoothstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def smooth_noise(shape, sigma, seed):
    """Low-frequency noise in 0..1, tiling-free but smooth: blurred white noise, normalised."""
    rng = np.random.default_rng(seed)
    n = gaussian_filter(rng.random(shape), sigma, mode="wrap")
    return (n - n.min()) / (n.max() - n.min() + 1e-9)


def soft(n=256):
    yy, xx = np.mgrid[0:n, 0:n]
    r = np.hypot(xx - n / 2 + 0.5, yy - n / 2 + 0.5) / (n / 2)
    a = np.exp(-(r ** 2) / (2 * 0.3 ** 2)) * (1 - smoothstep(0.82, 1.0, r))
    return save("soft", a / a.max())


def flame_frame(p, n, noise_a, noise_b):
    """One frame of the flame's life, p in 0..1. x across (-1..1), y up (0 at the bottom, 1 at the top)."""
    yy, xx = np.mgrid[0:n, 0:n]
    x = (xx - n / 2 + 0.5) / (n / 2)
    y = 1 - (yy + 0.5) / n
    base = 0.07 + 0.40 * smoothstep(0.42, 1.0, p)          # the root lifts as the flame leaves
    tip = 0.34 + 0.56 * smoothstep(0.0, 0.42, p) + 0.04 * p  # it grows up to near the top
    span = max(tip - base, 1e-3)
    s = np.clip((y - base) / span, 0, 1)                    # 0 at the root, 1 at the tip
    w0 = 0.44 * (1 - 0.5 * smoothstep(0.5, 1.0, p))         # it thins as it goes
    hw = w0 * (s ** 0.45) * ((1 - s) ** 0.95) / (0.32 ** 0.45 * 0.68 ** 0.95)
    hw = np.maximum(hw, 0.03)
    # a gentle sway, more towards the tip, flowing upward over the life; plus slow noise for an uneven edge
    i = int(p * (noise_a.shape[0] - 1))
    sway = 0.09 * np.sin(2 * math.pi * (1.0 * y - 0.8 * p) + 0.6) * (0.2 + y)
    wobble = (noise_a[i][(np.clip(y, 0, 0.999) * noise_a.shape[1]).astype(int)] - 0.5) * 0.10 * y
    d = np.abs(x - sway - wobble) / hw
    edge_noise = noise_b[(yy * noise_b.shape[0] // n + int(p * 40)) % noise_b.shape[0], xx * noise_b.shape[1] // n]
    d = d * (1 + 0.2 * (edge_noise - 0.5))
    inside = smoothstep(base - 0.03, base + 0.10, y) * (1 - smoothstep(tip - 0.22 * span, tip + 0.01, y))
    body = smoothstep(1.0, 0.4, d) * inside                 # the tip fades out instead of ending in a line
    core = np.exp(-(d / 0.4) ** 2) * ((1 - s) ** 0.7) * inside
    a = body * (0.55 + 0.45 * core)
    a = a + 0.38 * gaussian_filter(a, n * 0.05)             # a soft bloom that follows the flame's own shape
    life = smoothstep(0.0, 0.14, p) * (1 - smoothstep(0.68, 1.0, p)) ** 0.9
    return a * life


def flame(n=256, frames=16):
    noise_a = np.stack([smooth_noise((64,), 4, 100 + k)[None][0] for k in range(frames)])
    noise_a = gaussian_filter(noise_a, (1.2, 0))           # neighbouring frames alike: no flicker
    noise_b = smooth_noise((96, 96), 5, 7)
    sheet = np.zeros((n * 4, n * 4))
    cells = []
    for k in range(frames):
        a = flame_frame(k / (frames - 1), n, noise_a, noise_b)
        cells.append(a)
        r, c = divmod(k, 4)
        sheet[r * n:(r + 1) * n, c * n:(c + 1) * n] = a
    peak = max(cell.max() for cell in cells)
    save("flame", sheet / peak)
    return [cell / peak for cell in cells]


def ribbon(w=64, h=512):
    yy, xx = np.mgrid[0:h, 0:w]
    u = (xx + 0.5) / w - 0.5                                  # across the ribbon
    band = np.exp(-(u / 0.2) ** 2)
    thread = np.exp(-(u / 0.055) ** 2)
    streaks = smooth_noise((h, w), (18, 2), 21)               # long soft streaks along the length (down the image)
    a = (0.55 * band + 0.6 * thread) * (0.8 + 0.25 * streaks)
    a *= 1 - smoothstep(0.42, 0.5, np.abs(u))
    return save("ribbon", a / a.max())


def streak(n=256):
    yy, xx = np.mgrid[0:n, 0:n]
    x = (xx + 0.5) / n - 0.5
    y = (yy + 0.5) / n
    env = np.sin(math.pi * np.clip((y - 0.04) / 0.92, 0, 1)) ** 1.6
    a = (0.7 * np.exp(-(x / 0.06) ** 2) + 0.5 * np.exp(-(x / 0.018) ** 2)) * env
    return save("streak", a / a.max())


def preview(images, cells):
    """A contact sheet tinted violet on a dark plate, and the flame's life as a GIF."""
    tint = np.array([196, 140, 255], dtype=np.float32)
    tiles = []
    for name, a in images.items():
        a = np.asarray(Image.fromarray(np.uint8(np.clip(a, 0, 1) * 255)).resize((256, 256)), dtype=np.float32) / 255
        plate = np.zeros((256, 256, 3), dtype=np.float32) + np.array([22, 16, 34])
        tiles.append(np.clip(plate * (1 - a[..., None]) + tint * a[..., None] + 90 * (a[..., None] ** 3), 0, 255))
    Image.fromarray(np.uint8(np.concatenate(tiles, axis=1))).save(OUT / "sheet.jpg", quality=92)
    frames = []
    for a in cells:
        plate = np.zeros(a.shape + (3,), dtype=np.float32) + np.array([22, 16, 34])
        frames.append(Image.fromarray(np.uint8(np.clip(plate * (1 - a[..., None]) + tint * a[..., None] + 90 * (a[..., None] ** 3), 0, 255))))
    frames[0].save(OUT / "flame.gif", save_all=True, append_images=frames[1:], duration=70, loop=0)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    s = soft()
    cells = flame()
    r = ribbon()
    t = streak()
    preview({"soft": s, "flame": np.asarray(Image.open(OUT / "flame.png"))[..., 3] / 255, "ribbon": r, "streak": t}, cells)
    print("wrote", OUT.resolve())
