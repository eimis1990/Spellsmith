-- Generates the whole Spellsmith map from primitives: ground, zones, forge, decor, bounds,
-- the player spawn, the enemy spawn markers and the lighting. The map is NOT stored as an asset;
-- this script is the map. Change the map here, re-run it, and record the change in wiki/entities/arena-map.md.
--
-- Run in Studio, Edit mode: through the Roblox Studio MCP `execute_luau` tool or pasted into the command bar.
-- Safe to re-run: it deletes and rebuilds its own output (Arena, EnemySpawns, SpawnLocation).
local Lighting = game:GetService("Lighting")

for _, name in ipairs({ "Baseplate", "SpawnLocation", "Arena", "EnemySpawns" }) do
	local old = workspace:FindFirstChild(name)
	if old then old:Destroy() end
end
pcall(function() workspace.StreamingEnabled = false end) -- compact map: everything is always loaded

local rng = Random.new(7) -- fixed seed: the same trees and crystals every run
local arena = Instance.new("Folder")
arena.Name = "Arena"
local FLAT = CFrame.Angles(0, 0, math.pi / 2)
local M = Enum.Material
local rgb = Color3.fromRGB

local function P(parent, props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = M.Slate
	for k, v in pairs(props) do p[k] = v end
	p.Parent = parent
	return p
end
local function group(name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = arena
	return m
end
-- flat disc whose top surface sits at `top`
local function disc(parent, name, x, z, radius, height, color, material, top)
	return P(parent, { Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(height, radius * 2, radius * 2),
		CFrame = CFrame.new(x, top - height / 2, z) * FLAT, Color = color, Material = material })
end
local function path(parent, a, b, width, color)
	local mid = (a + b) / 2
	local len = (b - a).Magnitude
	P(parent, { Name = "Path", Size = Vector3.new(width, 0.4, len), CFrame = CFrame.lookAt(Vector3.new(mid.X, -0.14, mid.Z), Vector3.new(b.X, -0.14, b.Z)), Color = color, Material = M.Cobblestone })
end
local function crystals(parent, x, z, color, scale, material)
	for i = 1, rng:NextInteger(3, 5) do
		local h = rng:NextNumber(2.5, 6) * scale
		local w = rng:NextNumber(0.8, 1.6) * scale
		local ox, oz = rng:NextNumber(-1.5, 1.5) * scale, rng:NextNumber(-1.5, 1.5) * scale
		P(parent, { Name = "Crystal", Size = Vector3.new(w, h, w), Color = color, Material = material or M.Neon, Transparency = 0.12,
			CFrame = CFrame.new(x + ox, h * 0.4, z + oz) * CFrame.Angles(math.rad(rng:NextNumber(-22, 22)), math.rad(rng:NextNumber(0, 90)), math.rad(rng:NextNumber(-22, 22))) })
	end
end

---------------------------------------------------------------- ground + zones
-- The ground top is y = 0 everywhere. Spell hit tests are 2D and rely on the map staying flat.
P(arena, { Name = "Ground", Size = Vector3.new(700, 8, 700), Position = Vector3.new(0, -4, -40), Color = rgb(88, 150, 74), Material = M.Grass })

local zones = group("Zones")
local purple, gold, magenta, cyan = rgb(170, 100, 255), rgb(255, 205, 90), rgb(255, 90, 220), rgb(110, 235, 255)
disc(zones, "SpawnRune", 0, 40, 14, 0.4, purple, M.Neon, 0.14)
disc(zones, "SpawnPad", 0, 40, 13, 0.6, rgb(150, 150, 168), M.Slate, 0.25)
disc(zones, "ArenaFloor", 0, -5, 40, 0.4, rgb(125, 118, 128), M.Cobblestone, 0.08)
disc(zones, "ForgeRune", -34, 36, 11.8, 0.4, gold, M.Neon, 0.12)
disc(zones, "ForgePad", -34, 36, 11, 0.5, rgb(80, 70, 105), M.Slate, 0.2)
disc(zones, "TrainingPad", 34, 36, 11, 0.5, rgb(150, 110, 70), M.WoodPlanks, 0.2)
disc(zones, "FrostField", -58, -48, 20, 0.4, rgb(225, 240, 255), M.Snow, 0.1)
disc(zones, "GolemQuarry", 58, -48, 20, 0.4, rgb(98, 92, 104), M.Rock, 0.1)
disc(zones, "SanctumRune", 0, -118, 37.2, 0.4, magenta, M.Neon, 0.1)
disc(zones, "Sanctum", 0, -118, 36, 0.5, rgb(58, 46, 84), M.Basalt, 0.18)
disc(zones, "SanctumInnerRune", 0, -118, 19, 0.4, magenta, M.Neon, 0.22)
disc(zones, "SanctumCore", 0, -118, 18, 0.5, rgb(48, 38, 72), M.Basalt, 0.26)

local stonePath = rgb(135, 128, 138)
path(zones, Vector3.new(0, 0, 27), Vector3.new(0, 0, 33), 9, stonePath)
path(zones, Vector3.new(0, 0, -44), Vector3.new(0, 0, -83), 10, stonePath)
path(zones, Vector3.new(-30, 0, -28), Vector3.new(-43, 0, -38), 7, stonePath)
path(zones, Vector3.new(30, 0, -28), Vector3.new(43, 0, -38), 7, stonePath)
path(zones, Vector3.new(-12, 0, 38), Vector3.new(-23, 0, 37), 6, stonePath)
path(zones, Vector3.new(12, 0, 38), Vector3.new(23, 0, 37), 6, stonePath)

-- glowing rune tiles
for i = 1, 6 do
	local a = i / 6 * math.pi * 2
	P(zones, { Name = "RuneTile", Size = Vector3.new(1.4, 0.1, 1.4), Color = purple, Material = M.Neon, CanCollide = false,
		CFrame = CFrame.new(math.cos(a) * 9, 0.28, 40 + math.sin(a) * 9) * CFrame.Angles(0, a, 0) })
end
for i = 1, 12 do
	local a = i / 12 * math.pi * 2
	P(zones, { Name = "RuneTile", Size = Vector3.new(2, 0.1, 2), Color = cyan, Material = M.Neon, CanCollide = false,
		CFrame = CFrame.new(math.cos(a) * 28, 0.22, -118 + math.sin(a) * 28) * CFrame.Angles(0, a + math.rad(45), 0) })
end

---------------------------------------------------------------- spell forge
-- The client looks up workspace.Arena.SpellForge.Anvil.ForgePrompt by name.
local forge = group("SpellForge")
P(forge, { Name = "Base", Size = Vector3.new(7, 1.2, 5), Position = Vector3.new(-34, 0.8, 36), Color = rgb(60, 55, 78) })
local anvil = P(forge, { Name = "Anvil", Size = Vector3.new(5, 1, 3.4), Position = Vector3.new(-34, 1.9, 36), Color = rgb(100, 95, 122), Material = M.Metal })
local gem = P(forge, { Name = "Gem", Size = Vector3.new(1.6, 3, 1.6), Color = purple, Material = M.Neon, CanCollide = false,
	CFrame = CFrame.new(-34, 5, 36) * CFrame.Angles(math.rad(35), math.rad(45), 0) })
local gemLight = Instance.new("PointLight")
gemLight.Color = purple
gemLight.Range = 22
gemLight.Brightness = 2.5
gemLight.Parent = gem
local sparkle = Instance.new("ParticleEmitter")
sparkle.Rate = 8
sparkle.Lifetime = NumberRange.new(1, 2)
sparkle.Speed = NumberRange.new(1, 2.5)
sparkle.SpreadAngle = Vector2.new(180, 180)
sparkle.Color = ColorSequence.new(gold, purple)
sparkle.LightEmission = 1
sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
sparkle.Parent = gem
for i = 1, 4 do
	local a = math.rad(45 + i * 90)
	local x, z = -34 + math.cos(a) * 7.5, 36 + math.sin(a) * 7.5
	P(forge, { Name = "RunePillar", Size = Vector3.new(1.3, 3.6, 1.3), Position = Vector3.new(x, 2, z), Color = rgb(72, 64, 92) })
	P(forge, { Name = "RuneCap", Size = Vector3.new(1.5, 0.35, 1.5), Position = Vector3.new(x, 3.95, z), Color = gold, Material = M.Neon, CanCollide = false })
end
local prompt = Instance.new("ProximityPrompt")
prompt.Name = "ForgePrompt"
prompt.ActionText = "Forge Spells"
prompt.ObjectText = "Spell Forge"
prompt.HoldDuration = 0
prompt.MaxActivationDistance = 14
prompt.RequiresLineOfSight = false
prompt.KeyboardKeyCode = Enum.KeyCode.E
prompt.Parent = anvil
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
signText.TextColor3 = gold
signText.TextStrokeTransparency = 0.4
signText.Text = "SPELL FORGE"
signText.Parent = sign
sign.Parent = gem
crystals(forge, -43, 30, purple, 0.8)
crystals(forge, -27, 45, purple, 0.7)

-- training corner fence
local training = group("TrainingGround")
for i = 1, 7 do
	local a = math.rad(-60 + i * 30)
	local x, z = 34 + math.cos(a) * 10.4, 36 + math.sin(a) * 10.4
	P(training, { Name = "Post", Size = Vector3.new(0.8, 3, 0.8), Position = Vector3.new(x, 1.5, z), Color = rgb(120, 85, 55), Material = M.Wood })
end

---------------------------------------------------------------- sanctum gate + crystals
local sanctum = group("SanctumDecor")
for _, side in ipairs({ -1, 1 }) do
	P(sanctum, { Name = "GatePillar", Size = Vector3.new(3, 12, 3), Position = Vector3.new(side * 8, 6, -80), Color = rgb(92, 84, 112) })
	P(sanctum, { Name = "GateRune", Size = Vector3.new(0.3, 7, 1), Position = Vector3.new(side * 8, 6, -78.4), Color = magenta, Material = M.Neon, CanCollide = false })
end
P(sanctum, { Name = "GateLintel", Size = Vector3.new(21, 2.4, 3.4), Position = Vector3.new(0, 13.2, -80), Color = rgb(78, 70, 98) })
for i = 1, 10 do
	local a = i / 10 * math.pi * 2 + 0.31
	local x, z = math.cos(a) * 39.5, -118 + math.sin(a) * 39.5
	if math.abs(x) > 9 or z < -118 then -- keep the gate side open
		local h = rng:NextNumber(9, 15)
		P(sanctum, { Name = "Spire", Size = Vector3.new(2.6, h, 2.6), Color = (i % 2 == 0) and magenta or cyan, Material = M.Neon, Transparency = 0.15,
			CFrame = CFrame.new(x, h * 0.42, z) * CFrame.Angles(math.rad(rng:NextNumber(-12, 12)), math.rad(rng:NextNumber(0, 90)), math.rad(rng:NextNumber(-12, 12))) })
	end
end

---------------------------------------------------------------- frost + quarry dressing
local frost = group("FrostDecor")
for i = 1, 6 do
	local a = i / 6 * math.pi * 2 + 0.5
	crystals(frost, -58 + math.cos(a) * 21, -48 + math.sin(a) * 21, rgb(190, 232, 255), 1, M.Ice)
end
local quarry = group("QuarryDecor")
for i = 1, 9 do
	local a = i / 9 * math.pi * 2 + 0.2
	local s = rng:NextNumber(2.5, 6)
	P(quarry, { Name = "Rock", Size = Vector3.new(s, s * rng:NextNumber(0.6, 1.1), s * rng:NextNumber(0.7, 1.2)), Color = rgb(88, 84, 96), Material = M.Rock,
		CFrame = CFrame.new(58 + math.cos(a) * 21.5, s * 0.3, -48 + math.sin(a) * 21.5) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 3), rng:NextNumber(-0.4, 0.4)) })
end

---------------------------------------------------------------- ruins around the combat arena
local ruins = group("Ruins")
for i = 1, 14 do
	local a = i / 14 * math.pi * 2
	local x, z = math.sin(a) * 43, -5 + math.cos(a) * 43
	-- leave openings toward spawn, the sanctum path and the two side zones
	local open = math.abs(x) < 9 or (z < -20 and z > -42 and math.abs(x) > 24)
	if not open then
		local h = rng:NextNumber(4, 11)
		P(ruins, { Name = "Pillar", Size = Vector3.new(3, h, 3), Position = Vector3.new(x, h / 2, z), Color = rgb(150, 146, 158) })
		P(ruins, { Name = "PillarBase", Size = Vector3.new(4, 1, 4), Position = Vector3.new(x, 0.5, z), Color = rgb(128, 124, 138) })
		if rng:NextNumber() < 0.5 then
			P(ruins, { Name = "Rubble", Size = Vector3.new(2.6, 2, 3.4), Color = rgb(140, 136, 148),
				CFrame = CFrame.new(x + rng:NextNumber(-4, 4), 0.8, z + rng:NextNumber(3, 5)) * CFrame.Angles(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 3), rng:NextNumber(-0.5, 0.5)) })
		end
	end
end
crystals(ruins, -15, 52, purple, 0.6)
crystals(ruins, 15, 52, purple, 0.6)

---------------------------------------------------------------- trees
local keepClear = { -- { x, z, radius }
	{ 0, 40, 18 }, { 0, -5, 47 }, { -34, 36, 15 }, { 34, 36, 15 }, { -58, -48, 25 }, { 58, -48, 25 }, { 0, -118, 44 }, { 0, -63, 12 },
	{ -36, -33, 9 }, { 36, -33, 9 },
}
local trees = group("Trees")
local placed = 0
for _ = 1, 400 do
	if placed >= 46 then break end
	local x, z = rng:NextNumber(-135, 135), rng:NextNumber(-195, 95)
	local ok = true
	for _, c in ipairs(keepClear) do
		if (x - c[1]) ^ 2 + (z - c[2]) ^ 2 < c[3] ^ 2 then ok = false break end
	end
	if ok then
		placed += 1
		local h = rng:NextNumber(7, 11)
		local leaf = rng:NextNumber() < 0.5 and rgb(62, 132, 62) or rgb(78, 152, 70)
		P(trees, { Name = "Trunk", Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, 1.7, 1.7), CFrame = CFrame.new(x, h / 2, z) * FLAT, Color = rgb(108, 78, 52), Material = M.Wood })
		P(trees, { Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.one * rng:NextNumber(8, 11), Position = Vector3.new(x, h + 2, z), Color = leaf, Material = M.SmoothPlastic, CanCollide = false })
		P(trees, { Name = "Leaves", Shape = Enum.PartType.Ball, Size = Vector3.one * rng:NextNumber(5, 7), Position = Vector3.new(x + rng:NextNumber(-2, 2), h + 6.5, z + rng:NextNumber(-2, 2)), Color = leaf, Material = M.SmoothPlastic, CanCollide = false })
	end
end

---------------------------------------------------------------- invisible bounds
local bounds = group("Bounds")
local function wall(x, z, sx, sz)
	P(bounds, { Name = "Wall", Size = Vector3.new(sx, 80, sz), Position = Vector3.new(x, 40, z), Transparency = 1, CanQuery = false, CastShadow = false })
end
wall(-112, -50, 4, 250)
wall(112, -50, 4, 250)
wall(0, 75, 228, 4)
wall(0, -172, 228, 4)

arena.Parent = workspace
task.wait()

---------------------------------------------------------------- spawn + enemy markers
local spawn = Instance.new("SpawnLocation")
spawn.Name = "SpawnLocation"
spawn.Anchored = true
spawn.Size = Vector3.new(10, 0.4, 10)
spawn.Position = Vector3.new(0, 0.1, 40)
spawn.Transparency = 1
spawn.CanCollide = false
spawn.Neutral = true
spawn.Duration = 0
spawn.Parent = workspace

-- The server spawns one enemy per marker (see Main.server.luau). `aggro` overrides the territory
-- radius for the marker's FIRST spawn only; respawns use the enemy type's own value.
local markers = Instance.new("Folder")
markers.Name = "EnemySpawns"
local function marker(enemyType, x, z, yaw, aggro)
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
	if aggro then m:SetAttribute("Aggro", aggro) end
	m.Parent = markers
end
marker("GreenSlime", -9, 12, 180)
marker("GreenSlime", 9, 12, 180)
marker("GreenSlime", 0, 2, 180, 50) -- the greeter: walks up to a new player on the spawn pad
marker("GreenSlime", -18, -8, 180)
marker("GreenSlime", 18, -8, 180)
marker("FrostSlime", -64, -43, 180)
marker("FrostSlime", -52, -45, 180)
marker("FrostSlime", -58, -56, 180)
marker("Golem", 52, -45, 180)
marker("Golem", 64, -53, 180)
marker("Guardian", 0, -118, 180)
marker("Dummy", 34, 36, 90)
markers.Parent = workspace

---------------------------------------------------------------- lighting
Lighting.ClockTime = 15.3
Lighting.Brightness = 2.4
Lighting.Ambient = rgb(70, 60, 95)
Lighting.OutdoorAmbient = rgb(125, 118, 145)
local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
if atmosphere then
	atmosphere.Density = 0.27
	atmosphere.Color = rgb(196, 178, 224)
	atmosphere.Haze = 1.1
end
local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
if bloom then
	bloom.Intensity = 0.55
	bloom.Size = 28
	bloom.Threshold = 1.2
end
local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
if dof then dof.Enabled = false end

return string.format("arena parts=%d, trees=%d, markers=%d", #arena:GetDescendants(), placed, #markers:GetChildren())
