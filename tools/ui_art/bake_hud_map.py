"""Bake separate, native-resolution ground plans for the Lobby and Mission 1 from the open place.
Run in Edit mode after a map rebuild: python3 tools/ui_art/bake_hud_map.py <studio_id>
"""
import base64
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from studio_mcp import call

OUT = Path("assets/ui/hud/out")

# Each map: (filename, width_px, height_px, x0, x1, z0, z1)
# Aspect ratio (x1-x0)/width == (z1-z0)/height so X and Z are 1:1 square.
MAPS = [
    ("minimap_lobby.png", 512, 512, -128.0, 128.0, -100.0, 156.0),           # 2.0 px/stud
    ("minimap_mission1.png", 512, 1024, -160.0, 160.0, -3580.0, -2940.0),    # 1.6 px/stud (old M1)
    ("minimap_mission1b.png", 640, 800, 2776.0, 3224.0, -3424.0, -2864.0),   # 1.43 px/stud (Option B)
    ("minimap_mission2.png", 640, 800, 5680.0, 6320.0, -3440.0, -2640.0),    # 1.0 px/stud (Mission 2)
]

RAYS = """
local map = workspace.Map
local surfaces = {}
local function collect(parent)
    for _, child in parent:GetChildren() do
        if child.Name == "Bounds" or child.Name == "BoundWall" then
            continue
        elseif child:IsA("Folder") then
            collect(child)
        else
            table.insert(surfaces, child)
        end
    end
end
collect(map)
-- Temporarily make non-transparent decorative paths & tree canopies queryable for the top-down bake,
-- then restore their CanQuery right after so gameplay raycasts are completely unchanged.
local restored = {}
for _, inst in surfaces do
    for _, p in inst:GetDescendants() do
        if p:IsA("BasePart") and not p.CanQuery and p.Transparency < 0.95 then
            p.CanQuery = true
            table.insert(restored, p)
        end
    end
    if inst:IsA("BasePart") and not inst.CanQuery and inst.Transparency < 0.95 then
        inst.CanQuery = true
        table.insert(restored, inst)
    end
end
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = surfaces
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
local W, H = __W__, __H__
local X0, X1, Z0, Z1 = __X0__, __X1__, __Z0__, __Z1__
local START, ROWS = __START__, __ROWS__
local strip = buffer.create(W * ROWS * 4)
for y = 0, ROWS - 1 do
    local wz = Z0 + ((START + y + 0.5) / H) * (Z1 - Z0)
    for x = 0, W - 1 do
        local wx = X0 + ((x + 0.5) / W) * (X1 - X0)
        local hit = workspace:Raycast(Vector3.new(wx, 180, wz), Vector3.new(0, -260, 0), params)
        local color = hit and surfaceColor(hit.Instance) or Color3.fromRGB(54, 69, 53)
        local height = hit and math.clamp(math.round(hit.Position.Y + 50), 0, 255) or 45
        local light = hit and math.clamp(0.84 + 0.16 * hit.Normal:Dot(Vector3.new(-0.4, 0.8, -0.4)), 0.65, 1) or 1
        local i = (y * W + x) * 4
        buffer.writeu8(strip, i, math.round(255 * color.R * light))
        buffer.writeu8(strip, i + 1, math.round(255 * color.G * light))
        buffer.writeu8(strip, i + 2, math.round(255 * color.B * light))
        buffer.writeu8(strip, i + 3, height)
    end
    if y % 8 == 7 then task.wait() end
end
for _, p in restored do
    p.CanQuery = false
end
local b64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local out = table.create(math.ceil(W * ROWS * 4 / 3))
local len, k = W * ROWS * 4, 1
for i = 0, len - 1, 3 do
    local a = buffer.readu8(strip, i)
    local b = i + 1 < len and buffer.readu8(strip, i + 1) or 0
    local c = i + 2 < len and buffer.readu8(strip, i + 2) or 0
    local n = a * 65536 + b * 256 + c
    local c1 = bit32.rshift(n, 18) + 1
    local c2 = bit32.band(bit32.rshift(n, 12), 63) + 1
    local c3 = bit32.band(bit32.rshift(n, 6), 63) + 1
    local c4 = bit32.band(n, 63) + 1
    out[k] = b64:sub(c1, c1) .. b64:sub(c2, c2) .. (i + 1 < len and b64:sub(c3, c3) or "=") .. (i + 2 < len and b64:sub(c4, c4) or "=")
    k += 1
end
return table.concat(out)
"""


def bake_one(studio, filename, w, h, x0, x1, z0, z1):
    bands = []
    step = max(1, min(32, 16000 // w))
    for row in range(0, h, step):
        rows = min(step, h - row)
        code = (
            RAYS.replace("__W__", str(w))
            .replace("__H__", str(h))
            .replace("__X0__", repr(x0))
            .replace("__X1__", repr(x1))
            .replace("__Z0__", repr(z0))
            .replace("__Z1__", repr(z1))
            .replace("__START__", str(row))
            .replace("__ROWS__", str(rows))
        )
        result = call(
            "execute_luau",
            {"studio_id": studio, "datamodel_type": "Edit", "code": code},
        )["result"]
        if result.get("isError"):
            raise RuntimeError(result["content"][0]["text"])
        bands.append(base64.b64decode(result["content"][0]["text"].strip()))
    pixels = np.frombuffer(b"".join(bands), np.uint8).reshape(h, w, 4)
    heights = pixels[:, :, 3].astype(float)
    # Crisp, tight relief shading so paths, walls, water, and trees stand out sharply.
    blur = np.array(Image.fromarray(pixels[:, :, 3]).filter(ImageFilter.GaussianBlur(1.5))).astype(float)
    shade = np.clip(1 + 0.03 * (heights - np.roll(blur, 2, axis=0)), 0.68, 1.12)
    rgb = np.clip(pixels[:, :, :3] * shade[:, :, None], 0, 255).astype("uint8")
    OUT.mkdir(parents=True, exist_ok=True)
    out_path = OUT / filename
    Image.fromarray(rgb).save(out_path)
    print(f"wrote {out_path} ({w}x{h})")


def bake(studio, only=None):
    for cfg in MAPS:
        if only and only not in cfg[0]:
            continue
        bake_one(studio, *cfg)


if __name__ == "__main__":
    bake(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else None)
