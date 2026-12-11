"""Bake a ground plan for the HUD's minimap from the open place. Run in Edit mode after a map change.

    python bake_hud_map.py <studio id>                                  Mission 1's old strip (minimap.png)
    python bake_hud_map.py <studio id> --region -128 -100 128 156 --out minimap_lobby.png
        the lobby (HUDController's MINIMAPS.lobby bounds), one sample per stud, saved at 2 pixels a stud

Writes to assets/ui/hud/out/ (git-ignored); upload the image and put its id in HUDArt.luau.
"""
import base64
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
import zstandard
from studio_mcp import call

OUT = Path("assets/ui/hud/out")
RAYS = """
local map = workspace.Map
local surfaces = {}
for _, group in map:GetChildren() do
    if group.Name ~= "Bounds" then
        table.insert(surfaces, group)
    end
end
table.insert(surfaces, workspace.Terrain) -- the lobby's stream and pond are Terrain water since 2026-12-11
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = surfaces
-- CSG stores individual face colours. Raycasts return the union's white tint.
-- Resolve those kit pieces to their map colours before shading the sampled heights.
local palette = {
    {"blossom", Color3.fromRGB(191,124,159)}, {"spruce", Color3.fromRGB(43,99,69)},
    {"tree", Color3.fromRGB(71,134,74)}, {"meadow", Color3.fromRGB(131,171,91)},
    {"paver", Color3.fromRGB(171,152,138)}, {"loam", Color3.fromRGB(137,106,82)},
    {"rock", Color3.fromRGB(126,127,137)}, {"pier", Color3.fromRGB(144,125,155)},
    {"wall", Color3.fromRGB(142,128,168)}
}
local objectColors = {}
local function surfaceColor(part)
    if part == workspace.Terrain then return workspace.Terrain.WaterColor:Lerp(Color3.fromRGB(120, 200, 240), 0.35) end
    if objectColors[part] then return objectColors[part] end
    local color = part.Color
    if part:IsA("UnionOperation") and not part.UsePartColor and color == Color3.new(1,1,1) then
        local name = part.Parent.Name:lower()
        for _, entry in palette do
            if name:find(entry[1],1,true) then color = entry[2] break end
        end
    end
    objectColors[part] = color
    return color
end
local strip = buffer.create(WIDTH * ROWS * 4)
for y = 0, ROWS - 1 do
    for x = 0, WIDTH - 1 do
        local hit = workspace:Raycast(Vector3.new(X0 + STEP*(x + 0.5), 180, Z0 + STEP*(START + y + 0.5)), Vector3.new(0,-260,0), params)
        local color = hit and surfaceColor(hit.Instance) or Color3.fromRGB(54, 69, 53)
        local height = hit and math.clamp(math.round(hit.Position.Y + 50), 0, 255) or 45
        local light = hit and math.clamp(0.82 + 0.18*hit.Normal:Dot(Vector3.new(-0.4,0.8,-0.4)), 0.6, 1) or 1
        local i = (y * WIDTH + x) * 4
        buffer.writeu8(strip,i,math.round(255*color.R*light))
        buffer.writeu8(strip,i+1,math.round(255*color.G*light))
        buffer.writeu8(strip,i+2,math.round(255*color.B*light))
        buffer.writeu8(strip,i+3,height)
    end
end
return game.HttpService:JSONEncode(strip)
"""

def bake(studio, region=(-256, -768, 256, 256), out="minimap.png", size=(512, 1024)):
    x0, z0, x1, z1 = region
    step = 2 if out == "minimap.png" else 1  # the old strip: a sample every 2 studs
    width, height = round((x1 - x0) / step), round((z1 - z0) / step)
    bands = []
    for row in range(0, height, 64):
        rows = min(64, height - row)
        code = (RAYS.replace("START", str(row)).replace("ROWS", str(rows)).replace("WIDTH", str(width))
                .replace("X0", str(x0)).replace("Z0", str(z0)).replace("STEP", str(step)))
        result = call("execute_luau", {"studio_id": studio, "datamodel_type": "Edit", "code": code})["result"]
        if result.get("isError"):
            raise RuntimeError(result["content"][0]["text"])
        data = json.loads(result["content"][0]["text"])
        if "zbase64" in data:
            bands.append(zstandard.ZstdDecompressor().decompress(base64.b64decode(data["zbase64"])))
        else:
            bands.append(base64.b64decode(data["base64"]))
    pixels = np.frombuffer(b"".join(bands), np.uint8).reshape(height, width, 4)
    heights = pixels[:, :, 3].astype(float)
    # Subtle relief makes walls, trees and paths legible in the small compass.
    blur = np.array(Image.fromarray(pixels[:, :, 3]).filter(ImageFilter.GaussianBlur(2))).astype(float)
    shade = np.clip(1 + .035*(heights - np.roll(blur, 2, axis=0)), .65, 1.14)
    rgb = np.clip(pixels[:, :, :3] * shade[:, :, None], 0, 255).astype("uint8")
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(rgb).resize(size, Image.Resampling.BICUBIC).save(OUT / out)
    print("wrote", OUT / out)

if __name__ == "__main__":
    args = sys.argv[1:]
    if "--region" in args:
        i = args.index("--region")
        region = tuple(int(v) for v in args[i + 1:i + 5])
        name = args[args.index("--out") + 1] if "--out" in args else "minimap_region.png"
        bake(args[0], region, name, (2 * (region[2] - region[0]), 2 * (region[3] - region[1])))
    else:
        bake(args[0])
