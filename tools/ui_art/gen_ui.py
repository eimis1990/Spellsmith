"""Generates missing GUI art with fal.ai's Nano Banana 3 (google/nano-banana-3/edit), in the style of the owner's sheets
(wiki/concepts/gui-art.md). Each piece comes on a transparent background, two takes each, with a reference board.

    cd assets/ui                                            (git-ignored working folder; FAL_KEY in the environment)
    python ../../tools/ui_art/gen_ui.py <set> [piece ...]    -> gen/<set>/<piece>_<n>.png and gen/<set>/refs.png
    python ../../tools/ui_art/gen_ui.py <set> --finish piece=take ...  -> gen/<set>/final/<piece>.png

Sets:
  guide  the guide card, its key chip and "Got it" button (MissionGuide.luau), and the Teleport and Shield buttons
         (HUDController.luau); referenced on the HUD sheet's sprites. Owner's request of 2026-12-11.
  book   the book shops' tab band, the item cards, the astrolabe's star disc and pedestal and the turn arrow
         (MarketBookView.luau, SpellbookController.luau); referenced on the owner's Wands & Staffs mock-up
         (raw/2026-12-11-art-wands-staffs-book-reference.webp) and the market book's sprites. Owner's request of
         2026-12-11.
  goals  the goals panel's parchment (Goals.luau), wider and crisper than the HUD sheet's parchment it replaces;
         referenced on that sprite and the owner's screenshot of the first panel
         (raw/2026-12-12-screenshot-goals-panel.webp). Owner's request of 2026-12-12; made at 2K.
  coins  the Coin Shop (CoinStore.luau): the five packs' pictures (also the developer products' icons), the pack card
         and its glowing twin, the tag ribbon, the green price button, the "Coin Shop" lettering and the window;
         referenced on the HUD's purse and coin, the book shop's title and chosen card, and the gold button. Owner's
         request of 2026-12-12; the window at 2K.

  shop   the Shop (Shop.luau) and the meta windows of 2026-12-14: the game passes', potions' and bundles' pictures
         (also the products' icons), the HUD's new buttons (Shop, Daily, Rebirth, Stats, Codes, Invite, Gift), the
         Power badge, the rebirth sigil and the windows' title lettering; referenced on the Coin Shop's board plus two
         of its pack pictures. Owner's request of 2026-12-14.

  meta   the pieces the HUD's menu and the meta windows lacked (owner's request of 2026-12-14, second round): round
         buttons for Spellbook, Runes and Quests as siblings of the shop set's seven, and one for the phone's Menu; the
         windows' tab (and its chosen twin), a square item tile (and its glowing twin), a list row plate and a green
         check seal; referenced on the shop set's round buttons, the Coin Shop's cards, button and ribbon and the HUD
         sheet's three menu icons.

`--finish` trims each chosen take to its art (a 4 px margin) and scales it to the piece's longest side; round pieces
are kept square. Upload the finals through Studio's upload_image (serve the folder on localhost) and put the ids in
the modules named above.
"""
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
from fal import data_uri, download, run  # noqa: E402

STYLE = ("Game UI asset for a cozy fantasy magic RPG, painted in exactly the style of the reference: polished warm "
         "gold and brass metal with fine filigree, small faceted purple gem accents, warm cream parchment and dark brown "
         "leather, soft painted lighting, crisp clean edges. One single asset, centred, filling the image, isolated on a "
         "transparent background. Absolutely no text, letters, numbers or watermark.")


def hud_refs(out):
    sheet = Image.open("hud/out/hud1.png").convert("RGBA")
    rects = {"cast": (306, 225, 160, 159), "dash": (586, 2, 200, 200), "menu": (470, 225, 145, 147),
             "selected": (619, 225, 142, 141), "scroll": (2, 2, 580, 219), "nameplate": (306, 422, 315, 92)}
    board = Image.new("RGBA", (1240, 470), (70, 70, 70, 255))
    x, y = 20, 20
    for rx, ry, w, h in rects.values():
        if x + w > 1220:
            x, y = 20, y + 230
        board.alpha_composite(sheet.crop((rx, ry, rx + w, ry + h)), (x, y))
        x += w + 30
    board.save(out / "refs.png")
    return [out / "refs.png"]


def book_refs(out):
    mock = Image.open("../../raw/2026-12-11-art-wands-staffs-book-reference.webp").convert("RGB")
    mock.thumbnail((1600, 1600))
    mock.save(out / "refs.png")
    a0 = Image.open("market-book/out/atlas0.png").convert("RGBA")
    a1 = Image.open("market-book/out/atlas1.png").convert("RGBA")
    board = Image.new("RGBA", (1240, 520), (70, 70, 70, 255))
    for box, at in [((2, 148, 555, 238), (20, 20)), ((2, 242, 555, 332), (20, 120)), ((617, 754, 881, 903), (620, 20)),
                    ((2, 2, 255, 144), (900, 20)), ((2, 2, 604, 385), (20, 220))]:
        src = a1 if box[0] < 600 and box != (2, 2, 604, 385) else a0
        if box == (2, 2, 255, 144):
            src = a1
        board.alpha_composite(src.crop(box), at)
    board.save(out / "sprites.png")
    return [out / "refs.png", out / "sprites.png"]


def goals_refs(out):
    sheet = Image.open("hud/out/hud1.png").convert("RGBA")
    board = Image.new("RGBA", (1240, 520), (70, 70, 70, 255))
    parchment = sheet.crop((2, 225, 302, 418)).resize((600, 386), Image.LANCZOS)  # the HUD's parchment sprite
    board.alpha_composite(parchment, (20, 20))
    board.alpha_composite(sheet.crop((306, 422, 621, 514)), (660, 20))  # the nameplate, for the brass and ink
    board.alpha_composite(sheet.crop((2, 2, 582, 221)).resize((540, 204), Image.LANCZOS), (660, 140))  # the scroll
    board.save(out / "refs.png")
    shot = Image.open("../../raw/2026-12-12-screenshot-goals-panel.webp").convert("RGB")
    shot.save(out / "screenshot.png")
    return [out / "refs.png", out / "screenshot.png"]


def coins_refs(out):
    sheet = Image.open("hud/out/hud1.png").convert("RGBA")
    board = Image.new("RGBA", (1240, 620), (70, 70, 70, 255))
    board.alpha_composite(sheet.crop((2, 422, 302, 515)).resize((450, 140), Image.LANCZOS), (20, 20))  # the purse
    board.alpha_composite(sheet.crop((14, 432, 84, 505)).resize((140, 146), Image.LANCZOS), (500, 16))  # its coin
    title = Image.open("gen/book/final/title.png").convert("RGBA")
    title.thumbnail((520, 200))
    board.alpha_composite(title, (680, 10))
    card = Image.open("gen/book/final/cardChosen.png").convert("RGBA")
    card.thumbnail((560, 140))
    board.alpha_composite(card, (20, 200))
    button = Image.open("out/frame_button_gold.png").convert("RGBA")
    button.thumbnail((420, 120))
    board.alpha_composite(button, (640, 230))
    round_button = Image.open("gen/guide/final/teleport.png").convert("RGBA").resize((230, 230), Image.LANCZOS)
    board.alpha_composite(round_button, (20, 370))
    window = Image.open("out/frame_window.png").convert("RGBA")
    window.thumbnail((560, 240))
    board.alpha_composite(window, (300, 370))
    board.save(out / "refs.png")
    return [out / "refs.png"]


COIN = ("shiny gold coins exactly like the reference coin (round, polished gold, a raised four-point star stamped "
        "in the middle)")

def shop_refs(out):
    """The Coin Shop's board, with two of its pack pictures beside it: the shop's new pictures are their siblings."""
    board = Image.open(coins_refs(out)[0]).convert("RGBA")
    big = Image.new("RGBA", (board.width + 420, board.height), (70, 70, 70, 255))
    big.alpha_composite(board, (0, 0))
    for i, name in enumerate(("chest", "vault")):
        pack = Image.open(f"gen/coins/final/{name}.png").convert("RGBA").resize((300, 300), Image.LANCZOS)
        big.alpha_composite(pack, (board.width + 60, 10 + i * 305))
    big.save(out / "refs.png")
    return [out / "refs.png"]


def meta_refs(out):
    """Four of the shop set's round buttons, the HUD sheet's three menu icons, and the Coin Shop's cards, button and
    ribbon: what the new pieces must sit beside."""
    board = Image.new("RGBA", (1500, 640), (70, 70, 70, 255))
    x = 20
    for name in ("btnShop", "btnRebirth", "btnCodes", "btnStats"):
        board.alpha_composite(Image.open(f"gen/shop/final/{name}.png").convert("RGBA").resize((200, 200), Image.LANCZOS), (x, 20))
        x += 215
    sheet = Image.open("hud/out/hud1.png").convert("RGBA")
    icons = sheet.crop((625, 420, 950, 505))
    board.alpha_composite(icons.resize((icons.width * 2, icons.height * 2), Image.LANCZOS), (890, 30))
    x = 20
    for name, w in (("card", 250), ("cardHot", 265), ("button", 420), ("ribbon", 420)):
        im = Image.open(f"gen/coins/final/{name}.png").convert("RGBA")
        im.thumbnail((w, 370))
        board.alpha_composite(im, (x, 250))
        x += im.width + 30
    board.save(out / "refs.png")
    return [out / "refs.png"]


def gear_refs(out):
    """Four of the shop set's pictures, its Stats button and title, and the meta set's tile: the gear screen's slot
    pictures, padlock, essence and title are their siblings."""
    board = Image.new("RGBA", (1500, 700), (70, 70, 70, 255))
    x = 20
    for name in ("holster", "skywalker", "xp2x", "bundleStarter"):
        board.alpha_composite(Image.open(f"gen/shop/final/{name}.png").convert("RGBA").resize((260, 260), Image.LANCZOS), (x, 20))
        x += 280
    board.alpha_composite(Image.open("gen/shop/final/btnStats.png").convert("RGBA").resize((220, 220), Image.LANCZOS), (1150, 40))
    title = Image.open("gen/shop/final/titleStats.png").convert("RGBA")
    title.thumbnail((700, 300))
    board.alpha_composite(title, (20, 330))
    tile = Image.open("gen/meta/final/tile.png").convert("RGBA").resize((300, 309), Image.LANCZOS)
    board.alpha_composite(tile, (800, 330))
    board.save(out / "refs.png")
    return [out / "refs.png"]


ICON = ("A round game menu button icon on its own, chunky and glossy, readable at a very small size, with a dark purple "
        "outline, in the style of the reference's round buttons and coin: ")
GEAR = ("A game item picture for an equipment slot, on its own, chunky and cute, readable at a very small size, seen from "
        "slightly above and the front, in exactly the painted style of the reference's item pictures: ")
PICTURE = "A shop picture for one item for sale, chunky and cute, readable at a small size, seen from slightly above: "


ROUND = (", on a round glossy violet button face in exactly the same frame as the reference's round buttons: a polished "
         "gold ring with four small purple gems at top, bottom, left and right. The picture fills the face.")
PLAIN = (" Perfectly rectangular with straight, even edges and four matching corners; the inside plain, dark and evenly "
         "lit, so a picture and light text can be laid over every part of it.")

SETS = {
    "gear": {
        "refs": gear_refs,
        "final": {"titleGear": 768, "head": 384, "wings": 384, "robe": 384, "boots": 384, "grimoire": 384, "amulet": 384,
                  "ring": 384, "cape": 384, "weapon": 384, "padlock": 256, "essence": 256},
        "round": {"head", "wings", "robe", "boots", "grimoire", "amulet", "ring", "cape", "weapon", "padlock", "essence"},
        "resolution": "1K",
        "pieces": {
            "titleGear": ("21:9", "TEXT: Title lettering, on its own: the words 'Wizard Gear' in ornate gold blackletter "
                          "(gothic) calligraphy with a dark outline, exactly as spelled, between two small gold stars, "
                          "with thin gold filigree flourishes above and below, in exactly the style of the 'Wizard Stats' "
                          "title in the reference."),
            "head": ("1:1", GEAR + "a tall pointed wizard hat of deep violet felt with a wide brim, a gold band with a "
                     "small purple gem and two tiny gold stars on its cone, its tip bent over a little."),
            "wings": ("1:1", GEAR + "a pair of magical wings: four delicate crystal fairy wings of glowing violet and "
                      "turquoise glass with gold veins and tiny sparkles, spread open, seen from behind."),
            "robe": ("1:1", GEAR + "a wizard's robe laid out flat: a long deep green and violet robe with wide sleeves, "
                     "gold trim along the hem and cuffs, a gold clasp at the collar and a brown leather belt."),
            "boots": ("1:1", GEAR + "a pair of sturdy wizard boots of warm brown leather with turned-down cuffs, gold "
                      "buckles and a small violet gem on each, standing side by side."),
            "grimoire": ("1:1", GEAR + "a grimoire: a thick spell tome bound in brown leather with ornate gold corners and "
                         "clasp, a glowing blue crystal set in its cover and a red ribbon bookmark."),
            "amulet": ("1:1", GEAR + "an amulet: a round gold pendant on a fine gold chain, a glowing eight-point star of "
                       "pale blue crystal set in its middle, small violet gems around its rim."),
            "ring": ("1:1", GEAR + "a magic ring: a polished gold band set with one big glowing sapphire-blue gem, two tiny "
                     "violet gems beside it and fine engraved runes on the band."),
            "cape": ("1:1", GEAR + "a wizard cape hanging open: deep royal-blue cloth with a gold trim and a gold clasp with "
                     "a violet gem at the collar, its hem gently flowing."),
            "weapon": ("1:1", GEAR + "a magic wand and a magic staff crossed: a slim wooden wand with a gold tip and a "
                       "tall gnarled staff with a glowing violet crystal at its top, crossed in an X."),
            "padlock": ("1:1", "A small glossy game icon on its own: a chunky polished gold padlock with a rounded "
                        "shackle and a deep purple gem set where the keyhole would be, a dark purple outline, readable at "
                        "a very small size."),
            "essence": ("1:1", "A small glossy game currency icon on its own, the sibling of the reference's gold coin: "
                        "arcane essence, a cluster of three sharp glowing violet-magenta crystal shards rising from one "
                        "point, bright white-pink light at their heart, a few tiny sparkles, a dark purple outline, "
                        "readable at a very small size."),
        },
    },
    "meta": {
        "refs": meta_refs,
        "final": {"btnSpellbook": 256, "btnRunes": 256, "btnQuests": 256, "btnMenu": 256, "tab": 512, "tabOn": 512,
                  "tile": 512, "tileHot": 512, "row": 1024, "check": 192},
        "round": {"btnSpellbook", "btnRunes", "btnQuests", "btnMenu", "check"},
        "resolution": "1K",
        "pieces": {
            "btnSpellbook": ("1:1", ICON + "the spellbook: the closed purple leather spell tome from the reference, with "
                             "gold corners, a violet diamond gem on its cover and a red ribbon bookmark, lit warmly so it "
                             "stands out from the face" + ROUND),
            "btnRunes": ("1:1", ICON + "runes: the golden rune emblem from the reference, an ornate eight-point gold badge "
                         "with an amber diamond pattern, glowing" + ROUND),
            "btnQuests": ("1:1", ICON + "quests: the cream parchment scroll from the reference, with a short checklist and "
                          "one big dark check mark" + ROUND),
            "btnMenu": ("1:1", ICON + "the main menu: four chunky rounded gold tiles in a two by two grid, each set with "
                        "a tiny purple gem, with a small four-point star sparkle" + ROUND),
            "tab": ("4:1", "A game window tab, not chosen, on its own: a wide plaque with gently rounded corners of dark "
                    "plum-violet velvet with a faint diamond quilting, in a slim aged-gold rim with a tiny filigree curl "
                    "at its left and right ends. Calm and dim." + PLAIN),
            "tabOn": ("4:1", "A game window tab, chosen, on its own: a wide plaque with gently rounded corners, its face a "
                      "bright royal-violet lit from within with a soft golden glow rising from its lower edge, in a "
                      "thicker polished gold rim with a filigree curl at its left and right ends and one small amber gem "
                      "at the middle of its top edge." + PLAIN),
            "tile": ("1:1", "A square shop tile for one item for sale, the square sibling of the reference's tall violet "
                     "card: deep plum-violet velvet with a faint diamond quilting, framed by a slim polished gold border "
                     "with ornate filigree corners and a small purple gem at the middle of the top edge. Perfectly "
                     "square." + PLAIN),
            "tileHot": ("1:1", "A square shop tile for the chosen or best item, the square sibling of the reference's "
                        "glowing card: rich royal-violet velvet with a warm golden radiance glowing up from its lower "
                        "middle, a brighter, slightly thicker polished gold border with ornate filigree corners and an "
                        "amber gem at the middle of the top edge, a few tiny golden sparkles along the border. Perfectly "
                        "square." + PLAIN),
            "row": ("4:1", "A wide horizontal list row plate for a game window, on its own: dark plum-violet velvet with "
                    "a faint diamond quilting, in a slim polished gold border with a small filigree bracket in each "
                    "corner. No gems." + PLAIN),
            "check": ("1:1", "A small round seal on its own: a glossy emerald-green gem disc in a polished gold rim, "
                      "with one bold white check mark across it. Readable at a very small size."),
        },
    },
    "shop": {
        "refs": shop_refs,
        "final": {"vip": 512, "coins2x": 512, "xp2x": 512, "holster": 512, "skywalker": 512,
                  "potionCoins": 512, "potionXp": 512, "potionMega": 512,
                  "bundleStarter": 512, "bundleHero": 512, "bundleLegend": 512,
                  "btnShop": 256, "btnDaily": 256, "btnRebirth": 256, "btnStats": 256, "btnCodes": 256, "btnInvite": 256,
                  "btnGift": 256, "power": 256, "sigil": 512,
                  "titleShop": 768, "titleRebirth": 768, "titleDaily": 768, "titleStats": 768, "titleCodes": 768},
        "round": {"vip", "coins2x", "xp2x", "holster", "skywalker", "potionCoins", "potionXp", "potionMega",
                  "bundleStarter", "bundleHero", "bundleLegend", "btnShop", "btnDaily", "btnRebirth", "btnStats",
                  "btnCodes", "btnInvite", "btnGift", "power", "sigil"},
        "resolution": "1K",
        "pieces": {
            "vip": ("1:1", PICTURE + "a VIP pass: a magnificent golden royal crown set with violet and amber gems, resting "
                    "on a plump royal-purple velvet cushion with gold tassels, bright golden sparkles and a soft golden "
                    "glow around it. Luxurious and exclusive."),
            "coins2x": ("1:1", PICTURE + "a double coins pass: two giant " + COIN + " standing side by side, one slightly "
                        "behind the other, wrapped by a swirling ribbon of golden magic light that seems to copy one into "
                        "the other, small coins and sparkles around them."),
            "xp2x": ("1:1", PICTURE + "a double experience pass: an open glowing spellbook with two bright violet-blue "
                     "magic stars rising out of its pages, one twinning the other, swirls of arcane light and tiny stars."),
            "holster": ("1:1", PICTURE + "an arcane holster pass: a rich brown leather wizard's belt holster with polished "
                        "gold buckles holding three different magic wands (one with a purple crystal, one with a gold star, "
                        "one of white wood), a faint violet glow."),
            "skywalker": ("1:1", PICTURE + "a sky walker pass: a pair of elegant magical boots with small white feathered "
                          "wings at the ankles, floating above a soft white cloud, a ring of pale blue magic under them "
                          "and a few drifting feathers."),
            "potionCoins": ("1:1", PICTURE + "a coin potion: a round glass flask with a cork stopper sealed in gold, full "
                            "of shimmering liquid gold with tiny gold star coins floating inside, a soft golden glow."),
            "potionXp": ("1:1", PICTURE + "an experience potion: a tall glass flask with a gold-capped stopper, full of "
                         "glowing violet-blue liquid with tiny stars drifting in it, magic sparkles rising from it."),
            "potionMega": ("1:1", PICTURE + "a mega potion: a large ornate crystal flask with a crown-shaped gold "
                           "stopper and gold filigree, its liquid swirling half liquid gold and half glowing violet, "
                           "radiant light and sparkles bursting around it. Grand and powerful."),
            "bundleStarter": ("1:1", PICTURE + "a starter bundle: a small cute wooden treasure chest bound in gold, lid "
                              "open, with a neatly folded pale ice-blue cape with a silver snowflake on top of it, a few "
                              + COIN + " spilling out and a small glowing violet potion beside it, tied with a red ribbon."),
            "bundleHero": ("1:1", PICTURE + "a hero bundle: a sturdy treasure chest bound in steel and gold, lid open, "
                           "with a folded storm-grey cape with a glowing lightning bolt emblem draped over its edge, "
                           "heaps of " + COIN + ", two glowing potions, crackling blue lightning sparks around it."),
            "bundleLegend": ("1:1", PICTURE + "a legendary bundle: a magnificent ornate chest of dark violet lacquered "
                             "wood with heavy gold filigree, lid wide open, a black-violet cape with glowing violet runes "
                             "spilling out of it, mountains of " + COIN + " and violet gems, three glowing potions, "
                             "dramatic golden light rays and magic sparkles bursting behind it. Epic and radiant."),
            "btnShop": ("1:1", ICON + "a shop: a small striped purple and white market awning over a gold coin bag "
                        "with a star, on a round gold-rimmed violet button face."),
            "btnDaily": ("1:1", ICON + "daily rewards: a wrapped gift box with a purple ribbon and a gold calendar tag "
                         "with a star, on a round gold-rimmed violet button face."),
            "btnRebirth": ("1:1", ICON + "rebirth: a glowing golden phoenix rising inside a circular arrow of violet "
                           "magic, on a round gold-rimmed violet button face."),
            "btnStats": ("1:1", ICON + "player stats: a heater shield of gold and purple with a crossed wand and a "
                         "heart gem, on a round gold-rimmed violet button face."),
            "btnCodes": ("1:1", ICON + "redeem codes: a rolled parchment scroll with a red wax seal and a small gold key, "
                         "on a round gold-rimmed violet button face."),
            "btnInvite": ("1:1", ICON + "invite friends: two small wizard hats side by side, one purple and one blue, "
                          "with a glowing green plus sign, on a round gold-rimmed violet button face."),
            "btnGift": ("1:1", ICON + "a playtime gift: a gold-wrapped present box with a big violet bow, glowing, "
                        "on a round gold-rimmed violet button face."),
            "power": ("1:1", "A small glossy game icon on its own: a bright gold lightning bolt inside a four-point star "
                      "of white-gold light, a dark purple outline, readable at a very small size."),
            "sigil": ("1:1", "A large glowing magic emblem on its own: a golden phoenix with spread wings rising inside "
                      "two concentric rings of violet runes and an inner ring of gold, radiant light at its heart, "
                      "sparkles. Symmetrical, majestic."),
            "titleShop": ("21:9", "TEXT: Title lettering, on its own: the word 'Shop' in ornate gold blackletter (gothic) "
                          "calligraphy with a dark outline, exactly as spelled, between two small gold star coins, with a "
                          "thin gold filigree flourish and a small star centred above the word and another flourish below "
                          "it, in exactly the style of the 'Coin Shop' title in the reference."),
            "titleRebirth": ("21:9", "TEXT: Title lettering, on its own: the word 'Rebirth' in ornate gold blackletter "
                             "(gothic) calligraphy with a dark outline, exactly as spelled, between two small gold stars, "
                             "with thin gold filigree flourishes above and below, in exactly the style of the 'Coin Shop' "
                             "title in the reference."),
            "titleDaily": ("21:9", "TEXT: Title lettering, on its own: the words 'Daily Rewards' in ornate gold "
                           "blackletter (gothic) calligraphy with a dark outline, exactly as spelled, between two small "
                           "gold stars, with thin gold filigree flourishes above and below, in exactly the style of the "
                           "'Coin Shop' title in the reference."),
            "titleStats": ("21:9", "TEXT: Title lettering, on its own: the words 'Wizard Stats' in ornate gold "
                           "blackletter (gothic) calligraphy with a dark outline, exactly as spelled, between two small "
                           "gold stars, with thin gold filigree flourishes above and below, in exactly the style of the "
                           "'Coin Shop' title in the reference."),
            "titleCodes": ("21:9", "TEXT: Title lettering, on its own: the word 'Codes' in ornate gold blackletter "
                           "(gothic) calligraphy with a dark outline, exactly as spelled, between two small gold stars, "
                           "with thin gold filigree flourishes above and below, in exactly the style of the 'Coin Shop' "
                           "title in the reference."),
        },
    },
    "coins": {
        "refs": coins_refs,
        "final": {"pouch": 512, "sack": 512, "chest": 512, "hoard": 512, "vault": 512, "card": 768, "cardHot": 768,
                  "ribbon": 768, "button": 768, "title": 768, "panel": 1024},
        "round": {"pouch", "sack", "chest", "hoard", "vault"},
        "resolution": "1K",
        "resolutions": {"panel": "2K"},
        "pieces": {
            "pouch": ("1:1", "A shop icon of a small pack of coins: a little drawstring pouch of deep purple velvet tied "
                      "with a gold cord, plump with coins, with a few " + COIN + " spilling out in front of it. Seen "
                      "from slightly above, chunky and cute, readable at a small size."),
            "sack": ("1:1", "A shop icon of a medium pack of coins: a big plump sack of warm brown leather and canvas "
                     "with a gold drawstring, its mouth open and overflowing with a heap of " + COIN + ", more coins "
                     "tumbling around its base and one small purple gem among them. Chunky and cute, readable small."),
            "chest": ("1:1", "A shop icon of a large pack of coins: an open wooden treasure chest bound with polished "
                      "gold bands and small purple gem studs, its lid thrown back, piled high above the rim with " + COIN
                      + ", a soft warm golden glow rising out of it and a few coins on the ground in front. Chunky and "
                      "cute, readable small."),
            "hoard": ("1:1", "A shop icon of a huge pack of coins, a dragon's hoard: a great mountain of " + COIN + " "
                      "with violet and sapphire gems, a gold goblet and a small gold crown resting on top, a curled "
                      "emerald dragon tail wrapped around the foot of the pile, twinkling sparkles. Chunky and cute, "
                      "readable small."),
            "vault": ("1:1", "A shop icon of the biggest pack of coins, an archmage's vault: a magnificent ornate chest "
                      "of dark violet lacquered wood with heavy gold filigree and a glowing violet arcane rune seal, "
                      "lid wide open and overflowing with " + COIN + " and violet gems, tall stacks of the same coins "
                      "on both sides, a glowing crystal orb on top and bright golden light rays and magic sparkles "
                      "bursting out behind it. Grand and radiant, readable small."),
            "card": ("3:4", "A tall vertical shop card for one item for sale: a deep plum-violet velvet panel with a "
                     "faint diamond quilting, framed by a slim polished gold border with ornate filigree corners and "
                     "a small purple gem at the middle of the top and bottom edges. Perfectly rectangular with "
                     "straight even edges. The inside is plain, dark and evenly lit so a picture and light text can be "
                     "laid over it."),
            "cardHot": ("3:4", "The same tall vertical shop card as a highlighted best offer: a rich royal-violet "
                        "velvet panel with a warm golden radiance glowing up from its lower middle, a brighter, "
                        "slightly thicker polished gold border with ornate filigree corners and amber gems at the "
                        "middle of the top and bottom edges, a few tiny golden sparkles along the border. Perfectly "
                        "rectangular with straight even edges; the inside plain so a picture and light text can go on "
                        "it."),
            "ribbon": ("4:1", "A horizontal banner ribbon with folded swallow-tail ends at both sides: glossy crimson "
                       "satin with a thin gold edge along the top and bottom. Straight and flat, plain and empty in the "
                       "middle so light text can be printed on it."),
            "button": ("4:1", "A wide rounded buy button: a glossy emerald-green gem face with a soft highlight along "
                       "the top, a polished gold bevelled rim and tiny filigree ends at the left and right, like the "
                       "gold button in the reference but green. Plain and empty in the middle so white text can be "
                       "printed on it."),
            "title": ("21:9", "TEXT: Title lettering, on its own: the words 'Coin Shop' in ornate gold blackletter "
                      "(gothic) calligraphy with a dark outline, exactly as spelled, between two small gold star coins "
                      "like the reference coin, with a thin gold filigree flourish and a small star centred above the "
                      "words and another flourish below them, in exactly the style of the 'Wands & Staffs' title in "
                      "the reference."),
            "panel": ("16:9", "A large window panel for a shop screen, in the style of the reference window: the inside "
                      "is deep dark plum-indigo velvet with a very faint pattern of tiny gold stars, framed by an "
                      "ornate polished gold and brass border with filigree corner pieces at all four corners and a "
                      "small purple gem in each corner. Perfectly rectangular with straight even edges and four "
                      "matching corners; the border slim so nearly all of the panel is plain dark velvet, evenly lit "
                      "so cards can be laid over every part of it."),
        },
    },
    "goals": {
        "refs": goals_refs,
        "final": {"panel": 1024},
        "round": set(),
        "resolution": "2K",
        "pieces": {
            "panel": ("4:3", "The parchment panel in the references (the HUD's goals panel in the screenshot, and the "
                      "parchment sprite on the first board), redrawn as a clean, crisp, high-detail game UI panel and "
                      "slightly wider: a flat sheet of warm cream parchment with a faint paper grain, framed by a slim "
                      "aged-brass and gold border with compact ornate filigree corner brackets at all four corners, "
                      "each with a small round brass rivet, and a fine dark-brown inner line just inside the border. "
                      "Perfectly rectangular with straight, even edges and four matching corners. The inside is plain, "
                      "flat and evenly lit, with no stains, scrolls, curls or ornaments, so icons and dark text can be "
                      "laid over every part of it; the border and corners are slim so nearly all of the panel is "
                      "empty parchment."),
        },
    },
    "guide": {
        "refs": hud_refs,
        "final": {"card": 1024, "chip": 384, "okbutton": 768, "teleport": 512, "shield": 512},
        "round": {"teleport", "shield"},
        "pieces": {
            "card": ("21:9", "A wide horizontal information panel: a sheet of warm cream parchment with a faint paper "
                     "texture, framed by a thin polished gold border with ornate filigree corner pieces and a small "
                     "purple gem at the middle of the top edge. The inside is plain, light and evenly lit so dark text "
                     "reads clearly on it; the frame is slim so most of the panel is empty parchment."),
            "chip": ("16:9", "A small horizontal key-cap plate for showing a keyboard key: a rounded rectangle of deep "
                     "plum-purple polished stone, slightly raised like a keyboard key, with a thin gold rim. Plain and "
                     "empty in the middle so a light letter can be printed on it."),
            "okbutton": ("4:1", "A wide rounded horizontal button: a glossy warm gold-and-amber face with a soft "
                         "highlight at the top, a thin darker gold bevelled rim and tiny filigree ends. Plain and empty "
                         "in the middle so dark text can be printed on it."),
            "teleport": ("1:1", "A round ability button in the same frame as the reference's round button with the "
                         "running figure: the gold ring with four small purple gems at top, bottom, left and right. The "
                         "glossy face is deep violet and indigo with a soft magical glow, and in the upper middle of the "
                         "face a cream-and-gold emblem of a wizard's blink teleport: a swirling arcane rift on one side "
                         "and a bright four-point star burst on the other, joined by a curved dotted arc arrow. Leave the "
                         "lower quarter of the face calm."),
            "shield": ("1:1", "A round ability button in the same frame as the reference's round button with the "
                       "running figure: the gold ring with four small purple gems at top, bottom, left and right. The "
                       "glossy face is bright sapphire blue with a soft magical glow, and in the upper middle of the "
                       "face a cream-and-gold emblem of a magic heater shield made of glowing hexagon cells with a small "
                       "blue star at its heart. Leave the lower quarter of the face calm."),
        },
    },
    "book": {
        "refs": book_refs,
        "final": {"band": 1024, "card": 768, "cardChosen": 768, "disc": 768, "pedestal": 640, "arrow": 192, "ring": 1024, "title": 768},
        # blank copies of the market's page art, for the Spellbook: edited from the page itself, kept at its size
        "edits": {"blankLeft": "market-book/out/bookLeft.png", "blankRight": "market-book/out/bookRight.png"},
        "round": {"disc", "arrow", "ring"},
        "pieces": {
            "band": ("8:1", "The tab holder from the first reference, on its own: the long horizontal band that runs "
                     "along the top edge of the open book behind the Wands and Staffs tabs, dark brown tooled leather "
                     "with a fine stitched edge, ending at each side in an ornate polished brass corner bracket with a "
                     "rivet. Straight, even and empty along its whole length; no tabs on it."),
            "card": ("4:1", "One list item card from the first reference (like the Set Spark or Bound Amethyst rows), "
                     "empty: a horizontal panel of warm cream parchment with a thin aged-gold border, small ornate "
                     "filigree flourishes in the top-right and bottom-right corners and a faint inner bevel. Plain and "
                     "light inside so a picture and dark text can go on it."),
            "cardChosen": ("4:1", "The selected list item card from the first reference (the Suspended Focus row), "
                           "empty: the same horizontal card but glowing warm gold and amber, a bright polished gold "
                           "border, golden filigree flourishes in the right corners and a few tiny golden sparkles at "
                           "the edges. Plain inside so a picture and dark text can go on it."),
            "disc": ("1:1", "The round star chart in the middle of the astrolabe in the first reference, on its own: a "
                     "perfectly circular disc of deep violet and indigo night sky with soft nebula clouds, faint thin "
                     "gold grid lines and circles like a celestial map, a few gold constellations with small bright "
                     "stars, and a slim gold orbit ellipse. Seen straight on. Nothing outside the circle; no ring "
                     "frame, no wand, no pedestal."),
            "pedestal": ("16:9", "The round display pedestal from the first reference, on its own: a short round "
                         "plinth of pale grey stone with a polished gold rim and small gold rectangular studs around "
                         "its side, a softly glowing golden ring inlaid on its flat top, seen from slightly above. "
                         "Empty, nothing standing on it."),
            "ring": ("1:1", "The gold astrolabe ring around the star chart in the first reference, on its own: a broad "
                     "circular band of polished brass engraved with zodiac signs, with a thin inner rim, four small "
                     "round gems set in it at the diagonals (amber top left, violet top right, blue bottom left, amber "
                     "bottom right) and pointed brass compass spikes sticking out at top, bottom, left, right and the "
                     "four diagonals. Seen straight on, perfectly round and symmetric. The whole centre inside the band "
                     "is empty and fully transparent."),
            "title": ("21:9", "TEXT: The title lettering at the top left of the first reference, on its own: the words "
                      "'Wands & Staffs' in ornate gold blackletter (gothic) calligraphy with a dark outline, exactly as "
                      "spelled, between two small four-point gold stars, with a thin gold filigree flourish and a "
                      "small star centred above the words and another flourish with a star below them, like the "
                      "'Spells Market' title on the sprite sheet."),
            "arrow": ("1:1", "The rotate-left arrow button from the first reference, on its own: a small square "
                      "button of dark brown leather framed in polished gold with slightly rounded corners, with a "
                      "bold gold chevron pointing left in its middle."),
        },
    },
}


def main(name, args):
    spec = SETS[name]
    out = Path("gen") / name
    out.mkdir(parents=True, exist_ok=True)
    if args[:1] == ["--finish"]:
        finish(spec, out, args[1:])
        return
    for piece in [a for a in args if a in spec.get("edits", {})]:
        blank_page(out, piece, spec["edits"][piece])
    args = [a for a in args if a not in spec.get("edits", {})]
    if not args and any(a for a in sys.argv[2:]):
        return
    refs = [data_uri(p) for p in spec["refs"](out)]
    for piece in args or spec["pieces"]:
        aspect, prompt = spec["pieces"][piece]
        style = STYLE
        if prompt.startswith("TEXT: "):  # a title: the one kind of piece whose words are wanted
            prompt, style = prompt[6:], STYLE.replace("Absolutely no text, letters, numbers or watermark.",
                                                       "No other text than the words asked for; no watermark.")
        result = run("google/nano-banana-3/edit", {
            "prompt": prompt, "system_prompt": style, "image_urls": refs, "aspect_ratio": aspect,
            "background": "transparent", "output_format": "png", "num_images": 2,
            "resolution": spec.get("resolutions", {}).get(piece, spec.get("resolution", "1K")),
        })
        for i, image in enumerate(result["images"]):
            path = download(image["url"], out / f"{piece}_{i}.png")
            print(piece, path, Image.open(path).size)


def blank_page(out, piece, source):
    """The page with its painted list frame or astrolabe removed: plain parchment, same cover, same size."""
    page = Image.open(source)
    result = run("google/nano-banana-3/edit", {
        "prompt": "Edit this open-book page: remove everything painted on the parchment (the dark wooden list frame "
                  "and the gold astrolabe with its zodiac ring, gems, spikes, central picture frame and glowing runes), "
                  "and fill those areas with the same plain warm parchment and paper texture as the rest of the page. "
                  "Keep the page's corner flourishes, the leather cover edge, the gold corner pieces, the red gems and "
                  "the clasp exactly as they are, at exactly the same size, position and framing.",
        "image_urls": [data_uri(source)], "background": "transparent", "output_format": "png",
        "resolution": "2K", "num_images": 2,
    })
    for i, image in enumerate(result["images"]):
        path = download(image["url"], out / f"{piece}_{i}.png")
        Image.open(path).convert("RGBA").resize(page.size, Image.LANCZOS).save(path)  # back to the page's own size
        print(piece, path, page.size)


def finish(spec, out, picks):
    (out / "final").mkdir(exist_ok=True)
    for pick in picks:
        piece, take = pick.split("=")
        im = Image.open(out / f"{piece}_{take}.png").convert("RGBA")
        if piece in spec.get("edits", {}):  # a page keeps its size and margins
            im.save(out / "final" / f"{piece}.png")
            print(piece, im.size)
            continue
        box = im.getchannel("A").point(lambda a: 255 if a > 12 else 0).getbbox()
        im = im.crop((box[0] - 4, box[1] - 4, box[2] + 4, box[3] + 4))
        if piece in spec["round"]:
            side = max(im.size)
            sq = Image.new("RGBA", (side, side))
            sq.alpha_composite(im, ((side - im.width) // 2, (side - im.height) // 2))
            im = sq
        scale = spec["final"][piece] / max(im.size)
        im = im.resize((round(im.width * scale), round(im.height * scale)), Image.LANCZOS)
        im.save(out / "final" / f"{piece}.png")
        print(piece, im.size)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2:])
