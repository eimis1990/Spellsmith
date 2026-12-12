"""Copies of the wand and staff effect sprites that a UI image can draw: for the shop's particle layer.

    python tools/vfx/shop_particle_sprites.py <studio id>

The shop and the item reveal draw an item's particles as ImageLabels over its ViewportFrame copy
(src/.../SpellsmithClient/PreviewParticles.luau). Most effect sprites are drawn on black and rely on the emitter's
LightEmission (additive blending) to hide it; an ImageLabel blends normally, so it would show the black square. A
script cannot read those sprites' pixels (AssetService refuses assets the place does not own), so this:

1. lays out every sprite used by an emitter on the shop's rack (Workspace.Map.Lobby.WandsMarket.stall_goods_wands) at
   256 px on a black ScreenGui, in a running playtest's Client datamodel, through the Studio MCP;
2. captures the screen;
3. turns each sprite's brightness into alpha (alpha = its brightest channel, colour = colour / alpha), which over a
   dark background looks as the additive sprite does, and writes assets/vfx/shop_particles/<sprite id>.png.

Upload those with the Studio MCP's upload_image (served on localhost, as tools/ui_art/upload_all.py does) and put the
ids in PreviewParticles.luau's UI_SPRITE table. The PNGs are made from the owner's VFX packs: assets/vfx/ is
git-ignored and they must never be committed (AGENTS.md, Git).
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

REPO = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO / "tools" / "ui_art"))
from studio_mcp import call  # noqa: E402

OUT = REPO / "assets" / "vfx" / "shop_particles"
CELL = 256
LAYOUT = '''
local player = game.Players.LocalPlayer
local goods = workspace.Map.Lobby.WandsMarket.stall_goods_wands
local textures, seen = {}, {}
for _, e in goods:GetDescendants() do
	if e:IsA("ParticleEmitter") and not seen[e.Texture] then
		seen[e.Texture] = true
		table.insert(textures, e.Texture)
	end
end
table.sort(textures)
local old = player.PlayerGui:FindFirstChild("SpriteSheet") if old then old:Destroy() end
local gui = Instance.new("ScreenGui")
gui.Name, gui.DisplayOrder, gui.IgnoreGuiInset, gui.ScreenInsets = "SpriteSheet", 1000, true, Enum.ScreenInsets.None
local bg = Instance.new("Frame")
bg.Size, bg.BackgroundColor3, bg.BorderSizePixel, bg.Parent = UDim2.fromScale(1, 1), Color3.new(0, 0, 0), 0, gui
local labels = {}
for i, t in textures do
	local l = Instance.new("ImageLabel")
	l.BackgroundTransparency, l.Image, l.Size = 1, t, UDim2.fromOffset(CELL, CELL)
	l.Position = UDim2.fromOffset(20 + (i - 1) % 7 * (CELL + 10), 20 + (i - 1) // 7 * (CELL + 10))
	l.Parent = bg
	labels[i] = l
end
gui.Parent = player.PlayerGui
game:GetService("ContentProvider"):PreloadAsync(labels)
task.wait(1)
local out = { screen = { bg.AbsoluteSize.X, bg.AbsoluteSize.Y }, top = bg.AbsolutePosition.Y, sprites = {} }
for i, l in labels do
	table.insert(out.sprites, { textures[i], l.AbsolutePosition.X, l.AbsolutePosition.Y })
end
return game:GetService("HttpService"):JSONEncode(out)
'''.replace("CELL", str(CELL))


def text(reply):
    return "".join(c.get("text", "") for c in reply.get("result", {}).get("content", []) if c.get("type") == "text")


def main(studio):
    layout = json.loads(text(call("execute_luau", {"studio_id": studio, "datamodel_type": "Client", "code": LAYOUT})))
    reply = call("screen_capture", {"studio_id": studio, "capture_id": "shop_particle_sprites"})
    image = next(c for c in reply["result"]["content"] if c.get("type") == "image")
    import base64
    import io
    shot = Image.open(io.BytesIO(base64.b64decode(image["data"]))).convert("RGB")
    scale = shot.width / layout["screen"][0]
    OUT.mkdir(parents=True, exist_ok=True)
    try:
        for texture, x, y in layout["sprites"]:
            y -= layout["top"]  # the sheet starts at the top of the window
            box = tuple(round(v * scale) for v in (x, y, x + CELL, y + CELL))
            rgb = np.asarray(shot.crop(box).resize((CELL, CELL), Image.LANCZOS), dtype=np.float32) / 255
            alpha = rgb.max(axis=2)
            alpha = np.where(alpha < 0.035, 0, alpha)  # the capture's compression noise on black
            colour = np.where(alpha[..., None] > 0, rgb / np.maximum(alpha, 1e-6)[..., None], 1)
            rgba = np.dstack([np.clip(colour, 0, 1), alpha])
            name = texture.split("=")[-1].split("/")[-1].replace(".dds", "")
            Image.fromarray(np.uint8(rgba * 255 + 0.5), "RGBA").save(OUT / f"{name}.png")
            print(texture, "->", (OUT / f"{name}.png").relative_to(REPO))
    finally:
        call("execute_luau", {"studio_id": studio, "datamodel_type": "Client",
                              "code": 'local g = game.Players.LocalPlayer.PlayerGui:FindFirstChild("SpriteSheet") if g then g:Destroy() end'})


if __name__ == "__main__":
    main(sys.argv[1])
