"""Generate matching storybook-style engraved key slot silhouette and gleaming golden key icons.
Outputs 128x128 RGBA PNGs (4x supersampled from 512x512) into assets/ui/hud/out/ so both share
the exact same silhouette and the collected golden key snaps cleanly into the carved groove.
"""
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path("assets/ui/hud/out")
S = 512  # render size (4x supersample for 128x128 final)


def make_key_mask():
    """Draw an ornate diagonal (45 deg) fantasy skeleton key silhouette on a 512x512 horizontal canvas,
    then rotate 45 deg CCW so bow is bottom-left and teeth point upper-right.
    Returns (mask_img, gem_mask_img, ring_mask_img, bevel_img) in final 512x512 space.
    """
    # Draw horizontally first (center at y=256, bow on left x~145, teeth on right x~385)
    body = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(body)

    cy = 256
    # Ornate quatrefoil / gothic bow (handle) around x=142
    bx = 142
    # Outer diamond-lobed ornamental bow
    d.ellipse([bx - 68, cy - 68, bx + 68, cy + 68], fill=255)
    # Four decorative outer lobes (top, bottom, left, right)
    for ox, oy, r in [
        (bx - 56, cy, 24),
        (bx, cy - 56, 24),
        (bx, cy + 56, 24),
        (bx - 42, cy - 42, 18),
        (bx - 42, cy + 42, 18),
        (bx + 40, cy - 40, 18),
        (bx + 40, cy + 40, 18),
    ]:
        d.ellipse([ox - r, oy - r, ox + r, oy + r], fill=255)
    # Cut out four inner trefoil holes around the central gem setting
    for ox, oy, r in [
        (bx - 36, cy - 26, 13),
        (bx - 36, cy + 26, 13),
        (bx + 26, cy - 30, 11),
        (bx + 26, cy + 30, 11),
    ]:
        d.ellipse([ox - r, oy - r, ox + r, oy + r], fill=0)

    # Decorative collar rings where shaft meets bow
    d.rounded_rectangle([200, cy - 28, 224, cy + 28], radius=10, fill=255)
    d.rounded_rectangle([226, cy - 21, 242, cy + 21], radius=7, fill=255)

    # Main key shaft
    d.rounded_rectangle([210, cy - 14, 412, cy + 14], radius=10, fill=255)
    # Finial tip at right end
    d.ellipse([398, cy - 17, 430, cy + 17], fill=255)

    # Ornate key bit / teeth extending downward from right side of shaft
    # Main tooth block + stepped notches
    d.rounded_rectangle([326, cy + 8, 352, cy + 72], radius=6, fill=255)
    d.rounded_rectangle([358, cy + 8, 378, cy + 52], radius=5, fill=255)
    d.rounded_rectangle([382, cy + 8, 408, cy + 78], radius=6, fill=255)
    # Connecting crossbar between teeth
    d.rectangle([332, cy + 28, 402, cy + 44], fill=255)

    # Central diamond gem mask (at bow center)
    gem = Image.new("L", (S, S), 0)
    gd = ImageDraw.Draw(gem)
    gd.polygon([(bx, cy - 26), (bx + 22, cy), (bx, cy + 26), (bx - 22, cy)], fill=255)

    # Rotate 42 deg CCW (bow moves to bottom-left, bit points upper-right)
    body_r = body.rotate(42, resample=Image.Resampling.BICUBIC, center=(S / 2, S / 2))
    gem_r = gem.rotate(42, resample=Image.Resampling.BICUBIC, center=(S / 2, S / 2))
    # Re-threshold cleanly with soft antialiasing
    ba = np.clip((np.array(body_r, dtype=np.float32) - 110.0) * 4.0, 0, 255).astype(np.uint8)
    ga = np.clip((np.array(gem_r, dtype=np.float32) - 110.0) * 4.0, 0, 255).astype(np.uint8)
    # Center both masks identically on the 512x512 canvas so they sit dead-center in the square key slot
    ys, xs = np.where(ba > 32)
    cy_bb = (int(ys.min()) + int(ys.max())) // 2
    cx_bb = (int(xs.min()) + int(xs.max())) // 2
    dy = S // 2 - cy_bb
    dx = S // 2 - cx_bb
    ba = np.roll(np.roll(ba, dy, axis=0), dx, axis=1)
    ga = np.roll(np.roll(ga, dy, axis=0), dx, axis=1)
    return Image.fromarray(ba), Image.fromarray(ga)


def build_engraved(mask_img):
    """Create a deep carved/engraved slot silhouette (recessed dark bronze cavity + subtle bottom-right catch light)."""
    m = np.array(mask_img, dtype=np.float32) / 255.0
    # Offset masks for carved inner shadow (top-left dark) and lower-right bevel highlight
    shifted_br = np.roll(np.roll(m, 5, axis=0), 5, axis=1)
    shifted_tl = np.roll(np.roll(m, -4, axis=0), -4, axis=1)

    # Outer rim highlight just outside bottom-right edge of the carved groove
    rim = np.clip(shifted_br - m, 0.0, 1.0)
    # Inner dark cast shadow inside top-left edge of the groove
    inner_shadow = np.clip(m - shifted_br, 0.0, 1.0)
    # Subtle inner lower-right warm bounce
    inner_light = np.clip(m - shifted_tl, 0.0, 1.0)

    out = np.zeros((S, S, 4), dtype=np.float32)

    # Base recessed dark carved interior (deep warm umber-bronze)
    base_r, base_g, base_b = 26.0, 16.0, 11.0
    # Darker shadow inside top-left wall of carving
    r = base_r * (1.0 - 0.55 * inner_shadow) + 42.0 * inner_light
    g = base_g * (1.0 - 0.55 * inner_shadow) + 28.0 * inner_light
    b = base_b * (1.0 - 0.55 * inner_shadow) + 14.0 * inner_light

    # Combine carved cavity + warm antique gold outer catch-light rim
    alpha_cavity = m * 0.88
    alpha_rim = rim * 0.55
    total_a = np.clip(alpha_cavity + alpha_rim, 0.0, 1.0)

    rim_r, rim_g, rim_b = 212.0, 166.0, 96.0
    out[:, :, 0] = np.where(alpha_cavity > 0.05, r, rim_r)
    out[:, :, 1] = np.where(alpha_cavity > 0.05, g, rim_g)
    out[:, :, 2] = np.where(alpha_cavity > 0.05, b, rim_b)
    out[:, :, 3] = total_a * 255.0

    img = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))
    return img.resize((128, 128), Image.Resampling.LANCZOS)


def build_golden(mask_img, gem_img):
    """Create a gleaming illustrated fantasy Golden Key with metallic bevel, dark ink outline, and purple crystal gem."""
    m = np.array(mask_img, dtype=np.float32) / 255.0
    gmask = np.array(gem_img, dtype=np.float32) / 255.0

    # Dilate mask slightly for crisp dark storybook ink outline
    outline_img = mask_img.filter(ImageFilter.MaxFilter(15))
    om = np.array(outline_img, dtype=np.float32) / 255.0

    # Compute smooth distance/height field inside key for 3D cylindrical bevel shading
    blur_inner = np.array(mask_img.filter(ImageFilter.GaussianBlur(10)), dtype=np.float32) / 255.0
    # Directional lighting gradient from top-left
    gx = np.roll(blur_inner, -4, axis=1) - np.roll(blur_inner, 4, axis=1)
    gy = np.roll(blur_inner, -4, axis=0) - np.roll(blur_inner, 4, axis=0)
    lit = np.clip(0.58 - (gx * 0.65 + gy * 0.75) * 1.45, 0.0, 1.0)

    # Diagonal sheen across the whole key
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / S
    diag = np.clip(1.0 - (xx * 0.55 + yy * 0.45), 0.0, 1.0)
    spec = np.clip((lit * 0.75 + diag * 0.35 - 0.62) * 3.0, 0.0, 1.0)

    # Rich antique-to-sunlit gold color ramp
    # shadow: (146, 86, 18) -> mid: (236, 178, 52) -> highlight: (255, 244, 178)
    t = np.clip(lit * 0.8 + diag * 0.25, 0.0, 1.0)
    gold_r = 148.0 + (248.0 - 148.0) * t + spec * 45.0
    gold_g = 86.0 + (188.0 - 86.0) * t + spec * 58.0
    gold_b = 18.0 + (54.0 - 18.0) * t + spec * 110.0

    # Purple/amethyst faceted diamond gem in bow
    gem_ring = np.array(gem_img.filter(ImageFilter.MaxFilter(9)), dtype=np.float32) / 255.0
    gem_outline = np.clip(gem_ring - gmask, 0.0, 1.0)
    # Facet shading on gem
    gem_lit = np.clip(0.55 + (0.45 - xx) * 2.4 + (0.62 - yy) * 2.2, 0.0, 1.0)
    gem_r = 135.0 + 115.0 * gem_lit
    gem_g = 48.0 + 135.0 * (gem_lit ** 1.6)
    gem_b = 215.0 + 40.0 * gem_lit

    # Compose layers: dark ink outline -> gold body -> gem bezel -> purple gem
    ink_r, ink_g, ink_b = 42.0, 22.0, 10.0
    r = ink_r * (1.0 - m) + gold_r * m
    g = ink_g * (1.0 - m) + gold_g * m
    b = ink_b * (1.0 - m) + gold_b * m

    # Dark bezel around gem
    r = r * (1.0 - gem_outline) + 58.0 * gem_outline
    g = g * (1.0 - gem_outline) + 30.0 * gem_outline
    b = b * (1.0 - gem_outline) + 16.0 * gem_outline

    # Gem fill
    r = r * (1.0 - gmask) + gem_r * gmask
    g = g * (1.0 - gmask) + gem_g * gmask
    b = b * (1.0 - gmask) + gem_b * gmask

    out = np.zeros((S, S, 4), dtype=np.float32)
    out[:, :, 0] = r
    out[:, :, 1] = g
    out[:, :, 2] = b
    out[:, :, 3] = om * 255.0

    img = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))
    return img.resize((128, 128), Image.Resampling.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    mask, gem = make_key_mask()
    engraved = build_engraved(mask)
    golden = build_golden(mask, gem)
    engraved.save(OUT / "key_engraved.png")
    golden.save(OUT / "key_golden.png")
    print("Wrote", OUT / "key_engraved.png", "and", OUT / "key_golden.png")


if __name__ == "__main__":
    main()
