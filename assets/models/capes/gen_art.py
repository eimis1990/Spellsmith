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
    "Sakura": "Material: luxurious silk crepe fading from blossom white at the top through soft pink to deep plum "
              "magenta at the scalloped petal hem; two dark cherry branches climbing from the lower corners covered in "
              "clusters of delicate five-petal cherry blossoms in pink and white silk embroidery with tiny gold centres, "
              "loose petals drifting down; a round gold crest with a cherry blossom high on the back; the lower blossoms "
              "softly luminous like lanterns at dusk; fine gold braided trim. Elegant, serene, enchanted.",
    "Phoenix": "Material: a firebird's plumage: deep crimson silk at the top burning down through scarlet and flame "
               "orange to blazing gold at the long feather-tip hem; rows of overlapping painted feathers with fine barbs "
               "and pale quills; a radiant gold phoenix with spread wings and a flame tail high on the back; the lower "
               "feathers glowing hot like embers, brightest at their tips; gold braided trim. Majestic and fiery.",
    "Aurora": "Material: deep night-blue silk with a soft sheen under the northern lights: three luminous curtains of "
              "aurora made of fine vertical light rays, teal and emerald green flowing into violet and pink, brightest "
              "along their lower edges; tiny silver stars; a long flowing hem; pale silver trim. Cold, magical, glowing.",
    "Abyss": "Material: deep-sea silk shading from abyssal black-navy at the top through deep ocean blue to luminous teal "
             "at the tips of seven tentacle-shaped strips; a great glowing translucent jellyfish high on the back "
             "trailing fine glowing tendrils down every tentacle strip, each strip lit by a line of bioluminescent cyan "
             "and violet spots that grow larger and brighter towards its tip; faint drifting particles; teal-silver trim. "
             "Mysterious, beautiful, alive.",
    "Dragon": "Material: dragon hide of overlapping emerald scales with lighter scale edges and a subtle sheen, darkening "
              "to charred obsidian towards the bat-wing hem, where molten orange fire glows in the seams between the "
              "scales and along the veins of the wing membranes; a golden dragon's eye with a burning orange slit pupil "
              "high on the back; bronze-gold trim. Powerful, ancient, smouldering.",
    "Geode": "Material: rough slate-grey stone cloth, mottled and crazed with thin glowing purple crystal veins; in the "
             "middle of the back a great geode split open: a rough dark rim, then bands of white quartz, lilac and deep "
             "amethyst, ringed by sharp amethyst crystal teeth pointing in to a brilliant glowing pink-white core; "
             "towards the jagged crystal-point hem the stone turns into faceted amethyst crystal that glows faintly; "
             "silver trim. Precious, mineral, magical.",
    "Phantom": "Material: ethereal ghost silk, dusky blue-grey at the top paling to spectral glowing cyan at the long wispy "
               "hem; curls of glowing mist and smoke drifting down it; a luminous teal soul flame high on the back; faint "
               "glowing violet runes down both sides; the cloth looks thin and otherworldly towards the hem; pale silver "
               "trim. Haunting, spectral, beautiful.",
    "Eclipse": "Material: rich black velvet warming to deep ember red at the sun-ray hem; high on the back a total solar "
               "eclipse: a pure black disc surrounded by a blazing golden-white corona with flares, and fine gold thread "
               "rays running from it down to every point of the hem and up towards the shoulders; scattered small gold "
               "stars; ornate gold trim. Dramatic, celestial, regal.",
    "Nebula": "Material: deep-space velvet filled with billowing nebula clouds in magenta, teal and violet, a luminous "
              "spiral galaxy in the middle of the back with a radiant white-gold core and two sweeping arms, countless "
              "tiny stars and a few bright four-point stars; a sweeping curved hem; pale lilac-silver trim. Vast, cosmic, "
              "breathtaking.",
    "Archmage": "Material: royal purple velvet with a subtle damask lattice, a gold filigree border of scrolls set with "
                "small glowing cyan gems inside the trim, and in the middle of the back a great glowing golden arcane "
                "magic circle: two rings with runes between them, a hexagram, an eight-point star at its heart, and ten "
                "small elemental sigils around it each in its own colour (fire orange, ice blue, lightning yellow, earth "
                "brown, wind mint, water blue, nature green, light white, shadow purple, arcane violet); ornate thick gold "
                "trim along the scalloped hem. The most majestic, powerful wizard regalia.",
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
    "Sakura": ("deep plum silk with faint pink blossom shadows", "plum silk with a thin gold edge and tiny embroidered pink blossoms, for the stand-up collar"),
    "Phoenix": ("dark crimson silk with a faint ember sheen", "crimson silk with faint gold flame embroidery"),
    "Aurora": ("deep navy satin with faint teal light ripples", "thick white arctic fox fur with soft silver-blue shadows, for the fur mantle"),
    "Abyss": ("black-navy silk with faint teal ripples", "deep-sea blue silk with small glowing cyan spots along one edge, for the hood"),
    "Dragon": ("dark red dragon-leather with a fine pebbled grain", "polished ivory dragon horn darkening to a black tip, with fine growth rings, for the horns"),
    "Geode": ("deep violet velvet", "faceted amethyst crystal, deep violet at the base glowing pink-white at the tip, for the crystal clusters"),
    "Phantom": ("dark dusky-blue silk with faint mist", "ghostly blue-grey silk with faint glowing mist curls, for the hood"),
    "Eclipse": ("deep ember-red silk", "black velvet with fine gold sun rays fanning up from the bottom edge, for the tall collar"),
    "Nebula": ("deep violet satin with tiny silver stars", "midnight space velvet with tiny silver stars and a faint violet nebula, for the short capelet"),
    "Archmage": ("rich crimson silk with a faint gold damask", "white ermine fur with small black ermine tail spots in rows, for the capelet"),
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
