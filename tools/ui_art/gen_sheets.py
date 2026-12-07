"""Generates the Spellsmith GUI sheets with fal.ai (nano-banana-pro edit), using crops of the owner's concepts as references.
Run from assets/ui/ (git-ignored working folder), e.g. `cd assets/ui; python ../../tools/ui_art/gen_sheets.py`. Needs the FAL_KEY environment variable."""
import sys
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor

from PIL import Image

from fal import data_uri, download, run

RAW = Path(__file__).resolve().parents[2] / "raw"
hud = Image.open(RAW / "2026-12-07-gui-concept-hud.webp").convert("RGB")
forge = Image.open(RAW / "2026-12-07-gui-concept-forge.webp").convert("RGB")
Path("crops").mkdir(exist_ok=True)


def ref(img, box, name, z=2):
    c = img.crop(box)
    c = c.resize((c.width * z, c.height * z), Image.LANCZOS)
    path = f"crops/ref_{name}.png"
    c.save(path)
    return path


R = {
    "hud_left": ref(hud, (20, 10, 520, 580), "hud_left"),
    "hud_banner": ref(hud, (590, 45, 1275, 165), "hud_banner"),
    "hud_bottom": ref(hud, (610, 730, 1660, 925), "hud_bottom"),
    "forge_left": ref(forge, (210, 80, 900, 830), "forge_left", 1),
    "forge_right": ref(forge, (890, 80, 1465, 830), "forge_right", 1),
    "forge_top": ref(forge, (10, 60, 1465, 230), "forge_top", 1),
}

SHEET = ("Using the game UI in the reference images as the exact style reference, create a clean sprite sheet: a 3x3 grid of 9 separate items, "
         "each centered in its own equal square cell with generous empty space around it, on a perfectly flat solid pure green (#00FF00) background. "
         "No text, no labels, no grid lines, no drop shadows on the background. Match the original shapes, colors and glossy cartoon shading exactly, "
         "rendered crisp in high detail. ")
STACK = ("Using the game UI in the reference images as the exact style reference, recreate these interface elements EMPTY (no text, no icons inside), "
         "laid out as a vertical stack of {n} rows with one element centered in each row and wide empty gaps between rows, "
         "on a perfectly flat solid pure green (#00FF00) background. Front-on, perfectly straight and symmetric, crisp clean edges, high detail, "
         "no drop shadow on the background, no glow. ")

JOBS = {
    "sheet_hud_icons": (SHEET + "Row 1: the red glossy heart icon (next to HP), the blue faceted mana crystal icon (next to MP), the purple spellbook with a gold star on its cover. "
                        "Row 2: the silver rune emblem (the diamond-shaped knot of silver lines from the 'Runes' button), the parchment quest scroll with a dark check mark, "
                        "the white running figure with speed lines (from the 'Dash' button). "
                        "Row 3: the gold magic wand with a star tip and sparkles (from the 'Cast your spell!' banner), a simple white computer mouse icon with a dark outline, a grey metal padlock icon.",
                        ["hud_left", "hud_banner", "hud_bottom"], "1:1"),
    "sheet_forge_icons": (SHEET + "Row 1: the blue water drop icon (from 'Mana Cost'), the lilac stopwatch icon (from 'Cooldown'), the round check-mark badge (dark circle with a gold ring and a white check mark). "
                          "Row 2: the orange flame icon next to the word 'Element', the purple swirl icon next to 'Behavior', the gold four-point sparkle icon next to 'Modifier'. "
                          "Row 3: the small gold four-point sparkle ornament beside the spell name, a purple faceted diamond gem (like the one on top of the hotbar), "
                          "the gold diamond crest with a purple four-point star inside it (from the top of the 'Spell Forge' title).",
                          ["forge_left", "forge_right", "forge_top", "hud_bottom"], "1:1"),
    "sheet_spell_icons": (SHEET + "These are spell icons in the same glossy, glowing style as the fireball in hotbar slot 1. Each is a compact, roughly round spell icon. "
                          "Row 1: a fireball (exactly like the hotbar fireball), an icy frost shard bolt with a pale blue trail, a crackling purple lightning orb bolt. "
                          "Row 2: an orange fire explosion burst, a light blue frost nova burst of ice crystals, a purple lightning burst with forked sparks. "
                          "Row 3: an orange fire tornado, a light blue frost tornado with snowflakes, a purple lightning storm tornado with sparks.",
                          ["hud_bottom", "forge_left"], "1:1"),
    "sheet_square_frames": (SHEET + "These are EMPTY interface frames with nothing inside unless stated. "
                            "Row 1: the square button frame (dark purple fill, gold rounded border) like the 'Spellbook' button but with no icon and no text; "
                            "the close button (square frame with cut corners, gold border, purple fill) WITH its white X; "
                            "the octagon tile (gold border, dark purple fill) from the spell formula row, with no icon and no text. "
                            "Row 2: the small rounded square tile from 'Runes Unlocked' with a lilac border, empty; the same small tile with the golden-brown highlighted border, empty; "
                            "the hotbar slot (rounded square, dark fill, lilac border) like slot 2 but with no lock and no text. "
                            "Row 3: the round number badge (dark circle with a gold ring) with no number; the round Dash button (dark purple circle with a thick gold ring) with no icon and no text; "
                            "the portrait ring: a gold circular frame whose inside is flat green (#00FF00), empty.",
                            ["hud_left", "hud_bottom", "forge_left", "forge_right"], "1:1"),
    "stack_forge_buttons": (STACK.format(n=4) + "Row 1: the gold 'Create & Equip' button shape (gold gradient, cut corners). Row 2: the 'Test Spell' button shape (purple fill, gold border, cut corners). "
                            "Row 3: the 'Mana Cost' stat box (dark rounded rectangle with a thin muted border). Row 4: the unselected rune button like 'Frost' (rounded rectangle, dark purple fill, thin lilac border).",
                            ["forge_right", "forge_left"], "1:1"),
    "stack_hud_plates": (STACK.format(n=4) + "Row 1: the 'Lv. 1' level badge plate (dark plate with cut corners and a gold border). "
                         "Row 2: the HP bar frame: a long horizontal capsule with a gold border and an empty dark channel inside (no green fill). "
                         "Row 3: the hotbar panel (dark purple rounded panel with a gold border), with no slots and no gem. "
                         "Row 4: the 'Spell Forge' title plaque (a wide tab with angled ends, gold border, purple fill), with no text and no crest.",
                         ["hud_left", "hud_bottom", "forge_top"], "1:1"),
    "window_forge": ("Using the reference images as the exact style reference, recreate the 'Spell Forge' window frame alone and EMPTY: the dark purple panel with its thin gold border, "
                     "cut corners and corner details, completely empty inside: no title plaque, no buttons, no text, no icons, no divider lines, no picture, just a uniform dark purple fill. "
                     "Front-on, perfectly straight and symmetric, crisp edges. Place it centered on a perfectly flat solid pure green (#00FF00) background with a margin all round.",
                     ["forge_top", "forge_left", "forge_right"], "16:9"),
}


def job(name):
    prompt, refs, aspect = JOBS[name]
    r = run("fal-ai/nano-banana-pro/edit", {"prompt": prompt, "image_urls": [data_uri(R[k]) for k in refs],
                                            "aspect_ratio": aspect, "resolution": "2K", "output_format": "png"})
    download(r["images"][0]["url"], f"gen/{name}.png")
    return name


if __name__ == "__main__":
    names = sys.argv[1:] or list(JOBS)
    with ThreadPoolExecutor(7) as pool:
        for n in pool.map(job, names):
            print("done", n)
