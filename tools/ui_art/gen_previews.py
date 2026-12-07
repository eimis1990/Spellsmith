"""Generates one Spell Forge preview illustration per element x behavior x modifier (27) with fal.ai,
using the owner's Infernal Storm concept art as the style reference.
Run from assets/ui/ (git-ignored working folder), e.g. `cd assets/ui; python ../../tools/ui_art/gen_previews.py`. Needs FAL_KEY."""
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

from fal import data_uri, download, run

forge = Image.open(Path(__file__).resolve().parents[2] / "raw" / "2026-12-07-gui-concept-forge.webp").convert("RGB")
Path("crops").mkdir(exist_ok=True)
art = forge.crop((918, 208, 1432, 478))
art = art.resize((art.width * 2, art.height * 2), Image.LANCZOS)
art.save("crops/ref_preview_art.png")
REF = data_uri("crops/ref_preview_art.png")

ELEMENT = {
    "Fire": "roaring orange and red fire with embers",
    "Frost": "pale blue ice and frost, ice crystals and swirling snowflakes",
    "Lightning": "crackling violet and white lightning with electric sparks",
}
BEHAVIOR = {
    "Projectile": "a single glowing bolt of {e} streaking from the lower left across the arena and striking one slime, with a bright trail behind it",
    "Burst": "an instant round explosion of {e} detonating on the floor among the slimes, with a shockwave ring hitting all of them at once",
    "Vortex": "a tall swirling tornado vortex of {e} in the centre of the arena pulling the slimes inwards, with a glowing ring on the floor",
}
MODIFIER = {
    "None": "",
    "Chain": "Glowing chains of {e} energy jump from the struck slime to three other nearby slimes. ",
    "Echo": "A second, slightly fainter copy of the same spell effect repeats right beside the first one, as an echo. ",
}
STYLE = ("Image 1 is a spell preview illustration from our game's Spell Forge window. Create a new illustration in exactly the same art style, "
         "camera angle, framing, lighting and setting: a dark purple paved stone arena in a ruined castle hall, four cute green cube slimes with simple faces "
         "as the targets, a dark vignette at the edges. The spell shown: {b}. {m}No text, no UI, no border, no target reticle.")


def job(key):
    e, b, m = key.split("_")
    if key == "Fire_Vortex_Chain":
        prompt = "Recreate this exact illustration at high resolution with the same composition, colours and details. No text, no UI, no border, no target reticle."
    else:
        ew = ELEMENT[e]
        prompt = STYLE.format(b=BEHAVIOR[b].format(e=ew), m=MODIFIER[m].format(e=e.lower()))
    out = Path(f"gen/preview/{key}.png")
    if out.exists():
        return key
    r = run("fal-ai/nano-banana-pro/edit", {"prompt": prompt, "image_urls": [REF], "aspect_ratio": "16:9", "resolution": "1K", "output_format": "png"})
    download(r["images"][0]["url"], out)
    return key


if __name__ == "__main__":
    keys = sys.argv[1:] or [f"{e}_{b}_{m}" for e in ELEMENT for b in BEHAVIOR for m in MODIFIER]
    with ThreadPoolExecutor(9) as pool:
        for k in pool.map(job, keys):
            print("done", k, flush=True)
