"""Aim indicator textures (wiki/concepts/combat-and-controls.md): the magic ground circle and the crosshair.

    cd assets/vfx                                     (git-ignored working folder)
    python ../../tools/vfx/aim_textures.py generate   magic circle variants from fal.ai (needs FAL_KEY) -> circle_raw_<n>.png
    python ../../tools/vfx/aim_textures.py process 2  the chosen variant -> out/magic_circle.png; draws out/crosshair.png

Both outputs are white on transparent, so Roblox tints them (Decal.Color3, ImageLabel.ImageColor3): the circle takes
the element's colour, the crosshair turns red over an enemy. The crosshair keeps a dark outline so it reads on sky.
Upload out/ through the Studio MCP upload_image tool (serve it with python -m http.server) and put the ids in
AimIndicator.luau.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "ui_art"))

PROMPT = (
    "A single ornate magic summoning circle seen perfectly from above, centred, filling the square frame edge to edge: "
    "bright white line art on a pure black background. Two thin concentric outer rings with a band of mystical rune "
    "glyphs between them, a thicker inner ring, an eight-pointed star of interlocking straight lines in the middle, "
    "small circles at the star's points and a small circle at the centre. Flat 2D, radially symmetric, crisp lines of "
    "even width, no shading, no glow, no gradients, no colour, no text, no letters, nothing outside the circle."
)


def generate():
    from fal import download, run
    res = run("fal-ai/nano-banana-pro", {"prompt": PROMPT, "num_images": 3, "resolution": "1K", "aspect_ratio": "1:1", "output_format": "png"})
    for i, img in enumerate(res["images"], 1):
        print("wrote", download(img["url"], f"circle_raw_{i}.png"))


def circle(n, size=1024):
    im = Image.open(f"circle_raw_{n}.png").convert("L")
    a = np.asarray(im).astype(np.float32) / 255.0
    # crop to the circle: the bounding box of bright pixels, made square around its centre
    ys, xs = np.nonzero(a > 0.35)
    cx, cy = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2
    r = max(xs.max() - xs.min(), ys.max() - ys.min()) / 2 + 6
    im = im.crop((int(cx - r), int(cy - r), int(cx + r), int(cy + r))).resize((size, size), Image.LANCZOS)
    a = np.asarray(im).astype(np.float32) / 255.0
    a = np.clip((a - 0.12) / 0.7, 0, 1)  # black -> clear, lines -> solid
    yy, xx = np.mgrid[0:size, 0:size]
    a[np.hypot(xx - size / 2 + 0.5, yy - size / 2 + 0.5) > size / 2 - 1] = 0  # nothing outside the disc
    # thicken the lines (about 1.3% of the width), so they still read when the circle is small on screen
    alpha = Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(1.2))
    out = np.zeros((size, size, 4), np.uint8)
    out[..., :3] = 255
    out[..., 3] = np.asarray(alpha)
    Image.fromarray(out, "RGBA").save("out/magic_circle.png")
    # preview on grass, tinted per element, to judge it
    prev = Image.new("RGB", (size * 3 // 2, size // 2), (120, 180, 60))
    for k, col in enumerate([(255, 130, 40), (110, 200, 255), (175, 100, 255)]):
        tile = Image.fromarray(out, "RGBA").resize((size // 2, size // 2), Image.LANCZOS)
        tint = Image.new("RGBA", tile.size, col + (255,))
        tint.putalpha(tile.getchannel("A"))
        prev.paste(tint, (k * size // 2, 0), tint)
    prev.save("out/magic_circle_preview.jpg", quality=90)
    print("wrote out/magic_circle.png and out/magic_circle_preview.jpg")


def crosshair(size=128):
    s = 4  # supersample
    n = size * s
    white = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(white)
    c = n / 2
    ring_r, ring_w = n * 0.30, n * 0.045
    for k in range(4):  # a ring broken into four arcs
        a0 = k * 90 + 18
        d.arc((c - ring_r, c - ring_r, c + ring_r, c + ring_r), a0, a0 + 54, fill=255, width=int(ring_w))
    tick_w, t0, t1 = n * 0.05, n * 0.38, n * 0.47  # four ticks pointing in
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        x0, y0, x1, y1 = c + dx * t0, c + dy * t0, c + dx * t1, c + dy * t1
        d.line((x0, y0, x1, y1), fill=255, width=int(tick_w))
    dot = n * 0.045
    d.ellipse((c - dot, c - dot, c + dot, c + dot), fill=255)
    outline = white.filter(ImageFilter.MaxFilter(int(n * 0.035) | 1))
    rgba = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    dark = Image.new("RGBA", (n, n), (20, 12, 30, 200))
    rgba.paste(dark, (0, 0), outline)
    rgba.paste(Image.new("RGBA", (n, n), (255, 255, 255, 255)), (0, 0), white)
    rgba.resize((size, size), Image.LANCZOS).save("out/crosshair.png")
    print("wrote out/crosshair.png")


if __name__ == "__main__":
    Path("out").mkdir(exist_ok=True)
    if sys.argv[1] == "generate":
        generate()
    elif sys.argv[1] == "process":
        circle(int(sys.argv[2]))
        crosshair()
