-- Turns the map pack's blue stud water into Roblox Terrain water (wiki/concepts/missions.md, wiki/entities/lobby.md),
-- for a map made in Studio that studio/build_map.luau does not build: Mission 1's (Map.Ground.Mission1B) since
-- 2026-12-11. (build_map.luau does the same for the lobby's stream and pond as it builds them.)
--
-- Every river and pond piece of the pack ("River Straight 32", "Snow River Corner 32", "Pond Tile 32", ...) carries
-- flat water slabs 2 studs thick, their tops 0.8 below the ground. Each slab's box on the world axes is widened to
-- Terrain's 4-stud cells (the extra lies under the piece's banks and does not show) and filled with Terrain water
-- from y -4 up to the slab's top, which leaves the cell 80% full and the surface where the slab's top was; then the
-- slab goes. Bridges, banks, reeds and rocks stay. Terrain's water look is set by build_map.luau for the whole place.
--
-- Run in Studio, Edit mode (through the Studio MCP's execute_luau, or the command bar). Safe to re-run: a map whose
-- slabs are gone has nothing left to convert. Set ROOT to the folder to convert.
local ROOT = workspace.Map.Ground.Mission1B

local Terrain = workspace.Terrain
local WATER_COLOURS = { -- the pack's water slabs: the grassland river's blue and the snow river's ice blue
	[Color3.fromRGB(60, 150, 230):ToHex()] = true,
	[Color3.fromRGB(150, 214, 245):ToHex()] = true,
}

local function worldBox(p)
	local cf, s = p.CFrame, p.Size / 2
	local e = Vector3.new(
		math.abs(cf.RightVector.X) * s.X + math.abs(cf.UpVector.X) * s.Y + math.abs(cf.LookVector.X) * s.Z,
		math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z,
		math.abs(cf.RightVector.Z) * s.X + math.abs(cf.UpVector.Z) * s.Y + math.abs(cf.LookVector.Z) * s.Z)
	return p.Position - e, p.Position + e
end

local pieces, slabs = 0, 0
for _, piece in ipairs(ROOT:GetChildren()) do
	if piece:IsA("Model") and (piece.Name:find("River") or piece.Name:find("Pond")) then
		pieces += 1
		for _, p in ipairs(piece:GetDescendants()) do
			local thin = p:IsA("BasePart") and math.min(p.Size.X, p.Size.Y, p.Size.Z)
			if p:IsA("BasePart") and WATER_COLOURS[p.Color:ToHex()] and p.Transparency > 0.05 and thin > 1.9 and thin < 2.1 then
				local lo, hi = worldBox(p)
				local x0, x1 = math.floor(lo.X / 4) * 4, math.ceil(hi.X / 4) * 4
				local z0, z1 = math.floor(lo.Z / 4) * 4, math.ceil(hi.Z / 4) * 4
				Terrain:FillBlock(CFrame.new((x0 + x1) / 2, (-4 + hi.Y) / 2, (z0 + z1) / 2), Vector3.new(x1 - x0, hi.Y + 4, z1 - z0), Enum.Material.Water)
				p:Destroy()
				slabs += 1
			end
		end
	end
end
return string.format("%s: %d river and pond pieces, %d water slabs turned into Terrain water", ROOT:GetFullName(), pieces, slabs)
