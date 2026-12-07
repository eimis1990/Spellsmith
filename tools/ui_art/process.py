"""Turns fal.ai sheets (art on flat #00FF00) into clean transparent PNGs for Roblox."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

OUT = Path("out")  # in the working folder, assets/ui/


def key_green(img, lo=12, hi=110):
    """Chroma-key a flat green background: alpha from greenness, then remove green spill."""
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    greenness = g - np.maximum(r, b)
    alpha = 1 - np.clip((greenness - lo) / (hi - lo), 0, 1)
    # unmix: a partly transparent pixel is alpha*foreground + (1-alpha)*pure green, so solve for the foreground
    a = np.maximum(alpha, 0.05)
    r2 = r / a
    g2 = (g - (1 - alpha) * 255) / a
    b2 = b / a
    # despill what is left: green never exceeds the larger of red and blue where the key touched the pixel
    g2 = np.where(greenness > 0, np.minimum(g2, np.maximum(r2, b2)), g)
    r2 = np.where(alpha < 1, r2, r)
    b2 = np.where(alpha < 1, b2, b)
    out = np.dstack([r2, g2, b2, alpha * 255]).clip(0, 255).astype(np.uint8)
    im = Image.fromarray(out, "RGBA")
    # drop isolated speckles
    al = im.getchannel("A").filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(3))
    im.putalpha(Image.fromarray(np.minimum(np.asarray(im.getchannel("A")), np.asarray(al))))
    return im


def trim(im, pad=0, thresh=8):
    al = np.asarray(im.getchannel("A"))
    ys, xs = np.where(al > thresh)
    if len(xs) == 0:
        return im
    box = (max(0, xs.min() - pad), max(0, ys.min() - pad), min(im.width, xs.max() + 1 + pad), min(im.height, ys.max() + 1 + pad))
    return im.crop(box)


def grid(im, rows, cols):
    w, h = im.width / cols, im.height / rows
    return [[trim(im.crop((int(c * w), int(r * h), int((c + 1) * w), int((r + 1) * h)))) for c in range(cols)] for r in range(rows)]


def components(im, min_area=4000, thresh=40):
    """Bounding boxes of the separate shapes on a keyed sheet, top to bottom, left to right."""
    from collections import deque
    al = np.asarray(im.getchannel("A")) > thresh
    small = al[::4, ::4]
    seen = np.zeros_like(small)
    boxes = []
    H, W = small.shape
    for y in range(H):
        for x in range(W):
            if small[y, x] and not seen[y, x]:
                q = deque([(y, x)])
                seen[y, x] = True
                x0 = x1 = x
                y0 = y1 = y
                n = 0
                while q:
                    cy, cx = q.popleft()
                    n += 1
                    x0, x1, y0, y1 = min(x0, cx), max(x1, cx), min(y0, cy), max(y1, cy)
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        ny, nx = cy + dy, cx + dx
                        if 0 <= ny < H and 0 <= nx < W and small[ny, nx] and not seen[ny, nx]:
                            seen[ny, nx] = True
                            q.append((ny, nx))
                if n * 16 >= min_area:
                    boxes.append((x0 * 4, y0 * 4, x1 * 4 + 4, y1 * 4 + 4))
    boxes.sort(key=lambda b: (round(b[1] / 80), b[0]))
    return boxes


def fit(im, size, pad_frac=0.06):
    """Centre an image in a transparent square of `size`, keeping aspect."""
    inner = int(size * (1 - 2 * pad_frac))
    scale = inner / max(im.width, im.height)
    im2 = im.resize((max(1, round(im.width * scale)), max(1, round(im.height * scale))), Image.LANCZOS)
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    canvas.alpha_composite(im2, ((size - im2.width) // 2, (size - im2.height) // 2))
    return canvas


def glow(im, radius_frac=0.05, strength=0.55, color=None):
    """Soft halo behind the art, in its own average colour (or `color`)."""
    al = np.asarray(im.getchannel("A")).astype(np.float32) / 255
    rgb = np.asarray(im.convert("RGB")).astype(np.float32)
    if color is None:
        w = al.sum() or 1
        color = tuple(int((rgb[..., i] * al).sum() / w) for i in range(3))
    blur = im.getchannel("A").filter(ImageFilter.GaussianBlur(im.width * radius_frac))
    halo = Image.new("RGBA", im.size, color + (0,))
    halo.putalpha(blur.point(lambda v: int(min(255, v * strength * 1.6))))
    halo.alpha_composite(im)
    return halo


def symmetric(im, axis="x"):
    """Mirror the left (or top) half onto the other half, for frames that must be symmetric."""
    a = np.asarray(im).copy()
    if axis in ("x", "xy"):
        w = a.shape[1]
        a[:, w - w // 2:] = a[:, : w // 2][:, ::-1]
    if axis in ("y", "xy"):
        h = a.shape[0]
        a[h - h // 2:] = a[: h // 2][::-1]
    return Image.fromarray(a, "RGBA")


def preview(paths, out, bg=(42, 29, 64), cell=160):
    """Contact sheet on the forge's dark purple, to judge the cut-outs."""
    ims = [Image.open(p).convert("RGBA") for p in paths]
    cols = 6
    rows = (len(ims) + cols - 1) // cols
    sheet = Image.new("RGBA", (cols * cell, rows * cell), bg + (255,))
    for i, im in enumerate(ims):
        im = fit(im, cell - 16, 0)
        sheet.alpha_composite(im, ((i % cols) * cell + 8, (i // cols) * cell + 8))
    sheet.save(out)
