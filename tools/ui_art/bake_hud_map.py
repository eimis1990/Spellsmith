"""Bake the playable ground plan from the open place. Run in Edit mode after a map rebuild."""
import base64
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
import zstandard
from studio_mcp import call

WIDTH, HEIGHT = 256, 512
OUT = Path("assets/ui/hud/out")
RAYS = """
local map = workspace.Map
local surfaces = {}
for _, group in map:GetChildren() do
    if group.Name ~= "Bounds" then
        table.insert(surfaces, group)
    end
end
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
local strip = buffer.create(256 * ROWS * 4)
for y = 0, ROWS - 1 do
    for x = 0, 255 do
        local hit = workspace:Raycast(Vector3.new(2*x - 255, 180, 2*(START + y) - 767), Vector3.new(0,-260,0), params)
        local color = hit and surfaceColor(hit.Instance) or Color3.fromRGB(54, 69, 53)
        local height = hit and math.clamp(math.round(hit.Position.Y + 50), 0, 255) or 45
        local light = hit and math.clamp(0.82 + 0.18*hit.Normal:Dot(Vector3.new(-0.4,0.8,-0.4)), 0.6, 1) or 1
        local i = (y * 256 + x) * 4
        buffer.writeu8(strip,i,math.round(255*color.R*light))
        buffer.writeu8(strip,i+1,math.round(255*color.G*light))
        buffer.writeu8(strip,i+2,math.round(255*color.B*light))
        buffer.writeu8(strip,i+3,height)
    end
end
return game.HttpService:JSONEncode(strip)
"""

def bake(studio):
    bands = []
    for row in range(0, HEIGHT, 64):
        result = call("execute_luau", {"studio_id": studio, "datamodel_type": "Edit",
            "code": RAYS.replace("START", str(row)).replace("ROWS", "64")})["result"]
        if result.get("isError"):
            raise RuntimeError(result["content"][0]["text"])
        data = json.loads(result["content"][0]["text"])
        if "zbase64" in data:
            bands.append(zstandard.ZstdDecompressor().decompress(base64.b64decode(data["zbase64"])))
        else:
            bands.append(base64.b64decode(data["base64"]))
    pixels = np.frombuffer(b"".join(bands), np.uint8).reshape(HEIGHT, WIDTH, 4)
    heights = pixels[:, :, 3].astype(float)
    # Subtle relief makes walls, trees and paths legible in the small compass.
    blur = np.array(Image.fromarray(pixels[:, :, 3]).filter(ImageFilter.GaussianBlur(2))).astype(float)
    shade = np.clip(1 + .035*(heights - np.roll(blur, 2, axis=0)), .65, 1.14)
    rgb = np.clip(pixels[:, :, :3] * shade[:, :, None], 0, 255).astype("uint8")
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(rgb).resize((512, 1024), Image.Resampling.BICUBIC).save(OUT / "minimap.png")

if __name__ == "__main__":
    bake(sys.argv[1])
