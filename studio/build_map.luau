-- Generates the Spellsmith world from kit assets: the circular lobby and Mission 1, "Forest Path", up to its
-- end gate. Also places the player spawn, the enemy spawn markers and the lighting. The world is NOT stored
-- as an asset; this script is the world. Change it here, re-run it, and record the change in the wiki
-- (wiki/entities/lobby.md, wiki/entities/mission-1-forest-path.md).
--
-- Mission 1 is a deep forest: a trail winds between giant trees whose canopies close overhead, with
-- undergrowth, fallen logs and clearings for the fights. The play area is a straight strip, but the trail,
-- the trunks and the haze stop players from seeing far along it.
--
-- Needs ServerStorage.Spellsmith.Kit in the place (studio/import_scripts.luau or Rojo puts it there).
-- Run in Studio, Edit mode: through the Roblox Studio MCP `execute_luau` tool or pasted into the command bar.
-- Safe to re-run: it deletes and rebuilds its own output (Map, EnemySpawns, SpawnLocation).
local Lighting = game:GetService("Lighting")
-- require a fresh copy: Studio caches a module's first result for the whole edit session, so freshly
-- imported KitData would otherwise be ignored
local Kit = require(game:GetService("ServerStorage").Spellsmith.Kit:Clone())

for _, name in ipairs({ "Baseplate", "Arena", "Map", "EnemySpawns", "SpawnLocation" }) do
	local old = workspace:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end
pcall(function()
	workspace.StreamingEnabled = false -- compact world: everything is always loaded
end)

local rng = Random.new(11) -- fixed seed: the same world every run
local TILE = 8 -- tile centres sit on a global grid at 8k + 4
local LOBBY_R = 34 -- stone plaza radius
local FENCE_R = 38
local GATE_Z = -38 -- lobby gate (the start of Mission 1)
local END_Z = -512 -- far edge of Mission 1
local END_GATE_Z = -500
local HALF_WIDTH = 64 -- play area: x from -64 to 64

-- The trail's centre line: {z, x} points joined by S-curves. It passes through every clearing.
local TRAIL_POINTS = {
	{ -36, 0 }, { -60, 0 }, { -84, -4 }, { -128, 22 }, { -170, 14 }, { -204, 0 }, { -240, -24 },
	{ -282, -18 }, { -320, 0 }, { -360, 24 }, { -400, 16 }, { -452, 0 }, { -504, 0 },
}
local TRAIL = 8 -- tile cells whose centre is this close to the centre line are trail (about 16 to 24 studs wide)

local CLEARINGS = {
	{ name = "slimes", x = -4, z = -84, r = 24 },
	{ name = "frost", x = 0, z = -204, r = 34, floor = "snow" },
	{ name = "ruins", x = 0, z = -320, r = 30, floor = "ruins" },
	{ name = "boss", x = 0, z = -452, r = 36, floor = "stone" },
}

local map = Instance.new("Folder")
map.Name = "Map"
map.Parent = workspace
local groups = {}
local function group(name)
	if not groups[name] then
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = map
		groups[name] = f
	end
	return groups[name]
end

local placedCount = 0
local function place(assetName, groupName, x, z, yaw, opts)
	local model = Kit.build(assetName, CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yaw or 0), 0), opts)
	model.Parent = group(groupName)
	placedCount += 1
	if placedCount % 150 == 0 then
		task.wait() -- keep Studio responsive while building
	end
	return model
end

local function dist(x, z, cx, cz)
	return math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2)
end

local function trailX(z)
	if z >= TRAIL_POINTS[1][1] then
		return TRAIL_POINTS[1][2]
	end
	for i = 1, #TRAIL_POINTS - 1 do
		local a, b = TRAIL_POINTS[i], TRAIL_POINTS[i + 1]
		if z <= a[1] and z >= b[1] then
			local t = (a[1] - z) / (a[1] - b[1])
			t = t * t * (3 - 2 * t) -- smoothstep: no kinks at the points
			return a[2] + (b[2] - a[2]) * t
		end
	end
	return TRAIL_POINTS[#TRAIL_POINTS][2]
end

local function offTrail(x, z) -- distance from the trail's centre line, across the strip
	return math.abs(x - trailX(z))
end

local function clearingAt(x, z, pad)
	for _, c in ipairs(CLEARINGS) do
		if dist(x, z, c.x, c.z) < c.r + (pad or 0) then
			return c
		end
	end
	return nil
end

-- Spots kept clear of trees and props: {x, z, r}
local blocked = {}
local function block(x, z, r)
	table.insert(blocked, { x, z, r })
end
local function free(x, z, r)
	for _, b in ipairs(blocked) do
		if dist(x, z, b[1], b[2]) < b[3] + r then
			return false
		end
	end
	return true
end

---------------------------------------------------------------- ground
-- One big studded grass slab under everything; tiles sit 0.05 above it so their tops never z-fight.
local base = Instance.new("Part")
base.Name = "GrassBase"
base.Anchored = true
base.Size = Vector3.new(300, 4, 720)
base.CFrame = CFrame.new(0, -2.05, -230)
base.Color = Kit.palette.grass
base.Material = Enum.Material.Plastic
base.TopSurface = Enum.SurfaceType.Studs
base.BottomSurface = Enum.SurfaceType.Smooth
base.Parent = group("Ground")

local function pick(options)
	return options[rng:NextInteger(1, #options)]
end
local function stoneVariant()
	local roll = rng:NextNumber()
	return roll < 0.12 and "tile_stone_cracked" or roll < 0.2 and "tile_stone_pebbles" or "tile_stone"
end
local function dirtVariant()
	local roll = rng:NextNumber()
	return roll < 0.15 and "tile_dirt_pebbles" or roll < 0.32 and "tile_dirt_worn" or "tile_dirt"
end

-- Lobby plaza, plus the two cells under the gate.
for x = -36, 36, TILE do
	for z = -36, 36, TILE do
		if dist(x, z, 0, 0) <= LOBBY_R or (z == -36 and math.abs(x) <= 4) then
			local rune = math.abs(x) == 4 and math.abs(z) == 4
			place(rune and "tile_stone_rune" or stoneVariant(), "Ground", x, z)
		end
	end
end

-- Mission 1: the winding dirt trail with stepped grass (or snow) edges, and the clearings' floors.
for z = -44, END_Z + 4, -TILE do
	for x = -60, 60, TILE do
		local d = offTrail(x, z)
		local side = x < trailX(z) and 0 or 180 -- edge tiles: their -X half faces away from the trail
		local c = clearingAt(x, z)
		local floor = c and c.floor
		if floor == "stone" then
			local rune = math.abs(x - c.x) == 4 and math.abs(z - c.z) == 4
			place(rune and "tile_stone_rune" or stoneVariant(), "Ground", x, z)
		elseif floor == "ruins" then
			place(pick({ "tile_stone_cracked", "tile_stone_cracked", "tile_stone", "tile_mixed_grass_stone", "tile_dirt", "tile_stone_pebbles" }),
				"Ground", x, z, rng:NextInteger(0, 3) * 90)
		elseif d <= TRAIL then
			place(dirtVariant(), "Ground", x, z)
		elseif d <= TRAIL + TILE then
			place(floor == "snow" and "tile_edge_snow_dirt" or "tile_edge_grass_dirt", "Ground", x, z, side)
		elseif floor == "snow" then
			place("tile_snow", "Ground", x, z)
		end
	end
end

---------------------------------------------------------------- lobby
local function ringPoint(r, degrees)
	local a = math.rad(degrees)
	return r * math.cos(a), r * math.sin(a)
end

-- Fence ring: a post every 12 degrees, open for 60 degrees around the gate at -Z (270 degrees).
local function offGate(a) -- signed angle from the gate direction, -180..180
	return ((a - 270 + 180) % 360) - 180
end
for k = 0, 29 do
	local postAngle = 270 + 6 + 12 * k
	local midAngle = postAngle + 6
	if math.abs(offGate(postAngle)) > 29 then
		local px, pz = ringPoint(FENCE_R, postAngle)
		local postName = (k % 5 == 2) and "fence_post_lantern" or (k % 5 == 4) and "fence_post_banner" or "fence_post"
		place(postName, "Lobby", px, pz, math.deg(math.atan2(px, pz))) -- front (banner, lantern) faces the centre
	end
	if math.abs(offGate(midAngle)) > 29 then
		local mx, mz = ringPoint(FENCE_R * math.cos(math.rad(6)), midAngle)
		place("fence_segment", "Lobby", mx, mz, 90 - midAngle) -- tangent to the ring, front towards the centre
	end
end

local gate = place("gate_arch", "Lobby", 0, GATE_Z, 0)
gate.Name = "LobbyGate"

local forge = place("forge_altar", "Lobby", -20, 2, -90) -- front faces the plaza centre
forge.Name = "SpellForge"
local prompt = Instance.new("ProximityPrompt")
prompt.Name = "ForgePrompt"
prompt.ActionText = "Forge Spells"
prompt.ObjectText = "Spell Forge"
prompt.HoldDuration = 0
prompt.MaxActivationDistance = 14
prompt.RequiresLineOfSight = false
prompt.KeyboardKeyCode = Enum.KeyCode.E
prompt.Parent = forge.Anvil
local sign = Instance.new("BillboardGui")
sign.Name = "Sign"
sign.Size = UDim2.fromOffset(170, 30)
sign.StudsOffset = Vector3.new(0, 3.2, 0)
sign.MaxDistance = 130
sign.LightInfluence = 0
local signText = Instance.new("TextLabel")
signText.Size = UDim2.fromScale(1, 1)
signText.BackgroundTransparency = 1
signText.Font = Enum.Font.GothamBold
signText.TextSize = 18
signText.TextColor3 = Kit.palette.gold
signText.TextStrokeTransparency = 0.4
signText.Text = "SPELL FORGE"
signText.Parent = sign
sign.Parent = forge.Gem

for _, spot in ipairs({ { -24, -18 }, { 24, -18 }, { -22, 24 }, { 22, 24 } }) do
	place("crystal_cluster", "Lobby", spot[1], spot[2], rng:NextInteger(0, 3) * 90)
end
for _, spot in ipairs({ { -13, -30 }, { 13, -30 } }) do
	place("lantern_post", "Lobby", spot[1], spot[2], spot[1] < 0 and -90 or 90)
end
for _ = 1, 24 do
	local a, r = rng:NextNumber(0, 360), rng:NextNumber(LOBBY_R + 0.5, FENCE_R - 1.2)
	local x, z = ringPoint(r, a)
	if z > GATE_Z + 8 or math.abs(x) > 16 then
		place(rng:NextNumber() < 0.5 and "flower_patch" or "grass_tuft", "Lobby", x, z, rng:NextNumber(0, 360))
	end
end

---------------------------------------------------------------- Mission 1: encounters and landmarks
local enemyHomes = {
	{ "GreenSlime", -12, -72 }, { "GreenSlime", 6, -76 }, { "GreenSlime", -4, -90 },
	{ "GreenSlime", -16, -98 }, { "GreenSlime", 8, -100 },
	{ "FrostSlime", -12, -196 }, { "FrostSlime", 12, -202 }, { "FrostSlime", 0, -216 },
	{ "Golem", -14, -316 }, { "Golem", 14, -324 },
	{ "Guardian", 0, -452 },
}
for _, home in ipairs(enemyHomes) do
	block(home[2], home[3], home[1] == "Guardian" and 30 or 10)
end
block(0, END_GATE_Z, 16)
block(0, GATE_Z - 4, 12)

-- A short fenced approach just past the lobby gate.
for _, side in ipairs({ -1, 1 }) do
	for i, z in ipairs({ -44, -52, -60 }) do
		place(i == 2 and "fence_post_lantern" or "fence_post", "Props", side * 14, z, side < 0 and -90 or 90)
		if z > -60 then
			place("fence_segment", "Props", side * 14, z - TILE / 2, side < 0 and -90 or 90)
		end
	end
	block(side * 14, -52, 10)
end

-- Lanterns along the trail edge, alternating sides: the trail is shaded, and they mark the way.
local lanternSide = 1
for z = -110, END_Z + 30, -46 do
	local x = trailX(z) + lanternSide * (TRAIL + 7)
	if not clearingAt(x, z, 2) and free(x, z, 3) then
		place("lantern_post", "Props", x, z, lanternSide < 0 and -90 or 90)
		block(x, z, 4)
	end
	lanternSide = -lanternSide
end

-- Frost glade: ice crystals round the snow, giant pines behind them.
for i = 0, 9 do
	local a = i * 36 + 10
	local x, z = ringPoint(34 + 3, a)
	x, z = x, z - 204
	if offTrail(x, z) > TRAIL + 8 then
		place(i % 3 == 0 and "crystal_cluster_large" or "crystal_cluster", "Props", x, z, rng:NextInteger(0, 3) * 90, { colors = { crystal = "ice" } })
		block(x, z, 4)
	end
end

-- Ruins: a broken ring of pillars and walls round the old plaza.
for i = 0, 9 do
	local a = i * 36 + 18
	local x, z = ringPoint(25 + rng:NextNumber(-2, 2), a)
	z -= 320
	if offTrail(x, z) > TRAIL + 4 then
		place(i % 3 == 1 and "ruin_wall" or "ruin_pillar", "Props", x, z, -a + 90 + rng:NextNumber(-15, 15))
		block(x, z, 5)
	end
end

-- Guardian clearing: a ring of large crystals, open where the trail enters and towards the end gate.
for i = 0, 11 do
	local a = i * 30 + 15
	local x, z = ringPoint(40, a)
	z -= 452
	if offTrail(x, z) > TRAIL + 8 and math.abs(z - END_GATE_Z) > 12 then
		place("crystal_cluster_large", "Props", x, z, rng:NextInteger(0, 3) * 90)
		block(x, z, 5)
	end
end

local endGate = place("gate_arch", "Props", 0, END_GATE_Z, 0)
endGate.Name = "EndGate"
endGate.Portal.CanCollide = true -- sealed until Mission 2 exists
endGate.Portal.Transparency = 0.15

---------------------------------------------------------------- forest
local giants = { "tree_giant_oak", "tree_giant_oak", "tree_giant_oak", "tree_giant_pine", "tree_giant_pine", "tree_ancient" }
local middles = { "tree_oak", "tree_oak", "tree_tall", "tree_tall", "tree_wide", "tree_twin", "tree_willow", "tree_bushy", "tree_pine", "tree_blossom" }
local treeSpots = {} -- {x, z, kind, trunkRadius}

local function spacingOk(x, z, giant)
	for _, t in ipairs(treeSpots) do
		local need = (giant and t[3] == "giant") and 21 or (giant or t[3] == "giant") and 10 or 9
		if dist(x, z, t[1], t[2]) < need then
			return false
		end
	end
	return true
end

local function plant(x, z, kind, assetName, scale)
	if not spacingOk(x, z, kind == "giant") or not free(x, z, kind == "giant" and 5 or 3) then
		return false
	end
	table.insert(treeSpots, { x, z, kind, kind == "giant" and 3.5 * scale or 1.2 * scale })
	local colors = nil
	if assetName == "tree_giant_oak" and rng:NextNumber() < 0.03 then
		colors = { leaf = "blossom", leaf_light = "blossom_light", leaf_dark = "blossom_dark" } -- a rare pink giant
	end
	place(assetName, "Forest", x, z, rng:NextNumber(0, 360), { scale = scale, colors = colors })
	return true
end

local function nearFrost(z)
	return math.abs(z + 204) < 50
end

-- Inside the play area: giants first, so their canopies close over the trail, then younger trees between.
for _ = 1, 3000 do
	local x, z = rng:NextNumber(-HALF_WIDTH + 4, HALF_WIDTH - 4), rng:NextNumber(END_Z + 8, GATE_Z - 26)
	if offTrail(x, z) > TRAIL + 6 and not clearingAt(x, z, 5) then -- trunks stand right at the trail's edge
		plant(x, z, "giant", nearFrost(z) and "tree_giant_pine" or pick(giants), rng:NextNumber(0.95, 1.3))
	end
end
for _ = 1, 3000 do
	local x, z = rng:NextNumber(-HALF_WIDTH + 3, HALF_WIDTH - 3), rng:NextNumber(END_Z + 8, GATE_Z - 20)
	if offTrail(x, z) > TRAIL + 12 and not clearingAt(x, z, 2) then -- low crowns kept out of the camera's way along the trail
		plant(x, z, "middle", nearFrost(z) and "tree_pine" or pick(middles), rng:NextNumber(1.5, 2.1))
	end
end

-- Outside the walls the forest carries on, simpler further out where the haze hides detail.
for _ = 1, 4000 do
	local side = rng:NextNumber() < 0.5 and -1 or 1
	local x, z = side * rng:NextNumber(HALF_WIDTH + 3, 124), rng:NextNumber(END_Z - 30, GATE_Z + 6)
	local far = math.abs(x) > 92
	plant(x, z, "giant", far and "tree_backdrop" or (nearFrost(z) and "tree_giant_pine" or pick(giants)), rng:NextNumber(0.9, 1.25))
end
for _ = 1, 700 do
	local side = rng:NextNumber() < 0.5 and -1 or 1
	local x, z = side * rng:NextNumber(HALF_WIDTH + 2, 84), rng:NextNumber(END_Z - 20, GATE_Z)
	plant(x, z, "middle", nearFrost(z) and "tree_pine" or pick(middles), rng:NextNumber(1.6, 2.2))
end
-- Round the lobby: giant trees enclose the clearing.
for _ = 1, 2500 do
	local a, r = rng:NextNumber(0, 360), rng:NextNumber(FENCE_R + 9, 130)
	local x, z = ringPoint(r, a)
	if z > GATE_Z + 2 or math.abs(x) > HALF_WIDTH + 3 then
		plant(x, z, "giant", r > 95 and "tree_backdrop" or pick(giants), rng:NextNumber(0.9, 1.2))
	end
end
for _ = 1, 600 do
	local a, r = rng:NextNumber(0, 360), rng:NextNumber(FENCE_R + 6, 80)
	local x, z = ringPoint(r, a)
	if z > GATE_Z + 2 or math.abs(x) > HALF_WIDTH + 3 then
		plant(x, z, "middle", pick(middles), rng:NextNumber(1.4, 2.0))
	end
end

---------------------------------------------------------------- forest floor
-- Undergrowth inside the play area: ferns, bushes, saplings, mushrooms at tree feet, fallen logs, stumps.
local function inPlay(x, z)
	return math.abs(x) < HALF_WIDTH - 1 and z < GATE_Z - 6 and z > END_Z + 4
end
local function scatter(count, assetName, minOff, radius, opts)
	local placed = 0
	for _ = 1, count * 6 do
		if placed >= count then
			break
		end
		local x, z = rng:NextNumber(-HALF_WIDTH + 1, HALF_WIDTH - 1), rng:NextNumber(END_Z + 6, GATE_Z - 8)
		local c = clearingAt(x, z)
		local inner = c and dist(x, z, c.x, c.z) < c.r - 6
		if offTrail(x, z) > minOff and not inner and free(x, z, radius) then
			local tooClose = false
			for _, t in ipairs(treeSpots) do
				if dist(x, z, t[1], t[2]) < t[4] + radius then
					tooClose = true
					break
				end
			end
			if not tooClose then
				place(assetName, "Undergrowth", x, z, rng:NextNumber(0, 360), opts and opts())
				block(x, z, radius)
				placed += 1
			end
		end
	end
end
scatter(14, "log_large", TRAIL + 14, 7)
scatter(12, "boulder", TRAIL + 10, 5)
scatter(16, "stump", TRAIL + 6, 2.5)
scatter(60, "sapling", TRAIL + 6, 2, function() return { scale = rng:NextNumber(0.9, 1.4) } end)
scatter(150, "bush", TRAIL + 5, 2, function() return { scale = rng:NextNumber(1, 1.5) } end)
scatter(320, "fern", TRAIL + 3, 1.5, function() return { scale = rng:NextNumber(0.9, 1.4) } end)
scatter(180, "forest_floor_patch", TRAIL + 1, 1.5)
scatter(240, "grass_tuft", TRAIL, 0.6)
scatter(30, "rock_small", TRAIL + 2, 1.5)

-- Mushrooms grow at the feet of trees.
for _, t in ipairs(treeSpots) do
	if inPlay(t[1], t[2]) and rng:NextNumber() < 0.55 then
		local a = rng:NextNumber(0, 360)
		local r = t[4] + rng:NextNumber(0.8, 2.2)
		local x, z = t[1] + math.cos(math.rad(a)) * r, t[2] + math.sin(math.rad(a)) * r
		if offTrail(x, z) > TRAIL + 2 then
			place(rng:NextNumber() < 0.5 and "mushroom_cluster" or "mushroom", "Undergrowth", x, z, rng:NextNumber(0, 360))
		end
	end
end

-- Flowers where light reaches the ground: the slime clearing and the trail's sunny edges.
for _ = 1, 26 do
	local a, r = rng:NextNumber(0, 360), rng:NextNumber(4, 22)
	local x, z = ringPoint(r, a)
	x, z = x - 4, z - 84
	if offTrail(x, z) > TRAIL + 2 and free(x, z, 1) then
		place("flower_patch", "Undergrowth", x, z, rng:NextNumber(0, 360))
	end
end

-- Bushes and ferns along the side walls hide where the play area ends.
for z = GATE_Z - 4, END_Z + 4, -5 do
	for _, s in ipairs({ -1, 1 }) do
		local x = s * (HALF_WIDTH - 1 + rng:NextNumber(-1.2, 0.8))
		place(rng:NextNumber() < 0.6 and "bush" or "fern", "Undergrowth", x, z + rng:NextNumber(-1.5, 1.5), rng:NextNumber(0, 360),
			{ scale = rng:NextNumber(1.1, 1.7) })
	end
end

-- Cliffs close the view behind the end gate.
local cliffs = { "cliff_low", "cliff_mid", "cliff_high" }
for x = -96, 96, 15 do
	place(cliffs[rng:NextInteger(2, 3)], "Cliffs", x + rng:NextNumber(-2, 2), END_Z - 18 + rng:NextNumber(-2, 2), 180 + rng:NextNumber(-6, 6))
end

---------------------------------------------------------------- bounds
local function wall(x1, z1, x2, z2)
	local length = dist(x1, z1, x2, z2)
	local w = Instance.new("Part")
	w.Name = "Wall"
	w.Anchored = true
	w.Transparency = 1
	w.CanQuery = false
	w.CastShadow = false
	w.Size = Vector3.new(1, 60, length + 1)
	w.CFrame = CFrame.lookAt(Vector3.new((x1 + x2) / 2, 30, (z1 + z2) / 2), Vector3.new(x2, 30, z2))
	w.Parent = group("Bounds")
end
-- lobby ring (closed except the gate), joined to the gate pillars
local ringPoints = {}
for k = 0, 30 do
	local a = 300 + k * 10 -- from 300 degrees round to 600 (= 240): everything except the gate side
	table.insert(ringPoints, { ringPoint(FENCE_R + 2, a) })
end
for i = 1, #ringPoints - 1 do
	wall(ringPoints[i][1], ringPoints[i][2], ringPoints[i + 1][1], ringPoints[i + 1][2])
end
wall(ringPoints[1][1], ringPoints[1][2], 11, GATE_Z)
wall(ringPoints[#ringPoints][1], ringPoints[#ringPoints][2], -11, GATE_Z)
-- Mission 1
wall(-11, GATE_Z - 1, -HALF_WIDTH, GATE_Z - 1)
wall(11, GATE_Z - 1, HALF_WIDTH, GATE_Z - 1)
wall(-HALF_WIDTH, GATE_Z - 1, -HALF_WIDTH, END_Z)
wall(HALF_WIDTH, GATE_Z - 1, HALF_WIDTH, END_Z)
wall(-HALF_WIDTH, END_Z, HALF_WIDTH, END_Z)

---------------------------------------------------------------- spawn and enemy markers
local spawn = Instance.new("SpawnLocation")
spawn.Name = "SpawnLocation"
spawn.Anchored = true
spawn.Size = Vector3.new(8, 0.2, 8)
spawn.CFrame = CFrame.new(0, 0.05, 16) -- facing -Z: the gate
spawn.Transparency = 1
spawn.CanCollide = false
spawn.CanQuery = false
spawn.Neutral = true
spawn.Duration = 0
spawn.Parent = workspace

-- The server spawns one enemy per marker (see Main.server.luau).
local markers = Instance.new("Folder")
markers.Name = "EnemySpawns"
local function marker(enemyType, x, z, yaw)
	local m = Instance.new("Part")
	m.Name = enemyType
	m.Anchored = true
	m.Size = Vector3.one
	m.Transparency = 1
	m.CanCollide = false
	m.CanQuery = false
	m.CanTouch = false
	m.CFrame = CFrame.new(x, 0.5, z) * CFrame.Angles(0, math.rad(yaw), 0)
	m:SetAttribute("EnemyType", enemyType)
	m.Parent = markers
end
for _, home in ipairs(enemyHomes) do
	marker(home[1], home[2], home[3], 180) -- facing +Z: towards players arriving from the lobby
end
marker("Dummy", 20, 2, 90) -- in the lobby, facing the plaza centre
markers.Parent = workspace

---------------------------------------------------------------- lighting: late-afternoon sun through a forest canopy
Lighting.ClockTime = 15.2
Lighting.GeographicLatitude = 30
Lighting.Brightness = 3
Lighting.Ambient = Color3.fromRGB(104, 110, 118)
Lighting.OutdoorAmbient = Color3.fromRGB(150, 160, 150)
Lighting.EnvironmentDiffuseScale = 0.7
Lighting.EnvironmentSpecularScale = 0.3
Lighting.ShadowSoftness = 0.3
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", Lighting)
atmosphere.Density = 0.4 -- haze swallows the far end of the strip
atmosphere.Offset = 0.2
atmosphere.Color = Color3.fromRGB(196, 222, 204)
atmosphere.Decay = Color3.fromRGB(104, 128, 112)
atmosphere.Glare = 0.2
atmosphere.Haze = 1.6
local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect", Lighting)
bloom.Intensity = 0.4
bloom.Size = 24
bloom.Threshold = 1.4
local rays = Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect", Lighting)
rays.Intensity = 0.06
rays.Spread = 0.7
local grade = Lighting:FindFirstChild("ForestGrade") or Instance.new("ColorCorrectionEffect", Lighting)
grade.Name = "ForestGrade"
grade.Saturation = 0.12
grade.Contrast = 0.06
grade.TintColor = Color3.fromRGB(255, 251, 240)
local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
if dof then
	dof.Enabled = false
end
local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds", workspace.Terrain)
clouds.Cover = 0.5
clouds.Density = 0.55

local parts, giantCount = 0, 0
for _, d in ipairs(map:GetDescendants()) do
	if d:IsA("BasePart") then
		parts += 1
	end
end
for _, t in ipairs(treeSpots) do
	if t[3] == "giant" then
		giantCount += 1
	end
end
return string.format("models=%d parts=%d trees=%d (giant or backdrop %d) markers=%d", placedCount, parts, #treeSpots, giantCount, #markers:GetChildren())
