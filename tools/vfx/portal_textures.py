"""Portal effect textures (wiki/entities/mission-gate.md): a soft glow, a three-armed spiral and a soft ring.

    cd assets/vfx                                     (git-ignored working folder)
    python ../../tools/vfx/portal_textures.py         -> out/portal_glow.png, out/portal_spiral.png, out/portal_ring.png

All three are white on transparent (straight alpha), so the client tints them with ParticleEmitter.Color: the gate's
violet and pink. Upload out/ through the Studio MCP upload_image tool (serve it with python -m http.server) and put
the ids in PortalEffects.luau.
"""
from pathlib import Path

import numpy as np
from PIL import Image

SIZE = 512
SS = 2  # drawn at twice the size, then reduced, for clean edges


def field():
    n = SIZE * SS
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    x = (x + 0.5) / n * 2 - 1
    y = (y + 0.5) / n * 2 - 1
    return np.hypot(x, y), np.arctan2(y, x)


def save(alpha, name):
    a = np.clip(alpha, 0, 1)
    img = Image.fromarray((a * 255).astype(np.uint8), "L").resize((SIZE, SIZE), Image.LANCZOS)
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


if __name__ == "__main__":
    glow()
    spiral()
    ring()
