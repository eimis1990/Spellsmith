"""Uploads the Shop's generated art (gen_ui.py's "shop" set, assets/ui/gen/shop/final/, and since 2026-12-14 its "meta"
set, gen/meta/final/, and since 2026-12-16 its "gear" set, gen/gear/final/) through the Studio MCP's upload_image and writes the ids into
src/StarterPlayerScripts/Spellsmith/SpellsmithClient/ShopArt.luau.

    cd assets/ui
    python ../../tools/ui_art/upload_shop_art.py <studio id>

An id already in ShopArt.luau is kept (empty it to upload a new picture). Uploads are permanent images on the account
Studio is signed in to.
"""
import functools
import http.server
import json
import re
import subprocess
import sys
import threading
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
MODULE = ROOT / "src/StarterPlayerScripts/Spellsmith/SpellsmithClient/ShopArt.luau"
GEN = Path("gen")  # served whole: a piece is <set>/final/<piece>.png
PORT = 34881
# the gen_ui piece behind each ShopArt key (the shop set's unless it names its set)
PIECES = {"btnSpellbook": "meta/btnSpellbook", "btnRunes": "meta/btnRunes", "btnQuests": "meta/btnQuests",
          "btnMenu": "meta/btnMenu", "tab": "meta/tab", "tabOn": "meta/tabOn", "tile": "meta/tile",
          "tileHot": "meta/tileHot", "row": "meta/row", "rowHot": "meta/rowHot",
          "VIP": "vip", "Coins2x": "coins2x", "XP2x": "xp2x", "Holster": "holster", "SkyWalker": "skywalker",
          "Coins30": "potionCoins", "XP30": "potionXp", "Mega": "potionMega", "Starter": "bundleStarter",
          "Hero": "bundleHero", "Legend": "bundleLegend", "btnShop": "btnShop", "btnDaily": "btnDaily",
          "btnRebirth": "btnRebirth", "btnStats": "btnStats", "btnCodes": "btnCodes", "btnInvite": "btnInvite",
          "btnGift": "btnGift", "power": "power", "sigil": "sigil", "titleShop": "titleShop",
          "titleRebirth": "titleRebirth", "titleDaily": "titleDaily", "titleStats": "titleStats", "titleCodes": "titleCodes",
          # the Wizard Gear window (gen_ui.py's "gear" set, 2026-12-16)
          "titleGear": "gear/titleGear", "slotHead": "gear/head", "slotWings": "gear/wings", "slotRobe": "gear/robe",
          "slotBoots": "gear/boots", "slotGrimoire": "gear/grimoire", "slotAmulet": "gear/amulet", "slotRing": "gear/ring",
          "slotCape": "gear/cape", "slotWeapon": "gear/weapon", "padlock": "gear/padlock", "essence": "gear/essence",
          "capeTint": "gear/capeTint"}  # capeTint: the cape picture in light greys (made from it with Pillow), tinted per cape


def served(key):
    """gen/<set>/final/<piece>.png, as a path under GEN."""
    piece = PIECES[key]
    group, name = piece.split("/") if "/" in piece else ("shop", piece)
    return f"{group}/final/{name}.png"


def main(studio):
    text = MODULE.read_bytes().decode("utf-8")
    have = dict(re.findall(r'^\s*(\w+) = "(rbxassetid://\d+)",', text, re.M))
    todo = [k for k in PIECES if k not in have and (GEN / served(k)).exists()]
    handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=str(GEN))
    server = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    try:
        for i in range(0, len(todo), 8):
            batch = todo[i:i + 8]
            urls = [f"http://127.0.0.1:{PORT}/{served(k)}" for k in batch]
            out = subprocess.run([sys.executable, str(HERE / "studio_mcp.py"), "upload_image",
                                  json.dumps({"studio_id": studio, "imagePaths": urls})], capture_output=True, text=True, timeout=900)
            lines = out.stdout.strip().splitlines()
            try:
                res = json.loads(lines[-1])
            except (ValueError, IndexError):
                print("batch failed:", out.stdout[-300:], out.stderr[-300:])
                continue
            for k, u in zip(batch, urls):
                if str(res.get(u, "")).startswith("rbxassetid://"):
                    have[k] = res[u]
                    print(k, have[k], flush=True)
                else:
                    print("no id for", k, res.get(u))
    finally:
        server.shutdown()
    for k, v in have.items():
        text = re.sub(rf'^(\s*{k} = )"[^"]*",', rf'\g<1>"{v}",', text, flags=re.M)
    MODULE.write_bytes(text.encode("utf-8"))
    print("wrote", MODULE, len(have), "ids")


if __name__ == "__main__":
    main(sys.argv[1])
