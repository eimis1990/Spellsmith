-- Superseded on 2026-12-13: studio/build_mission2.luau now places Mission 2's markers with its map; this script refuses
-- to run on that map (kept for the record of the Studio-made map's markers).
assert(not (workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Mission2") and workspace.Map.Mission2:GetAttribute("Built")),
	"Mission 2's markers are placed by studio/build_mission2.luau since 2026-12-13")
-- Run in Studio Edit: puts Mission 2's enemy markers into workspace.EnemySpawns (wiki/entities/mission-2-map.md), replacing
-- any it put there before (MissionId 2). Each stands on the floor found under it; a spot whose enemy would stand in a
-- solid part is reported, not placed, so the list below can be fixed. MissionService spawns one enemy per marker when a
-- run starts; GuardKey ties an enemy to a Golden Key chest (KeyBoxes' KeyIndex), whose chest opens when they are down.
local SPAWNS = {
	-- kind, x, z, facing (degrees: 0 faces north, -Z; 180 faces the trail head), guard key, territory radius
	-- the meadow by the trail head (y 0): the slimes of Mission 1 and the first spitter, by the stream
	{ "GreenSlime", 5952, -2800, 180 },
	{ "GreenSlime", 6052, -2812, 180 },
	{ "GreenSlime", 6100, -2770, 160 },
	{ "VenomSpitter", 5930, -2842, 170 },
	-- the mushroom hub (y 8)
	{ "VenomSpitter", 5968, -2958, 180 },
	{ "VenomSpitter", 6040, -2972, 180 },
	{ "GreenSlime", 5958, -3052, 160 },
	{ "GreenSlime", 6046, -3060, 200 },
	{ "SporeShaman", 6000, -3076, 180 },
	-- the drowned temple's wing, west (key 1): spitters among the lily pads, a shaman on the temple's platform
	{ "VenomSpitter", 5850, -3040, 150, 1 },
	{ "VenomSpitter", 5800, -3085, 170, 1 },
	{ "SporeShaman", 5790, -3122, 160, 1 },
	-- the spore shrine, east (key 2)
	{ "SporeShaman", 6162, -3028, 200, 2 },
	{ "SporeShaman", 6208, -3006, 220, 2 },
	{ "MireBrute", 6176, -3036, 200, 2 }, -- on the shrine's round step, south of the chest
	-- the crypt, north-east (key 3), and the brute on the way up to it
	{ "MireBrute", 6075, -3160, 120 },
	{ "MireBrute", 6160, -3196, 250, 3 },
	{ "MireBrute", 6202, -3150, 240, 3 },
	{ "SporeShaman", 6214, -3198, 250, 3 },
	-- the sanctum: the boss faces the gate
	{ "MyceliumOverlord", 6000, -3296, 180, nil, 64 },
}

local Types = { -- footprint radius and height, to check the spot is clear (EnemyService's Types)
	GreenSlime = { 1.8, 2.4 }, VenomSpitter = { 2.3, 3.6 }, SporeShaman = { 1.9, 6.4 }, MireBrute = { 3.4, 10.6 },
	MyceliumOverlord = { 5, 21.6 },
}

local folder = workspace:FindFirstChild("EnemySpawns")
for _, marker in folder:GetChildren() do
	if marker:GetAttribute("MissionId") == 2 then
		marker:Destroy()
	end
end

local down = RaycastParams.new()
down.RespectCanCollide = true
down.FilterType = Enum.RaycastFilterType.Exclude
down.FilterDescendantsInstances = { folder }
-- The floor under (x, z) and what would stand in an enemy of this kind there, or nil when there is no floor.
local function probe(kind, x, z)
	local hit = workspace:Raycast(Vector3.new(x, 80, z), Vector3.new(0, -120, 0), down)
	if not hit then
		return nil
	end
	local r, h = table.unpack(Types[kind])
	local box = CFrame.new(x, hit.Position.Y + 0.6 + h / 2, z)
	local overlap = OverlapParams.new()
	overlap.RespectCanCollide = true
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	overlap.FilterDescendantsInstances = { folder, hit.Instance }
	local blocking = {}
	for _, part in workspace:GetPartBoundsInBox(box, Vector3.new(r * 2, h, r * 2), overlap) do
		table.insert(blocking, part:GetFullName())
	end
	return hit, blocking
end

local report, placed = {}, 0
for i, s in SPAWNS do
	local kind, x, z, facing, key, aggro = table.unpack(s)
	local hit, blocking = probe(kind, x, z)
	if not hit then
		table.insert(report, string.format("%d %s (%d, %d): no floor", i, kind, x, z))
		continue
	end
	local wanted, moved = hit.Position.Y, nil
	if #blocking > 0 then
		-- the nearest clear spot on the same level, within 12 studs
		local first = blocking[1]
		for ring = 3, 12, 3 do
			for a = 0, 7 do
				local tx, tz = x + math.cos(a * math.pi / 4) * ring, z + math.sin(a * math.pi / 4) * ring
				local h2, b2 = probe(kind, tx, tz)
				if h2 and #b2 == 0 and math.abs(h2.Position.Y - wanted) < 1.5 then
					x, z, hit, blocking, moved = tx, tz, h2, b2, first
					break
				end
			end
			if moved then
				break
			end
		end
	end
	if #blocking > 0 then
		table.insert(report, string.format("%d %s (%d, %d) floor %.1f: blocked by %s", i, kind, x, z, hit.Position.Y, table.concat(blocking, ", ", 1, math.min(#blocking, 3))))
		continue
	end
	local marker = Instance.new("Part")
	marker.Name = kind
	marker.Size = Vector3.one
	marker.Anchored, marker.CanCollide, marker.CanQuery, marker.CanTouch = true, false, false, false
	marker.Transparency = 1
	marker.CFrame = CFrame.new(x, hit.Position.Y + 0.5, z) * CFrame.Angles(0, math.rad(-facing), 0)
	marker:SetAttribute("EnemyType", kind)
	marker:SetAttribute("MissionId", 2)
	if key then
		marker:SetAttribute("GuardKey", key)
	end
	if aggro then
		marker:SetAttribute("Aggro", aggro)
	end
	marker.Parent = folder
	placed += 1
	table.insert(report, string.format("%d %s (%.0f, %.0f) floor %.1f on %s%s", i, kind, x, z, hit.Position.Y, hit.Instance.Name,
		moved and (" (moved clear of " .. moved .. ")") or ""))
end
game:GetService("ChangeHistoryService"):SetWaypoint("Mission 2 enemy markers")
table.insert(report, 1, string.format("placed %d of %d", placed, #SPAWNS))
return table.concat(report, "\n")
