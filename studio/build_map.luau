-- Generates the Spellsmith world from kit assets: the circular lobby and Mission 1, "Forest Path", up to its
-- end gate. Also places the player spawn, the enemy spawn markers and the lighting. The world is NOT stored
-- as an asset; this script is the world. Change it here, re-run it, and record the change in the wiki
-- (wiki/entities/lobby.md, wiki/entities/mission-1-forest-path.md).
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
local HALF_WIDTH = 50 -- playable corridor: x from -50 to 50
local ROAD = { [-12] = true, [-4] = true, [4] = true, [12] = true } -- road columns (32 studs)
local EDGE_X = 20 -- road edge tiles sit at x = -20 and 20
local FROST = { x = 0, z = -204, r = 42 } -- snow covers the margins too
local RUINS = { from = -252, to = -388 } -- dirt road between these rows (transition rows at both ends)
local BOSS = { x = 0, z = -452, r = 34 }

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

---------------------------------------------------------------- ground
-- One big studded grass slab under everything; tiles sit 0.05 above it so their tops never z-fight.
local base = Instance.new("Part")
base.Name = "GrassBase"
base.Anchored = true
base.Size = Vector3.new(320, 4, 720)
base.CFrame = CFrame.new(0, -2.05, -240)
base.Color = Kit.palette.grass
base.Material = Enum.Material.Plastic
base.TopSurface = Enum.SurfaceType.Studs
base.BottomSurface = Enum.SurfaceType.Smooth
base.Parent = group("Ground")

local function stoneVariant()
	local roll = rng:NextNumber()
	return roll < 0.12 and "tile_stone_cracked" or roll < 0.2 and "tile_stone_pebbles" or "tile_stone"
end
local function dirtVariant()
	local roll = rng:NextNumber()
	return roll < 0.15 and "tile_dirt_pebbles" or roll < 0.3 and "tile_dirt_worn" or "tile_dirt"
end

-- Lobby plaza, plus the two cells under the gate.
for x = -36, 36, TILE do
	for z = -36, 36, TILE do
		local cx, cz = x, z
		local d = dist(cx, cz, 0, 0)
		if d <= LOBBY_R or (cz == -36 and math.abs(cx) <= 4) then
			local rune = math.abs(cx) == 4 and math.abs(cz) == 4
			place(rune and "tile_stone_rune" or stoneVariant(), "Ground", cx, cz)
		end
	end
end

-- Mission 1 corridor: road columns, road edges, the frost glade, the ruins' dirt road and the boss plaza.
for z = -44, END_Z + 4, -TILE do
	local dirtRoad = z < RUINS.from and z > RUINS.to
	for x = -44, 44, TILE do
		local inBoss = dist(x, z, BOSS.x, BOSS.z) <= BOSS.r
		local inFrost = dist(x, z, FROST.x, FROST.z) <= FROST.r
		local side = x < 0 and 0 or 180 -- edge tiles: their -X half faces away from the road
		if ROAD[x] then
			if z == RUINS.from then
				place("tile_edge_dirt_stone", "Ground", x, z, -90) -- stone towards the lobby, dirt ahead
			elseif z == RUINS.to then
				place("tile_edge_dirt_stone", "Ground", x, z, 90)
			else
				place(dirtRoad and dirtVariant() or stoneVariant(), "Ground", x, z)
			end
		elseif math.abs(x) == EDGE_X then
			if inBoss then
				place(stoneVariant(), "Ground", x, z)
			elseif inFrost then
				place("tile_edge_snow_stone", "Ground", x, z, side)
			else
				place((dirtRoad or z == RUINS.from or z == RUINS.to) and "tile_edge_grass_dirt" or "tile_edge_grass_stone", "Ground", x, z, side)
			end
		elseif inBoss then
			local rune = math.abs(x) == 4 and math.abs(z - BOSS.z) == 4
			place(rune and "tile_stone_rune" or stoneVariant(), "Ground", x, z)
		elseif inFrost then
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
for _ = 1, 14 do
	local a, r = rng:NextNumber(0, 360), rng:NextNumber(LOBBY_R + 0.5, FENCE_R - 1.5)
	local x, z = ringPoint(r, a)
	if z > GATE_Z + 8 or math.abs(x) > 16 then
		place(rng:NextNumber() < 0.5 and "flower_patch" or "grass_tuft", "Lobby", x, z, rng:NextNumber(0, 360))
	end
end

---------------------------------------------------------------- Mission 1 dressing
local enemyHomes = {
	{ "GreenSlime", -10, -66 }, { "GreenSlime", 10, -70 }, { "GreenSlime", 0, -84 },
	{ "GreenSlime", -16, -100 }, { "GreenSlime", 14, -104 },
	{ "FrostSlime", -12, -196 }, { "FrostSlime", 12, -202 }, { "FrostSlime", 0, -216 },
	{ "Golem", -14, -316 }, { "Golem", 14, -324 },
	{ "Guardian", BOSS.x, BOSS.z },
}
local blocked = {} -- {x, z, r}: keeps scattered props and trees off important spots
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
for _, home in ipairs(enemyHomes) do
	block(home[2], home[3], home[1] == "Guardian" and 30 or 12)
end
block(0, END_GATE_Z, 18)

-- Lantern posts along both road edges, staggered.
for z = -60, END_Z + 40, -80 do
	for _, side in ipairs({ -1, 1 }) do
		local zz = side < 0 and z or z - 40
		if zz > END_Z + 24 and dist(0, zz, BOSS.x, BOSS.z) > BOSS.r + 2 then
			place("lantern_post", "Props", side * 27, zz, side < 0 and -90 or 90)
			block(side * 27, zz, 5)
		end
	end
end

-- Wooden borders along the road between encounters.
local function fenceRun(x, zFrom, zTo)
	local yaw = x < 0 and -90 or 90 -- banner and lantern side faces the road
	local i = 0
	for z = zFrom, zTo, -TILE do
		local name = (i % 4 == 0) and "fence_post_lantern" or (i % 4 == 2) and "fence_post_banner" or "fence_post"
		place(name, "Props", x, z, yaw)
		if z - TILE >= zTo then
			place("fence_segment", "Props", x, z - TILE / 2, yaw)
		end
		i += 1
	end
	block(x, (zFrom + zTo) / 2, math.abs(zFrom - zTo) / 2 + 3)
end
for _, run in ipairs({ { -128, -168 }, { -264, -296 }, { -344, -376 } }) do
	fenceRun(-31, run[1], run[2])
	fenceRun(31, run[1], run[2])
end

-- Frost glade: ice crystals around the snow.
for i = 0, 7 do
	local a = i * 45 + 22.5
	local x, z = FROST.x + math.cos(math.rad(a)) * (FROST.r + 2), FROST.z + math.sin(math.rad(a)) * (FROST.r + 2)
	if math.abs(x) > 26 then
		place(i % 3 == 0 and "crystal_cluster_large" or "crystal_cluster", "Props", x, z, rng:NextInteger(0, 3) * 90, { colors = { crystal = "ice" } })
		block(x, z, 4)
	end
end

-- Ruins: broken pillars and walls flank the dirt road.
for _, r in ipairs({ { -34, -270, "ruin_pillar" }, { 36, -282, "ruin_wall" }, { -40, -300, "ruin_wall" },
	{ 34, -312, "ruin_pillar" }, { -33, -334, "ruin_pillar" }, { 38, -348, "rock_large" },
	{ -42, -356, "rock_large" }, { 33, -366, "ruin_pillar" }, { -36, -378, "log" } }) do
	place(r[3], "Props", r[1], r[2], rng:NextInteger(0, 3) * 90 + rng:NextNumber(-12, 12))
	block(r[1], r[2], 5)
end

-- Boss plaza: a ring of large crystals.
for i = 0, 9 do
	local a = i * 36 + 18
	local x, z = BOSS.x + math.cos(math.rad(a)) * (BOSS.r + 4), BOSS.z + math.sin(math.rad(a)) * (BOSS.r + 4)
	if math.abs(x) < HALF_WIDTH - 2 and math.abs(z - END_GATE_Z) > 10 and z < BOSS.z + 30 then
		place("crystal_cluster_large", "Props", x, z, rng:NextInteger(0, 3) * 90)
		block(x, z, 5)
	end
end

local endGate = place("gate_arch", "Props", 0, END_GATE_Z, 0)
endGate.Name = "EndGate"
endGate.Portal.CanCollide = true -- sealed until Mission 2 exists
endGate.Portal.Transparency = 0.15

-- Scattered small props on the grass margins inside the corridor.
local scatter = { "grass_tuft", "grass_tuft", "grass_tuft", "flower_patch", "flower_patch", "mushroom", "mushroom_cluster",
	"rock_small", "rock_small", "bush", "bush", "rock_large", "crate_stack", "log" }
for _ = 1, 900 do
	local side = rng:NextNumber() < 0.5 and -1 or 1
	local x, z = side * rng:NextNumber(26, HALF_WIDTH - 3), rng:NextNumber(END_Z + 10, GATE_Z - 8)
	local inside = dist(x, z, FROST.x, FROST.z) > FROST.r and dist(x, z, BOSS.x, BOSS.z) > BOSS.r + 1
	if inside and free(x, z, 2) then
		local name = scatter[rng:NextInteger(1, #scatter)]
		place(name, "Props", x, z, rng:NextNumber(0, 360))
		block(x, z, (name == "rock_large" or name == "crate_stack" or name == "log") and 5 or 2)
	end
end

---------------------------------------------------------------- forest and cliffs
local trees = { "tree_oak", "tree_oak", "tree_oak", "tree_tall", "tree_tall", "tree_wide", "tree_wide", "tree_pine",
	"tree_pine", "tree_bushy", "tree_bushy", "tree_twin", "tree_willow", "tree_blossom" }
local treeSpots = {}
local function tryTree(x, z, spacing, scale, pick)
	for _, t in ipairs(treeSpots) do
		if dist(x, z, t[1], t[2]) < spacing then
			return
		end
	end
	if not free(x, z, 3) then
		return
	end
	table.insert(treeSpots, { x, z })
	place(pick or trees[rng:NextInteger(1, #trees)], "Forest", x, z, rng:NextNumber(0, 360), { scale = scale })
end

-- Dense forest on both sides of the corridor, outside the playable area.
for _ = 1, 3000 do
	local side = rng:NextNumber() < 0.5 and -1 or 1
	local x, z = side * rng:NextNumber(55, 96), rng:NextNumber(END_Z - 12, -30)
	local frosty = math.abs(z - FROST.z) < 40
	tryTree(x, z, 10, rng:NextNumber(1.0, 1.6), frosty and "tree_pine" or nil)
end
-- Trees inside the corridor margins, so the road runs through the forest rather than past it.
for _ = 1, 1200 do
	local side = rng:NextNumber() < 0.5 and -1 or 1
	local x, z = side * rng:NextNumber(34, HALF_WIDTH - 3), rng:NextNumber(END_Z + 20, GATE_Z - 14)
	if dist(x, z, BOSS.x, BOSS.z) > BOSS.r + 6 then
		tryTree(x, z, 13, rng:NextNumber(0.85, 1.2), math.abs(z - FROST.z) < FROST.r and "tree_pine" or nil)
	end
end
-- Bushes along the invisible side walls hide where the playable area ends.
for z = GATE_Z - 6, END_Z + 6, -7 do
	for _, side in ipairs({ -1, 1 }) do
		local x = side * (HALF_WIDTH - 1 + rng:NextNumber(-1, 1))
		if free(x, z, 1) then
			place("bush", "Props", x, z + rng:NextNumber(-2, 2), rng:NextNumber(0, 360), { scale = rng:NextNumber(1, 1.6) })
		end
	end
end
-- Trees around the lobby, outside the fence ring.
for _ = 1, 1500 do
	local a, r = rng:NextNumber(0, 360), rng:NextNumber(FENCE_R + 7, 100)
	local x, z = ringPoint(r, a)
	if z > GATE_Z + 4 or math.abs(x) > HALF_WIDTH + 5 then
		tryTree(x, z, 10, rng:NextNumber(1.0, 1.5))
	end
end

local cliffs = { "cliff_low", "cliff_mid", "cliff_high" }
local function cliffRow(fromX, fromZ, toX, toZ, yaw)
	local length = dist(fromX, fromZ, toX, toZ)
	local count = math.ceil(length / 15)
	for i = 0, count do
		local t = i / count
		local x, z = fromX + (toX - fromX) * t, fromZ + (toZ - fromZ) * t
		local jitter = rng:NextNumber(-2.5, 2.5)
		x += math.abs(toZ - fromZ) > 0 and jitter or 0
		z += math.abs(toX - fromX) > 0 and jitter or 0
		place(cliffs[rng:NextInteger(1, 3)], "Cliffs", x, z, yaw + rng:NextNumber(-6, 6))
	end
end
cliffRow(-106, 70, -106, END_Z - 20, -90) -- left wall, facing the corridor
cliffRow(106, 70, 106, END_Z - 20, 90)
cliffRow(-100, END_Z - 26, 100, END_Z - 26, 180) -- behind the end gate
cliffRow(-100, 76, 100, 76, 0) -- behind the lobby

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
-- Mission 1 corridor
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

---------------------------------------------------------------- lighting
Lighting.ClockTime = 14
Lighting.Brightness = 3
Lighting.Ambient = Color3.fromRGB(100, 95, 120)
Lighting.OutdoorAmbient = Color3.fromRGB(150, 145, 168)
Lighting.EnvironmentDiffuseScale = 0.6
Lighting.EnvironmentSpecularScale = 0.3
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", Lighting)
atmosphere.Density = 0.26
atmosphere.Offset = 0.1
atmosphere.Color = Color3.fromRGB(199, 214, 236)
atmosphere.Decay = Color3.fromRGB(128, 138, 170)
atmosphere.Glare = 0.1
atmosphere.Haze = 0.8
local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect", Lighting)
bloom.Intensity = 0.4
bloom.Size = 24
bloom.Threshold = 1.4
local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
if dof then
	dof.Enabled = false
end
local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds", workspace.Terrain)
clouds.Cover = 0.5
clouds.Density = 0.55

local parts = 0
for _, d in ipairs(map:GetDescendants()) do
	if d:IsA("BasePart") then
		parts += 1
	end
end
return string.format("models=%d parts=%d trees=%d markers=%d", placedCount, parts, #treeSpots, #markers:GetChildren())
