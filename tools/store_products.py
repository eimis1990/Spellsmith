"""Makes the Shop's game passes and developer products on Roblox and writes their ids into Config (wiki/concepts/shop.md).

    python tools/store_products.py <studio id>            # says what it would make
    python tools/store_products.py <studio id> --create   # makes them

It goes through Studio's Open Cloud tool (the Studio MCP's open_cloud_invoke), which needs, in Studio's Assistant
Settings -> MCP Permissions, the scopes game-pass:read and :write, developer-product:read and :write, and an upload
folder that holds assets/ui/gen. It works on each entry of Config.Passes, Config.Boosts and Config.Bundles whose passId
or productId is 0, and looks it up on Roblox by name first: if one exists already (from a run that was cut short), its
id is used and no second one is made, because Roblox cannot delete a developer product. A new one goes on sale at its
robux price with managed pricing off. It takes its name from Config, its description from DESCRIPTIONS below, and its
icon from the Shop's pictures: a pass uses its round badge from tools/ui_art/pass_icons.py (Roblox trims pass icons
to a circle), and a product uses its picture as it is. The id goes into Config.luau as soon as Roblox answers.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/ui_art"))
from studio_mcp import call  # noqa: E402

CONFIG = ROOT / "src/ReplicatedStorage/Spellsmith/Config.luau"
PICTURES = ROOT / "assets/ui/gen/shop/final"
BADGES = ROOT / "assets/ui/gen/shop/pass_icons"
# the Shop picture behind each Config id (as in upload_shop_art.py)
PIECES = {"VIP": "vip", "Coins2x": "coins2x", "XP2x": "xp2x", "Holster": "holster", "SkyWalker": "skywalker",
          "Coins30": "potionCoins", "XP30": "potionXp", "Mega": "potionMega", "Starter": "bundleStarter",
          "Hero": "bundleHero", "Legend": "bundleLegend"}
POTION_TIME = "The time only runs while you are in the game, and more potions add their minutes."
DESCRIPTIONS = {
    "VIP": "+25% coins and XP from enemies, missions and quests, a gold crown and a gold name over your head, and "
           "double coins from the daily login rewards. Yours for good.",
    "Coins2x": "Double coins from enemies, missions and quests. Stacks with Coin Potions and VIP. Yours for good.",
    "XP2x": "Double XP from enemies, missions and quests: level up and reach your next rebirth twice as fast. "
            "Yours for good.",
    "Holster": "Carry one more wand or staff into battle and swap between them. Yours for good.",
    "SkyWalker": "Levitate 3 seconds longer, and levitation is ready again 2 seconds sooner. Yours for good.",
    "Coins30": "Double coins for 30 minutes of play. " + POTION_TIME,
    "XP30": "Double XP for 30 minutes of play. " + POTION_TIME,
    "Mega": "Double coins and double XP for 2 hours of play. " + POTION_TIME,
    "Starter": "3,000 coins, the Frostweave Cape and 30 minutes of double coins and XP. One per wizard.",
    "Hero": "10,000 coins, the Stormcaller Cloak and 1 hour of double coins and XP. One per wizard.",
    "Legend": "30,000 coins, the Void Shroud and 3 hours of double coins and XP. One per wizard.",
}
ENTRY = re.compile(r'\{ id = "(\w+)", name = "([^"]+)",[^\n]*?robux = (\d+), (passId|productId) = (\d+)')


def text_of(reply):
    if "error" in reply:
        raise RuntimeError(json.dumps(reply["error"]))
    parts = reply.get("result", {}).get("content", [])
    return "".join(p.get("text", "") for p in parts if p.get("type") == "text")


def body_json(text):
    """The tool answers with a status line and the response body; return the body's JSON."""
    start = text.find("{")
    if start < 0 or " 200 " not in text.split("\n", 1)[0]:
        raise RuntimeError(text[:800])
    return json.loads(text[start:])


def cloud(studio, method, endpoint, scope, body=None, files=None):
    args = {"studio_id": studio, "method": method, "endpoint": endpoint, "scopes": [scope]}
    if body is not None:
        args["body"] = body
    if files:
        args["files"] = files
    return body_json(text_of(call("open_cloud_invoke", args)))


def universe_of(studio):
    for s in json.loads(text_of(call("list_roblox_studios", {})))["studios"]:
        if s["id"] == studio:
            return s["universeId"]
    raise SystemExit(f"no Studio {studio} open")


def listed(studio, endpoint, scope, key):
    """Every pass or product of the experience, by name."""
    out, token = {}, ""
    while True:
        page = cloud(studio, "GET", endpoint + "?pageSize=50" + (f"&pageToken={token}" if token else ""), scope)
        for item in page[key]:
            out[item["name"]] = item
        token = page.get("nextPageToken")
        if not token:
            return out


def write_id(cid, field, value):
    text = CONFIG.read_bytes().decode("utf-8")
    line = re.search(r'\{ id = "' + cid + r'",[^\n]*', text)
    new = line.group(0).replace(f"{field} = 0", f"{field} = {value}", 1)
    assert new != line.group(0), cid
    CONFIG.write_bytes((text[:line.start()] + new + text[line.end():]).encode("utf-8"))


def main(studio, create):
    universe = universe_of(studio)
    todo = [m.groups() for m in ENTRY.finditer(CONFIG.read_bytes().decode("utf-8")) if m.group(5) == "0"]
    if not todo:
        print("every pass and product in Config has its id")
        return
    passes = listed(studio, f"/game-passes/v1/universes/{universe}/game-passes/creator", "game-pass:read",
                    "gamePasses")
    products = listed(studio, f"/developer-products/v2/universes/{universe}/developer-products/creator",
                      "developer-product:read", "developerProducts")
    for cid, name, robux, field, _ in todo:
        is_pass = field == "passId"
        have = (passes if is_pass else products).get(name)
        icon = (BADGES if is_pass else PICTURES) / f"{PIECES[cid]}.png"
        if have:
            got = have["gamePassId" if is_pass else "productId"]
            print(f"{name}: on Roblox already as {got}, written to Config")
            write_id(cid, field, got)
            continue
        if not icon.exists():
            raise SystemExit(f"{icon} is missing (run tools/ui_art/pass_icons.py for the passes)")
        kind = "game pass" if is_pass else "developer product"
        if not create:
            print(f"would make the {kind} {name!r} at {robux} Robux, icon {icon.name}: {DESCRIPTIONS[cid]}")
            continue
        body = {"name": name, "description": DESCRIPTIONS[cid], "isForSale": "true", "price": robux,
                "isManagedPricingEnabled": "false"}
        if is_pass:
            body["isTrialEnabled"] = "false"
            made = cloud(studio, "POST", f"/game-passes/v1/universes/{universe}/game-passes", "game-pass:write",
                         body, [{"name": "imageFile", "path": str(icon), "contentType": "image/png"}])
            got, art = made["gamePassId"], made.get("iconAssetId")
        else:
            made = cloud(studio, "POST", f"/developer-products/v2/universes/{universe}/developer-products",
                         "developer-product:write", body,
                         [{"name": "imageFile", "path": str(icon), "contentType": "image/png"}])
            got, art = made["productId"], made.get("iconImageAssetId")
        price = (made.get("priceInformation") or {}).get("defaultPriceInRobux")
        print(f"{name}: made the {kind} {got} at {price} Robux, on sale {made.get('isForSale')}, icon {art}")
        write_id(cid, field, got)


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main(sys.argv[1], "--create" in sys.argv[2:])
