-- Generates Mission 3, the Crystal Spore Grotto (wiki/entities/mission-3-map.md), after the owner's top-down layout
-- (raw/2026-12-13-art-mission-3-map.jpg): at x 9000, z -3000, about 690 by 750 studs. From the south: the Wizard
-- Outpost where a run starts, inside a log palisade; the Spore Marsh, with ponds, plank walks, giant glowing mushrooms
-- and the first Golden Key on an island; the Crystal Crawler Quarry to the west, a sandy yard, a ramp, a terrace with
-- mine rails and a ledge with the mine's headframe and the second key; the walled courtyard of the Ancient Runic Gate,
-- raised over a moat, with the Prism Seal puzzle and a checkpoint; the Crystal Caverns to the east behind the seal,
-- two halls round a chasm crossed by plank bridges and a rune circle with the third key; the grand stairs up through
-- the gate to the round Boss Arena, where the Crystalline Spore Behemoth sleeps; and the Reward Vault with the exit
-- portal behind it.
--
-- Everything stands on a grid of 8 by 8 stud tiles (corners on multiples of 8, like every map: wiki/concepts/art-style.md),
-- each a cap in its zone's colour over a body of earth or rock wherever its neighbour is lower; every tile with nothing
-- beside it gets a rock column there, so the map has no edge a player can drop off or squeeze past. The Studs material
-- variant gives every piece its classic studs. Props come from the owner's bought map pack in
-- ServerStorage.Spellsmith.StuddedPack (licensed for use, not redistribution: wiki/entities/studded-map-pack.md); the
-- key chests and the gate's barrier are copies of Mission 2's, so the two missions match.
--
-- Run in Studio, Edit mode, through the Roblox Studio MCP `execute_luau` tool or the command bar. Safe to re-run: it
-- rebuilds only what it makes (Map.Mission3, Map.Ground.Mission3, the Terrain water in its area and the EnemySpawns
-- markers with MissionId 3). The game reads its marks: Map.Mission3's Arrival; KeyBoxes; BossGate (ArenaMin,
-- ArenaMax); PrismPuzzle; Checkpoints; VoidCatches; Vault (MissionService.luau, PrismPuzzle.luau).
local ServerStorage = game:GetService("ServerStorage")
local Terrain = workspace.Terrain

local PACK = ServerStorage.Spellsmith:FindFirstChild("StuddedPack")
assert(PACK, "build_mission3: ServerStorage.Spellsmith.StuddedPack (the map pack pieces) is missing; it lives only in the place")
local STUDS = "Studs" -- the stud MaterialVariant build_map.luau makes
local M3 = Vector3.new(9000, 0, -3000)
local rng = Random.new(33) -- fixed seed: the same grotto every run

local map = workspace:FindFirstChild("Map")
assert(map and map:FindFirstChild("Ground"), "build_mission3: workspace.Map.Ground is missing; run build_map.luau first")
local m2 = map:FindFirstChild("Mission2")
local keyTemplate = m2 and m2:FindFirstChild("KeyBoxes") and m2.KeyBoxes:FindFirstChildWhichIsA("Model")
local barrierTemplate = m2 and m2:FindFirstChild("BossGate") and m2.BossGate:FindFirstChild("Barrier")
assert(keyTemplate and barrierTemplate, "build_mission3: copies Mission 2's key chest and gate barrier; Map.Mission2 lacks them")

for _, old in { map:FindFirstChild("Mission3"), map.Ground:FindFirstChild("Mission3") } do
	if old then
		old:Destroy()
	end
end
local spawns = workspace:FindFirstChild("EnemySpawns")
if not spawns then
	spawns = Instance.new("Folder")
	spawns.Name = "EnemySpawns"
	spawns.Parent = workspace
end
for _, marker in spawns:GetChildren() do
	if marker:GetAttribute("MissionId") == 3 then
		marker:Destroy()
	end
end
Terrain:FillBlock(CFrame.new(M3 + Vector3.new(0, -16, 40)), Vector3.new(760, 60, 840), Enum.Material.Air)

local root = Instance.new("Folder")
root.Name = "Mission3"
root:SetAttribute("MissionId", 3)
local floors = Instance.new("Folder") -- walkable surfaces: in Map.Ground, where spells look for the floor (SpellService)
floors.Name = "Mission3"
local groups = {}
local function group(name)
	if name == "Floors" then
		return floors
	end
	if not groups[name] then
		local f = Instance.new("Folder")
		f.Name = name
		f.Parent = root
		groups[name] = f
	end
	return groups[name]
end

---------------------------------------------------------------- helpers

local function L(x, y, z) -- a point of the mission: x and z from its centre, y from the outpost's ground
	return M3 + Vector3.new(x, y, z)
end

local C = {
	grass = Color3.fromRGB(104, 172, 74), marsh = Color3.fromRGB(78, 146, 90), dirt = Color3.fromRGB(196, 156, 104),
	dirtDark = Color3.fromRGB(150, 112, 76), mud = Color3.fromRGB(70, 92, 70),
	sand = Color3.fromRGB(196, 158, 108), sandLight = Color3.fromRGB(214, 182, 132), rock = Color3.fromRGB(150, 124, 98),
	rockDark = Color3.fromRGB(116, 96, 80), mossRock = Color3.fromRGB(112, 120, 96),
	stone = Color3.fromRGB(156, 154, 168), stoneDark = Color3.fromRGB(120, 118, 136), stoneLight = Color3.fromRGB(182, 180, 194),
	cave = Color3.fromRGB(84, 76, 112), caveLight = Color3.fromRGB(98, 92, 132), caveRock = Color3.fromRGB(66, 58, 92),
	arena = Color3.fromRGB(140, 138, 156), rune = Color3.fromRGB(128, 82, 196), wood = Color3.fromRGB(132, 90, 56),
	woodDark = Color3.fromRGB(98, 66, 42), gold = Color3.fromRGB(236, 182, 64),
	crystal = Color3.fromRGB(110, 220, 255), violet = Color3.fromRGB(184, 120, 255), spore = Color3.fromRGB(160, 240, 110),
}

local function shade(c, k)
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end

local function part(props, groupName)
	local p = Instance.new(props.Class or "Part")
	props.Class = nil
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	local studs = props.Studs ~= false
	props.Studs = nil
	if props.Shape then
		p.Shape = props.Shape
		props.Shape = nil
	end
	for k, v in pairs(props) do
		p[k] = v
	end
	if studs and p.Material == Enum.Material.SmoothPlastic then
		p.MaterialVariant = STUDS
	end
	p.Parent = typeof(groupName) == "Instance" and groupName or group(groupName or "Decor")
	return p
end

-- A block from world CFrame cf, of size, in colour.
local function block(groupName, cf, size, color, extra)
	local props = { CFrame = cf, Size = size, Color = color }
	for k, v in extra or {} do
		props[k] = v
	end
	return part(props, groupName)
end

-- A block spanning local x0..x1, y0..y1, z0..z1.
local function span(groupName, x0, y0, z0, x1, y1, z1, color, extra)
	return block(groupName, CFrame.new(L((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)),
		Vector3.new(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0)), color, extra)
end

-- A flat disc lying on the floor at local (x, y, z).
local function disc(groupName, x, y, z, radius, thick, color, extra)
	return block(groupName, CFrame.new(L(x, y + thick / 2, z)) * CFrame.Angles(0, 0, math.pi / 2),
		Vector3.new(thick, radius * 2, radius * 2), color, (function()
			local e = { Shape = Enum.PartType.Cylinder }
			for k, v in extra or {} do
				e[k] = v
			end
			return e
		end)())
end

-- An invisible wall: keeps players (a levitating one included) inside.
local function bound(x0, y0, z0, x1, y1, z1)
	return span("Bounds", x0, y0, z0, x1, y1, z1, Color3.new(1, 1, 1), { Transparency = 1, CanQuery = false, CanTouch = false,
		Studs = false, CastShadow = false })
end

local function light(p, color, range, brightness)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, brightness or 1, false
	l.Parent = p
	return l
end

local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"
local function motes(p, color, rate, size, rise)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = SPARKLES
	pe.Color = ColorSequence.new(color)
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Rate = rate or 4
	pe.Lifetime = NumberRange.new(1.5, 3)
	pe.Speed = NumberRange.new(0.3, 1.2)
	pe.Acceleration = Vector3.new(0, rise or 0.8, 0)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, size or 0.4), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pe.Parent = p
	return pe
end

-- Recolours that fit a pack piece to the grotto, keeping its own light and dark.
local function luma(c)
	return 0.3 * c.R + 0.59 * c.G + 0.11 * c.B
end
local function isLeaf(c)
	return c.G > c.R and c.G > c.B * 0.9
end
local RECOLOR = {}
function RECOLOR.crystal(p, tone)
	local h, s = p.Color:ToHSV()
	if p.Material == Enum.Material.Neon or (s > 0.3 and h > 0.45 and h < 0.95) then
		local base = tone == "violet" and C.violet or C.crystal
		p.Color = shade(base, 0.6 + luma(p.Color) * 0.7)
	end
end
function RECOLOR.mushroom(p, tone) -- a red cap to violet (or blue), its white spots to glowing pale cyan
	local h, s, v = p.Color:ToHSV()
	if s > 0.45 and (h < 0.06 or h > 0.9) then
		local base = tone == "blue" and Color3.fromRGB(96, 150, 255) or Color3.fromRGB(168, 96, 240)
		p.Color = shade(base, 0.55 + luma(p.Color) * 0.8)
	elseif s < 0.15 and v > 0.85 and p.Size.Magnitude < 4 then
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(170, 235, 255)
	end
end
function RECOLOR.sandstone(p)
	if not isLeaf(p.Color) then
		local l = luma(p.Color)
		p.Color = Color3.new(0.45 + l * 0.42, 0.37 + l * 0.38, 0.28 + l * 0.32)
	end
end
function RECOLOR.caveRock(p)
	if not isLeaf(p.Color) then
		local l = luma(p.Color)
		p.Color = Color3.new(0.25 + l * 0.3, 0.22 + l * 0.28, 0.34 + l * 0.36)
	end
end

-- A pack piece set with its bottom on the floor at local (x, y, z), turned yaw degrees.
-- opts: scale, recolor, tone, noCollide (the whole piece), plant (leaves walk-through), yaw.
local function pack(name, x, y, z, opts, groupName)
	opts = opts or {}
	local template = PACK:FindFirstChild(name)
	assert(template, "build_mission3: map pack piece missing: " .. name)
	local m = template:Clone()
	local pivot = m:GetPivot()
	m.PrimaryPart = nil
	m.WorldPivot = pivot
	if opts.scale then
		m:ScaleTo(opts.scale)
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
			if opts.recolor then
				RECOLOR[opts.recolor](p, opts.tone)
			end
			if opts.noCollide or (m:GetAttribute("Kind") == "Plant" and isLeaf(p.Color)) then
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
			end
		end
	end
	m:PivotTo(CFrame.new(L(x, y, z)) * CFrame.Angles(0, math.rad(opts.yaw or rng:NextNumber(0, 360)), 0))
	local cf, size = m:GetBoundingBox()
	m:TranslateBy(Vector3.new(0, L(x, y, z).Y - (cf.Position.Y - size.Y / 2) - (opts.sink or 0), 0))
	m.Parent = typeof(groupName) == "Instance" and groupName or group(groupName or "Decor")
	return m
end

-- The pack's Neon parts in a piece, each lit (the crystals and lamps).
local function lightUp(m, color, range, brightness, every)
	local n = 0
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p.Material == Enum.Material.Neon then
			n += 1
			if n % (every or 1) == 0 then
				light(p, color or p.Color, range or 10, brightness or 0.9)
			end
		end
	end
end

---------------------------------------------------------------- the ground: a grid of 8-stud tiles

local cells = {} -- ["ix,iz"] = { ix, iz, top, cap, side, zone, water?, chasm? }
local function key(ix, iz)
	return ix .. "," .. iz
end
local function cellAt(ix, iz)
	return cells[key(ix, iz)]
end
local function setCell(ix, iz, c)
	if c then
		c.ix, c.iz = ix, iz
	end
	cells[key(ix, iz)] = c
end
-- Calls fn(ix, iz, cx, cz) for every tile whose centre lies inside local x0..x1, z0..z1.
local function region(x0, z0, x1, z1, fn)
	for ix = math.floor(x0 / 8), math.ceil(x1 / 8) - 1 do
		for iz = math.floor(z0 / 8), math.ceil(z1 / 8) - 1 do
			local cx, cz = ix * 8 + 4, iz * 8 + 4
			if cx > x0 and cx < x1 and cz > z0 and cz < z1 then
				fn(ix, iz, cx, cz)
			end
		end
	end
end
local function inCircle(x, z, cx, cz, r)
	return (x - cx) ^ 2 + (z - cz) ^ 2 <= r * r
end
local function inEllipse(x, z, cx, cz, rx, rz)
	return ((x - cx) / rx) ^ 2 + ((z - cz) / rz) ^ 2 <= 1
end
local function land(top, cap, side, zone)
	return { top = top, cap = cap, side = side, zone = zone }
end
local function water(zone)
	return { top = -5, cap = C.mud, side = C.mud, zone = zone or "water", water = true }
end

-- Wizard Outpost: grass, the path down its middle
region(-64, 296, 64, 408, function(ix, iz, cx)
	setCell(ix, iz, land(0, math.abs(cx) < 8 and C.dirt or C.grass, C.dirtDark, "outpost"))
end)
-- Spore Marsh: grass with ponds, the island of the first key, the path north and the dry walk west to the boardwalk
local function marshWater(cx, cz)
	return inEllipse(cx, cz, -96, 192, 64, 52) or inEllipse(cx, cz, 100, 168, 60, 52) or inCircle(cx, cz, -36, 112, 14)
		or inCircle(cx, cz, 52, 256, 14)
end
region(-168, 80, 168, 296, function(ix, iz, cx, cz)
	local c
	if inCircle(cx, cz, 100, 168, 20) then
		c = land(1, C.grass, C.mud, "island")
	elseif marshWater(cx, cz) then
		c = water("marsh")
	else
		local path = math.abs(cx) < 8 or (cz > 176 and cz < 192 and cx < 0 and cx > -40) or (cz > 164 and cz < 180 and cx > 0 and cx < 48)
		c = land(0, path and C.dirt or C.marsh, C.mud, "marsh")
	end
	setCell(ix, iz, c)
end)
-- the stream west of the marsh, the river under the quarry's bridge, the moat under the courtyard's stairs
region(-192, 80, -168, 296, function(ix, iz)
	setCell(ix, iz, water())
end)
region(-192, -80, -96, 64, function(ix, iz)
	setCell(ix, iz, water())
end)
region(-192, 64, 104, 80, function(ix, iz, cx)
	if math.abs(cx) > 16 then
		setCell(ix, iz, water())
	end
end)
-- Crystal Crawler Quarry: the yard (1), the rock mesa, the terrace (8), the ledge of the headframe (14)
region(-336, 160, -192, 296, function(ix, iz)
	setCell(ix, iz, land(1, C.sand, C.rock, "quarry"))
end)
region(-296, 112, -192, 160, function(ix, iz)
	setCell(ix, iz, land(16, C.rock, C.rockDark, "mesa"))
end)
region(-336, 0, -192, 112, function(ix, iz)
	setCell(ix, iz, land(8, C.sand, C.rock, "quarry"))
end)
region(-256, -72, -192, 0, function(ix, iz)
	setCell(ix, iz, land(8, C.sand, C.rock, "quarry"))
end)
region(-336, -72, -256, 0, function(ix, iz)
	setCell(ix, iz, land(14, C.sandLight, C.rock, "ledge"))
end)
-- the courtyard of the Ancient Runic Gate (8): stone, in a checker of two shades
region(-96, -72, 96, 56, function(ix, iz)
	setCell(ix, iz, land(8, (ix + iz) % 2 == 0 and C.stone or C.stoneLight, C.stoneDark, "court"))
end)
-- the Boss Arena (16): a disc of radius 80 round (0, -188), its ring of rune tiles, the landing at the stairs
region(-88, -276, 88, -100, function(ix, iz, cx, cz)
	local d = math.sqrt(cx * cx + (cz + 188) ^ 2)
	if d <= 80 then
		local cap = if d >= 36 and d <= 46 then (((ix + iz) % 2 == 0) and C.rune or shade(C.rune, 0.8)) else ((ix + iz) % 2 == 0 and C.arena or shade(C.arena, 0.92))
		setCell(ix, iz, land(16, cap, C.stoneDark, "arena"))
	end
end)
region(-16, -112, 16, -104, function(ix, iz)
	setCell(ix, iz, land(16, C.arena, C.stoneDark, "arena"))
end)
-- the Reward Vault (20)
region(-32, -316, 32, -276, function(ix, iz)
	setCell(ix, iz, land(20, (ix + iz) % 2 == 0 and Color3.fromRGB(168, 150, 120) or Color3.fromRGB(184, 166, 132), C.stoneDark, "vault"))
end)
-- the Crystal Caverns: the tunnel from the courtyard (8), the west hall (4), the chasm, the east hall (4), the step
-- down (3) and the rune chamber (2)
region(96, -40, 128, -16, function(ix, iz)
	setCell(ix, iz, land(8, C.cave, C.caveRock, "cave"))
end)
region(128, -224, 216, 24, function(ix, iz, cx, cz)
	if not (cx < 152 and cz > -40 and cz < -16) then
		setCell(ix, iz, land(4, rng:NextNumber() < 0.12 and C.caveLight or C.cave, C.caveRock, "cave"))
	end
end)
region(216, -224, 248, 24, function(ix, iz)
	setCell(ix, iz, { top = -40, chasm = true, zone = "chasm" })
end)
region(248, -224, 336, 24, function(ix, iz)
	setCell(ix, iz, land(4, rng:NextNumber() < 0.12 and C.caveLight or C.cave, C.caveRock, "cave"))
end)
region(272, 24, 320, 36, function(ix, iz)
	setCell(ix, iz, land(3, C.cave, C.caveRock, "cave"))
end)
region(264, 32, 328, 88, function(ix, iz, cx, cz)
	if inCircle(cx, cz, 296, 60, 26) then
		setCell(ix, iz, land(2, C.caveLight, C.caveRock, "chamber"))
	end
end)

-- Trails: dirt caps along a line of points (local x, z), `width` across.
local function trail(points, width, color)
	for i = 1, #points - 1 do
		local a, b = Vector2.new(points[i][1], points[i][2]), Vector2.new(points[i + 1][1], points[i + 1][2])
		local x0, x1 = math.min(a.X, b.X) - width, math.max(a.X, b.X) + width
		local z0, z1 = math.min(a.Y, b.Y) - width, math.max(a.Y, b.Y) + width
		region(x0, z0, x1, z1, function(ix, iz, cx, cz)
			local c = cellAt(ix, iz)
			if not c or c.water or c.chasm then
				return
			end
			local p = Vector2.new(cx, cz)
			local ab = b - a
			local t = math.clamp((p - a):Dot(ab) / ab:Dot(ab), 0, 1)
			if (p - (a + ab * t)).Magnitude <= width then
				c.cap = color
			end
		end)
	end
end
-- the quarry's trail: from the boardwalk's landing to the ramp, over the terrace to the bridge, and to the ledge's ramp
trail({ { -200, 184 }, { -244, 176 }, { -300, 168 }, { -316, 160 } }, 7, C.dirt)
trail({ { -316, 112 }, { -300, 84 }, { -262, 64 }, { -232, 40 }, { -200, 16 } }, 7, C.dirt)
trail({ { -232, 40 }, { -224, 0 }, { -222, -24 } }, 6, C.dirt)
-- the caverns' trail of pale stone from the tunnel round both halls to the rune chamber
trail({ { 152, -28 }, { 176, -8 }, { 206, 0 } }, 6, C.caveLight)
trail({ { 254, 0 }, { 290, 12 }, { 296, 34 } }, 6, C.caveLight)
trail({ { 152, -28 }, { 180, -90 }, { 206, -144 } }, 6, C.caveLight)
trail({ { 254, -144 }, { 290, -100 }, { 300, -30 }, { 296, 20 } }, 6, C.caveLight)

-- Outcrops: crags raised out of the floor round local (x, z), the tops stepped, too high to climb: cover to fight round
-- and relief to walk past.
local function outcrop(x, z, radius, height, cap, side)
	region(x - radius, z - radius, x + radius, z + radius, function(ix, iz, cx, cz)
		local c = cellAt(ix, iz)
		local d = math.sqrt((cx - x) ^ 2 + (cz - z) ^ 2)
		if c and not c.water and not c.chasm and d <= radius then
			local rise = height * (0.55 + 0.45 * (1 - d / radius)) + rng:NextInteger(0, 2)
			setCell(ix, iz, land(c.top + math.floor(rise), cap, side, c.zone))
		end
	end)
end
for _, o in { { -250, 250, 14, 9 }, { -300, 276, 10, 6 }, { -212, 280, 8, 5 }, { -272, 204, 7, 5 } } do
	outcrop(o[1], o[2], o[3], o[4], C.rock, C.rockDark)
end
for _, o in { { -280, 98, 9, 6 }, { -212, 84, 8, 7 }, { -330, 30, 10, 8 }, { -258, 14, 7, 5 }, { -206, -52, 8, 7 } } do
	outcrop(o[1], o[2], o[3], o[4], C.rock, C.rockDark)
end
for _, o in { { 190, -190, 10, 9 }, { 150, -128, 8, 7 }, { 196, -96, 6, 6 }, { 300, -176, 12, 10 }, { 264, -64, 8, 7 },
	{ 328, -96, 8, 9 }, { 140, 8, 7, 8 } } do
	outcrop(o[1], o[2], o[3], o[4], C.caveRock, shade(C.caveRock, 0.85))
end

-- Passages: stairs and ramps stand here, so no rock column is raised on them.
local PASSAGES = {
	{ -16, 56, 16, 80 }, -- the courtyard's stairs over the moat
	{ -16, -104, 16, -72 }, -- the grand stairs to the arena
	{ -12, -280, 12, -264 }, -- the vault's steps
	{ -336, 112, -296, 160 }, -- the quarry's ramp
	{ 128, -40, 152, -16 }, -- the ramp into the caverns
}
local function passage(ix, iz)
	local cx, cz = ix * 8 + 4, iz * 8 + 4
	for _, r in PASSAGES do
		if cx > r[1] and cx < r[3] and cz > r[2] and cz < r[4] then
			return true
		end
	end
	return false
end

-- Zones that build their own walls, and how tall the rock columns round the others are.
local OWN_WALLS = { court = true, arena = true, vault = true, chasm = true }
local COLUMN = {
	outpost = { 11, 15, C.mossRock, C.grass }, marsh = { 10, 16, C.mossRock, C.marsh }, water = { 9, 14, C.mossRock, C.marsh },
	island = { 10, 14, C.mossRock, C.marsh }, quarry = { 12, 22, C.rock, C.sandLight }, mesa = { 4, 8, C.rock, C.rock },
	ledge = { 10, 18, C.rock, C.sandLight }, cave = { 18, 30, C.caveRock, C.caveRock }, chamber = { 16, 26, C.caveRock, C.caveRock },
}

local tiles, bodies = 0, 0
local NEIGHBOURS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local columns = {} -- ["ix,iz"] = { top, zone }
local ordered = {} -- the tiles in a fixed order, so the seeded colours and heights come out the same every run
for _, c in cells do
	table.insert(ordered, c)
end
table.sort(ordered, function(a, b)
	return a.ix < b.ix or (a.ix == b.ix and a.iz < b.iz)
end)
for _, c in ordered do
	if c.chasm then
		continue
	end
	local x, z = c.ix * 8 + 4, c.iz * 8 + 4
	local low = c.top
	for _, d in NEIGHBOURS do
		local n = cellAt(c.ix + d[1], c.iz + d[2])
		local nt = if n == nil then c.top - (if OWN_WALLS[c.zone] then 26 else 10) elseif n.chasm then -44 else n.top
		low = math.min(low, nt)
	end
	local jitter = 0.94 + rng:NextNumber() * 0.12
	if low >= c.top - 0.1 then -- a tile among tiles as high: one slab
		span("Floors", x - 4, c.top - 4, z - 4, x + 4, c.top, z + 4, shade(c.cap, jitter))
		tiles += 1
	else -- a cap over a body of earth or rock down to the lowest neighbour
		span("Floors", x - 4, c.top - 1.2, z - 4, x + 4, c.top, z + 4, shade(c.cap, jitter))
		span("Floors", x - 4, low - 0.6, z - 4, x + 4, c.top - 1.2, z + 4, shade(c.side, 0.92 + rng:NextNumber() * 0.12))
		tiles += 1
		bodies += 1
	end
	if c.water then
		Terrain:FillBlock(CFrame.new(L(x, -2.9, z)), Vector3.new(8, 4.2, 8), Enum.Material.Water)
	end
	if not OWN_WALLS[c.zone] then
		for dx = -1, 1 do
			for dz = -1, 1 do
				local nx, nz = c.ix + dx, c.iz + dz
				if not cellAt(nx, nz) and not passage(nx, nz) then
					local spec = COLUMN[c.zone] or COLUMN.marsh
					local top = math.max(c.top, 0) + spec[1] + rng:NextNumber() * (spec[2] - spec[1])
					local k = key(nx, nz)
					if not columns[k] or columns[k].top < top then
						columns[k] = { ix = nx, iz = nz, top = top, zone = c.zone, base = math.min(c.top, 0) - 8 }
					end
				end
			end
		end
	end
end
-- The rock columns round everything: stepped tops, a cap of the zone's ground on the low ones, an invisible wall over
-- each so a levitating player cannot walk out over them.
local columnCount = 0
local columnList = {}
for _, col in columns do
	table.insert(columnList, col)
end
table.sort(columnList, function(a, b)
	return a.ix < b.ix or (a.ix == b.ix and a.iz < b.iz)
end)
columns = columnList
for _, col in columns do
	local spec = COLUMN[col.zone] or COLUMN.marsh
	local x, z = col.ix * 8 + 4, col.iz * 8 + 4
	local top = math.floor(col.top)
	span("Cliffs", x - 4, col.base, z - 4, x + 4, top - 1.2, z + 4, shade(spec[3], 0.88 + rng:NextNumber() * 0.2))
	span("Cliffs", x - 4, top - 1.2, z - 4, x + 4, top, z + 4, shade(spec[4], 0.9 + rng:NextNumber() * 0.15))
	bound(x - 4, top, z - 4, x + 4, top + 40, z + 4)
	columnCount += 1
end

---------------------------------------------------------------- stairs and ramps

-- Steps from local (x0, z0) at height y0 to (x1, z1) at y1, along z, each `deep` studs.
local function stairs(x0, x1, z0, z1, y0, y1, steps, color)
	local deep = (z1 - z0) / steps
	for i = 0, steps - 1 do
		local top = y0 + (y1 - y0) * (i + 1) / steps
		local za, zb = z0 + deep * i, z0 + deep * (i + 1)
		span("Floors", x0, math.min(y0, y1) - 2, za, x1, top, zb, shade(color, i % 2 == 0 and 1 or 0.93))
	end
end

-- A smooth ramp between two flat ends (local, along x or z), studs on top: a sloped slab.
local function ramp(ax, az, bx, bz, ya, yb, width, color)
	local a, b = L(ax, ya, az), L(bx, yb, bz)
	local length = (b - a).Magnitude
	local cf = CFrame.lookAt(a:Lerp(b, 0.5), b) * CFrame.new(0, -1, 0)
	block("Floors", cf, Vector3.new(width, 2, length + 1), color)
	-- the earth under it, to the lower end's height
	local low = math.min(ya, yb)
	local mid = L((ax + bx) / 2, 0, (az + bz) / 2)
	local horizontal = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Magnitude
	block("Floors", CFrame.lookAt(Vector3.new(mid.X, low - 4, mid.Z), Vector3.new(b.X, low - 4, b.Z)),
		Vector3.new(width, 6, horizontal), shade(color, 0.8))
end

-- the courtyard's stairs over the moat: 0 at z 80 up to 8 at z 56, with stone balustrades and lamp pillars
stairs(-16, 16, 80, 56, 0, 8, 12, C.stone)
for _, side in { -1, 1 } do
	span("Walls", side * 16 - 1.5, -6, 56, side * 16 + 1.5, 4, 82, C.stoneDark)
	for i = 0, 3 do
		local z = 80 - i * 8
		local y = 0 + (80 - z) / 24 * 8
		span("Walls", side * 16 - 1.5, y, z - 1.5, side * 16 + 1.5, y + 4.5, z + 1.5, C.stone)
	end
	bound(side * 16 - 1.5, 4, 56, side * 16 + 1.5, 40, 82)
end
-- the grand stairs: 8 at z -72 up to 16 at z -104, walls each side
stairs(-16, 16, -72, -104, 8, 16, 16, C.stoneLight)
for _, side in { -1, 1 } do
	span("Walls", side * 16 - 3, 2, -106, side * 16, 21, -70, C.stoneDark)
	bound(side * 16 - 3, 21, -106, side * 16, 60, -70)
end
-- the vault's steps: 16 at z -268 up to 20 at z -276
stairs(-12, 12, -266, -278, 16, 20, 4, C.stoneLight)
-- the quarry's ramp: the yard (1) at z 160 up to the terrace (8) at z 112
ramp(-316, 162, -316, 110, 1, 8, 40, C.sand)
-- the ramp from the cavern's tunnel (8) down into its west hall (4)
ramp(126, -28, 154, -28, 8, 4, 24, C.cave)
-- the ramp up to the headframe's ledge: the terrace (8) at x -222 to the ledge (14) at x -258
ramp(-222, -24, -258, -24, 8, 14, 16, C.sand)

---------------------------------------------------------------- bridges and boardwalks

-- Planks across from local (ax, az) to (bx, bz) at deck height y, width w, with posts and rope rails.
local function planks(ax, az, bx, bz, y, w, rails)
	local a, b = Vector3.new(ax, 0, az), Vector3.new(bx, 0, bz)
	local dir = (b - a).Unit
	local length = (b - a).Magnitude
	local frame = CFrame.lookAt(L(ax, y, az), L(bx, y, bz))
	-- one walkable deck under the planks, so nothing snags between them
	block("Floors", frame * CFrame.new(0, -0.45, -length / 2), Vector3.new(w, 0.5, length), C.woodDark, { Transparency = 0 })
	local n = math.floor(length / 1.8)
	for i = 0, n - 1 do
		block("Bridges", frame * CFrame.new((rng:NextNumber() - 0.5) * 0.3, -0.05, -(i + 0.5) * length / n),
			Vector3.new(w + 0.4, 0.4, length / n - 0.25), shade(C.wood, 0.88 + rng:NextNumber() * 0.2))
	end
	for _, side in { -1, 1 } do
		block("Bridges", frame * CFrame.new(side * (w / 2 - 0.3), -0.2, -length / 2), Vector3.new(0.6, 0.6, length), C.woodDark)
		if rails then
			for i = 0, math.floor(length / 8) do
				local d = math.min(i * 8, length)
				block("Bridges", frame * CFrame.new(side * (w / 2 + 0.2), 1.2, -d), Vector3.new(0.7, 3.6, 0.7), C.woodDark)
			end
			block("Bridges", frame * CFrame.new(side * (w / 2 + 0.2), 2.7, -length / 2), Vector3.new(0.25, 0.25, length),
				Color3.fromRGB(196, 170, 120), { Studs = false })
			block("Bounds", frame * CFrame.new(side * (w / 2 + 0.6), 6, -length / 2), Vector3.new(0.4, 12, length),
				Color3.new(1, 1, 1), { Transparency = 1, CanQuery = false, CanTouch = false, Studs = false, CastShadow = false })
		end
	end
	return dir
end

-- the marsh's boardwalk west over its big pond and the stream, to the quarry's yard
planks(-36, 184, -200, 184, 0.6, 6, true)
-- the plank walk east to the island of the first key
planks(44, 172, 82, 172, 0.6, 5, true)
-- the cavern's two bridges over the chasm
planks(210, 0, 254, 0, 4.5, 7, true)
planks(210, -144, 254, -144, 4.5, 7, true)

-- the quarry's stone bridge east over the river into the courtyard: a deck on three arches
span("Floors", -196, 6, 8, -92, 8, 24, C.stone)
for _, side in { 8, 24 } do
	span("Walls", -196, 8, side - 1.2, -96, 10.5, side + 1.2, C.stoneDark)
	bound(-196, 10.5, side - 1.2, -96, 50, side + 1.2)
end
for i = 0, 2 do
	local x = -180 + i * 32
	span("Bridges", x - 4, -6, 9, x + 4, 6, 23, C.stoneDark)
	span("Bridges", x - 14, 3, 9, x + 14, 6, 23, C.stone)
end

---------------------------------------------------------------- walls of the courtyard, the arena and the vault

-- A ruined stone wall from local (ax, az) to (bx, bz) on floor y: segments of slightly different heights, merlons on
-- top, and an invisible wall over it.
local function wall(ax, az, bx, bz, y, height, thick)
	local a, b = Vector3.new(ax, 0, az), Vector3.new(bx, 0, bz)
	local length = (b - a).Magnitude
	if length < 0.5 then
		return
	end
	local n = math.max(1, math.floor(length / 12))
	local frame = CFrame.lookAt(L(ax, y, az), L(bx, y, bz))
	for i = 0, n - 1 do
		local seg = length / n
		local h = height - (rng:NextNumber() < 0.25 and rng:NextInteger(2, 4) or 0)
		block("Walls", frame * CFrame.new(0, h / 2 - 2, -(i + 0.5) * seg), Vector3.new(thick, h + 4, seg + 0.05),
			shade(C.stone, 0.9 + rng:NextNumber() * 0.15))
		block("Walls", frame * CFrame.new(0, 1, -(i + 0.5) * seg), Vector3.new(thick + 0.6, 2, seg + 0.05), C.stoneDark)
		for k = 0, math.floor(seg / 4) - 1 do
			if k % 2 == 0 then
				block("Walls", frame * CFrame.new(0, h + 1, -(i * seg + k * 4 + 2)), Vector3.new(thick + 0.3, 2, 2.2), C.stoneLight)
			end
		end
	end
	local bb = block("Bounds", frame * CFrame.new(0, height + 20, -length / 2), Vector3.new(thick, 40, length), Color3.new(1, 1, 1),
		{ Transparency = 1, CanQuery = false, CanTouch = false, Studs = false, CastShadow = false })
	return bb
end

local function pillar(x, y, z, size, height, color)
	span("Walls", x - size / 2, y - 2, z - size / 2, x + size / 2, y + height, z + size / 2, color or C.stoneDark)
	span("Walls", x - size / 2 - 0.6, y + height, z - size / 2 - 0.6, x + size / 2 + 0.6, y + height + 1.4, z + size / 2 + 0.6, C.stoneLight)
end

-- courtyard: walls on its rectangle, 4 thick inside its edge; gaps for the stairs (south), the bridge (west), the
-- caverns' door (east) and the Runic Gate (north)
local CY = 8
wall(-94, 54, -16, 54, CY, 12, 4)
wall(16, 54, 94, 54, CY, 12, 4)
wall(-94, -70, -94, 8, CY, 12, 4)
wall(-94, 24, -94, 54, CY, 12, 4)
wall(94, -70, 94, -40, CY, 12, 4)
wall(94, -16, 94, 54, CY, 12, 4)
wall(-94, -70, -16, -70, CY, 14, 4)
wall(16, -70, 94, -70, CY, 14, 4)
for _, p in { { -94, 54 }, { 94, 54 }, { -94, -70 }, { 94, -70 }, { -20, 54 }, { 20, 54 }, { -94, 4 }, { -94, 28 },
	{ 94, -44 }, { 94, -12 } } do
	pillar(p[1], CY, p[2], 7, 17)
end

-- the arena's rim: a round wall on radius 80 to 85, openings south (the stairs) and north (the vault), eight pillars
-- crowned with crystals
local AY = 16
for a = 0, 359, 5 do
	local mid = math.rad(a + 2.5)
	local x, z = math.cos(mid) * 82.5, -188 + math.sin(mid) * 82.5
	if (z > -120 and math.abs(x) < 18) or (z < -250 and math.abs(x) < 15) then
		continue
	end
	local cf = CFrame.lookAt(L(x, AY, z), L(0, AY, -188)) -- facing the centre
	local h = 8 + (a % 15 == 0 and 2 or 0)
	block("Walls", cf * CFrame.new(0, h / 2 - 1, 0), Vector3.new(7.3, h + 2, 5), shade(C.stone, 0.88 + rng:NextNumber() * 0.15))
	block("Walls", cf * CFrame.new(0, 0.6, 0), Vector3.new(7.4, 1.6, 5.6), C.stoneDark)
	block("Walls", cf * CFrame.new(0, h + 0.8, 0.6), Vector3.new(3, 1.6, 2.6), C.stoneLight)
	block("Bounds", cf * CFrame.new(0, h + 25, 0), Vector3.new(7.4, 50, 5), Color3.new(1, 1, 1),
		{ Transparency = 1, CanQuery = false, CanTouch = false, Studs = false, CastShadow = false })
	-- the platform's rock skirt below the rim
	block("Cliffs", cf * CFrame.new(0, -14, 2), Vector3.new(8, 26, 8), shade(C.rockDark, 0.85 + rng:NextNumber() * 0.2))
end
for i = 0, 7 do
	local a = math.rad(22.5 + i * 45)
	local x, z = math.cos(a) * 84, -188 + math.sin(a) * 84
	pillar(x, AY, z, 8, 14, C.stoneDark)
	local crown = pack(i % 2 == 0 and "Blue Crystal Spire" or "Purple Crystal Tree", x, AY + 15.4, z,
		{ scale = 0.9, recolor = "crystal", tone = i % 2 == 0 and "cyan" or "violet", noCollide = true }, "Arena")
	lightUp(crown, i % 2 == 0 and C.crystal or C.violet, 16, 0.8, 3)
end
-- the stairs' sides where they pass the rim
for _, side in { -1, 1 } do
	pillar(side * 20, AY, -112, 8, 16, C.stoneDark)
	pillar(side * 17, AY, -264, 7, 15, C.stoneDark)
end

-- the vault's walls: a gilded room with the barrier in its south side
wall(-30, -278, -12, -278, 20, 12, 4)
wall(12, -278, 30, -278, 20, 12, 4)
wall(-30, -314, 30, -314, 20, 14, 4)
wall(-30, -314, -30, -278, 20, 14, 4)
wall(30, -314, 30, -278, 20, 14, 4)
for _, p in { { -30, -278 }, { 30, -278 }, { -30, -314 }, { 30, -314 }, { -13, -278 }, { 13, -278 } } do
	pillar(p[1], 20, p[2], 6, 16, Color3.fromRGB(150, 126, 90))
end

---------------------------------------------------------------- the Wizard Outpost

-- a log palisade on the outpost's edge, gates north and south
local function palisade(ax, az, bx, bz)
	local a, b = Vector3.new(ax, 0, az), Vector3.new(bx, 0, bz)
	local length = (b - a).Magnitude
	local dir = (b - a).Unit
	local n = math.floor(length / 1.7)
	for i = 0, n do
		local p = a + dir * (i * length / n)
		local h = 8.5 + rng:NextNumber() * 1.5
		local post = span("Palisade", p.X - 0.8, -1, p.Z - 0.8, p.X + 0.8, h, p.Z + 0.8, shade(C.wood, 0.85 + rng:NextNumber() * 0.25))
		post.CFrame *= CFrame.Angles(0, math.rad(rng:NextNumber(-8, 8)), 0)
		block("Palisade", CFrame.new(L(p.X, h + 0.3, p.Z)) * CFrame.Angles(0, math.atan2(dir.X, dir.Z), math.rad(45)),
			Vector3.new(1.1, 1.1, 1.5), shade(C.woodDark, 1.1))
	end
	local frame = CFrame.lookAt(L(ax, 0, az), L(bx, 0, bz))
	for _, y in { 2.2, 6.2 } do -- the cross beams inside
		block("Palisade", frame * CFrame.new(0, y, -length / 2) * CFrame.new(0, 0, 0), Vector3.new(0.8, 0.8, length), C.woodDark)
	end
	block("Bounds", frame * CFrame.new(0, 25, -length / 2), Vector3.new(1.8, 50, length), Color3.new(1, 1, 1),
		{ Transparency = 1, CanQuery = false, CanTouch = false, Studs = false, CastShadow = false })
end
palisade(-63, 407, -10, 407)
palisade(10, 407, 63, 407)
palisade(-63, 297, -11, 297)
palisade(11, 297, 63, 297)
palisade(-63, 297, -63, 407)
palisade(63, 297, 63, 407)
-- the south gate: closed doors behind the arrival pad, a beam with a banner over them
for _, side in { -1, 1 } do
	span("Outpost", side * 10 - 1.2, -1, 405.8, side * 10 + 1.2, 13, 408.2, C.woodDark)
	span("Outpost", side * 5 - 4.8, 0, 406.4, side * 5 + 4.8, 9.5, 407.6, shade(C.wood, 1.05))
end
span("Outpost", -11, 12, 406, 11, 13.6, 408, C.woodDark)
span("Outpost", -6, 9.5, 405.6, 6, 12, 406, Color3.fromRGB(112, 60, 170), { Studs = false })
bound(-10, -1, 406, 10, 50, 408)
-- the north gate's posts and torches
for _, side in { -1, 1 } do
	span("Outpost", side * 11 - 1.4, -1, 295.6, side * 11 + 1.4, 14, 298.4, C.woodDark)
	pack("Tiki Torches", side * 15, 0, 292, { yaw = 0, noCollide = true }, "Outpost")
end
-- the arrival pad: a ring of blue light on a stone disc
disc("Outpost", 0, 0, 392, 6, 0.4, C.stone)
disc("Outpost", 0, 0.4, 392, 4.6, 0.2, Color3.fromRGB(90, 200, 255), { Material = Enum.Material.Neon, Transparency = 0.15 })
local padLight = disc("Outpost", 0, 0.45, 392, 3.4, 0.25, Color3.fromRGB(40, 70, 110), {})
light(padLight, Color3.fromRGB(110, 210, 255), 14, 1)
motes(padLight, Color3.fromRGB(140, 220, 255), 5, 0.4, 2)
-- tents, the potion table, the notice board, the campfire, crates and barrels, lanterns
pack("Camp Tent", -38, 0, 354, { yaw = 90, scale = 1.35 }, "Outpost")
pack("Camp Tent", 38, 0, 332, { yaw = -90, scale = 1.35 }, "Outpost")
pack("Potion Stand", -36, 0, 322, { yaw = 90 }, "Outpost")
pack("Fortune Teller Tent", 40, 0, 374, { yaw = -100, scale = 1.1 }, "Outpost")
do -- the notice board
	for _, side in { -1, 1 } do
		span("Outpost", 22 + side * 3 - 0.4, 0, 362 - 0.4, 22 + side * 3 + 0.4, 7.5, 362 + 0.4, C.woodDark)
	end
	span("Outpost", 18.2, 3, 361.6, 25.8, 7, 362.4, C.wood)
	for i, c in { Color3.fromRGB(240, 226, 190), Color3.fromRGB(226, 214, 180), Color3.fromRGB(246, 236, 206) } do
		span("Outpost", 18.8 + i * 1.9, 3.6 + (i % 2) * 1.2, 361.4, 20.4 + i * 1.9, 6 + (i % 2) * 0.6, 361.6, c, { Studs = false })
	end
end
do -- the campfire: a ring of stones, crossed logs and a flame that glows
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		span("Outpost", -22 + math.cos(a) * 3 - 0.7, 0, 380 + math.sin(a) * 3 - 0.7, -22 + math.cos(a) * 3 + 0.7, 1, 380 + math.sin(a) * 3 + 0.7, C.stoneDark)
	end
	for _, yaw in { 30, -40 } do
		block("Outpost", CFrame.new(L(-22, 0.5, 380)) * CFrame.Angles(0, math.rad(yaw), 0), Vector3.new(0.8, 0.8, 4.4), C.woodDark)
	end
	local flame = block("Outpost", CFrame.new(L(-22, 1.6, 380)), Vector3.new(1.6, 2.2, 1.6), Color3.fromRGB(255, 150, 60),
		{ Material = Enum.Material.Neon, Transparency = 0.2, CanCollide = false })
	light(flame, Color3.fromRGB(255, 160, 80), 18, 1.4)
	local fire = Instance.new("Fire")
	fire.Size, fire.Heat = 3, 6
	fire.Parent = flame
end
for _, c in { { -44, 0, 338 }, { -47, 0, 340 }, { 44, 0, 352 }, { -30, 0, 396 }, { 30, 0, 398 } } do
	local s = rng:NextNumber(2, 2.8)
	block("Outpost", CFrame.new(L(c[1], s / 2, c[3])) * CFrame.Angles(0, math.rad(rng:NextNumber(0, 90)), 0), Vector3.new(s, s, s), C.wood)
end
for _, c in { { -46, 0, 344 }, { 46, 0, 346 }, { 34, 0, 392 } } do
	disc("Outpost", c[1], 0, c[3], 1.2, 3, C.woodDark).CFrame = CFrame.new(L(c[1], 1.5, c[3])) * CFrame.Angles(0, 0, math.pi / 2)
end
for _, z in { 380, 340, 310 } do
	for _, side in { -1, 1 } do
		pack("Lantern Post", side * 11, 0, z, { yaw = side > 0 and 90 or -90, scale = 1.3 }, "Outpost")
	end
end

---------------------------------------------------------------- the Spore Marsh

local MUSHROOMS = {
	{ "Giant Red Mushroom", -60, 0, 270, 1.6, "violet" }, { "Tall Blue Mushroom", 70, 0, 280, 1.2, "blue" },
	{ "Giant Red Mushroom", 130, 0, 248, 1.8, "violet" }, { "Tall Blue Mushroom", -140, 0, 270, 1.3, "blue" },
	{ "Giant Red Mushroom", 106, 1, 184, 1.15, "violet" }, { "Giant Red Mushroom", -16, 0, 142, 1.3, "violet" },
	{ "Tall Blue Mushroom", 30, 0, 100, 1.1, "blue" }, { "Giant Red Mushroom", -130, 0, 108, 1.7, "violet" },
	{ "Tall Blue Mushroom", 146, 0, 120, 1.25, "blue" }, { "Giant Red Mushroom", 22, 0, 212, 1.2, "violet" },
}
for _, m in MUSHROOMS do
	local piece = pack(m[1], m[2], m[3], m[4], { scale = m[5], recolor = "mushroom", tone = m[6] }, "Marsh")
	lightUp(piece, m[6] == "blue" and Color3.fromRGB(120, 170, 255) or Color3.fromRGB(190, 130, 255), 18, 0.7, 6)
	local _, size = piece:GetBoundingBox()
	local glowSpot = span("Marsh", m[2] - 0.5, m[3] + size.Y * 0.7, m[4] - 0.5, m[2] + 0.5, m[3] + size.Y * 0.7 + 1, m[4] + 0.5,
		C.violet, { Transparency = 1, CanCollide = false, CanQuery = false, Studs = false })
	light(glowSpot, m[6] == "blue" and Color3.fromRGB(110, 170, 255) or Color3.fromRGB(190, 120, 255), 26, 1.1)
	motes(glowSpot, Color3.fromRGB(200, 170, 255), 3, 0.35, -0.4)
end
for i = 1, 14 do
	local x, z
	repeat
		x, z = rng:NextNumber(-160, 160), rng:NextNumber(90, 290)
	until not marshWater(x, z) and math.abs(x) > 12 and not (z > 168 and z < 196 and x < 0 and x > -44)
		and not (z > 160 and z < 184 and x > 0 and x < 52)
	pack(i % 3 == 0 and "Glow Sprout Patch" or (i % 3 == 1 and "Glow Spore Bush" or "Mushroom Cluster"), x, 0, z,
		{ noCollide = true, scale = rng:NextNumber(0.9, 1.3) }, "Marsh")
end
for _, c in { { -40, 156 }, { -150, 156 }, { -120, 240 }, { -60, 236 }, { 50, 140 }, { 150, 190 }, { 60, 214 }, { 140, 136 },
	{ -36, 98 }, { 64, 262 } } do
	pack("Cattail Clump", c[1], -0.5, c[2], { noCollide = true, scale = 1.2 }, "Marsh")
end
for _, c in { { -150, 290 }, { 156, 292 }, { -160, 90 }, { 150, 96 } } do
	pack("Mossy Boulder", c[1], 0, c[2], { scale = 1.3 }, "Marsh")
end
pack("Fallen Log", -70, 0, 128, { yaw = 20 }, "Marsh")
pack("Fallen Log", 120, 0, 104, { yaw = -60 }, "Marsh")
for _, z in { 280, 240, 200, 160, 120 } do
	pack("Mushroom Lamp Post", (z % 80 == 0) and 11 or -11, 0, z, { scale = 1.4, yaw = 0 }, "Marsh")
end
pack("Bubbling Bog Pit", 120, 0, 280, { yaw = 0 }, "Marsh")
pack("Fairy Ring Pool", -120, 0, 284, { yaw = 0, noCollide = true }, "Marsh")

---------------------------------------------------------------- the Crystal Crawler Quarry

for _, c in { { -310, 1, 280 }, { -230, 1, 270 }, { -300, 1, 204 }, { -214, 1, 222 }, { -320, 8, 60 }, { -228, 8, 92 },
	{ -210, 8, 12 }, { -326, 8, 98 } } do
	pack(rng:NextNumber() < 0.5 and "Forest Boulder" or "Mossy Boulder", c[1], c[2], c[3], { recolor = "sandstone", scale = rng:NextNumber(1, 1.5) }, "Quarry")
end
for _, c in { { -276, 1, 244 }, { -250, 1, 180 }, { -330, 1, 176 }, { -206, 8, 104 }, { -300, 8, 20 }, { -244, 8, 64 },
	{ -330, 14, -64 }, { -262, 14, -6 }, { -200, 1, 290 } } do
	local piece = pack(rng:NextNumber() < 0.5 and "Crystal Shrub" or "Gem Sprouts", c[1], c[2], c[3],
		{ recolor = "crystal", tone = "cyan", scale = rng:NextNumber(1, 1.4) }, "Quarry")
	lightUp(piece, C.crystal, 12, 0.8, 4)
end
-- the mesa's crown: a great crystal and smaller ones
local mega = pack("Mega Crystal", -244, 16, 136, { recolor = "crystal", tone = "cyan", scale = 0.9 }, "Quarry")
lightUp(mega, C.crystal, 28, 1, 6)
pack("Blue Crystal Spire", -276, 16, 128, { recolor = "crystal", tone = "cyan" }, "Quarry")
pack("Ice Crystal Cluster", -212, 16, 148, { recolor = "crystal", tone = "cyan", scale = 1.2 }, "Quarry")
-- mine rails across the terrace, with a cart
do
	local z = 56
	for _, side in { -1, 1 } do
		span("Quarry", -332, 8, z + side * 1.6 - 0.2, -200, 8.5, z + side * 1.6 + 0.2, Color3.fromRGB(110, 110, 118), { Studs = false })
	end
	for x = -330, -202, 3 do
		span("Quarry", x - 0.5, 7.95, z - 2.4, x + 0.5, 8.25, z + 2.4, C.woodDark)
	end
	local cart = span("Quarry", -262, 9, z - 2.2, -256, 12, z + 2.2, C.woodDark)
	span("Quarry", -261.6, 11.6, z - 1.8, -256.4, 12.4, z + 1.8, Color3.fromRGB(60, 200, 255), { Material = Enum.Material.Neon })
	light(cart, C.crystal, 10, 0.8)
	for _, dx in { -261, -257 } do
		for _, side in { -1, 1 } do
			disc("Quarry", dx, 0, z + side * 2.3, 0.9, 0.4, Color3.fromRGB(70, 70, 78)).CFrame =
				CFrame.new(L(dx, 9.1, z + side * 2.3)) * CFrame.Angles(0, math.pi / 2, math.pi / 2)
		end
	end
end
-- the mine's headframe on the ledge: four legs, braces, the wheel, the shaft and a tunnel into the cliff
do
	local hx, hz, hy = -300, -40, 14
	for _, dx in { -5, 5 } do
		for _, dz in { -5, 5 } do
			span("Quarry", hx + dx - 0.7, hy, hz + dz - 0.7, hx + dx + 0.7, hy + 22, hz + dz + 0.7, C.wood)
		end
	end
	for _, y in { 6, 13, 20 } do
		span("Quarry", hx - 5.7, hy + y, hz - 5.7, hx + 5.7, hy + y + 0.8, hz - 4.3, C.woodDark)
		span("Quarry", hx - 5.7, hy + y, hz + 4.3, hx + 5.7, hy + y + 0.8, hz + 5.7, C.woodDark)
		span("Quarry", hx - 5.7, hy + y, hz - 5.7, hx - 4.3, hy + y + 0.8, hz + 5.7, C.woodDark)
		span("Quarry", hx + 4.3, hy + y, hz - 5.7, hx + 5.7, hy + y + 0.8, hz + 5.7, C.woodDark)
	end
	span("Quarry", hx - 6.5, hy + 22, hz - 6.5, hx + 6.5, hy + 23, hz + 6.5, C.woodDark)
	disc("Quarry", hx, 0, hz, 4.5, 0.8, C.woodDark).CFrame = CFrame.new(L(hx, hy + 25.5, hz)) * CFrame.Angles(0, math.pi / 2, 0)
	disc("Quarry", hx, 0, hz, 1, 1.4, Color3.fromRGB(90, 90, 96)).CFrame = CFrame.new(L(hx, hy + 25.5, hz)) * CFrame.Angles(0, math.pi / 2, 0)
	span("Quarry", hx - 3.5, hy - 0.2, hz - 3.5, hx + 3.5, hy + 0.3, hz + 3.5, Color3.fromRGB(26, 22, 34))
	local lamp = pack("Lantern Post", hx + 8, hy, hz + 6, { yaw = 0, scale = 1.3 }, "Quarry")
	lightUp(lamp, Color3.fromRGB(255, 200, 120), 18, 1)
	-- the tunnel mouth in the ledge's north cliff
	span("Quarry", -324, hy, -72.4, -312, hy + 10, -71.8, Color3.fromRGB(20, 16, 26), { Studs = false })
	span("Quarry", -326, hy, -72, -324, hy + 11, -70.4, C.wood)
	span("Quarry", -312, hy, -72, -310, hy + 11, -70.4, C.wood)
	span("Quarry", -326, hy + 10, -72, -310, hy + 11.5, -70.4, C.wood)
end
for _, c in { { -230, 8, 24 }, { -320, 8, 108 }, { -206, 1, 170 } } do
	pack("Lantern Post", c[1], c[2], c[3], { scale = 1.3, yaw = 0 }, "Quarry")
end

---------------------------------------------------------------- the courtyard of the Ancient Runic Gate

-- the Runic Gate: the pack's crystal zone gate, the arch over the grand stairs (BossGate.GateArch)
local bossGate = Instance.new("Folder")
bossGate.Name = "BossGate"
bossGate.Parent = root
local arch = pack("Crystal Zone Gate", 0, CY, -70, { yaw = 0, scale = 1.3, recolor = "crystal", tone = "cyan" }, bossGate)
arch.Name = "GateArch"
lightUp(arch, C.crystal, 18, 0.9, 8)
local barrier = barrierTemplate:Clone()
barrier:ScaleTo(1.25)
do
	local cf, size = barrier:GetBoundingBox()
	barrier:TranslateBy(L(0, CY, -70) - Vector3.new(cf.Position.X, cf.Position.Y - size.Y / 2, cf.Position.Z))
end
barrier.Parent = bossGate
local prompt = barrier:FindFirstChildWhichIsA("ProximityPrompt", true)
if prompt then
	prompt.ObjectText = "Ancient Runic Gate (0 / 3 Keys)"
end
-- the arena: from just past the gate, the stairs included, to the arena's far rim
bossGate:SetAttribute("ArenaMin", L(-86, 0, -272))
bossGate:SetAttribute("ArenaMax", L(86, 96, -76))
-- braziers round the courtyard and lamp pillars up the stairs
local function brazier(x, y, z, color)
	span("Court", x - 1.2, y, z - 1.2, x + 1.2, y + 3.5, z + 1.2, C.stoneDark)
	span("Court", x - 2, y + 3.5, z - 2, x + 2, y + 4.4, z + 2, C.stone)
	local flame = block("Court", CFrame.new(L(x, y + 5.3, z)), Vector3.new(2.2, 2, 2.2), color,
		{ Material = Enum.Material.Neon, Transparency = 0.15, CanCollide = false, Shape = Enum.PartType.Ball })
	light(flame, color, 18, 1.2)
	motes(flame, color, 6, 0.5, 3)
end
brazier(-24, CY, -60, Color3.fromRGB(110, 220, 255))
brazier(24, CY, -60, Color3.fromRGB(110, 220, 255))
brazier(-24, CY, 44, Color3.fromRGB(255, 170, 80))
brazier(24, CY, 44, Color3.fromRGB(255, 170, 80))
for _, z in { -80, -92 } do
	for _, side in { -1, 1 } do
		local lamp = pack("Crystal Pillar Lamp", side * 11.5, 8 + (-72 - z) / 32 * 8, z, { yaw = 0, scale = 1.3, recolor = "crystal", tone = "cyan" }, "Court")
		lightUp(lamp, C.crystal, 14, 0.8)
	end
end
pack("Broken Pillar Ruins", 70, CY, 30, { yaw = 20 }, "Court")
pack("Broken Pillar Ruins", -20, CY, -40, { yaw = -70, scale = 0.9 }, "Court")
pack("Fallen Ruin Column", 56, CY, -10, { yaw = 75, scale = 0.8 }, "Court")
for _, c in { { -86, -62 }, { 86, -62 }, { 86, 46 }, { -86, 46 } } do
	local piece = pack("Crystal Shrub", c[1], CY, c[2], { recolor = "crystal", tone = "violet", scale = 1.4, noCollide = true }, "Court")
	lightUp(piece, C.violet, 12, 0.7, 3)
end
-- the caverns' door: an arch in the east wall over the Prism Seal
pillar(94, CY, -44, 8, 20, C.stoneDark)
pillar(94, CY, -12, 8, 20, C.stoneDark)
span("Court", 90, CY + 16, -48, 98, CY + 20, -8, C.stone)

-- the Prism Seal: a source crystal, three prisms, the receiver on the door, the seal and the tablet
local puzzle = Instance.new("Folder")
puzzle.Name = "PrismPuzzle"
puzzle.Parent = root
puzzle:SetAttribute("Area", L(-40, CY, 4))
puzzle:SetAttribute("AreaRadius", 44)
local BEAM_Y = CY + 4.5
do
	-- the source: a white crystal on a plinth, shining north
	span(puzzle, -75, CY, 33, -69, CY + 2.5, 39, C.stoneDark)
	local source = block(puzzle, CFrame.new(L(-72, BEAM_Y, 36)) * CFrame.Angles(0, math.rad(45), 0), Vector3.new(2, 4, 2),
		Color3.fromRGB(220, 245, 255), { Material = Enum.Material.Neon, Name = "Source", Transparency = 0.05, CanCollide = false })
	source:SetAttribute("Dir", Vector3.new(0, 0, -1))
	light(source, Color3.fromRGB(200, 240, 255), 16, 1.4)
	motes(source, Color3.fromRGB(220, 245, 255), 8, 0.4, 1)
	local prisms = Instance.new("Folder")
	prisms.Name = "Prisms"
	prisms.Parent = puzzle
	for i, p in { { -72, 4, Color3.fromRGB(190, 120, 255), "Violet" }, { -40, 4, Color3.fromRGB(120, 255, 150), "Verdant" },
		{ -40, -28, Color3.fromRGB(255, 190, 90), "Amber" } } do
		local m = Instance.new("Model")
		m.Name = "Prism" .. i
		local x, z, tint = p[1], p[2], p[3]
		local base = span(m, x - 2.2, CY, z - 2.2, x + 2.2, CY + 1, z + 2.2, C.stoneDark)
		span(m, x - 1.4, CY + 1, z - 1.4, x + 1.4, CY + 2.2, z + 1.4, C.stone)
		disc(m, x, CY + 1, z, 2.3, 0.15, tint, { Material = Enum.Material.Neon, Transparency = 0.3 })
		local crystal = block(m, CFrame.new(L(x, BEAM_Y, z)), Vector3.new(0.5, 4.6, 3.8), tint,
			{ Material = Enum.Material.Glass, Transparency = 0.3, Name = "Crystal", CanCollide = false })
		light(crystal, tint, 12, 1).Enabled = false
		local anchor = block(m, CFrame.new(L(x, CY + 2.5, z)), Vector3.new(1, 1, 1), Color3.new(1, 1, 1),
			{ Transparency = 1, CanCollide = false, CanQuery = false, Name = "PromptAnchor", Studs = false })
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText = "Turn the Prism"
		pp.ObjectText = p[4] .. " Prism"
		pp.MaxActivationDistance = 11
		pp.RequiresLineOfSight = false
		pp.HoldDuration = 0
		pp.Parent = anchor
		m.PrimaryPart = base
		m:SetAttribute("CrystalAt", L(x, BEAM_Y, z))
		m:SetAttribute("Tint", tint)
		m:SetAttribute("Turn", 0)
		m:SetAttribute("Solution", 3) -- 135 degrees: each turns the beam a quarter, north to east or east to north
		m.Parent = prisms
	end
	-- the receiver: a rune socket on the door's seal, where the beam must land
	local receiver = block(puzzle, CFrame.new(L(92.6, BEAM_Y, -28)) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.4, 3, 3),
		Color3.fromRGB(230, 220, 255), { Material = Enum.Material.Neon, Shape = Enum.PartType.Cylinder, Name = "Receiver", CanCollide = false })
	receiver.CFrame = CFrame.new(L(92.6, BEAM_Y, -28)) * CFrame.Angles(0, 0, 0)
	receiver.Size = Vector3.new(0.4, 3, 3)
	-- the seal over the doorway: a violet field, crystal bars and a rune ring; Wall blocks the way until it breaks
	local seal = Instance.new("Model")
	seal.Name = "Seal"
	seal.Parent = puzzle
	block(seal, CFrame.new(L(94, CY + 8, -28)), Vector3.new(4, 16, 24), Color3.new(1, 1, 1),
		{ Name = "Wall", Transparency = 1, Studs = false })
	local field = block(seal, CFrame.new(L(94, CY + 8, -28)), Vector3.new(0.4, 15.6, 23.6), C.violet,
		{ Name = "Field", Material = Enum.Material.Neon, Transparency = 0.72, CanCollide = false })
	light(field, C.violet, 18, 1.2)
	motes(field, C.violet, 10, 0.5, 0.5)
	for k = -2, 2 do
		block(seal, CFrame.new(L(94, CY + 8, -28 + k * 4.6)), Vector3.new(0.8, 15.6, 0.8), C.crystal,
			{ Name = "Bar", Material = Enum.Material.Glass, Transparency = 0.2, CanCollide = false })
	end
	block(seal, CFrame.new(L(93.6, BEAM_Y, -28)) * CFrame.Angles(0, 0, math.pi / 2), Vector3.new(0.3, 8, 8), C.violet,
		{ Name = "Rune", Material = Enum.Material.Neon, Transparency = 0.35, Shape = Enum.PartType.Cylinder, CanCollide = false })
	-- the tablet that explains it
	local tablet = Instance.new("Model")
	tablet.Name = "Tablet"
	tablet.Parent = puzzle
	block(tablet, CFrame.new(L(-56, CY + 3, 44)) * CFrame.Angles(math.rad(-12), 0, 0), Vector3.new(6, 6, 1.2), C.stoneLight)
	span(tablet, -59.5, CY, 43, -52.5, CY + 0.8, 46, C.stoneDark)
	block(tablet, CFrame.new(L(-56, CY + 3.4, 43.3)) * CFrame.Angles(math.rad(-12), 0, 0), Vector3.new(4.4, 3.2, 0.2), C.violet,
		{ Material = Enum.Material.Neon, Transparency = 0.45, CanCollide = false })
	local tAnchor = block(tablet, CFrame.new(L(-56, CY + 3, 43)), Vector3.one, Color3.new(1, 1, 1),
		{ Transparency = 1, CanCollide = false, CanQuery = false, Name = "PromptAnchor", Studs = false })
	local read = Instance.new("ProximityPrompt")
	read.ActionText = "Read the Inscription"
	read.ObjectText = "The Prism Seal"
	read.MaxActivationDistance = 10
	read.RequiresLineOfSight = false
	read.Parent = tAnchor
	-- faint grooves in the floor along the light's true path, a hint for the eye
	for _, seg in { { -72, 36, -72, 4 }, { -72, 4, -40, 4 }, { -40, 4, -40, -28 }, { -40, -28, 90, -28 } } do
		local a, b = L(seg[1], CY + 0.02, seg[2]), L(seg[3], CY + 0.02, seg[4])
		block(puzzle, CFrame.lookAt(a:Lerp(b, 0.5), b), Vector3.new(0.6, 0.06, (b - a).Magnitude), shade(C.stoneDark, 0.8),
			{ CanCollide = false, CanQuery = false, Studs = false, Name = "Groove" })
	end
end

-- the checkpoint pad in the courtyard
local checkpoints = Instance.new("Folder")
checkpoints.Name = "Checkpoints"
checkpoints.Parent = root
do
	local pad = Instance.new("Model")
	pad.Name = "CourtyardCheckpoint"
	local base = disc(pad, 64, CY, 34, 6, 0.5, C.stoneDark)
	local glowDisc = disc(pad, 64, CY + 0.5, 34, 4.6, 0.25, Color3.fromRGB(90, 200, 255), { Material = Enum.Material.Neon, Transparency = 0.6, Name = "Glow" })
	light(glowDisc, Color3.fromRGB(110, 210, 255), 16, 1.2).Enabled = false
	motes(glowDisc, Color3.fromRGB(140, 220, 255), 6, 0.45, 2.5).Enabled = false
	pad.PrimaryPart = base
	pad:SetAttribute("Label", "Runic Courtyard")
	pad.Parent = checkpoints
	pad.WorldPivot = CFrame.new(L(64, CY + 0.5, 34)) * CFrame.Angles(0, math.pi, 0) -- face north, towards the gate
end

---------------------------------------------------------------- the Boss Arena

-- the ring of runes: glowing glyphs on the purple tiles, and the boss's circle in the middle
for i = 0, 11 do
	local a = math.rad(i * 30 + 15)
	local x, z = math.cos(a) * 41, -188 + math.sin(a) * 41
	block("Arena", CFrame.new(L(x, AY + 0.05, z)) * CFrame.Angles(0, -a, 0), Vector3.new(3.4, 0.12, 3.4), C.violet,
		{ Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false, Studs = false })
end
disc("Arena", 0, AY, -188, 15, 0.12, Color3.fromRGB(60, 52, 90), { CanCollide = false })
local ring = disc("Arena", 0, AY + 0.1, -188, 13.5, 0.1, C.crystal, { Material = Enum.Material.Neon, Transparency = 0.25, CanCollide = false })
disc("Arena", 0, AY + 0.12, -188, 12.3, 0.1, Color3.fromRGB(60, 52, 90), { CanCollide = false })
light(ring, C.crystal, 30, 1.2)
do -- a magic circle drawn on the boss's ring (MagicCircles' astral circle)
	local plate = span("Arena", -12, AY + 0.2, -200, 12, AY + 0.25, -176, Color3.new(1, 1, 1),
		{ Transparency = 1, CanCollide = false, CanQuery = false, Studs = false })
	local decal = Instance.new("Decal")
	decal.Texture = "rbxassetid://97916477338005"
	decal.Face = Enum.NormalId.Top
	decal.Color3 = Color3.fromRGB(150, 220, 255)
	decal.Transparency = 0.2
	decal.Parent = plate
end
-- great crystals outside the rim, on rock spurs
for i, a in { 135, 160, 200, 225, 315, 340, 20, 45 } do
	local t = math.rad(a)
	local x, z = math.cos(t) * 104, -188 + math.sin(t) * 104
	span("Cliffs", x - 8, -12, z - 8, x + 8, 14, z + 8, shade(C.rockDark, 0.9))
	local crystal = pack(i % 2 == 0 and "Mega Crystal" or "Blue Crystal Spire", x, 14, z,
		{ recolor = "crystal", tone = i % 3 == 0 and "violet" or "cyan", scale = i % 2 == 0 and 0.8 or 1.4, noCollide = true }, "Arena")
	lightUp(crystal, i % 3 == 0 and C.violet or C.crystal, 24, 0.9, 8)
end

---------------------------------------------------------------- the Reward Vault

local vault = Instance.new("Folder")
vault.Name = "Vault"
vault.Parent = root
do
	-- the barrier across its door: golden bars and a field, the Wall blocks the way until the boss falls
	local vb = Instance.new("Model")
	vb.Name = "Barrier"
	vb.Parent = vault
	block(vb, CFrame.new(L(0, 27, -278)), Vector3.new(24, 14, 3), Color3.new(1, 1, 1), { Name = "Wall", Transparency = 1, Studs = false })
	local field = block(vb, CFrame.new(L(0, 26.5, -278)), Vector3.new(22, 13, 0.4), C.gold,
		{ Name = "Field", Material = Enum.Material.Neon, Transparency = 0.72, CanCollide = false })
	light(field, C.gold, 16, 1)
	for k = -4, 4 do
		block(vb, CFrame.new(L(k * 2.5, 26.5, -278)), Vector3.new(0.5, 13, 0.5), C.gold,
			{ Name = "Bar", Material = Enum.Material.SmoothPlastic, CanCollide = false, Studs = false })
	end
	-- the hoard: Mission 2's treasure chest, larger, its prompt waiting for the boss to fall
	local chestArt = keyTemplate:FindFirstChild("Treasure Chest"):Clone()
	local chest = Instance.new("Model")
	chest.Name = "Chest"
	chestArt.Parent = chest
	chest.Parent = vault
	chestArt:ScaleTo(chestArt:GetScale() * 1.6)
	local ccf, csize = chestArt:GetBoundingBox()
	chestArt:PivotTo(chestArt:GetPivot() + (L(-12, 20, -300) - Vector3.new(ccf.Position.X, ccf.Position.Y - csize.Y / 2, ccf.Position.Z)))
	local anchor = block(chest, CFrame.new(L(-12, 23, -300)), Vector3.one, Color3.new(1, 1, 1),
		{ Transparency = 1, CanCollide = false, CanQuery = false, Name = "PromptAnchor", Studs = false })
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Claim the Treasure"
	pp.ObjectText = "The Behemoth's Hoard"
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp.Enabled = false
	pp.Parent = anchor
	for i = 1, 9 do -- coin piles round it
		local a = i / 9 * math.pi * 2
		disc(vault, -12 + math.cos(a) * 5, 20, -300 + math.sin(a) * 4, rng:NextNumber(0.8, 1.5), rng:NextNumber(0.3, 1), C.gold,
			{ Material = Enum.Material.Metal, Reflectance = 0.2, CanCollide = false })
	end
	-- the exit portal: the pack's crystal zone portal; stepping into it (Trigger) ends the run
	local portalArt = pack("Crystal Zone Portal", 12, 20, -306, { yaw = 0, recolor = "crystal", tone = "violet" }, vault)
	portalArt.Name = "ExitPortal"
	local pcf, psize = portalArt:GetBoundingBox()
	local trigger = block(portalArt, CFrame.new(Vector3.new(pcf.Position.X, L(0, 20, 0).Y + 6, pcf.Position.Z)), Vector3.new(10, 12, 6),
		Color3.new(1, 1, 1), { Name = "Trigger", Transparency = 1, CanCollide = false, CanQuery = false, Studs = false })
	light(trigger, C.violet, 22, 1.4).Enabled = false
	motes(trigger, C.violet, 14, 0.6, 2).Enabled = false
	-- banners
	for _, x in { -24, 24 } do
		span(vault, x - 2, 26, -312.6, x + 2, 32, -312, Color3.fromRGB(112, 60, 170), { Studs = false })
		span(vault, x - 2.3, 32, -312.8, x + 2.3, 32.6, -311.8, C.gold, { Studs = false })
	end
end

---------------------------------------------------------------- the Crystal Caverns

local CAVE_CRYSTALS = {
	{ "Mega Crystal", 196, 4, -200, 1, "cyan" }, { "Mega Crystal", 320, 4, -40, 0.9, "violet" },
	{ "Blue Crystal Spire", 150, 4, -92, 1.2, "cyan" }, { "Purple Crystal Tree", 200, 4, 12, 1.3, "violet" },
	{ "Blue Crystal Spire", 262, 4, -210, 1.3, "cyan" }, { "Purple Crystal Tree", 326, 4, -150, 1.2, "violet" },
	{ "Blue Crystal Spire", 330, 4, 14, 1.1, "cyan" }, { "Purple Crystal Tree", 146, 4, -180, 1.2, "violet" },
	{ "Fallen Crystal", 270, 4, -100, 1.2, "cyan" }, { "Fallen Crystal", 180, 4, -130, 1.1, "violet" },
	{ "Open Geode", 300, 4, -190, 1.3, "violet" }, { "Open Geode", 160, 4, 10, 1.2, "cyan" },
	{ "Crystal Shrub", 206, 4, -60, 1.3, "cyan" }, { "Gem Sprouts", 256, 4, -20, 1.3, "violet" },
	{ "Crystal Shrub", 312, 4, -84, 1.2, "cyan" }, { "Gem Sprouts", 140, 4, -210, 1.3, "cyan" },
	{ "Crystal Shrub", 276, 2, 78, 1.3, "violet" }, { "Crystal Shrub", 316, 2, 76, 1.2, "cyan" },
	{ "Blue Crystal Spire", 274, 2, 44, 0.9, "cyan" }, { "Purple Crystal Tree", 318, 2, 46, 0.9, "violet" },
}
for _, c in CAVE_CRYSTALS do
	local piece = pack(c[1], c[2], c[3], c[4], { scale = c[5], recolor = "crystal", tone = c[6] }, "Caverns")
	lightUp(piece, c[6] == "violet" and C.violet or C.crystal, 22, 0.8, 5)
end
-- crystals on the cavern's rock walls, catching the light from above
local wallCrystals = 0
for _, col in columns do
	if (col.zone == "cave" or col.zone == "chamber") and rng:NextNumber() < 0.16 then
		local x, z = col.ix * 8 + 4, col.iz * 8 + 4
		local tone = rng:NextNumber() < 0.5 and "violet" or "cyan"
		local piece = pack(rng:NextNumber() < 0.5 and "Crystal Shrub" or "Ice Crystal Cluster", x, math.floor(col.top), z,
			{ scale = rng:NextNumber(1, 1.6), recolor = "crystal", tone = tone, noCollide = true }, "Caverns")
		if wallCrystals % 3 == 0 then
			lightUp(piece, tone == "violet" and C.violet or C.crystal, 18, 0.6, 6)
		end
		wallCrystals += 1
	end
end
-- spore vents: green pools that glow and breathe out spores
for _, c in { { 180, 4, -60 }, { 300, 4, 0 }, { 280, 4, -150 }, { 160, 4, -150 }, { 236, -38, -90 } } do
	local vent = disc("Caverns", c[1], c[2], c[3], 3.2, 0.2, C.spore, { Material = Enum.Material.Neon, Transparency = 0.25, CanCollide = false })
	disc("Caverns", c[1], c[2] - 0.1, c[3], 4.2, 0.2, shade(C.cave, 0.7), { CanCollide = false })
	light(vent, C.spore, 16, 1)
	motes(vent, C.spore, 10, 0.5, 3)
end
-- the rune circle of the third key
do
	local plate = span("Caverns", 278, 2.05, 42, 314, 2.1, 78, Color3.new(1, 1, 1), { Transparency = 1, CanCollide = false, CanQuery = false, Studs = false })
	local decal = Instance.new("Decal")
	decal.Texture = "rbxassetid://97916477338005"
	decal.Face = Enum.NormalId.Top
	decal.Color3 = C.violet
	decal.Parent = plate
	local glowRing = disc("Caverns", 296, 2, 60, 18.5, 0.1, C.violet, { Material = Enum.Material.Neon, Transparency = 0.4, CanCollide = false })
	disc("Caverns", 296, 2.02, 60, 17.5, 0.1, C.caveLight, { CanCollide = false })
	light(glowRing, C.violet, 30, 1.2)
	motes(glowRing, C.violet, 12, 0.5, 2)
end
-- the chasm's depths: a dark floor far below with crystals glowing up, and the catches that bring a fallen player back
span("Caverns", 216, -46, -224, 248, -42, 24, Color3.fromRGB(30, 26, 44))
for z = -210, 10, 40 do
	local piece = pack("Blue Crystal Spire", 232, -42, z, { scale = 1.1, recolor = "crystal", tone = z % 80 == 0 and "violet" or "cyan", noCollide = true }, "Caverns")
	lightUp(piece, C.crystal, 26, 1, 6)
end
local catches = Instance.new("Folder")
catches.Name = "VoidCatches"
catches.Parent = root
for _, c in { { -224, -72, L(206, 5, -144) }, { -72, 24, L(206, 5, 0) } } do
	local catch = span(catches, 210, -40, c[1], 254, -6, c[2], Color3.new(1, 1, 1),
		{ Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, Studs = false, Name = "Chasm" })
	catch:SetAttribute("Return", c[3])
end

-- stalagmites: stepped rock spires on the halls' floors, a crystal tip on some
local function stalagmite(x, y, z, height)
	local w = math.max(2, height * 0.35)
	local steps = math.max(2, math.floor(height / 3))
	for i = 0, steps - 1 do
		local k = 1 - i / steps
		local h = height / steps
		span("Caverns", x - w * k / 2, y + i * h - 0.5, z - w * k / 2, x + w * k / 2, y + (i + 1) * h, z + w * k / 2,
			shade(C.caveRock, 0.9 + i * 0.06))
	end
	if rng:NextNumber() < 0.5 then
		local tip = block("Caverns", CFrame.new(L(x, y + height + 1, z)) * CFrame.Angles(0, math.rad(45), math.rad(rng:NextNumber(-12, 12))),
			Vector3.new(w * 0.3, 2.8, w * 0.3), rng:NextNumber() < 0.5 and C.crystal or C.violet,
			{ Material = Enum.Material.Neon, Transparency = 0.15, CanCollide = false })
		if rng:NextNumber() < 0.4 then
			light(tip, tip.Color, 12, 0.6)
		end
	end
end
for _, s in { { 164, -60, 9 }, { 206, -40, 7 }, { 142, -100, 11 }, { 210, -116, 8 }, { 170, -214, 10 }, { 206, -160, 6 },
	{ 258, -110, 8 }, { 330, -130, 10 }, { 280, -214, 9 }, { 326, -200, 7 }, { 258, 16, 8 }, { 330, 18, 11 }, { 312, -60, 6 },
	{ 274, -26, 7 }, { 140, -160, 8 }, { 180, 18, 6 } } do
	local c = cellAt(math.floor(s[1] / 8), math.floor(s[2] / 8))
	if c and not c.chasm then
		stalagmite(s[1], c.top, s[2], s[3])
	end
end
-- rock arches high over the halls (decoration: nothing collides with them, so the camera passes)
local function archOver(x0, x1, z, top, thick)
	local n = 14
	for i = 0, n do
		local t = i / n
		local x = x0 + (x1 - x0) * t
		local y = top - 10 * (2 * t - 1) ^ 2
		block("Caverns", CFrame.new(L(x, y, z)) * CFrame.Angles(0, 0, math.rad((t - 0.5) * 50)), Vector3.new((x1 - x0) / n + 2.5, thick, thick),
			shade(C.caveRock, 0.9 + rng:NextNumber() * 0.15), { CanCollide = false, CanQuery = false, CastShadow = true })
	end
	local hang = block("Caverns", CFrame.new(L((x0 + x1) / 2, top - 5, z)) * CFrame.Angles(math.pi, math.rad(45), 0), Vector3.new(1.4, 6, 1.4),
		C.crystal, { Material = Enum.Material.Neon, Transparency = 0.2, CanCollide = false, CanQuery = false })
	light(hang, C.crystal, 22, 0.8)
end
archOver(128, 216, -64, 40, 4)
archOver(128, 216, -190, 42, 4)
archOver(248, 336, -40, 40, 4)
archOver(248, 336, -150, 44, 4)

-- the courtyard's ruins: a colonnade along the way from the stairs to the gate, rubble, vines on the walls, and a
-- crystal fountain by the checkpoint
for _, z in { 36, 12, -12, -36, -58 } do
	for _, side in { -1, 1 } do
		local broken = rng:NextNumber() < 0.35
		local h = broken and rng:NextNumber(5, 9) or 14
		pillar(side * 26, CY, z, 4.5, h, C.stoneLight)
		if broken then
			for _ = 1, 3 do
				local rx, rz = side * 26 + rng:NextNumber(-6, 6), z + rng:NextNumber(-6, 6)
				local size = rng:NextNumber(1.2, 2.6)
				block("Court", CFrame.new(L(rx, CY + size / 2, rz)) * CFrame.Angles(rng:NextNumber(0, 0.5), rng:NextNumber(0, 6), rng:NextNumber(0, 0.5)),
					Vector3.new(size, size * 0.7, size * 1.2), C.stoneLight, { CanCollide = false })
			end
		elseif z ~= -58 then
			block("Court", CFrame.new(L(side * 26, CY + 15.6, z - 12)), Vector3.new(4.5, 2, 20), C.stone) -- a lintel to the next pillar
		end
	end
end
for _, v in { { -94, 40, 90 }, { -94, -40, 90 }, { 50, -70, 0 }, { -50, -70, 0 }, { 94, 30, 90 }, { 40, 54, 0 } } do
	pack("Vine Wall 16", v[1] + (v[3] == 90 and (v[1] > 0 and -2.4 or 2.4) or 0), CY, v[2] + (v[3] == 0 and (v[2] > 0 and -2.4 or 2.4) or 0),
		{ yaw = v[3], noCollide = true }, "Court")
end
do -- the crystal fountain: a round stone basin, Terrain water in it, a crystal rising from the middle
	local fx, fz = 50, 4
	disc("Court", fx, CY, fz, 9, 2.4, C.stoneDark)
	disc("Court", fx, CY + 2.4, fz, 9.4, 0.6, C.stoneLight)
	Terrain:FillBlock(CFrame.new(L(fx, CY + 2.2, fz)), Vector3.new(11, 0.8, 11), Enum.Material.Water)
	disc("Court", fx, CY + 2.4, fz, 2, 2, C.stone)
	local core = pack("Blue Crystal Spire", fx, CY + 4.4, fz, { scale = 0.7, recolor = "crystal", tone = "cyan", noCollide = true }, "Court")
	lightUp(core, C.crystal, 20, 1, 4)
end
for _ = 1, 10 do -- loose stones on the flagstones
	local x, z = rng:NextNumber(-86, 86), rng:NextNumber(-62, 48)
	if math.abs(x) > 32 and not (x < -30 and x > -80 and z > -34 and z < 42) and math.abs(z + 28) > 4 then
		local size = rng:NextNumber(1, 2.2)
		block("Court", CFrame.new(L(x, CY + size / 3, z)) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), Vector3.new(size, size * 0.6, size * 0.9),
			C.stoneDark, { CanCollide = false })
	end
end

-- more growth in the marsh: tall grass and ferns along the banks, stepping stones across the east pond's south
for i = 1, 18 do
	local x, z
	repeat
		x, z = rng:NextNumber(-160, 160), rng:NextNumber(86, 292)
	until not marshWater(x, z) and math.abs(x) > 12 and not (z > 168 and z < 196 and x < 0 and x > -44)
		and not (z > 160 and z < 184 and x > 0 and x < 52) and not inCircle(x, z, 100, 168, 22)
	pack(i % 2 == 0 and "Tall Grass Clump" or "Swamp Fern", x, 0, z, { noCollide = true, scale = rng:NextNumber(1, 1.4) }, "Marsh")
end
for i = 0, 5 do
	local x, z = 70 + i * 9, 214 - (i % 2) * 4
	disc("Marsh", x, -1.6, z, 2.4, 2.1, C.stoneLight)
end

---------------------------------------------------------------- key chests, markers, arrival

local keys = Instance.new("Folder")
keys.Name = "KeyBoxes"
keys.Parent = root
for i, k in { { 100, 1, 162, 0 }, { -318, 14, -24, 90 }, { 296, 2, 64, 180 } } do
	local box = keyTemplate:Clone()
	box.Name = "KeyBox" .. i
	box:SetAttribute("KeyIndex", i)
	box:SetAttribute("Opened", false)
	local cf, size = box:GetBoundingBox()
	local chestArt = box:FindFirstChild("Treasure Chest")
	local ground = chestArt and select(1, chestArt:GetBoundingBox()) or cf
	local groundY = chestArt and (ground.Position.Y - select(2, chestArt:GetBoundingBox()).Y / 2) or (cf.Position.Y - size.Y / 2)
	box:PivotTo(CFrame.new(L(k[1], k[2], k[3]) + (box:GetPivot().Position - Vector3.new(cf.Position.X, groundY, cf.Position.Z)))
		* CFrame.Angles(0, math.rad(k[4]), 0))
	box.Parent = keys
end

local function marker(kind, x, y, z, opts)
	opts = opts or {}
	local m = Instance.new("Part")
	m.Name = kind
	m.Size = Vector3.one
	m.Anchored, m.CanCollide, m.CanQuery, m.CanTouch = true, false, false, false
	m.Transparency = 1
	m.CFrame = CFrame.new(L(x, y + 1, z)) * CFrame.Angles(0, math.rad(opts.yaw or 0), 0)
	m:SetAttribute("EnemyType", kind)
	m:SetAttribute("MissionId", 3)
	if opts.key then
		m:SetAttribute("GuardKey", opts.key)
	end
	if opts.aggro then
		m:SetAttribute("Aggro", opts.aggro)
	end
	m.Parent = spawns
end
-- the Spore Marsh: stalkers and bats; three stalkers guard the island's chest
marker("SporeStalker", -56, 0, 236, { yaw = 180 })
marker("SporeStalker", 40, 0, 128)
marker("SporeStalker", 92, 1, 156, { key = 1, yaw = -90, aggro = 30 })
marker("SporeStalker", 114, 1, 164, { key = 1, yaw = -90, aggro = 30 })
marker("SporeStalker", 96, 1, 184, { key = 1, yaw = -90, aggro = 30 })
marker("CrystalWingBat", -24, 0, 152)
marker("CrystalWingBat", 120, 0, 262)
-- the quarry: crawlers in the yard and on the terrace, a stalker; three crawlers guard the headframe's chest
marker("CrystalCrawler", -256, 1, 236, { yaw = 90 })
marker("CrystalCrawler", -242, 1, 256, { yaw = 90 })
marker("CrystalCrawler", -300, 8, 76, { yaw = 180 })
marker("CrystalCrawler", -232, 8, 44, { yaw = 180 })
marker("SporeStalker", -272, 8, 20, { yaw = 180 })
marker("CrystalCrawler", -300, 14, -16, { key = 2, yaw = 90, aggro = 30 })
marker("CrystalCrawler", -320, 14, -52, { key = 2, yaw = 90, aggro = 30 })
marker("CrystalCrawler", -280, 14, -56, { key = 2, yaw = 90, aggro = 30 })
-- the courtyard
marker("CrystalCrawler", 56, CY, -44, { yaw = 180 })
marker("SporeStalker", 16, CY, 28, { yaw = 180 })
-- the caverns: bats and a stalker in the halls; two bats and a crawler guard the rune circle's chest
marker("CrystalWingBat", 176, 4, -24, { yaw = 90 })
marker("CrystalWingBat", 184, 4, -150, { yaw = 90 })
marker("CrystalCrawler", 176, 4, -104, { yaw = 90 })
marker("SporeStalker", 288, 4, -40, { yaw = 90 })
marker("CrystalWingBat", 304, 4, -120, { yaw = 90 })
marker("CrystalWingBat", 282, 2, 50, { key = 3, yaw = 0, aggro = 30 })
marker("CrystalWingBat", 310, 2, 66, { key = 3, yaw = 0, aggro = 30 })
marker("CrystalCrawler", 296, 2, 44, { key = 3, yaw = 0, aggro = 30 })
-- the arena: the Behemoth asleep in its circle, facing the stairs
marker("SporeBehemoth", 0, AY, -196, { yaw = 180 })

root:SetAttribute("Arrival", CFrame.lookAt(L(0, 3.5, 392), L(0, 3.5, 380)))
root.Parent = map
floors.Parent = map.Ground

local count = 0
for _, d in root:GetDescendants() do
	if d:IsA("BasePart") then
		count += 1
	end
end
for _, d in floors:GetDescendants() do
	if d:IsA("BasePart") then
		count += 1
	end
end
game:GetService("ChangeHistoryService"):SetWaypoint("Build Mission 3")
return string.format("Mission 3 built: %d parts (%d tiles, %d bodies, %d rock columns), %d markers", count, tiles, bodies, columnCount, 25)
