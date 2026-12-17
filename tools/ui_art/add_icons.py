"""Adds single icons to the GUI art without the original sheets (wiki/concepts/gui-art.md).

    cd assets/ui
    python ../../tools/ui_art/add_icons.py            # generate the missing icons in ICONS, cut them out, list them
    python ../../tools/ui_art/add_icons.py icon_coin  # generate that one again
    python ../../tools/ui_art/add_icons.py wallpaper_lobby wallpaper_mission1   # paint these wallpapers again
    python ../../tools/ui_art/add_icons.py --take wallpaper_lobby=2            # use the other take

Each icon is one fal.ai image on flat green, in the style of the owner's GUI concepts, keyed and fitted to 256 px
like the first icons. Images in DRAWN are drawn here instead (the tutorial trail's chevron, which must tile).
WALLPAPERS are the loading screens' pictures: each is painted by Nano Banana 3 (WALLPAPER_MODEL, two takes at 2K, since
2026-12-12) over a clean Studio screenshot of the place (saved by hand as refs/<name>.jpg), at 16:9 and cut to
1024 x 576, the most Roblox keeps of an image. The first take goes to out/; `--take wallpaper_lobby=2` puts the other
there instead. They show no player character: asked for a "blocky toy wizard", the model drew a branded toy figure. out/manifest.json and out/ids.json exist only on the PC that made the first art, so on any
other machine they are first rebuilt from UIAssets.luau. Then upload the new out/<name>.png files to Roblox, add
their ids to out/ids.json and run build_assets_module.py. Needs the FAL_KEY environment variable.
"""
import json
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).parent))
from fal import data_uri, download, run  # noqa: E402
from process import fit, key_green, trim  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
MODULE = ROOT / "src/StarterPlayerScripts/Spellsmith/SpellsmithClient/UIAssets.luau"
MODEL = "fal-ai/nano-banana-2.1/edit"
WALLPAPER_MODEL = "google/nano-banana-3/edit"  # the loading screens' pictures since 2026-12-12 (nano-banana-2.1 before)
STYLE = ("Using the game UI in the reference images as the exact style reference (glossy cartoon fantasy game icons, "
         "warm gold with dark purple outlines), create ONE icon: {what} Centered, with generous empty space around "
         "it, on a perfectly flat solid pure green (#00FF00) background. No text, no numbers, no letters, no drop "
         "shadow on the background, crisp and readable at small size.")
ICONS = {
    "icon_coin": "a single thick gold coin seen from the front, with a raised rim and an embossed four-point star "
                 "in its centre, bright highlights on the upper left and a darker gold edge.",
    "icon_arrow": "a chunky glossy gold arrow pointing straight DOWN, like a quest marker that hovers over a place "
                  "to go to: a short thick shaft and a wide arrow head, bevelled, with a dark purple outline.",
}


PAINT = ("Turn this screenshot of a toy-brick game world into polished key art for the game's loading screen. Keep the "
         "same place, layout and camera, and keep the studded toy-brick look on every surface, but paint it as a "
         "beautiful cinematic illustration: {what} Rich colours, depth and atmosphere, soft light shafts, glowing "
         "magic sparkles in the air. Wide 16:9. No text, no logo, no user interface, no watermark.")
WALLPAPERS = {
    # the lobby since 2026-12-17 (the layout of 2026-12-15): from above the south wall, looking north over the spawn
    # up the endless tower; 2026-12-12 to 2026-12-17 from above the old training wing
    "wallpaper_lobby": ("refs/lobby.jpg",
                        "a cosy walled magic plaza at golden hour under a soft pink and lilac sky: a wide crossroads "
                        "of warm loam paths on a bright lawn with a glowing gold star sigil in the middle, on the left "
                        "a grand stone portal gate on a stair dais with a swirling glowing pink portal, purple "
                        "banners, little lanterns and glowing pink crystals beside a fenced checkered training lawn, "
                        "on the right two market stalls with purple and white striped awnings against the wall, a "
                        "weeping willow by a sparkling blue stream crossed by a little wooden bridge, an orange maple "
                        "at the left edge, low cream stone walls with gold caps, tall blocky trees all around. "
                        "Beyond the bridge an endless tower of stages rises far into the misty distance: terraced "
                        "cliffs of grass-topped brown brick with a long shining path of glowing pink magic gates "
                        "climbing between them, mysterious and inviting. No people, characters or figures anywhere."),
    # Mission 1 since 2026-12-12: the Studio-made Forest Path (Mission1B), from above the Blossom Crossroads
    "wallpaper_mission1": ("refs/mission1.jpg",
                           "an enchanted valley on a bright, adventurous afternoon: a giant pink blossom tree on a "
                           "round stone plaza where dirt trails cross, a frozen brook with snowy blue pines and ice "
                           "on the left, an overgrown ruined keep with a lilac stone tower on the right, lush green "
                           "meadows, round trees, and far away a ring of tall violet crystals round a glowing pink "
                           "boss gate under a soft lilac haze. Petals and sparkles drifting in the air. No people "
                           "or other figures."),
    # Mission 2 (2026-12-12, its first): Whispering Mire, from the trail head up the stairs to the sanctum
    "wallpaper_mission2": ("refs/mission2.jpg",
                           "a mysterious enchanted marsh at twilight: a dirt path crosses a dark still stream to "
                           "worn stone stairs that climb to an ancient sanctum gate on a high terrace, white birch "
                           "trees with bright green crowns, giant glowing blue and purple mushrooms, mossy grey stone "
                           "walls, drifting low mist over the water, fireflies and soft teal and violet light. "
                           "Moody but inviting. No people or other figures."),
    # Mission 3 (2026-12-13, its first): the Crystal Spore Grotto, from above the marsh's path to the Runic Gate
    "wallpaper_mission3": ("refs/mission3.jpg",
                           "a magical crystal grotto under a violet night sky full of stars: a dirt path through a "
                           "glowing marsh of giant purple and blue mushrooms and still ponds leads up stone stairs to "
                           "a walled courtyard of ancient ruins and a great runic gate shining gold, beyond it a round "
                           "arena crowned with tall glowing cyan and violet crystals; on the left a sandy quarry with a "
                           "wooden mine tower, on the right deep purple caverns full of glowing crystals. Spores and "
                           "sparkles drifting in the air, teal and violet light. Mysterious and exciting. No people or "
                           "other figures."),
    # Mission 4 (2026-12-17, its first): the Frostfire Necropolis, from above the camp's gate north over the snowfield and
    # the citadel to the Lich's sanctum
    "wallpaper_mission4": ("refs/mission4.jpg",
                           "a frozen mountain necropolis at night under a sky of shimmering green aurora curtains and "
                           "stars: a snowy field with blue pines and a wooden palisade gate in front, a long path up "
                           "stone stairs to a walled citadel courtyard of pale icy stone with blue-roofed corner towers "
                           "and a glowing ice crystal fountain, behind it a dark gate glowing with green soulfire and "
                           "a round sanctum crater on the mountain top; on the left a glacier with a frozen lake and "
                           "ice crystals, on the right a black volcanic caldera with rivers of glowing orange lava, "
                           "and a misty graveyard with tombstones in the corner. Snow and embers drifting in the air, "
                           "cold teal and warm orange light. Epic and mysterious. No people, characters or figures "
                           "anywhere."),
    "wallpaper_arena": ("refs/arena.jpg",
                        "a magical battle arena at night under a purple starry sky: a square white stone tournament "
                        "stage with four tall pointed spires and a glowing magic circle, inside a great ring of "
                        "shimmering golden-lilac holographic light with runes glowing at its foot, on a checkered "
                        "green lawn; spectator stands and a glowing scoreboard behind, blocky purple, teal and gold "
                        "trees, crystal lamps casting pillars of violet light. An epic, exciting mood. No people, "
                        "characters or figures anywhere."),
}


def chevron(size=256, ss=4):
    """The tutorial trail's tile (GuideArrows): one gold chevron pointing up, drawn here so it tiles cleanly.
    A Beam runs its texture's vertical axis along its length, so up in the image is along the trail."""
    n = size * ss
    shape = [(56, 36), (112, 36), (204, 128), (112, 220), (56, 220), (148, 128)]
    pts = [(x * ss, y * ss) for x, y in shape]
    mask = Image.new("L", (n, n), 0)
    ImageDraw.Draw(mask).polygon(pts, fill=255)
    fill = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    for y in range(n):  # light gold at the top edge to deep gold at the bottom
        t = y / n
        ImageDraw.Draw(fill).line([(0, y), (n, y)], fill=(255, int(236 - 70 * t), int(150 - 100 * t), 255))
    fill.putalpha(mask)
    edge = mask.filter(ImageFilter.MaxFilter(6 * ss + 1))
    outline = Image.new("RGBA", (n, n), (58, 28, 84, 0))
    outline.putalpha(edge)
    halo = Image.new("RGBA", (n, n), (255, 214, 110, 0))
    halo.putalpha(edge.filter(ImageFilter.GaussianBlur(9 * ss)).point(lambda v: int(v * 0.55)))
    halo.alpha_composite(outline)
    halo.alpha_composite(fill)
    return halo.resize((size, size), Image.LANCZOS).rotate(90)


def rays(size=512, count=12):
    """The item reveal's sunburst (ItemReveal): white wedges of light on nothing, alternately long and short,
    brightest near the middle and fading out towards the edge. White, so the game can tint and turn it."""
    import numpy as np
    y, x = np.mgrid[0:size, 0:size]
    half = (size - 1) / 2
    dx, dy = (x - half) / half, (y - half) / half
    r = np.sqrt(dx * dx + dy * dy)
    turn = np.arctan2(dy, dx) / (2 * np.pi) * count  # one unit for each ray
    beam = np.clip((np.cos(turn * 2 * np.pi) + 0.1) / 0.55, 0, 1)  # a soft-edged wedge, about half the pitch wide
    reach = np.where(np.floor(turn + 0.5) % 2 == 0, 1.0, 0.7)  # every other ray is shorter
    alpha = beam * np.clip(1 - r / reach, 0, 1) ** 0.85 * np.clip(r / 0.07, 0, 1)
    out = np.zeros((size, size, 4), np.uint8)
    out[..., :3] = 255
    out[..., 3] = (alpha * 255).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def player_slot(size=256):
    """The Battle Arena's player slot (ArenaController): one slot of the hotbar's wand tray, cut from the owner's HUD
    sheet (build_hud.py's source) with the tray's wood round it made clear; the round socket at its top left, where
    the hotbar shows the slot's number, holds the player's kills."""
    sheet = Image.open(ROOT / "assets/ui/hud/source/Gemini_Generated_Image_8quavo8quavo8qua (1).png").convert("RGBA")
    slot = sheet.crop((980, 100, 1250, 370))  # the tray's first slot and its socket
    mask = Image.new("L", slot.size, 0)
    draw = ImageDraw.Draw(mask)
    draw.rounded_rectangle((31, 29, 244, 245), radius=10, fill=255)  # the gold frame
    draw.ellipse((17, 20, 93, 96), fill=255)  # the socket
    slot.putalpha(mask.filter(ImageFilter.GaussianBlur(0.7)))
    return slot.crop((15, 18, 247, 248)).resize((size, size), Image.LANCZOS)


def finish_wallpaper(name, take, manifest):
    """A take of a wallpaper, centre-cropped to 16:9 and cut to 1024 x 576, into out/."""
    picture = Image.open(f"gen/{name}_{take}.png").convert("RGB")
    w, h = picture.size
    crop = min(w, h * 16 // 9)  # centre crop to 16:9, whatever came back
    picture = picture.crop(((w - crop) // 2, (h - crop * 9 // 16) // 2, (w + crop) // 2, (h + crop * 9 // 16) // 2))
    picture.resize((1024, 576), Image.LANCZOS).save(f"out/{name}.png", optimize=True)
    manifest[name] = {"w": 1024, "h": 576}
    Path("out/manifest.json").write_text(json.dumps(manifest, indent=1))


DRAWN = {"guide_chevron": chevron, "fx_rays": rays, "frame_player_slot": player_slot}


def recover():
    """out/manifest.json and out/ids.json from the generated module, when this machine never had them."""
    Path("out").mkdir(exist_ok=True)
    if Path("out/manifest.json").exists() and Path("out/ids.json").exists():
        return
    manifest, ids = {}, {}
    text = MODULE.read_text(encoding="utf-8")
    for name, asset, w, h, cut in re.findall(r'(\w+) = \{ id = "([^"]+)", w = (\d+), h = (\d+)(?:, slice = \{ ([\d, ]+) \})? \}', text):
        manifest[name] = {"w": int(w), "h": int(h)}
        if cut:
            manifest[name]["slice"] = [int(v) for v in cut.split(",")]
        ids[name] = asset
    for key, asset in re.findall(r'\["([^"]+)"\] = "([^"]+)"', text):
        name = "preview_" + key.lower().replace("|", "_")
        manifest[name] = {"w": 768, "h": 429}
        ids[name] = asset
    assert len(manifest) > 80, "could not read UIAssets.luau"
    Path("out/manifest.json").write_text(json.dumps(manifest, indent=1))
    Path("out/ids.json").write_text(json.dumps(ids, indent=1))
    print("recovered", len(manifest), "images from", MODULE.name)


def references():
    hud = Image.open(ROOT / "raw/2026-12-07-gui-concept-hud.webp").convert("RGB")
    Path("crops").mkdir(exist_ok=True)
    paths = []
    for name, box in {"hud_left": (20, 10, 520, 580), "hud_bottom": (610, 730, 1660, 925)}.items():
        path = f"crops/ref_{name}.png"
        hud.crop(box).save(path)
        paths.append(path)
    return paths


if __name__ == "__main__":
    recover()
    manifest = json.loads(Path("out/manifest.json").read_text())
    for name, draw in DRAWN.items():
        if name not in manifest or name in sys.argv[1:]:
            picture = draw()
            picture.save(f"out/{name}.png", optimize=True)
            manifest[name] = {"w": picture.width, "h": picture.height}
            Path("out/manifest.json").write_text(json.dumps(manifest, indent=1))
            print("drew", name)
    takes = dict(arg.split("=", 1) for arg in sys.argv[1:] if "=" in arg and arg.split("=")[0] in WALLPAPERS)
    for name, (ref, what) in WALLPAPERS.items():
        if name in takes:  # --take name=2: the other take of the last generation
            finish_wallpaper(name, int(takes[name]), manifest)
        elif name not in manifest or name in sys.argv[1:]:
            result = run(WALLPAPER_MODEL, {"prompt": PAINT.format(what=what), "image_urls": [data_uri(ref)],
                                           "aspect_ratio": "16:9", "resolution": "2K", "num_images": 2,
                                           "output_format": "png"})
            for i, image in enumerate(result["images"], 1):
                download(image["url"], f"gen/{name}_{i}.png")
            finish_wallpaper(name, 1, manifest)
            print("painted", name, len(result["images"]), "takes")
    refs = None
    for name in [n for n in sys.argv[1:] if n in ICONS] or [n for n in ICONS if n not in manifest]:
        refs = refs or [data_uri(p) for p in references()]
        result = run(MODEL, {"prompt": STYLE.format(what=ICONS[name]), "image_urls": refs, "aspect_ratio": "1:1",
                             "output_format": "png"})
        download(result["images"][0]["url"], f"gen/{name}.png")
        icon = fit(trim(key_green(Image.open(f"gen/{name}.png"))), 256, 0.06)
        icon.save(f"out/{name}.png", optimize=True)
        manifest[name] = {"w": 256, "h": 256}
        Path("out/manifest.json").write_text(json.dumps(manifest, indent=1))
        print("made", name)
