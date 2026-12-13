"""Generate the capes' cloth with fal.ai's Nano Banana 3 (wiki/entities/wizard-capes.md). System Python:

    python assets/models/capes/gen_art.py main [Cape ...]     the back's design, two takes each
    python assets/models/capes/gen_art.py swatch [Cape ...]   the lining and the extra piece's material, one sheet
    python assets/models/capes/gen_art.py pick Cape=2 ...     which main take paint.py uses (default 1)

Needs FAL_KEY in the environment (tools/ui_art/fal.py). Works in assets/models/capes/build/<Cape>/ (not committed):

  main: paint.py --layout first writes layout.png, the cape's own painted design flat in studs (its outline, hem,
        emblems and bands where the mesh and the moving parts expect them, the outside grey). Nano Banana 3's edit
        repaints it as a rich material and keeps the layout: gen_main_1.png and gen_main_2.png, 3:4 at 2K.
  swatch: with the chosen main take as the reference, a 16:9 sheet: the left half the lining's fabric, the right half
        the hood's, collar's, mantle's or pauldrons' material: gen_swatch.png.
paint.py then builds the maps from them (colour, glow, metal, roughness, relief).
"""
import json
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[2] / "tools" / "ui_art"))
from fal import data_uri, download, run  # noqa: E402

MODEL = "google/nano-banana-3/edit"
BUILD = HERE / "build"

FRAME = ("Repaint the reference as one flat, front-on, evenly lit textile panel: the back of a luxurious fantasy wizard "
         "cape laid perfectly flat and seen straight on, filling the whole image. Keep the reference's exact layout: the "
         "cape's outline and hem shape, the width of its border, where every emblem, band and motif sits and how big it "
         "is. The flat grey area outside the cape's outline stays plain flat grey. No folds, no creases, no shadows, no "
         "perspective, no lighting gradient, no mannequin, no hands, no background, no text, no letters, no logos. A "
         "highly detailed hand-painted stylised game texture with rich, tactile materials you can almost feel. {design}")

DESIGNS = {
    "Wanderer": "Material: thick, softly worn brown wool felt with a visible coarse weave and fibres, a few darker "
                "weathered patches, a stitched cream thread line inside a dark leather edging, and a darker band above "
                "the hem. A humble traveller's cloak: no gold, no glow, no magic symbols.",
    "Ember": "Material: deep crimson velvet with a soft pile, darkening to near-black at the top, embroidered with flames "
             "in orange, amber and gold silk thread rising from the flame-tongue hem, their cores glowing white-yellow, "
             "tiny ember sparks of gold thread above them, a small gold sun emblem below the top; braided bronze-gold trim.",
    "Frost": "Material: frosted ice-silk satin fading from snow white at the top through pale ice blue to deep sapphire at "
             "the hem, embroidered silver-white snowflakes with glittering ice-crystal beads, delicate frost-fern lace "
             "climbing from the icicle hem, a large ornate snowflake medallion in a silver ring; braided silver trim.",
    "Wildwood": "Material: a living cloak of soft moss and woven bark-brown fibres covered in overlapping painted leaves in "
                "many greens with a few autumn-orange ones, winding green vines, small pink and yellow glowing flowers and "
                "tiny golden firefly lights; leaf-shaped hem; lush, earthy, enchanted forest.",
    "Astral": "Material: midnight-blue velvet like a night sky with soft violet and blue nebula clouds, hundreds of tiny "
              "embroidered gold and white stars, constellations stitched in fine gold thread, a large gold eight-point "
              "star medallion in double gold rings with tiny gold beads; braided gold trim and a row of small gold stars "
              "above the hem.",
    "Storm": "Material: dark slate storm-grey brushed wool with billowing painted storm clouds in greys, branching "
             "lightning bolts embroidered in glowing white-blue thread, a silver ring medallion holding a lightning bolt "
             "below the top; silver-blue metallic trim; jagged hem; crackling with energy.",
    "Tide": "Material: deep ocean-blue silk with a wet sheen, shading to turquoise at the hem, flowing wave bands with "
            "white foam crests, scattered pearl beads, tiny bubbles and shimmering caustic light ripples, a spiral "
            "seashell emblem of pearls and foam near the top; pearly silver trim; wave-shaped hem.",
    "Holo": "Material: translucent holographic iridescent film, faceted like low-poly glass triangles, each facet a "
            "shifting pastel rainbow tint (cyan, lavender, pink, mint, gold), bright glowing white lines along the facet "
            "edges, small prism sparkles; futuristic, magical, made of light; pale silver-white trim; two long tails.",
    "Void": "Material: glossy black-violet silk like the void of deep space with a faint purple nebula and a few dim "
            "stars, two columns of glowing violet runes down both sides, a glowing violet eye emblem with a slit pupil "
            "and cracks of violet light spreading down from it; dark amethyst trim; ragged tattered strips at the hem.",
    "Chrono": "Material: gold brocade and polished, engraved bronze-gold plates: clockwork engravings of gear outlines "
              "joined by fine circuit lines with round nodes and rivets, a cream enamel clock dial with hour marks high on "
              "the back (no clock hands), small glowing cyan gems at the gear centres; keep the four gear outlines exactly "
              "where they are; ornate gold trim; pointed armoured hem panels; steampunk-arcane.",
}

# the lining's fabric and the extra piece's material, for the swatch sheet
SWATCH = {
    "Wanderer": ("plain undyed brown linen", "the same plain brown linen"),
    "Ember": ("dark charcoal-red silk with a faint ember pattern", "crimson velvet with a thin gold-embroidered edge, for the hood"),
    "Frost": ("deep navy satin with faint silver frost patterns", "thick white arctic fur with soft blue-grey shadows, for the fur mantle"),
    "Wildwood": ("dark green woven leaf-fibre cloth", "thick spongy green moss with tiny sprouts, for the mossy mantle"),
    "Astral": ("violet satin with tiny silver stars", "midnight-blue velvet with tiny gold stars and a gold edge, for the stand-up collar"),
    "Storm": ("dark grey silk with faint lightning veins", "storm-grey cloud wool with a few white-blue lightning threads, for the hood"),
    "Tide": ("deep navy silk with faint wave ripples", "turquoise silk rising to a crest of white foam, for the wave collar"),
    "Holo": ("pale lavender pearlescent film", "the same holographic faceted iridescent film with glowing edges, for the hood"),
    "Void": ("matte black-violet silk", "black silk with a row of small glowing violet runes along one edge, for the hood"),
    "Chrono": ("dark brown leather with a gold stitch pattern", "polished engraved gold armour plate with rings of rivets, for the shoulder pauldrons"),
}

SWATCH_FRAME = ("From this cape's design, make one flat material sheet split down the middle into two halves, each "
                "filled edge to edge with its material: the LEFT half is {lining}, the lining for the inside of this "
                "cape; the RIGHT half is {extra}. Same art style, colours and detail as the reference. Flat, evenly lit, "
                "seen straight on, no shadows, no objects, no folds, no text, no border between the halves other than "
                "the change of material.")


def picks():
    book = BUILD / "picks.json"
    return json.loads(book.read_text(encoding="utf-8")) if book.exists() else {}


def main_takes(name):
    out = BUILD / name
    layout = out / "layout.png"
    assert layout.exists(), f"run paint.py --layout {name} first"
    result = run(MODEL, {"prompt": FRAME.format(design=DESIGNS[name]), "image_urls": [data_uri(layout)],
                         "aspect_ratio": "3:4", "resolution": "2K", "num_images": 2}, timeout=900)
    for i, img in enumerate(result.get("images", []), 1):
        download(img["url"], out / f"gen_main_{i}.png")
        print(name, "main take", i)


def swatch(name):
    out = BUILD / name
    take = picks().get(name, 1)
    ref = out / f"gen_main_{take}.png"
    lining, extra = SWATCH[name]
    result = run(MODEL, {"prompt": SWATCH_FRAME.format(lining=lining, extra=extra), "image_urls": [data_uri(ref)],
                         "aspect_ratio": "16:9", "resolution": "2K", "num_images": 1}, timeout=900)
    download(result["images"][0]["url"], out / "gen_swatch.png")
    print(name, "swatch")


if __name__ == "__main__":
    import concurrent.futures as cf
    import os
    os.chdir(BUILD)  # fal.py logs its requests in the working folder
    action, names = sys.argv[1], sys.argv[2:]
    if action == "pick":
        book = picks()
        for pair in names:
            k, v = pair.split("=")
            book[k] = int(v)
        (BUILD / "picks.json").write_text(json.dumps(book, indent=1), encoding="utf-8")
        print(book)
        sys.exit(0)
    names = names or list(DESIGNS)
    fn = main_takes if action == "main" else swatch
    with cf.ThreadPoolExecutor(4) as pool:
        for f in cf.as_completed([pool.submit(fn, n) for n in names]):
            try:
                f.result()
            except Exception as e:  # one failure should not stop the rest
                print("FAILED", e)
