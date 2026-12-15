-- Generates Mission 2, the Whispering Mire (wiki/entities/mission-2-map.md), since 2026-12-13: the Studio-made map of
-- 2026-12-08 rebuilt in the clean stud-tile style of Mission 3, in the same layout and at the same heights, so the
-- cinematics, the gate and the boss stay where they were. Round M2 = (6000, 0, -3000), from the south: the meadow
-- where a run starts (0), a ruined gate between two watchtowers, the stream and its bridge, stairs up to the hub
-- terrace (8) with its plaza of giant mushrooms; the pond wing west with a boardwalk over the pond to the lily island
-- and the drowned temple (12, the first key); the spore shrine east (9, the second key); the crypt north-east (12, the
-- third key); the moat, the walled causeway and the stairs up to the sanctum (16), whose gate seals behind a player and
-- where the Mycelium Overlord waits on its dais.
--
-- Built with the shared MapBuilder (src/ServerStorage/Spellsmith/MapBuilder.luau): stud tiles, rock columns round every
-- edge, Terrain water, real stairs (steps of half a stud) wherever the floor changes height. Props from the owner's map
-- pack (ServerStorage.Spellsmith.StuddedPack, licensed for use, not redistribution: wiki/entities/studded-map-pack.md).
-- The first run moves the Studio-made map into ServerStorage.Spellsmith.Backups.Mission2Studio (kept, not deleted).
--
-- Run in Studio, Edit mode, through the Roblox Studio MCP `execute_luau` tool or the command bar. Safe to re-run: it
-- rebuilds only what it makes (Map.Mission2, Map.Ground.Mission2, the Terrain water in its area and the EnemySpawns
-- markers with MissionId 2).
local ServerStorage = game:GetService("ServerStorage")
local Terrain = workspace.Terrain
-- the shared builder; a clone, since Studio caches a module's first require
local MapBuilder = require(ServerStorage.Spellsmith.MapBuilder:Clone())
local M2 = Vector3.new(6000, 0, -3000)
local keyTemplate, barrierTemplate = MapBuilder.kit() -- first, while the Studio-made map (the kit's first source) is here

-- the Studio-made map, kept once, out of the world
local map = workspace:FindFirstChild("Map")
local old = map and map:FindFirstChild("Mission2")
if old and not old:GetAttribute("Built") then
	local backups = ServerStorage.Spellsmith:FindFirstChild("Backups")
	if not backups then
		backups = Instance.new("Folder")
		backups.Name = "Backups"
		backups.Parent = ServerStorage.Spellsmith
	end
	if not backups:FindFirstChild("Mission2Studio") then
		local keep = Instance.new("Folder")
		keep.Name = "Mission2Studio"
		keep:SetAttribute("Note", "The Studio-made Mission 2 map of 2026-12-08 to 2026-12-13, replaced by studio/build_mission2.luau")
		keep.Parent = backups
		old.Parent = keep
		local oldGround = map.Ground:FindFirstChild("Mission2")
		if oldGround then
			oldGround.Name = "Ground.Mission2"
			oldGround.Parent = keep
		end
	end
end

local B = MapBuilder.new({ origin = M2, name = "Mission2", missionId = 2, seed = 22,
	clear = { centre = Vector3.new(0, -8, -40), size = Vector3.new(600, 60, 760) } })
B.clear()
local root, rng = B.root, B.rng
root:SetAttribute("Built", "studio/build_mission2.luau")
local C, shade = MapBuilder.C, MapBuilder.shade
local L, group, block, span, disc, bound, light, motes = B.L, B.group, B.block, B.span, B.disc, B.bound, B.light, B.motes
local pack, lightUp = B.pack, B.lightUp
local cellAt, setCell, region, inCircle, inEllipse, land, water = B.cellAt, B.setCell, B.region, B.inCircle, B.inEllipse, B.land, B.water
local trail, stairs, planks, wall, pillar = B.trail, B.stairs, B.planks, B.wall, B.pillar

-- the mire's colours
local K = {
	mire = Color3.fromRGB(86, 152, 92), mireDark = Color3.fromRGB(70, 132, 82), moss = Color3.fromRGB(112, 162, 96),
	earth = Color3.fromRGB(112, 90, 72), mossRock = Color3.fromRGB(104, 116, 96), path = Color3.fromRGB(176, 150, 112),
	paver = Color3.fromRGB(162, 158, 170), paverDark = Color3.fromRGB(132, 128, 146), temple = Color3.fromRGB(176, 166, 138),
	templeDark = Color3.fromRGB(134, 124, 100), crypt = Color3.fromRGB(116, 112, 130), cryptDark = Color3.fromRGB(78, 74, 92),
	shrine = Color3.fromRGB(110, 170, 140), sanctum = Color3.fromRGB(150, 140, 164), rune = Color3.fromRGB(150, 96, 220),
	teal = Color3.fromRGB(90, 220, 200), firefly = Color3.fromRGB(220, 255, 140),
}

---------------------------------------------------------------- the ground

-- the meadow (0): grass, the path up its middle
region(-176, 144, 176, 280, function(ix, iz, cx)
	setCell(ix, iz, land(0, math.abs(cx) < 8 and K.path or (rng:NextNumber() < 0.15 and K.mireDark or K.mire), K.earth, "meadow"))
end)
-- the stream (water from -5 to -0.8)
region(-176, 96, 176, 144, function(ix, iz)
	setCell(ix, iz, water("water"))
end)
-- the hub terrace (8), the stairs from the stream cut into its south edge
region(-120, -104, 224, 96, function(ix, iz, cx, cz)
	if math.abs(cx) < 16 and cz > 80 then
		return -- the stairs
	end
	local c = land(8, rng:NextNumber() < 0.15 and K.mireDark or K.mire, K.earth, "terrace")
	if inCircle(cx, cz, 0, -16, 30) then
		c.cap = ((ix + iz) % 2 == 0) and K.paver or K.paverDark
	end
	if inCircle(cx, cz, 176, -32, 24) then -- the spore shrine's round step (9)
		c = land(9, inCircle(cx, cz, 176, -32, 16) and K.shrine or shade(K.shrine, 0.85), K.paverDark, "terrace")
	end
	setCell(ix, iz, c)
end)
-- the pond wing (8): the pond (bed 3, water to 7.2) round the lily island
region(-256, -104, -120, 96, function(ix, iz, cx, cz)
	local c = land(8, rng:NextNumber() < 0.15 and K.mireDark or K.mire, K.earth, "pondwing")
	if inEllipse(cx, cz, -188, -8, 56, 60) and not inCircle(cx, cz, -188, -8, 14) then
		c = water("pond", 3, 7.2)
	elseif inCircle(cx, cz, -188, -8, 14) then
		c = land(8, K.moss, K.earth, "pondwing")
	end
	setCell(ix, iz, c)
end)
-- the drowned temple's platform (12), up its stairs from the pond's north shore
region(-240, -176, -136, -112, function(ix, iz)
	setCell(ix, iz, land(12, (ix + iz) % 2 == 0 and K.temple or shade(K.temple, 0.92), K.templeDark, "temple"))
end)
-- the crypt's yard (12)
region(112, -216, 232, -112, function(ix, iz)
	setCell(ix, iz, land(12, (ix + iz) % 2 == 0 and K.crypt or shade(K.crypt, 0.9), K.cryptDark, "crypt"))
end)
-- the moat (bed 1, water to 6.2) north of the hub, and the causeway (8) across it
region(-112, -160, 112, -104, function(ix, iz, cx)
	if math.abs(cx) < 8 then
		setCell(ix, iz, land(8, K.paver, K.paverDark, "causeway"))
	else
		setCell(ix, iz, water("moat", 1, 6.2))
	end
end)
-- the sanctum (16): the forecourt at the gate, the way in, and the round court of radius 66 round (0, -290)
region(-40, -208, 40, -184, function(ix, iz)
	setCell(ix, iz, land(16, (ix + iz) % 2 == 0 and K.sanctum or shade(K.sanctum, 0.92), K.paverDark, "sanctum"))
end)
region(-24, -232, 24, -208, function(ix, iz)
	setCell(ix, iz, land(16, (ix + iz) % 2 == 0 and K.sanctum or shade(K.sanctum, 0.92), K.paverDark, "sanctum"))
end)
region(-72, -360, 72, -220, function(ix, iz, cx, cz)
	local d = math.sqrt(cx * cx + (cz + 290) ^ 2)
	if d <= 66 then
		local cap = if d >= 30 and d <= 38 then (((ix + iz) % 2 == 0) and K.rune:Lerp(K.sanctum, 0.5) or K.rune:Lerp(K.sanctum, 0.62))
			else (((ix + iz) % 2 == 0) and K.sanctum or shade(K.sanctum, 0.92))
		setCell(ix, iz, land(16, cap, K.paverDark, "sanctum"))
	end
end)

-- trails across the terrace: north to the causeway, west to the boardwalk, east to the shrine, north-east to the crypt
trail({ { 0, 80 }, { 0, 16 } }, 5, K.path)
trail({ { 0, -48 }, { 0, -104 } }, 5, K.path)
trail({ { -30, -16 }, { -120, -12 } }, 5, K.path)
trail({ { 30, -16 }, { 152, -28 } }, 5, K.path)
trail({ { 60, -20 }, { 120, -70 }, { 176, -96 } }, 5, K.path)
trail({ { -188, -72 }, { -188, -104 } }, 5, K.path)

-- passages: stairs stand there, so no rock column is raised on them
local PASSAGES = {
	{ -16, 80, 16, 96 }, -- the stream's bank up to the terrace
	{ -200, -112, -176, -104 }, -- the pond wing up to the temple
	{ 160, -112, 192, -104 }, -- the terrace up to the crypt
	{ -16, -184, 16, -160 }, -- the causeway up to the sanctum
}
local OWN_WALLS = { causeway = true, sanctum = true }
local COLUMN = {
	meadow = { 10, 16, K.mossRock, K.mire }, water = { 9, 14, K.mossRock, K.mire }, terrace = { 8, 14, K.mossRock, K.mire },
	pondwing = { 8, 14, K.mossRock, K.mire }, pond = { 8, 14, K.mossRock, K.mire }, temple = { 8, 14, K.templeDark, K.temple },
	crypt = { 10, 18, K.cryptDark, K.crypt }, moat = { 9, 13, K.mossRock, K.mire }, default = { 10, 14, K.mossRock, K.mire },
}
local tiles, bodies, columnCount = B.buildGround({ ownWalls = OWN_WALLS, columns = COLUMN, passages = PASSAGES })

---------------------------------------------------------------- stairs, bridges, walls

-- every change of floor has stairs of half-stud steps
stairs(-16, 16, 96, 80, 0, 8, 16, K.paver)
stairs(-200, -176, -104, -112, 8, 12, 8, K.temple)
stairs(160, 192, -104, -112, 8, 12, 8, K.crypt)
stairs(-16, 16, -160, -184, 8, 16, 16, K.paver)
-- the stairs' sides: walls where they rise between drops
for _, side in { -1, 1 } do
	span("Walls", side * 16 - 1.5, -6, 80, side * 16 + 1.5, 9.5, 97, K.paverDark)
	bound(side * 16 - 1.5, 9.5, 80, side * 16 + 1.5, 50, 97)
	span("Walls", side * 16 - 1.5, 0, -185, side * 16 + 1.5, 19, -159, K.paverDark)
	bound(side * 16 - 1.5, 19, -185, side * 16 + 1.5, 60, -159)
end
-- the bridge over the stream, and the boardwalks over the pond: to the lily island, and on to the temple's shore
planks(0, 148, 0, 94, 0.6, 9, true)
planks(-122, -12, -176, -12, 8.6, 6, true)
planks(-188, -21, -188, -70, 8.6, 6, true)
-- the causeway's low walls over the moat, with lamps
for _, side in { -1, 1 } do
	span("Walls", side * 8 - 1, 6, -160, side * 8, 11, -104, K.paverDark)
	bound(side * 8 - 1, 11, -160, side * 8, 50, -104)
	for z = -112, -152, -20 do
		local lamp = pack("Swamp Pillar Lamp", side * 7.5, 11, z, { yaw = 0, scale = 0.9, noCollide = true }, "Causeway")
		lightUp(lamp, Color3.fromRGB(150, 230, 210), 14, 0.9)
	end
end
-- the forecourt's walls (the gate fills the gap in its north side) and the sanctum's rim
local SY = 16
wall(-40, -186, -16, -186, SY, 10, 4, K.sanctum)
wall(16, -186, 40, -186, SY, 10, 4, K.sanctum)
wall(-38, -186, -38, -208, SY, 10, 4, K.sanctum)
wall(38, -186, 38, -208, SY, 10, 4, K.sanctum)
wall(-40, -208, -14, -208, SY, 12, 4, K.sanctum)
wall(14, -208, 40, -208, SY, 12, 4, K.sanctum)
for _, s in { -1, 1 } do
	span("Walls", s * 24 - 2, SY - 2, -232, s * 24 + 2, SY + 10, -210, K.sanctum)
	bound(s * 24 - 2, SY + 10, -232, s * 24 + 2, SY + 60, -210)
end
for a = 0, 359, 5 do
	local mid = math.rad(a + 2.5)
	local x, z = math.cos(mid) * 68.5, -290 + math.sin(mid) * 68.5
	if z > -240 and math.abs(x) < 26 then
		continue -- the way in from the gate
	end
	local cf = CFrame.lookAt(L(x, SY, z), L(0, SY, -290))
	local h = 8 + (a % 15 == 0 and 2 or 0)
	block("Walls", cf * CFrame.new(0, h / 2 - 1, 0), Vector3.new(6.2, h + 2, 5), shade(K.sanctum, 0.88 + rng:NextNumber() * 0.15))
	block("Walls", cf * CFrame.new(0, 0.6, 0), Vector3.new(6.3, 1.6, 5.6), K.paverDark)
	block("Walls", cf * CFrame.new(0, h + 0.8, 0.6), Vector3.new(2.6, 1.6, 2.6), shade(K.sanctum, 1.12))
	B.boundAt(cf * CFrame.new(0, h + 25, 0), Vector3.new(6.3, 50, 5))
	block("Cliffs", cf * CFrame.new(0, -14, 2), Vector3.new(7, 26, 8), shade(C.rockDark, 0.8 + rng:NextNumber() * 0.2))
end
for i = 0, 7 do
	local a = math.rad(22.5 + i * 45)
	local x, z = math.cos(a) * 70, -290 + math.sin(a) * 70
	if not (z > -240 and math.abs(x) < 30) then
		pillar(x, SY, z, 7, 13, K.paverDark)
		local crown = pack(i % 2 == 0 and "Blue Crystal Spire" or "Purple Crystal Tree", x, SY + 14.4, z,
			{ scale = 0.8, recolor = "crystal", tone = i % 2 == 0 and "cyan" or "violet", noCollide = true }, "Sanctum")
		lightUp(crown, i % 2 == 0 and C.crystal or C.violet, 16, 0.8, 3)
	end
end

---------------------------------------------------------------- the gate, the sanctum's dais

local bossGate = Instance.new("Folder")
bossGate.Name = "BossGate"
bossGate.Parent = root
local arch = pack("Haunted Zone Gate", 0, SY, -210, { yaw = 0 }, bossGate)
arch.Name = "GateArch"
do -- centred on the way in (the piece's pivot is off to one side)
	local cf = arch:GetBoundingBox()
	arch:TranslateBy(L(0, 0, -210) - Vector3.new(cf.Position.X, 0, cf.Position.Z))
end
local barrier = barrierTemplate:Clone()
barrier.Name = "Barrier" -- MissionService opens and seals BossGate.Barrier
do
	local cf, size = barrier:GetBoundingBox()
	barrier:TranslateBy(L(0, SY, -210) - Vector3.new(cf.Position.X, cf.Position.Y - size.Y / 2, cf.Position.Z))
end
barrier.Parent = bossGate
bossGate:SetAttribute("ArenaMin", L(-72, 8, -362))
bossGate:SetAttribute("ArenaMax", L(72, 96, -220))
-- the Overlord's dais: a stone ring, a glowing violet circle and the grove magic circle
disc("Sanctum", 0, SY, -290, 16, 0.6, K.paverDark)
local ring = disc("Sanctum", 0, SY + 0.6, -290, 14.5, 0.1, C.violet, { Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false })
disc("Sanctum", 0, SY + 0.62, -290, 13.3, 0.1, Color3.fromRGB(60, 52, 80), { CanCollide = false })
light(ring, C.violet, 30, 1.1)
motes(ring, Color3.fromRGB(200, 150, 255), 10, 0.5, 2)
do
	local plate = span("Sanctum", -13, SY + 0.7, -303, 13, SY + 0.75, -277, Color3.new(1, 1, 1),
		{ Transparency = 1, CanCollide = false, CanQuery = false, Studs = false })
	local decal = Instance.new("Decal")
	decal.Texture = "rbxassetid://97916477338005"
	decal.Face = Enum.NormalId.Top
	decal.Color3 = Color3.fromRGB(190, 140, 255)
	decal.Transparency = 0.2
	decal.Parent = plate
end
for i = 0, 11 do -- glyphs on the rune ring
	local a = math.rad(i * 30 + 15)
	block("Sanctum", CFrame.new(L(math.cos(a) * 34, SY + 0.05, -290 + math.sin(a) * 34)) * CFrame.Angles(0, -a, 0), Vector3.new(3, 0.12, 3),
		Color3.fromRGB(200, 150, 255), { Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false, Studs = false })
end
-- giant mushrooms on rock spurs round the sanctum, glowing
for i, a in { 140, 170, 200, 230, 310, 340, 10, 40 } do
	local t = math.rad(a)
	local x, z = math.cos(t) * 88, -290 + math.sin(t) * 88
	span("Cliffs", x - 7, -12, z - 7, x + 7, 12, z + 7, shade(K.mossRock, 0.85))
	local m = pack(i % 2 == 0 and "Giant Red Mushroom" or "Tall Blue Mushroom", x, 12, z,
		{ scale = i % 2 == 0 and 1.6 or 1.3, recolor = "mushroom", tone = i % 2 == 0 and "violet" or "blue" }, "Sanctum")
	lightUp(m, i % 2 == 0 and Color3.fromRGB(190, 130, 255) or Color3.fromRGB(120, 170, 255), 20, 0.7, 6)
end
-- the sealed way on, at the sanctum's far side
do
	local far = pack("Swamp Zone Gate", 0, SY, -357, { yaw = 180 }, "Sanctum")
	local field = span("Sanctum", -7, SY, -357.5, 7, SY + 14, -356.5, Color3.fromRGB(90, 220, 255),
		{ Material = Enum.Material.Neon, Transparency = 0.55, CanCollide = true })
	light(field, Color3.fromRGB(90, 220, 255), 16, 1)
	motes(field, Color3.fromRGB(140, 230, 255), 6, 0.5, 1)
	far.Name = "SealedWayOn"
end

---------------------------------------------------------------- the meadow

disc("Meadow", 0, 0, 236, 6, 0.4, C.stone)
local pad = disc("Meadow", 0, 0.4, 236, 4.6, 0.2, Color3.fromRGB(90, 200, 255), { Material = Enum.Material.Neon, Transparency = 0.15 })
light(pad, Color3.fromRGB(110, 210, 255), 14, 1)
motes(pad, Color3.fromRGB(140, 220, 255), 5, 0.4, 2)
-- two watchtowers and a ruined gate where the path leaves the meadow
for _, side in { -1, 1 } do
	local x = side * 26
	span("Meadow", x - 5, -1, 156, x + 5, 15, 166, K.paverDark)
	span("Meadow", x - 6, 15, 155, x + 6, 16, 167, C.woodDark)
	for _, cx in { -5, 5 } do
		for _, cz in { -5, 5 } do
			span("Meadow", x + cx - 0.5, 16, 161 + cz - 0.5, x + cx + 0.5, 21, 161 + cz + 0.5, C.wood)
		end
	end
	span("Meadow", x - 6.5, 21, 154.5, x + 6.5, 22.2, 167.5, Color3.fromRGB(110, 64, 150))
	span("Meadow", x - 4.5, 22.2, 156.5, x + 4.5, 23.6, 165.5, Color3.fromRGB(96, 54, 132))
	local lamp = block("Meadow", CFrame.new(L(x, 18, 161)), Vector3.new(1.4, 1.8, 1.4), Color3.fromRGB(255, 200, 120),
		{ Material = Enum.Material.Neon, CanCollide = false })
	light(lamp, Color3.fromRGB(255, 190, 120), 22, 1.2)
	pillar(side * 10, 0, 160, 4, 12, K.paverDark)
end
span("Meadow", -12, 12, 158, -3, 14, 162, K.paver) -- the broken lintel, half of it
for _, t in { { "Oak Tree", -120, 0, 250, 2.4 }, { "Oak Tree", 130, 0, 262, 2.6 }, { "Birch Tree", -80, 0, 266, 2 },
	{ "Birch Tree", 70, 0, 250, 1.9 }, { "Oak Tree", -150, 0, 196, 2.3 }, { "Birch Tree", 150, 0, 200, 2 },
	{ "Weeping Willow", -110, 0, 152, 2.2 }, { "Weeping Willow", 118, 0, 156, 2.2 }, { "Oak Tree", 44, 0, 212, 1.8 },
	{ "Birch Tree", -40, 0, 270, 1.8 } } do
	pack(t[1], t[2], t[3], t[4], { scale = t[5], recolor = "mire" }, "Meadow")
end
for _, c in { { "Mossy Boulder", -92, 0, 220 }, { "Fallen Log", 90, 0, 176 }, { "Mossy Stump", -60, 0, 172 }, { "Mossy Boulder", 150, 0, 240 },
	{ "Fern Cluster", -26, 0, 196 }, { "Fern Cluster", 30, 0, 250 }, { "Tall Grass Clump", -130, 0, 170 },
	{ "Flower Patch", 100, 0, 210 }, { "Flower Patch", -70, 0, 244 }, { "Tall Grass Clump", 60, 0, 160 } } do
	pack(c[1], c[2], c[3], c[4], { noCollide = c[1] ~= "Mossy Boulder" and c[1] ~= "Fallen Log", scale = 1.2, recolor = "mire" }, "Meadow")
end
for _, z in { 260, 214, 180 } do
	for _, side in { -1, 1 } do
		local lamp = pack("Swamp Lamp Post", side * 10, 0, z, { yaw = side > 0 and 90 or -90, scale = 1.3 }, "Meadow")
		lightUp(lamp, Color3.fromRGB(255, 210, 140), 16, 1)
	end
end
for _, c in { { -60, -2, 128 }, { 74, -2, 112 }, { -140, -2, 110 }, { 150, -2, 132 } } do
	pack("Cattail Clump", c[1], c[2], c[3], { noCollide = true, scale = 1.2 }, "Meadow")
end

---------------------------------------------------------------- the hub terrace

local HY = 8
local fountain = pack("Fairy Ring Pool", 0, HY, -16, { yaw = 0, scale = 1.4, noCollide = true }, "Hub")
lightUp(fountain, Color3.fromRGB(150, 255, 220), 18, 0.8, 4)
for i = 0, 7 do
	local a = math.rad(22.5 + i * 45)
	local x, z = math.cos(a) * 42, -16 + math.sin(a) * 42
	local m = pack(i % 2 == 0 and "Giant Red Mushroom" or "Tall Blue Mushroom", x, HY, z,
		{ scale = i % 2 == 0 and 1.3 or 1.1, recolor = "mushroom", tone = i % 2 == 0 and "violet" or "blue" }, "Hub")
	lightUp(m, i % 2 == 0 and Color3.fromRGB(190, 130, 255) or Color3.fromRGB(120, 170, 255), 18, 0.7, 6)
	local lamp = pack("Mushroom Lamp Post", math.cos(a + 0.39) * 31, HY, -16 + math.sin(a + 0.39) * 31, { scale = 1.3 }, "Hub")
	lightUp(lamp, Color3.fromRGB(180, 140, 255), 16, 0.9)
end
for _, t in { { "Oak Tree", -96, 60, 2.4 }, { "Birch Tree", 96, 64, 2.1 }, { "Weeping Willow", -100, -80, 2.2 }, { "Oak Tree", 110, 20, 2.2 },
	{ "Birch Tree", -60, 70, 2 }, { "Mangrove Tree", 60, -90, 1.8 }, { "Birch Tree", 140, 70, 2 }, { "Oak Tree", 200, 60, 2.2 } } do
	pack(t[1], t[2], HY, t[3], { scale = t[4], recolor = "mire" }, "Hub")
end
for _, c in { { "Broken Pillar Ruins", -70, -60, 30 }, { "Broken Pillar Ruins", 70, 40, -40 }, { "Mossy Boulder", -100, 30, 0 },
	{ "Fern Cluster", 40, 60, 0 }, { "Swamp Fern", -40, -80, 0 }, { "Tall Grass Clump", 90, -60, 0 }, { "Glow Sprout Patch", -64, 30, 0 } } do
	pack(c[1], c[2], HY, c[3], { yaw = c[4], scale = 1.2, noCollide = c[1] ~= "Mossy Boulder" and c[1] ~= "Broken Pillar Ruins" }, "Hub")
end

---------------------------------------------------------------- the pond wing and the drowned temple

for i = 1, 16 do -- lily pads on the pond, a few in flower
	local x, z
	repeat
		x, z = rng:NextNumber(-238, -138), rng:NextNumber(-60, 46)
	until inEllipse(x, z, -188, -8, 50, 54) and not inCircle(x, z, -188, -8, 18) and math.abs(z + 12) > 5 and math.abs(x + 188) > 5
	local r = rng:NextNumber(1.4, 2.6)
	disc("Pond", x, 7.15, z, r, 0.12, Color3.fromRGB(70, 150, 70), { CanCollide = false })
	if i % 3 == 0 then
		block("Pond", CFrame.new(L(x + 0.4, 7.6, z)), Vector3.new(0.8, 0.6, 0.8), Color3.fromRGB(255, 170, 220),
			{ CanCollide = false, Shape = Enum.PartType.Ball })
	end
end
for _, c in { { -136, 7, 30 }, { -240, 7, -40 }, { -150, 7, -58 }, { -232, 7, 34 }, { -170, 7, 48 } } do
	pack("Cattail Clump", c[1], c[2], c[3], { noCollide = true, scale = 1.2 }, "Pond")
end
pack("Giant Red Mushroom", -194, 8, -2, { scale = 0.9, recolor = "mushroom", tone = "violet" }, "Pond")
for _, t in { { "Weeping Willow", -244, 8, 70, 2.3 }, { "Weeping Willow", -132, 8, 66, 2.1 }, { "Mangrove Tree", -248, 8, -86, 1.8 },
	{ "Mangrove Tree", -136, 8, -90, 1.7 } } do
	pack(t[1], t[2], t[3], t[4], { scale = t[5], recolor = "mire" }, "Pond")
end
local TY = 12
local temple = pack("Step Temple", -188, TY, -156, { yaw = 180, scale = 1.0 }, "Temple")
temple.Name = "DrownedTemple"
for _, x in { -214, -162 } do
	pack("Stone Lantern", x, TY, -122, { yaw = 0, scale = 1.3 }, "Temple")
	pack("Broken Pillar Ruins", x + (x < -188 and -8 or 8), TY, -140, { yaw = 90, scale = 0.8 }, "Temple")
end

---------------------------------------------------------------- the spore shrine

for i = 0, 5 do
	local a = math.rad(i * 60 + 30)
	local x, z = 176 + math.cos(a) * 32, -32 + math.sin(a) * 32
	local m = pack(i % 2 == 0 and "Tall Blue Mushroom" or "Giant Red Mushroom", x, HY, z,
		{ scale = i % 2 == 0 and 1.2 or 1.4, recolor = "mushroom", tone = i % 2 == 0 and "blue" or "violet" }, "Shrine")
	lightUp(m, i % 2 == 0 and Color3.fromRGB(120, 170, 255) or Color3.fromRGB(190, 130, 255), 18, 0.7, 6)
end
for _, p in { { 160, -48 }, { 194, -18 } } do -- two spore pools
	local pool = disc("Shrine", p[1], 9, p[2], 4, 0.15, K.teal, { Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false })
	disc("Shrine", p[1], 8.95, p[2], 5, 0.15, shade(K.shrine, 0.6), { CanCollide = false })
	light(pool, K.teal, 16, 1)
	motes(pool, Color3.fromRGB(160, 255, 230), 12, 0.5, 2.5)
end
for _, c in { { 150, -10 }, { 204, -54 }, { 190, 0 }, { 148, -62 } } do
	pack("Glow Spore Bush", c[1], 9, c[2], { noCollide = true, scale = 1.2 }, "Shrine")
end

---------------------------------------------------------------- the crypt

local CR = 12
local mausoleum = pack("Crypt Mausoleum", 176, CR, -200, { yaw = 180, scale = 1.0 }, "Crypt")
mausoleum.Name = "Mausoleum"
for _, row in { -128, -146 } do
	for _, x in { 128, 150, 206, 224 } do
		pack("Tombstone Cluster", x, CR, row + rng:NextNumber(-2, 2), { noCollide = true, scale = 0.9 }, "Crypt")
	end
end
for _, c in { { 120, -122 }, { 228, -122 }, { 120, -208 }, { 228, -208 } } do
	local lamp = pack("Haunted Lamp Post", c[1], CR, c[2], { scale = 1.3, yaw = 0 }, "Crypt")
	lightUp(lamp, Color3.fromRGB(160, 255, 200), 18, 1)
end
for _, c in { { 124, -176, 1.6 }, { 226, -172, 1.7 } } do
	pack("Withered Oak", c[1], CR, c[2], { scale = c[3] }, "Crypt")
end

---------------------------------------------------------------- the forest on the ridges

-- trees on the rock columns round the meadow, the terrace and the pond wing (every fourth, by the seeded order), so the
-- mire is ringed by forest as the Studio-made map was, while the columns keep everyone in
local TREES = { "Oak Tree", "Birch Tree", "Weeping Willow", "Oak Tree", "Mangrove Tree" }
local ridge = 0
for _, col in B.columns do
	if col.zone == "meadow" or col.zone == "terrace" or col.zone == "pondwing" or col.zone == "water" then
		ridge += 1
		if ridge % 4 == 0 then
			local x, z = col.ix * 8 + 4, col.iz * 8 + 4
			pack(TREES[ridge % #TREES + 1], x, math.floor(col.top), z, { scale = rng:NextNumber(1.7, 2.4), recolor = "mire" }, "Forest")
		end
	end
end

---------------------------------------------------------------- particles: fireflies, mist, spores, crypt fog

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local function volume(name, x0, y0, z0, x1, y1, z1)
	return span("Atmosphere", x0, y0, z0, x1, y1, z1, Color3.new(1, 1, 1),
		{ Name = name, Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, Studs = false, CastShadow = false })
end
local function emitFrom(p, props)
	local pe = Instance.new("ParticleEmitter")
	pe.Shape = Enum.ParticleEmitterShape.Box
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	for k, v in props do
		pe[k] = v
	end
	pe.Parent = p
	return pe
end
local function fireflies(x0, z0, x1, z1, y)
	emitFrom(volume("Fireflies", x0, y + 1, z0, x1, y + 7, z1), {
		Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(K.firefly), LightEmission = 1,
		LightInfluence = 0, Rate = math.floor((x1 - x0) * (z1 - z0) / 1200), Lifetime = NumberRange.new(3, 6), Speed = NumberRange.new(0.2, 0.8),
		SpreadAngle = Vector2.new(180, 180), RotSpeed = NumberRange.new(-30, 30),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(0.7, 0.25),
			NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.1),
			NumberSequenceKeypoint.new(0.8, 0.3), NumberSequenceKeypoint.new(1, 1) }),
	})
end
local function mist(x0, z0, x1, z1, y, color)
	emitFrom(volume("Mist", x0, y, z0, x1, y + 2, z1), {
		Texture = SMOKE, Color = ColorSequence.new(color or Color3.fromRGB(210, 235, 230)), LightEmission = 0.15, LightInfluence = 0.6,
		Rate = math.max(1, math.floor((x1 - x0) * (z1 - z0) / 1800)), Lifetime = NumberRange.new(8, 12), Speed = NumberRange.new(0.2, 0.6),
		SpreadAngle = Vector2.new(30, 30), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-6, 6),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 10), NumberSequenceKeypoint.new(1, 18) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.86),
			NumberSequenceKeypoint.new(0.7, 0.88), NumberSequenceKeypoint.new(1, 1) }),
		Acceleration = Vector3.new(0.3, 0, 0),
	})
end
fireflies(-160, 150, 160, 270, 0)
fireflies(-110, -96, 210, 80, 8)
fireflies(-250, -96, -126, 86, 8)
mist(-170, 100, 170, 140, -1)
mist(-240, -64, -136, 48, 6.5)
mist(-104, -156, 104, -108, 5.5)
mist(116, -212, 228, -116, 12, Color3.fromRGB(170, 150, 200))
emitFrom(volume("Spores", 152, 9, -56, 200, 14, -8), {
	Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(Color3.fromRGB(150, 255, 220), Color3.fromRGB(200, 150, 255)),
	LightEmission = 1, LightInfluence = 0, Rate = 10, Lifetime = NumberRange.new(2, 4), Speed = NumberRange.new(0.3, 1),
	Acceleration = Vector3.new(0, 0.8, 0), SpreadAngle = Vector2.new(180, 180),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.4), NumberSequenceKeypoint.new(1, 0) }),
	Transparency = NumberSequence.new(0.2, 1),
})

---------------------------------------------------------------- keys, enemies, arrival

B.keyBox(1, -188, TY, -128, 0)
B.keyBox(2, 176, 9, -34, 0)
B.keyBox(3, 176, CR, -170, 0)

local marker = B.marker
-- the meadow: three slimes and a spitter by the stream
marker("GreenSlime", -48, 0, 200, { yaw = 180 })
marker("GreenSlime", 52, 0, 188, { yaw = 180 })
marker("GreenSlime", 100, 0, 236, { yaw = 160 })
marker("VenomSpitter", -70, 0, 158, { yaw = 170 })
-- the hub
marker("VenomSpitter", -40, HY, 42, { yaw = 180 })
marker("VenomSpitter", 44, HY, 28, { yaw = 180 })
marker("GreenSlime", -44, HY, -58, { yaw = 160 })
marker("GreenSlime", 48, HY, -62, { yaw = 200 })
marker("SporeShaman", 0, HY, -80, { yaw = 180 })
-- the pond wing: the first key's guards
marker("VenomSpitter", -188, HY, -10, { yaw = 90, key = 1, aggro = 40 })
marker("VenomSpitter", -136, HY, -80, { yaw = 120, key = 1, aggro = 40 })
marker("SporeShaman", -206, TY, -132, { yaw = 180, key = 1, aggro = 40 })
-- the spore shrine: the second key's guards
marker("SporeShaman", 156, 9, -24, { yaw = 200, key = 2, aggro = 40 })
marker("SporeShaman", 198, 9, -14, { yaw = 220, key = 2, aggro = 40 })
marker("MireBrute", 176, 9, -54, { yaw = 180, key = 2, aggro = 40 })
-- the crypt: a brute on the way up, and the third key's guards
marker("MireBrute", 150, HY, -88, { yaw = 160 })
marker("MireBrute", 150, CR, -190, { yaw = 180, key = 3, aggro = 40 })
marker("MireBrute", 204, CR, -150, { yaw = 200, key = 3, aggro = 40 })
marker("SporeShaman", 212, CR, -196, { yaw = 220, key = 3, aggro = 40 })
-- the sanctum: the Mycelium Overlord on its dais, facing the gate
marker("MyceliumOverlord", 0, SY, -296, { yaw = 180, aggro = 64 })

local count = B.finish(CFrame.lookAt(L(0, 3.5, 236), L(0, 3.5, 224)))
game:GetService("ChangeHistoryService"):SetWaypoint("Build Mission 2")
return string.format("Mission 2 built: %d parts (%d tiles, %d bodies, %d rock columns), 20 markers; %d flickering faces drawn back", count, tiles, bodies, columnCount, B.unflickered)
