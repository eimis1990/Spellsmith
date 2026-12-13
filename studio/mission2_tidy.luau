-- Run once in Studio Edit (it refuses a second run): tidies Mission 2's map, the Whispering Mire, which is made in
-- Studio (wiki/entities/mission-2-map.md; the owner's review of 2026-12-13, raw/2026-12-13-feedback-mission-2-enemies-and-map.md):
--   1. paths keep only their surface: the dirt and swamp paths lose their loose planks and stones (parts under 4 studs
--      across, as Mission 1's did), the paved and cobble paths everything on their tiles (white specks, grass blades,
--      stray leaves) but the 1.8-stud tiles themselves;
--   2. the props that stood about at random go: three fallen columns, three swamp ferns, the two small mushroom
--      clusters (one beside a key chest), the two tombstone clusters outside the crypt's yard and two ruin walls left
--      at odd angles on the hub terrace;
--   3. the five trees whose trunks stood on the hub terrace's southern lip, overlapping each other and the drop;
--   4. the trench along that lip is filled: the terrace's top tiles stopped at z -2920 while its earth went on to the
--      boundary at -2912, 4 studs lower (at the pond end a slot down to the meadow), where a player could drop in and
--      be stuck. Each edge tile gets a strip of its own grass top out to the boundary, 0.02 below the tile so the cliff
--      walls' tops (at 8) show over it.
local map = workspace.Map
local m2 = map.Mission2
local ground = map.Ground.Mission2
assert(not m2:GetAttribute("Tidied"), "Mission 2 was tidied already (" .. tostring(m2:GetAttribute("Tidied")) .. ")")

local report = {}
local function note(fmt, ...)
	table.insert(report, string.format(fmt, ...))
end

-- 1. paths
local loose, specks = 0, 0
for _, path in ground.Paths:GetChildren() do
	if not path:IsA("Model") then
		continue
	end
	local dirt = path.Name == "Dirt Path Straight" or path.Name == "Swamp Path Straight"
	local paved = path.Name:find("Paved Path") or path.Name == "Cobble Path Straight"
	for _, p in path:GetDescendants() do
		if p:IsA("BasePart") then
			local across = math.max(p.Size.X, p.Size.Z)
			if dirt and across < 4 and p.Name ~= "Body" then
				p:Destroy()
				loose += 1
			elseif paved and across < 4 and not (math.abs(p.Size.X - 1.8) < 0.15 and math.abs(p.Size.Z - 1.8) < 0.15) then
				p:Destroy()
				specks += 1
			end
		end
	end
end
note("paths: %d loose planks and stones, %d specks, blades and leaves on paved paths", loose, specks)

-- 2. props
local GONE = {
	{ "Props", "Fallen Ruin Column" }, { "Props", "Swamp Fern" }, { "Mushrooms", "Mushroom Cluster" },
}
local props = 0
for _, g in GONE do
	for _, m in m2[g[1]]:GetChildren() do
		if m.Name == g[2] then
			m:Destroy()
			props += 1
		end
	end
end
for _, m in m2.Props:GetChildren() do
	if m.Name == "Tombstone Cluster" then
		local at = m:GetBoundingBox().Position
		if at.X < 6120 then -- outside the crypt's yard (x 6132 to 6228), on the approach
			m:Destroy()
			props += 1
		end
	end
end
-- the two loose ruin walls standing at odd angles on the hub terrace's east side (the meadow's four frame the ruined gate)
for _, m in m2.Structures:GetChildren() do
	if m.Name == "Stone Wall 16" or m.Name == "Vine Wall 16" then
		local at = m:GetBoundingBox().Position
		if at.X > 6060 and at.X < 6100 and at.Z > -2975 and at.Z < -2940 and at.Y > 5 and at.Y < 14 then
			m:Destroy()
			props += 1
		end
	end
end
note("props: %d removed", props)

-- 3. trees on the terrace's southern lip
local trees = 0
for _, t in m2.Forest:GetChildren() do
	local low, lowY = nil, math.huge
	for _, p in t:GetDescendants() do
		if p:IsA("BasePart") and p.Position.Y < lowY then
			low, lowY = p, p.Position.Y
		end
	end
	local at = low and low.Position
	if at and at.Y > 6 and at.Y < 11 and at.Z > -2927 and at.Z < -2908 and at.X > 5756 and at.X < 6238 then
		t:Destroy()
		trees += 1
	end
end
note("trees on the lip: %d removed", trees)

-- 4. the trench: a strip of each south edge tile's grass top, from its edge (z -2920) to the boundary (z -2912)
local fill = Instance.new("Folder")
fill.Name = "LipFill"
fill.Parent = ground
local strips = 0
for _, tile in ground:GetChildren() do
	if tile:IsA("Model") and (tile.Name:find("Island Edge 32") or tile.Name:find("Island Corner 32")) then
		local cf, size = tile:GetBoundingBox()
		if cf.Z > -2950 and cf.Z < -2920 and math.abs(cf.Y + size.Y / 2 - 8) < 0.3 then
			local top
			for _, p in tile:GetChildren() do
				if p:IsA("BasePart") and math.abs(p.Size.Y - 1) < 0.05 and p.Size.X > 30 and math.abs(p.Position.Y - 7.5) < 0.1 then
					top = p
				end
			end
			if top then
				local south = top.Position.Z + top.Size.Z / 2 -- -2920
				-- the tile's thin dirt lip along that edge would be buried in the strip, its top level with the strip's
				for _, p in tile:GetChildren() do
					if p:IsA("BasePart") and p ~= top and p.Size.Z < 1 and p.Position.Z > south - 0.6 and p.Position.Y + p.Size.Y / 2 <= 8.05 then
						p:Destroy()
					end
				end
				local depth = -2911.8 - south
				local strip = top:Clone()
				strip:ClearAllChildren()
				for _, child in top:GetChildren() do
					if child:IsA("Texture") or child:IsA("Decal") or child:IsA("SurfaceAppearance") then
						child:Clone().Parent = strip
					end
				end
				strip.Name = "Lip"
				strip.Size = Vector3.new(top.Size.X, 1, depth)
				strip.CFrame = CFrame.new(top.Position.X, 7.48, south + depth / 2)
				strip.Anchored = true
				strip.Parent = fill
				strips += 1
			end
		end
	end
end
note("trench: %d strips of terrace top laid out to the boundary", strips)

m2:SetAttribute("Tidied", "2026-12-13")
game:GetService("ChangeHistoryService"):SetWaypoint("Tidy Mission 2")
return table.concat(report, "\n")
