"""Portal effect textures (wiki/entities/mission-gate.md): a soft glow, a three-armed spiral and a soft ring (2026-12-08),
and since 2026-12-11 the black hole: galaxy arms, an accretion ring, a photon ring and a dark core.

    cd assets/vfx                                     (git-ignored working folder)
    python ../../tools/vfx/portal_textures.py         -> out/portal_glow.png, out/portal_spiral.png, out/portal_ring.png,
                                                         out/portal_galaxy.png, out/portal_accretion.png,
                                                         out/portal_photon.png, out/portal_core.png, out/portal_preview.jpg

All three are white on transparent (straight alpha), so the client tints them with ParticleEmitter.Color: the gate's
violet and pink. Upload out/ through the Studio MCP upload_image tool (serve it with python -m http.server) and put
the ids in PortalEffects.luau.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

SIZE = 512
SS = 2  # drawn at twice the size, then reduced, for clean edges


def field(size=SIZE):
    n = size * SS
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    x = (x + 0.5) / n * 2 - 1
    y = (y + 0.5) / n * 2 - 1
    return np.hypot(x, y), np.arctan2(y, x)


def save(alpha, name, size=SIZE):
    a = np.clip(alpha, 0, 1)
    img = Image.fromarray((a * 255).astype(np.uint8), "L").resize((size, size), Image.LANCZOS)
    out = Image.merge("RGBA", (Image.new("L", img.size, 255),) * 3 + (img,))
    path = Path("out") / name
    path.parent.mkdir(exist_ok=True)
    out.save(path)
    print("wrote", path)


def glow():
    r, _ = field()
    a = np.exp(-(r / 0.42) ** 2 * 2.2) * np.clip((1 - r) / 0.15, 0, 1)  # soft falloff, nothing at the edge
    save(a, "portal_glow.png")


def spiral():
    r, t = field()
    arms, twist = 3, 1.15  # three arms, each winding about a third of a turn from the core to the rim
    phase = arms * t / (2 * np.pi) + twist * np.log(np.maximum(r, 1e-3))
    band = (0.5 + 0.5 * np.cos(2 * np.pi * phase)) ** 3  # thin bright arms with soft gaps
    envelope = np.clip(r / 0.12, 0, 1) * np.clip((0.98 - r) / 0.35, 0, 1) ** 1.5
    core = np.exp(-(r / 0.16) ** 2)
    save(band * envelope * 0.9 + core * 0.8, "portal_spiral.png")


def ring():
    r, _ = field()
    a = np.exp(-((r - 0.78) / 0.07) ** 2) + 0.35 * np.exp(-((r - 0.78) / 0.2) ** 2)
    save(a * np.clip((0.99 - r) / 0.05, 0, 1), "portal_ring.png")


BIG = 1024  # the black hole's layers fill the whole opening, so they get the largest texture Roblox takes


def noise(n, cells, seed):
    """Smooth value noise in 0..1: random cells, upsampled bicubically."""
    rng = np.random.default_rng(seed)
    small = Image.fromarray((rng.random((cells, cells)) * 255).astype(np.uint8))
    return np.asarray(small.resize((n, n), Image.BICUBIC)).astype(np.float32) / 255


def smooth(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def galaxy():
    """Two dusty spiral arms winding into a dark middle, strewn with stars: turned slowly in the portal's plane."""
    r, t = field(BIG)
    n = r.shape[0]
    arms, twist = 2, 1.1  # each arm winds about a half turn from the hole to the rim
    phase = arms * t / (2 * np.pi) + twist * np.log(np.maximum(r, 1e-3))
    band = (0.5 + 0.5 * np.cos(2 * np.pi * phase)) ** 2.2
    dust = 0.55 + 0.45 * (0.6 * noise(n, 48, 1) + 0.4 * noise(n, 140, 2))
    envelope = smooth(0.3, 0.4, r) * (1 - smooth(0.55, 0.99, r)) * (1.25 - 0.5 * r)
    rng = np.random.default_rng(5)
    stars = np.zeros((n, n), np.float32)
    for _ in range(900):
        x, y = rng.integers(0, n, 2)
        rr = np.hypot(x / n * 2 - 1, y / n * 2 - 1)
        if 0.34 < rr < 0.97:
            s = int(rng.integers(2, 6))
            stars[max(0, y - s):y + s, max(0, x - s):x + s] = rng.uniform(0.5, 1.0)
    stars = np.asarray(Image.fromarray((stars * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2))).astype(np.float32) / 255
    a = band * dust * envelope * 0.95 + stars * (0.35 + 0.65 * band) * smooth(0.34, 0.4, r)
    save(a, "portal_galaxy.png", BIG)


def accretion():
    """The bright disc of matter round the hole: hottest at its inner edge, streaked along the way it turns."""
    r, t = field(BIG)
    n = r.shape[0]
    # streaks: noise stretched round the circle (sampled in polar coordinates)
    polar = noise(512, 24, 3) * 0.6 + noise(512, 90, 4) * 0.4
    ti = ((t / (2 * np.pi) + 0.5) * 511).astype(int) % 512
    ri = np.clip(r * 511, 0, 511).astype(int)
    streak = polar[(ri * 8) % 512, ti]  # changes fast across the radius, slowly round it
    profile = np.exp(-((r - 0.335) / 0.012) ** 2) + 0.75 * np.exp(-np.maximum(r - 0.335, 0) / 0.09) * smooth(0.32, 0.335, r)
    a = profile * (0.45 + 0.55 * streak) * (1 - smooth(0.7, 0.85, r))
    save(a, "portal_accretion.png", BIG)


def photon():
    """The thin, sharp ring of light just outside the hole."""
    r, _ = field(BIG)
    save(np.exp(-((r - 0.315) / 0.006) ** 2) + 0.3 * np.exp(-((r - 0.315) / 0.025) ** 2), "portal_photon.png", BIG)


def core():
    """The hole itself: solid to 0.29, gone by 0.33, tinted near black in the game."""
    r, _ = field(BIG)
    save(1 - smooth(0.27, 0.33, r), "portal_core.png", BIG)


def preview():
    """The four layers as the client stacks them, on the gate's violet, to judge the look."""
    layers = [("portal_galaxy.png", (210, 120, 255)), ("portal_accretion.png", (255, 200, 240)),
              ("portal_core.png", (8, 2, 16)), ("portal_photon.png", (255, 240, 255))]
    bg = Image.new("RGBA", (BIG, BIG), (60, 14, 96, 255))
    for name, col in layers:
        a = Image.open(Path("out") / name).getchannel("A")
        tile = Image.new("RGBA", (BIG, BIG), col + (255,))
        tile.putalpha(a)
        bg.alpha_composite(tile)
    bg.convert("RGB").resize((512, 512), Image.LANCZOS).save(Path("out") / "portal_preview.jpg", quality=90)
    print("wrote out/portal_preview.jpg")


if __name__ == "__main__":
    glow()
    spiral()
    ring()
    galaxy()
    accretion()
    photon()
    core()
    preview()
