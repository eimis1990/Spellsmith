-- Generates Mission 4, the Frostfire Necropolis (wiki/entities/mission-4-map.md), after Layout B, the owner's pick of
-- 2026-12-17: a mountain where a glacier meets a volcano, crowned by the Soulreaver Lich's sanctum, at x 12000, z -3000,
-- about 810 by 750 studs. From the south: the expedition camp where a run starts; the snowfield and its road north;
-- the walled citadel hub (floor 8) with a checkpoint, its gates west and east and the Soulreaver's Gate north; west over
-- the Frostbite Ravine the glacier wing with its frozen lake, and up a ramp the Glacial Titan's throne with the first
-- Golden Key; east over the lava trench the caldera wing with its lava river, and up a ramp the Pyroclastic Djinn's
-- forge with the second; south-east, off the snowfield, the necropolis, where three sluice gates lead a stream of lava
-- from the caldera's fall to the ice door of the Frozen Crypt and the third key (the Lava Sluices); through the gate the
-- grand stairs up to the sanctum, a round crater among the peaks where the Lich waits; and the Reward Vault with the
-- exit portal behind it.
--
-- Everything stands on the grid of 8 by 8 stud tiles every map uses (wiki/concepts/art-style.md), each a cap in its
-- zone's colour over a body of earth or rock wherever its neighbour is lower. Between the places the whole rectangle is
-- filled with crags of rock capped with snow (or ash on the volcano's side), each with an invisible wall over it where
-- it meets open ground, so the map has no gap and no edge a player can drop off or squeeze past. Props come from the
-- owner's bought map pack in ServerStorage.Spellsmith.StuddedPack (licensed for use, not redistribution:
-- wiki/entities/studded-map-pack.md); the key chests and the gate's barrier come from ServerStorage.Spellsmith.MissionKit
-- like Mission 3's.
--
-- Run in Studio, Edit mode, through the Roblox Studio MCP `execute_luau` tool or the command bar. Safe to re-run: it
-- rebuilds only what it makes (Map.Mission4, Map.Ground.Mission4, the Terrain water in its area and the EnemySpawns
-- markers with MissionId 4). The game reads its marks: Map.Mission4's Arrival; KeyBoxes; BossGate (ArenaMin, ArenaMax);
-- SluicePuzzle; Checkpoints; VoidCatches (Return, Damage, Notice); Vault (MissionService.luau, PrismPuzzle.luau).
local ServerStorage = game:GetService("ServerStorage")
local Terrain = workspace.Terrain
-- the shared builder (src/ServerStorage/Spellsmith/MapBuilder.luau); a clone, since Studio caches a module's first require
local MapBuilder = require(ServerStorage.Spellsmith.MapBuilder:Clone())
local M4 = Vector3.new(12000, 0, -3000)
local B = MapBuilder.new({ origin = M4, name = "Mission4", missionId = 4, seed = 44, -- fixed seed: the same mountain every run
	clear = { centre = Vector3.new(0, -10, 28), size = Vector3.new(900, 90, 860) } })
local keyTemplate, barrierTemplate = MapBuilder.kit() -- the key chest and the gate barrier every generated mission uses
B.clear()
local root, rng = B.root, B.rng
local C, shade = MapBuilder.C, MapBuilder.shade
local L, block, span, disc, bound, light, motes = B.L, B.block, B.span, B.disc, B.bound, B.light, B.motes
local pack, lightUp = B.pack, B.lightUp
local cellAt, setCell, region, inCircle, land, water = B.cellAt, B.setCell, B.region, B.inCircle, B.land, B.water
local inEllipse, trail, outcrop = B.inEllipse, B.trail, B.outcrop
local stairs, ramp, wall, pillar = B.stairs, B.ramp, B.wall, B.pillar

-- this mountain's colours
local K = {
	snow = Color3.fromRGB(234, 241, 248), snowPath = Color3.fromRGB(198, 208, 222),
	frostRock = Color3.fromRGB(122, 138, 160), frostRockDark = Color3.fromRGB(94, 108, 130), frostRockLight = Color3.fromRGB(152, 166, 184),
	ice = Color3.fromRGB(170, 222, 246), iceDeep = Color3.fromRGB(112, 182, 228), iceGlow = Color3.fromRGB(150, 232, 255),
	basalt = Color3.fromRGB(60, 52, 52), basaltLight = Color3.fromRGB(78, 66, 62), basaltDark = Color3.fromRGB(40, 34, 34), ash = Color3.fromRGB(92, 84, 80),
	lava = Color3.fromRGB(255, 112, 32), ember = Color3.fromRGB(255, 160, 70),
	grave = Color3.fromRGB(86, 92, 80), gravePath = Color3.fromRGB(120, 118, 128), cryptStone = Color3.fromRGB(98, 92, 110), cryptDark = Color3.fromRGB(64, 60, 74),
	soul = Color3.fromRGB(90, 255, 160),
	hub = Color3.fromRGB(150, 160, 178), hubLight = Color3.fromRGB(170, 180, 196), hubDark = Color3.fromRGB(98, 106, 124),
	sanct = Color3.fromRGB(76, 70, 90), sanctLight = Color3.fromRGB(90, 84, 106),
}
local function lava(top, zone)
	return { top = top, cap = K.lava, side = K.basaltDark, zone = zone or "lava", lava = true }
end
local NOCOL = { CanCollide = false, CanQuery = false, Studs = false, CastShadow = false }
local function nocol(extra)
	local t = table.clone(NOCOL)
	for k, v in extra or {} do
		t[k] = v
	end
	return t
end

-- Cheap pieces for the slopes and the back of the wings, where the pack's detailed trees (130 to 190 parts) would cost
-- too much: a pine of three stud tiers with snow on each (7 parts), a dead tree (4), a pair of rocks (2).
local function studPine(x, y, z, s, group)
	span(group, x - 0.6 * s, y, z - 0.6 * s, x + 0.6 * s, y + 3 * s, z + 0.6 * s, C.woodDark)
	local yy = y + 2.2 * s
	for i, t in { { 7, 2.6 }, { 5.2, 2.6 }, { 3.4, 2.6 } } do
		local w, h = t[1] * s, t[2] * s
		local yaw = math.rad((i % 2) * 45 + rng:NextNumber(-8, 8))
		block(group, CFrame.new(L(x, yy + h / 2, z)) * CFrame.Angles(0, yaw, 0), Vector3.new(w, h, w),
			shade(Color3.fromRGB(46, 104, 78), 0.9 + rng:NextNumber() * 0.15), { CanCollide = false })
		block(group, CFrame.new(L(x, yy + h + 0.2 * s, z)) * CFrame.Angles(0, yaw, 0), Vector3.new(w * 0.86, 0.4 * s, w * 0.86), K.snow, { CanCollide = false })
		yy += h * 0.78
	end
end
local function deadTree(x, y, z, s, group)
	local bark = Color3.fromRGB(70, 62, 66)
	span(group, x - 0.7 * s, y, z - 0.7 * s, x + 0.7 * s, y + 9 * s, z + 0.7 * s, bark)
	for i = 1, 3 do
		local len = rng:NextNumber(3, 5) * s
		block(group, CFrame.new(L(x, y + (5 + i * 1.3) * s, z)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), math.rad(55)) * CFrame.new(0, len / 2, 0),
			Vector3.new(0.6 * s, len, 0.6 * s), bark, { CanCollide = false })
	end
end
local function rocks(x, y, z, s, color, group)
	for _ = 1, 2 do
		local w = rng:NextNumber(3, 5) * s
		block(group, CFrame.new(L(x + rng:NextNumber(-1.5, 1.5) * s, y + w * 0.3, z + rng:NextNumber(-1.5, 1.5) * s))
			* CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3)),
			Vector3.new(w, w * 0.75, w * 0.9), shade(color, 0.9 + rng:NextNumber() * 0.2), { CanCollide = false })
	end
end

---------------------------------------------------------------- the ground: a grid of 8-stud tiles

-- The rectangle the map fills, and the crags in every tile no place takes: rock with snow on the higher tops, basalt
-- under ash beside the volcano, dark stone round the necropolis.
local RECT = { -424, -368, 424, 424 }
region(RECT[1], RECT[2], RECT[3], RECT[4], function(ix, iz, cx, cz)
	local n = math.clamp(math.noise(cx / 110, cz / 110, 0.37) + 0.5, 0, 1)
	local top = 30 + math.floor(18 * n) + rng:NextInteger(0, 3)
	local crater = math.sqrt(cx * cx + (cz + 212) ^ 2) -- round the sanctum the crags stay low, so its rim shows
	if crater < 130 then
		top = 26 + math.floor(math.max(0, crater - 90) / 40 * 12) + rng:NextInteger(0, 3)
	end
	-- the caps follow the same smooth noise as the heights, so snow lies in fields, not speckles
	local high = n > 0.45 and crater >= 130
	local cap, side
	if cx > 140 and cz <= 164 then
		cap, side = (high and K.ash or K.basaltLight), K.basaltDark
	elseif cx > 140 then
		cap, side = (high and K.snow or K.cryptStone), K.cryptDark
	else
		cap, side = (high and K.snow or K.frostRockLight), K.frostRock
	end
	setCell(ix, iz, land(top, cap, side, "mountain"))
end)

-- the expedition camp (0), its path north
region(-72, 296, 72, 408, function(ix, iz, cx)
	setCell(ix, iz, land(0, math.abs(cx) < 8 and K.snowPath or K.snow, K.frostRock, "camp"))
end)
-- the snowfield (0) and its road, from the camp's gate to the hub's stairs
region(-152, 176, 152, 296, function(ix, iz, cx)
	setCell(ix, iz, land(0, math.abs(cx) < 10 and K.snowPath or K.snow, K.frostRock, "snow"))
end)
region(-104, 152, 104, 176, function(ix, iz, cx)
	setCell(ix, iz, land(0, math.abs(cx) < 10 and K.snowPath or K.snow, K.frostRock, "snow"))
end)
-- the citadel hub (8): flagstones in a checker of two icy shades
region(-104, -72, 104, 152, function(ix, iz)
	setCell(ix, iz, land(8, (ix + iz) % 2 == 0 and K.hub or K.hubLight, K.hubDark, "hub"))
end)
-- the Frostbite Ravine west of the hub, and the lava trench east of it
region(-152, -72, -104, 152, function(ix, iz)
	setCell(ix, iz, B.chasm())
end)
region(104, -72, 152, 152, function(ix, iz)
	setCell(ix, iz, lava(-2, "trench"))
end)
-- the glacier wing (8): snow round a frozen lake (7.2) with three holes of open water
local function lakeAt(x, z)
	return inEllipse(x, z, -272, 4, 80, 64)
end
local function holeAt(x, z)
	return inCircle(x, z, -300, -22, 9) or inCircle(x, z, -236, 30, 7) or inCircle(x, z, -296, 40, 6)
end
region(-392, -144, -152, 152, function(ix, iz, cx, cz)
	if holeAt(cx, cz) then
		setCell(ix, iz, water("icewater", 2, 6.4))
	elseif lakeAt(cx, cz) then
		local c = land(7.2, shade(K.ice, rng:NextNumber() < 0.15 and 0.9 or 1), K.iceDeep, "ice")
		c.ice = true
		setCell(ix, iz, c)
	else
		setCell(ix, iz, land(8, K.snow, K.frostRock, "glacier"))
	end
end)
-- the Glacial Titan's throne (20)
region(-392, -336, -200, -200, function(ix, iz)
	setCell(ix, iz, land(20, K.snow, K.frostRock, "throne"))
end)
-- the caldera wing (8): basalt, the lava river (5) from the fall under the forge to the tunnel over the necropolis
local RIVER = { { 236, -146 }, { 232, -70 }, { 250, 0 }, { 232, 70 }, { 198, 118 }, { 182, 156 } }
local function riverDistance(x, z)
	local best = math.huge
	for i = 1, #RIVER - 1 do
		local a, b = Vector2.new(RIVER[i][1], RIVER[i][2]), Vector2.new(RIVER[i + 1][1], RIVER[i + 1][2])
		local ab = b - a
		local t = math.clamp((Vector2.new(x, z) - a):Dot(ab) / ab:Dot(ab), 0, 1)
		best = math.min(best, (Vector2.new(x, z) - (a + ab * t)).Magnitude)
	end
	return best
end
local POOLS = { { 380, -40, 11 }, { 380, 64, 11 } } -- small lava pools under the east falls
region(152, -144, 392, 152, function(ix, iz, cx, cz)
	local pool = false
	for _, p in POOLS do
		pool = pool or inCircle(cx, cz, p[1], p[2], p[3])
	end
	if riverDistance(cx, cz) <= 10 or pool then
		setCell(ix, iz, lava(5, "river"))
	else
		setCell(ix, iz, land(8, rng:NextNumber() < 0.5 and K.basalt or K.basaltLight, K.basaltDark, "caldera"))
	end
end)
-- the Pyroclastic Djinn's forge (20), its two lava pools (17)
local function forgePool(x, z)
	return inEllipse(x, z, 226, -262, 18, 32) or inEllipse(x, z, 366, -262, 18, 32)
end
region(200, -336, 392, -200, function(ix, iz, cx, cz)
	if forgePool(cx, cz) then
		setCell(ix, iz, lava(17, "forgepool"))
	else
		setCell(ix, iz, land(20, rng:NextNumber() < 0.5 and K.basalt or K.basaltLight, K.basaltDark, "forge"))
	end
end)
-- the necropolis (0): dead grass and frost, the lava basin under the fall (-1); the Frozen Crypt east of it (0)
region(152, 176, 344, 392, function(ix, iz, cx, cz)
	if cx > 168 and cx < 200 and cz < 192 then
		setCell(ix, iz, lava(-1, "basin"))
	else
		local frost = math.noise(cx / 40, cz / 40, 7.7) > 0.18
		setCell(ix, iz, land(0, frost and shade(K.snow, 0.92) or shade(K.grave, 0.94 + rng:NextNumber() * 0.1), K.cryptDark, "necro"))
	end
end)
region(344, 264, 408, 328, function(ix, iz)
	setCell(ix, iz, land(0, (ix + iz) % 2 == 0 and K.cryptStone or shade(K.cryptStone, 0.88), K.cryptDark, "crypt"))
end)
-- the sanctum (24): a disc of radius 84 round (0, -212), its ring of rune tiles, the landings at its stairs
region(-92, -300, 92, -124, function(ix, iz, cx, cz)
	local d = math.sqrt(cx * cx + (cz + 212) ^ 2)
	if d <= 84 then
		local rune = d >= 38 and d <= 48
		local cap = if rune then ((ix + iz) % 2 == 0 and Color3.fromRGB(64, 150, 110) or Color3.fromRGB(54, 128, 96))
			else ((ix + iz) % 2 == 0 and K.sanct or K.sanctLight)
		setCell(ix, iz, land(24, cap, K.cryptDark, "sanctum"))
	end
end)
region(-16, -128, 16, -120, function(ix, iz)
	setCell(ix, iz, land(24, K.sanctLight, K.cryptDark, "sanctum"))
end)
region(-16, -304, 16, -296, function(ix, iz)
	setCell(ix, iz, land(24, K.sanctLight, K.cryptDark, "sanctum"))
end)
-- the Reward Vault (28)
region(-32, -344, 32, -304, function(ix, iz)
	setCell(ix, iz, land(28, (ix + iz) % 2 == 0 and Color3.fromRGB(168, 150, 120) or Color3.fromRGB(184, 166, 132), K.cryptDark, "vault"))
end)

-- the glacier's trail from the ravine bridge round the lake to the ramp; the caldera's from the trench bridge over
-- the river to its ramp; the necropolis's flagstones from its gate to the crypt
trail({ { -156, 28 }, { -186, -10 }, { -214, -76 }, { -262, -116 }, { -296, -140 } }, 6, K.snowPath)
trail({ { 156, 28 }, { 200, 4 }, { 244, -20 }, { 276, -70 }, { 296, -140 } }, 6, K.basaltDark)
trail({ { 244, -20 }, { 300, 20 }, { 330, 90 } }, 5, K.basaltDark)
trail({ { 152, 232 }, { 172, 232 }, { 172, 264 }, { 236, 268 }, { 300, 268 }, { 330, 292 }, { 344, 292 } }, 4, K.gravePath)
-- snow drifts in the glacier wing, crags of basalt in the caldera
for _, o in { { -366, 120, 14, 7 }, { -380, -60, 12, 8 }, { -170, -120, 10, 6 }, { -330, -128, 9, 6 }, { -200, 132, 10, 5 } } do
	outcrop(o[1], o[2], o[3], o[4], K.snow, K.frostRock)
end
for _, o in { { 360, -120, 12, 9 }, { 372, 128, 12, 8 }, { 176, -110, 9, 7 }, { 320, 140, 8, 6 }, { 300, -10, 7, 6 } } do
	outcrop(o[1], o[2], o[3], o[4], K.basaltLight, K.basaltDark)
end

-- the hub's paving: a darker way from the stairs to the gate, and across from gate to gate
trail({ { 0, 150 }, { 0, -70 } }, 10, Color3.fromRGB(124, 132, 152))
trail({ { -100, 28 }, { 100, 28 } }, 8, Color3.fromRGB(124, 132, 152))
-- the trails paint over every tile they cross: the lava keeps its colour
for _, c in B.cells do
	if c.lava then
		c.cap = K.lava
	end
end
-- the ground's height under local (x, z), for the pieces scattered over the wings' drifts and crags
local function ground(x, z)
	local c = B.cellUnder(x, z)
	return c and c.top or 0
end

-- Passages: stairs and ramps stand here; their tiles stay empty.
local PASSAGES = {
	{ -312, -200, -280, -144 }, -- the ramp up to the Titan's throne
	{ 280, -200, 312, -144 }, -- the ramp up to the Djinn's forge
	{ -16, -120, 16, -72 }, -- the grand stairs to the sanctum
}
for _, r in PASSAGES do
	region(r[1], r[2], r[3], r[4], function(ix, iz)
		setCell(ix, iz, nil)
	end)
end

local function inRect(ix, iz)
	local cx, cz = ix * 8 + 4, iz * 8 + 4
	return cx > RECT[1] and cx < RECT[3] and cz > RECT[2] and cz < RECT[4]
end

-- Terraces: a crag within three tiles of open ground takes its height from how far it stands from it, 9, 18 and 27
-- studs over that ground (lower round the sanctum, so its rim shows), so a mountainside rises in steps instead of
-- standing as one sheer wall; the crags further in keep their peaks. Pines and boulders grow on the terraces.
local PASSAGE_TOP = { 20, 20, 24 } -- the ramps' and the grand stairs' tops, for the crags beside them
local RINGS = { default = { 9, 18, 27 }, sanctum = { 4, 10, 18 }, vault = { 6, 12, 20 } }
local function openTop(ix, iz)
	local c = cellAt(ix, iz)
	if c then
		if c.zone == "mountain" then
			return nil
		end
		return (c.chasm and 8 or c.top), c.zone
	end
	if not inRect(ix, iz) then
		return nil
	end
	local cx, cz = ix * 8 + 4, iz * 8 + 4
	for i, r in PASSAGES do
		if cx > r[1] and cx < r[3] and cz > r[2] and cz < r[4] then
			return PASSAGE_TOP[i], "passage"
		end
	end
	return nil
end
local terraces = {}
local ordered = {}
for _, c in B.cells do
	if c.zone == "mountain" then
		table.insert(ordered, c)
	end
end
table.sort(ordered, function(a, b)
	return a.ix < b.ix or (a.ix == b.ix and a.iz < b.iz)
end)
for _, c in ordered do
	local ring, floor, zone = math.huge, nil, nil
	for dx = -3, 3 do
		for dz = -3, 3 do
			local d = math.max(math.abs(dx), math.abs(dz))
			if d >= 1 and d <= ring then
				local t, z = openTop(c.ix + dx, c.iz + dz)
				if t and (d < ring or t > floor) then
					ring, floor, zone = d, t, z
				end
			end
		end
	end
	if ring <= 3 then
		local steps = RINGS[zone] or RINGS.default
		c.top = math.max(floor, 0) + steps[ring] + rng:NextInteger(0, 3)
		c.ring = ring
		if ring >= 2 then
			table.insert(terraces, c)
		end
	end
end

-- The crags deep inside the mountain, out of reach and seen only from afar, stand as blocks of 4 by 4 tiles: two
-- parts each instead of sixteen tiles and their bodies.
local merged, crags = {}, {}
do
	local chunks = {}
	for _, c in ordered do
		if not c.ring then
			local k = (c.ix // 4) .. "," .. (c.iz // 4)
			chunks[k] = chunks[k] or { cx = c.ix // 4, cz = c.iz // 4, cells = {} }
			table.insert(chunks[k].cells, c)
		end
	end
	local full = {}
	for _, ch in chunks do
		if #ch.cells == 16 then
			table.insert(full, ch)
		end
	end
	table.sort(full, function(a, b)
		return a.cx < b.cx or (a.cx == b.cx and a.cz < b.cz)
	end)
	for _, ch in full do
		local sum = 0
		for _, c in ch.cells do
			sum += c.top
			merged[c.ix .. "," .. c.iz] = true
			setCell(c.ix, c.iz, nil)
		end
		table.insert(crags, { x0 = ch.cx * 32, z0 = ch.cz * 32, top = math.floor(sum / 16), cap = ch.cells[6].cap, side = ch.cells[6].side })
	end
end

local OWN_WALLS = { hub = true, sanctum = true, vault = true, crypt = true, chasm = true, mountain = true }
local COLUMN = { default = { 10, 16, K.frostRock, K.snow } }
local cracks = 0
local tiles, bodies, columnCount = B.buildGround({ ownWalls = OWN_WALLS, columns = COLUMN, passages = PASSAGES,
	deep = { mountain = 30 },
	onCell = function(c, cap)
		if c.zone == "mountain" then
			-- an invisible wall over a crag beside open ground, as over a rock column
			for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
				local n = cellAt(c.ix + d[1], c.iz + d[2])
				if (n and n.zone ~= "mountain") or (not n and inRect(c.ix + d[1], c.iz + d[2]) and not merged[(c.ix + d[1]) .. "," .. (c.iz + d[2])]) then
					bound(c.ix * 8, c.top, c.iz * 8, c.ix * 8 + 8, c.top + 40, c.iz * 8 + 8)
					break
				end
			end
		elseif c.lava then
			cap.Material = Enum.Material.Neon
			cap.MaterialVariant = ""
		elseif c.ice then
			-- ice that looks like ice and holds a wizard's feet like stone
			cap.Material = Enum.Material.Ice
			cap.MaterialVariant = ""
			cap.CustomPhysicalProperties = PhysicalProperties.new(0.92, 0.5, 0.05, 1, 1)
		elseif c.zone == "caldera" and rng:NextNumber() < 0.1 then
			-- a glowing crack across a basalt tile
			local x, z = c.ix * 8 + 4, c.iz * 8 + 4
			block("Caldera", CFrame.new(L(x, c.top + 0.03, z)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), 0),
				Vector3.new(0.35, 0.08, rng:NextNumber(4, 7)), K.lava, nocol({ Material = Enum.Material.Neon }))
			cracks += 1
		end
	end })

for _, k in crags do
	span("Cliffs", k.x0, k.top - 34, k.z0, k.x0 + 32, k.top - 1.2, k.z0 + 32, shade(k.side, 0.9 + rng:NextNumber() * 0.15))
	span("Cliffs", k.x0, k.top - 1.2, k.z0, k.x0 + 32, k.top, k.z0 + 32, shade(k.cap, 0.92 + rng:NextNumber() * 0.12))
end

---------------------------------------------------------------- stairs, ramps and bridges

-- the hub's stairs from the snowfield: 0 at z 176 up to 8 at z 152, balustrades and lamps
stairs(-16, 16, 176, 152, 0, 8, 12, K.hub)
for _, side in { -1, 1 } do
	span("Walls", side * 16 - 1.5, -6, 152, side * 16 + 1.5, 4, 178, K.hubDark)
	for i = 0, 3 do
		local z = 176 - i * 8
		local y = (176 - z) / 24 * 8
		span("Walls", side * 16 - 1.5, y, z - 1.5, side * 16 + 1.5, y + 4.5, z + 1.5, K.hub)
	end
	bound(side * 16 - 1.5, 4, 152, side * 16 + 1.5, 40, 178)
end
-- the grand stairs: 8 at z -72 up to 24 at z -120, between the crags
stairs(-16, 16, -72, -120, 8, 24, 16, K.sanctLight)
-- the vault's steps: 24 at z -294 up to 28 at z -306
stairs(-12, 12, -294, -306, 24, 28, 4, K.sanctLight)
-- the ramps up to the throne and the forge
ramp(-296, -142, -296, -202, 8, 20, 32, K.snowPath)
ramp(296, -142, 296, -202, 8, 20, 32, K.basaltLight)

-- the ravine bridge west of the hub: a stone deck over the chasm, icicles under it
span("Floors", -160, 6, 20, -98, 8, 36, K.hub)
for _, side in { 20, 36 } do
	span("Walls", -160, 8, side - 1.2, -102, 10.5, side + 1.2, K.hubDark)
	bound(-160, 10.5, side - 1.2, -102, 50, side + 1.2)
end
for x = -150, -108, 7 do
	for _, z in { 22, 28, 34 } do
		local h = rng:NextNumber(2.5, 6)
		block("Bridges", CFrame.new(L(x + rng:NextNumber(-2, 2), 6 - h / 2, z)) * CFrame.Angles(0, math.rad(45), 0), Vector3.new(0.9, h, 0.9),
			K.iceGlow, nocol({ Material = Enum.Material.Glass, Transparency = 0.2 }))
	end
end
-- the ravine's depths: a floor of dark ice far below, spires of ice glowing up
span("Ravine", -152, -46, -72, -104, -42, 152, Color3.fromRGB(34, 44, 62))
for z = -60, 140, 40 do
	local piece = pack("Ice Crystal Cluster", -128 + rng:NextNumber(-10, 10), -42, z, { scale = 2.4, recolor = "crystal", tone = "cyan", noCollide = true }, "Ravine")
	lightUp(piece, C.crystal, 30, 1, 3)
end
-- the trench bridge east of the hub: a basalt deck on two arches over the lava
span("Floors", 98, 6, 20, 160, 8, 36, K.hubDark)
for _, side in { 20, 36 } do
	span("Walls", 102, 8, side - 1.2, 160, 10.5, side + 1.2, K.basaltDark)
	bound(102, 10.5, side - 1.2, 160, 50, side + 1.2)
end
for _, x in { 116, 140 } do
	span("Bridges", x - 4, -3, 21, x + 4, 6, 35, K.basaltDark)
end
-- the caldera's two bridges over the river
local function riverBridge(x, z)
	span("Floors", x - 26, 6.4, z - 6, x + 26, 8.25, z + 6, K.basaltDark)
	for _, side in { -1, 1 } do
		span("Walls", x - 26, 8.25, z + side * 6 - 1, x + 26, 10.5, z + side * 6 + 1, K.basalt)
		bound(x - 26, 10.5, z + side * 6 - 1, x + 26, 50, z + side * 6 + 1)
	end
	span("Bridges", x - 5, 2, z - 5.5, x + 5, 6.4, z + 5.5, K.basaltDark)
end
riverBridge(244, -20)
riverBridge(233, 60)

---------------------------------------------------------------- walls

-- the hub: walls on its rectangle, 4 thick inside its edge; gaps for the stairs (south), the ravine bridge (west), the
-- trench bridge (east) and the Soulreaver's Gate (north)
local HY = 8
wall(-102, 150, -16, 150, HY, 12, 4, K.hubDark)
wall(16, 150, 102, 150, HY, 12, 4, K.hubDark)
wall(-102, -70, -102, 16, HY, 12, 4, K.hubDark)
wall(-102, 40, -102, 150, HY, 12, 4, K.hubDark)
wall(102, -70, 102, 16, HY, 12, 4, K.hubDark)
wall(102, 40, 102, 150, HY, 12, 4, K.hubDark)
wall(-102, -70, -16, -70, HY, 14, 4, K.hubDark)
wall(16, -70, 102, -70, HY, 14, 4, K.hubDark)
for _, p in { { -20, 150 }, { 20, 150 }, { -102, 12 }, { -102, 44 }, { 102, 12 }, { 102, 44 } } do
	pillar(p[1], HY, p[2], 7, 17, K.hubDark)
end
for _, x in { -102, 102 } do -- the side gates' lintels
	span("Walls", x - 2.5, HY + 15, 10, x + 2.5, HY + 18, 46, K.hub)
end
-- low walls on the wings' edges over the ravine and the trench, open at the bridges
wall(-154, -72, -154, 18, 8, 5, 3, K.frostRock)
wall(-154, 38, -154, 152, 8, 5, 3, K.frostRock)
wall(154, -72, 154, 18, 8, 5, 3, K.basaltDark)
wall(154, 38, 154, 152, 8, 5, 3, K.basaltDark)
-- the necropolis's wall on the snowfield, its gate at z 224..240
wall(152, 176, 152, 222, 0, 8, 3, K.cryptStone)
wall(152, 242, 152, 296, 0, 8, 3, K.cryptStone)
-- the Frozen Crypt: walls round it, its door west at z 280..304
local CRY = 0
wall(346, 264, 346, 280, CRY, 16, 4, K.cryptDark)
wall(346, 304, 346, 328, CRY, 16, 4, K.cryptDark)
wall(346, 266, 406, 266, CRY, 16, 4, K.cryptDark)
wall(346, 326, 406, 326, CRY, 16, 4, K.cryptDark)
wall(406, 266, 406, 326, CRY, 16, 4, K.cryptDark)
pillar(346, CRY, 278, 7, 20, K.cryptDark)
pillar(346, CRY, 306, 7, 20, K.cryptDark)
span("Walls", 343.5, CRY + 16, 274, 348.5, CRY + 20, 310, K.cryptStone)
-- the vault: a gilded room with the barrier in its south side
wall(-30, -306, -12, -306, 28, 12, 4, K.cryptDark)
wall(12, -306, 30, -306, 28, 12, 4, K.cryptDark)
wall(-30, -342, 30, -342, 28, 14, 4, K.cryptDark)
wall(-30, -342, -30, -306, 28, 14, 4, K.cryptDark)
wall(30, -342, 30, -306, 28, 14, 4, K.cryptDark)
for _, p in { { -30, -306 }, { 30, -306 }, { -30, -342 }, { 30, -342 }, { -13, -306 }, { 13, -306 } } do
	pillar(p[1], 28, p[2], 6, 16, Color3.fromRGB(150, 126, 90))
end

---------------------------------------------------------------- the sanctum's rim

local SY = 24
for a = 0, 359, 5 do
	local mid = math.rad(a + 2.5)
	local x, z = math.cos(mid) * 86.5, -212 + math.sin(mid) * 86.5
	if (z > -140 and math.abs(x) < 18) or (z < -280 and math.abs(x) < 15) then
		continue
	end
	local cf = CFrame.lookAt(L(x, SY, z), L(0, SY, -212))
	local h = 8 + (a % 15 == 0 and 2 or 0)
	block("Walls", cf * CFrame.new(0, h / 2 - 1, 0), Vector3.new(7.6, h + 2, 5), shade(K.cryptStone, 0.88 + rng:NextNumber() * 0.15))
	block("Walls", cf * CFrame.new(0, 0.6, 0), Vector3.new(7.7, 1.6, 5.6), K.cryptDark)
	block("Walls", cf * CFrame.new(0, h + 0.8, 0.6), Vector3.new(3, 1.6, 2.6), K.sanctLight)
	block("Bounds", cf * CFrame.new(0, h + 25, 0), Vector3.new(7.7, 50, 5), Color3.new(1, 1, 1),
		{ Transparency = 1, CanQuery = false, CanTouch = false, Studs = false, CastShadow = false })
end
-- eight pillars crowned with soulfire
local function soulfire(x, y, z, size)
	local flame = block("Sanctum", CFrame.new(L(x, y, z)), Vector3.new(size, size, size), K.soul,
		{ Material = Enum.Material.Neon, Transparency = 0.15, CanCollide = false, Shape = Enum.PartType.Ball })
	light(flame, K.soul, 22, 1.4)
	motes(flame, K.soul, 6, 0.5, 3)
	return flame
end
for i = 0, 7 do
	local a = math.rad(22.5 + i * 45)
	local x, z = math.cos(a) * 88, -212 + math.sin(a) * 88
	pillar(x, SY, z, 8, 14, K.cryptDark)
	span("Sanctum", x - 3, SY + 15.4, z - 3, x + 3, SY + 16.4, z + 3, K.cryptStone)
	soulfire(x, SY + 18, z, 3)
end
for _, side in { -1, 1 } do -- the stairs' sides where they pass the rim
	pillar(side * 20, SY, -128, 8, 16, K.cryptDark)
	soulfire(side * 20, SY + 19, -128, 2.6)
	pillar(side * 17, SY, -294, 7, 15, K.cryptDark)
end

---------------------------------------------------------------- the expedition camp

local function palisade(ax, az, bx, bz)
	local a, b = Vector3.new(ax, 0, az), Vector3.new(bx, 0, bz)
	local length = (b - a).Magnitude
	local dir = (b - a).Unit
	local n = math.floor(length / 1.7)
	for i = 0, n do
		local p = a + dir * (i * length / n)
		local h = 8.5 + rng:NextNumber() * 1.5
		local post = span("Camp", p.X - 0.8, -1, p.Z - 0.8, p.X + 0.8, h, p.Z + 0.8, shade(C.woodDark, 0.85 + rng:NextNumber() * 0.25))
		post.CFrame *= CFrame.Angles(0, math.rad(rng:NextNumber(-8, 8)), 0)
		block("Camp", CFrame.new(L(p.X, h + 0.35, p.Z)), Vector3.new(1.7, 0.7, 1.7), K.snow, { CanCollide = false }) -- snow on its top
	end
	local frame = CFrame.lookAt(L(ax, 0, az), L(bx, 0, bz))
	for _, y in { 2.2, 6.2 } do
		block("Camp", frame * CFrame.new(0, y, -length / 2), Vector3.new(0.8, 0.8, length), C.woodDark)
	end
	block("Bounds", frame * CFrame.new(0, 25, -length / 2), Vector3.new(1.8, 50, length), Color3.new(1, 1, 1),
		{ Transparency = 1, CanQuery = false, CanTouch = false, Studs = false, CastShadow = false })
end
palisade(-71, 298, -11, 298)
palisade(11, 298, 71, 298)
for _, side in { -1, 1 } do -- the gate's posts and its lanterns
	span("Camp", side * 11 - 1.4, -1, 296.6, side * 11 + 1.4, 14, 299.4, C.woodDark)
	block("Camp", CFrame.new(L(side * 11, 14.4, 298)), Vector3.new(3.2, 0.8, 3.2), K.snow, { CanCollide = false })
	local lamp = pack("Stone Lantern", side * 16, 0, 292, { yaw = 0 }, "Camp")
	lightUp(lamp, Color3.fromRGB(255, 196, 120), 18, 1.1)
end
span("Camp", -12, 12, 297, 12, 13.6, 299, C.woodDark)
span("Camp", -7, 9.6, 297.6, 7, 12, 298, Color3.fromRGB(60, 150, 110), { Studs = false }) -- a green banner
-- the arrival pad: a ring of frost light on a stone disc
disc("Camp", 0, 0, 392, 6, 0.4, K.hub)
disc("Camp", 0, 0.4, 392, 4.6, 0.2, K.iceGlow, { Material = Enum.Material.Neon, Transparency = 0.15 })
local padLight = disc("Camp", 0, 0.45, 392, 3.4, 0.25, Color3.fromRGB(40, 70, 110), {})
light(padLight, Color3.fromRGB(140, 220, 255), 14, 1)
motes(padLight, Color3.fromRGB(180, 235, 255), 5, 0.4, 2)
-- tents, the potion table, a stall of supplies, the campfire, crates, barrels and lanterns
pack("Camp Tent", -40, 0, 352, { yaw = 90, scale = 1.35 }, "Camp")
pack("Camp Tent", 40, 0, 330, { yaw = -90, scale = 1.35 }, "Camp")
pack("Camp Tent", -42, 0, 318, { yaw = 90, scale = 1.2 }, "Camp")
pack("Potion Stand", 38, 0, 366, { yaw = -90 }, "Camp")
pack("Market Stall", -38, 0, 386, { yaw = 90 }, "Camp")
do -- the campfire
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		span("Camp", -18 + math.cos(a) * 3 - 0.7, 0, 372 + math.sin(a) * 3 - 0.7, -18 + math.cos(a) * 3 + 0.7, 1, 372 + math.sin(a) * 3 + 0.7, C.stoneDark)
	end
	for _, yaw in { 30, -40 } do
		block("Camp", CFrame.new(L(-18, 0.5, 372)) * CFrame.Angles(0, math.rad(yaw), 0), Vector3.new(0.8, 0.8, 4.4), C.woodDark)
	end
	local flame = block("Camp", CFrame.new(L(-18, 1.6, 372)), Vector3.new(1.6, 2.2, 1.6), Color3.fromRGB(255, 150, 60),
		{ Material = Enum.Material.Neon, Transparency = 0.2, CanCollide = false })
	light(flame, Color3.fromRGB(255, 160, 80), 22, 1.5)
	local fire = Instance.new("Fire")
	fire.Size, fire.Heat = 3, 6
	fire.Parent = flame
end
for _, c in { { -46, 336 }, { -49, 338 }, { 46, 346 }, { 30, 398 }, { -28, 400 }, { 50, 312 } } do
	local s = rng:NextNumber(2, 2.8)
	block("Camp", CFrame.new(L(c[1], s / 2, c[2])) * CFrame.Angles(0, math.rad(rng:NextNumber(0, 90)), 0), Vector3.new(s, s, s), C.wood)
	block("Camp", CFrame.new(L(c[1], s + 0.15, c[2])), Vector3.new(s * 0.9, 0.3, s * 0.9), K.snow, { CanCollide = false })
end
for _, z in { 380, 344, 312 } do
	for _, side in { -1, 1 } do
		local lamp = pack("Lantern Post", side * 11, 0, z, { yaw = side > 0 and 90 or -90, scale = 1.3 }, "Camp")
		lightUp(lamp, Color3.fromRGB(255, 200, 130), 16, 1)
	end
end
for i = 1, 12 do -- pines round the camp's edge
	local a = i / 12 * math.pi * 2
	local x, z = math.cos(a) * 62, 352 + math.sin(a) * 48
	if z > 304 and math.abs(x) > 24 then
		if i % 2 == 0 then
			pack("Snowy Pine", x, 0, z, { scale = rng:NextNumber(1.1, 1.4) }, "Camp")
		else
			studPine(x, 0, z, rng:NextNumber(1.2, 1.5), "Camp")
		end
	end
end

---------------------------------------------------------------- the snowfield and its road

for z = 284, 180, -26 do
	for _, side in { -1, 1 } do
		if (z // 26) % 2 == (side > 0 and 0 or 1) then
			local lamp = pack("Stone Lantern", side * 15, 0, z, { yaw = 0 }, "Snowfield")
			lightUp(lamp, Color3.fromRGB(255, 196, 120), 18, 1)
		end
	end
end
local function clearOfRoad(x, z)
	return math.abs(x) > 18 and not (x > 110 and math.abs(z - 232) < 18) and not (z < 182 and math.abs(x) < 40)
end
for i = 1, 26 do
	local x, z
	repeat
		x, z = rng:NextNumber(-146, 146), rng:NextNumber(182, 292)
	until clearOfRoad(x, z)
	if i % 4 == 0 then
		pack("Snow Boulder", x, 0, z, { scale = rng:NextNumber(1, 1.45) }, "Snowfield")
	elseif i % 4 == 1 then
		pack("Frosted Tall Pine", x, 0, z, { scale = rng:NextNumber(1, 1.45) }, "Snowfield")
	else
		studPine(x, 0, z, rng:NextNumber(1.1, 1.6), "Snowfield")
	end
end
for i = 1, 8 do
	local x, z
	repeat
		x, z = rng:NextNumber(-146, 146), rng:NextNumber(182, 292)
	until clearOfRoad(x, z)
	if i % 2 == 0 then
		local piece = pack("Ice Crystal Cluster", x, 0, z, { recolor = "crystal", tone = "cyan", scale = rng:NextNumber(1, 1.5), noCollide = true }, "Snowfield")
		lightUp(piece, C.crystal, 12, 0.7, 3)
	else
		pack("Snowdrop Patch", x, 0, z, { noCollide = true, scale = rng:NextNumber(1, 1.3) }, "Snowfield")
	end
end
do -- a signpost at the fork to the necropolis
	span("Snowfield", 21, 0, 231, 22.2, 8, 232.2, C.woodDark)
	block("Snowfield", CFrame.new(L(25, 6.6, 231.6)) * CFrame.Angles(0, 0, math.rad(-4)), Vector3.new(6, 1.4, 0.4), C.wood)
	block("Snowfield", CFrame.new(L(18, 5, 231.6)) * CFrame.Angles(0, 0, math.rad(5)), Vector3.new(5, 1.2, 0.4), C.wood)
end

---------------------------------------------------------------- the citadel hub

-- the Soulreaver's Gate: the pack's haunted zone gate, the arch over the grand stairs (BossGate.GateArch)
local bossGate = Instance.new("Folder")
bossGate.Name = "BossGate"
bossGate.Parent = root
local arch = pack("Haunted Zone Gate", 0, HY, -70, { yaw = 0, scale = 1.3, recolor = "crypt" }, bossGate)
arch.Name = "GateArch"
lightUp(arch, K.soul, 18, 0.9, 6)
local barrier = barrierTemplate:Clone()
barrier.Name = "Barrier" -- MissionService opens and seals BossGate.Barrier
barrier:ScaleTo(1.25)
do
	local cf, size = barrier:GetBoundingBox()
	barrier:TranslateBy(L(0, HY, -70) - Vector3.new(cf.Position.X, cf.Position.Y - size.Y / 2, cf.Position.Z))
end
barrier.Parent = bossGate
local prompt = barrier:FindFirstChildWhichIsA("ProximityPrompt", true)
if prompt then
	prompt.ObjectText = "Soulreaver's Gate (0 / 3 Keys)"
end
-- the arena: from just past the gate, the stairs included, to the sanctum's far rim
bossGate:SetAttribute("ArenaMin", L(-92, 0, -300))
bossGate:SetAttribute("ArenaMax", L(92, 120, -76))
-- the four towers of the citadel in its corners
for _, t in { { -86, -56, 0 }, { 86, -56, 0 }, { -86, 134, 180 }, { 86, 134, 180 } } do
	local tower = pack("Ice Castle Tower", t[1], HY, t[2], { yaw = t[3], scale = 1.1 }, "Hub")
	lightUp(tower, K.iceGlow, 16, 0.8, 4)
end
-- braziers: soulfire by the gate, fire by the stairs and the side gates
local function brazier(x, y, z, color, group)
	span(group, x - 1.2, y, z - 1.2, x + 1.2, y + 3.5, z + 1.2, K.hubDark)
	span(group, x - 2, y + 3.5, z - 2, x + 2, y + 4.4, z + 2, K.hub)
	local flame = block(group, CFrame.new(L(x, y + 5.3, z)), Vector3.new(2.2, 2, 2.2), color,
		{ Material = Enum.Material.Neon, Transparency = 0.15, CanCollide = false, Shape = Enum.PartType.Ball })
	light(flame, color, 20, 1.3)
	motes(flame, color, 6, 0.5, 3)
end
local FIRE = Color3.fromRGB(255, 170, 80)
brazier(-24, HY, -58, K.soul, "Hub")
brazier(24, HY, -58, K.soul, "Hub")
brazier(-24, HY, 138, FIRE, "Hub")
brazier(24, HY, 138, FIRE, "Hub")
brazier(-92, HY, 6, K.iceGlow, "Hub")
brazier(-92, HY, 50, K.iceGlow, "Hub")
brazier(92, HY, 6, FIRE, "Hub")
brazier(92, HY, 50, FIRE, "Hub")
-- the colonnade along the way from the stairs to the gate: icy pillars, some broken
for _, z in { 120, 96, 72, -8, -32 } do
	for _, side in { -1, 1 } do
		local broken = rng:NextNumber() < 0.3
		local h = broken and rng:NextNumber(5, 9) or 14
		pillar(side * 28, HY, z, 4.5, h, K.hubLight)
		if broken then
			for _ = 1, 3 do
				local rx, rz = side * 28 + rng:NextNumber(-5, 5), z + rng:NextNumber(-5, 5)
				local size = rng:NextNumber(1.2, 2.6)
				block("Hub", CFrame.new(L(rx, HY + size / 2, rz)) * CFrame.Angles(rng:NextNumber(0, 0.5), rng:NextNumber(0, 6), rng:NextNumber(0, 0.5)),
					Vector3.new(size, size * 0.7, size * 1.2), K.hubLight, { CanCollide = false })
			end
		else
			block("Hub", CFrame.new(L(side * 28, HY + 14.8, z)), Vector3.new(5.4, 0.8, 5.4), K.snow, { CanCollide = false })
		end
	end
end
do -- the frozen fountain: a round basin of ice, a great crystal rising from it
	local fx, fz = 0, 28
	disc("Hub", fx, HY, fz, 14, 2.4, K.hubDark)
	disc("Hub", fx, HY + 2.4, fz, 14.4, 0.6, K.hubLight)
	disc("Hub", fx, HY + 2.2, fz, 12.6, 0.5, K.ice, { Material = Enum.Material.Ice })
	disc("Hub", fx, HY + 2.4, fz, 3, 3, K.hub)
	local core = pack("Mega Crystal", fx, HY + 5.4, fz, { scale = 0.55, recolor = "crystal", tone = "cyan", noCollide = true }, "Hub")
	lightUp(core, C.crystal, 26, 1.1, 5)
end
for _, c in { { -60, 110 }, { 64, 76 }, { -70, -20 }, { 58, -36 } } do
	pack(rng:NextNumber() < 0.5 and "Broken Pillar Ruins" or "Fallen Ruin Column", c[1], HY, c[2], { scale = 0.9 }, "Hub")
end
for _, c in { { -92, 140 }, { 92, -62 }, { -92, -62 }, { 92, 140 }, { -60, 60 }, { 60, 10 } } do -- drifts of snow
	local s = rng:NextNumber(3, 6)
	block("Hub", CFrame.new(L(c[1], HY + s * 0.2, c[2])) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), Vector3.new(s * 2, s * 0.5, s * 1.5), K.snow, { CanCollide = false })
end
for _, z in { 132, 100, 68, -12, -44 } do -- lanterns along the way to the gate
	for _, side in { -1, 1 } do
		local lamp = pack("Stone Lantern", side * 14, HY, z, { yaw = 0 }, "Hub")
		lightUp(lamp, Color3.fromRGB(255, 200, 130), 16, 1)
	end
end
for _, x in { -60, 60 } do -- banners on the north wall
	span("Hub", x - 3, HY + 6, -67.6, x + 3, HY + 13, -67, Color3.fromRGB(46, 120, 90), { Studs = false })
	span("Hub", x - 3.3, HY + 13, -67.8, x + 3.3, HY + 13.7, -66.8, C.gold, { Studs = false })
end

---------------------------------------------------------------- the mountainsides

-- pines on the snowy terraces, boulders of basalt on the volcano's, dead oaks round the necropolis
local grown = 0
for _, c in terraces do
	if rng:NextNumber() < 0.1 then
		local x, z = c.ix * 8 + 4 + rng:NextNumber(-1.5, 1.5), c.iz * 8 + 4 + rng:NextNumber(-1.5, 1.5)
		if x > 140 and z <= 164 then
			rocks(x, c.top, z, rng:NextNumber(0.8, 1.3), K.basaltLight, "Mountains")
		elseif x > 140 then
			deadTree(x, c.top, z, rng:NextNumber(0.9, 1.3), "Mountains")
		elseif rng:NextNumber() < 0.2 then
			rocks(x, c.top, z, rng:NextNumber(0.8, 1.3), K.frostRockLight, "Mountains")
		else
			studPine(x, c.top, z, rng:NextNumber(0.9, 1.4), "Mountains")
		end
		grown += 1
	end
end

---------------------------------------------------------------- the checkpoints

local checkpoints = Instance.new("Folder")
checkpoints.Name = "Checkpoints"
checkpoints.Parent = root
local function checkpoint(name, label, x, y, z, yaw)
	local pad = Instance.new("Model")
	pad.Name = name
	local base = disc(pad, x, y, z, 6, 0.5, K.hubDark)
	local glowDisc = disc(pad, x, y + 0.5, z, 4.6, 0.25, Color3.fromRGB(90, 200, 255), { Material = Enum.Material.Neon, Transparency = 0.6, Name = "Glow" })
	light(glowDisc, Color3.fromRGB(110, 210, 255), 16, 1.2).Enabled = false
	motes(glowDisc, Color3.fromRGB(140, 220, 255), 6, 0.45, 2.5).Enabled = false
	pad.PrimaryPart = base
	pad:SetAttribute("Label", label)
	pad.Parent = checkpoints
	pad.WorldPivot = CFrame.new(L(x, y + 0.5, z)) * CFrame.Angles(0, math.rad(yaw), 0)
end
checkpoint("HubCheckpoint", "Citadel Hub", 56, HY, 100, 180)
checkpoint("GlacierCheckpoint", "Glacier Pass", -264, 8, -122, 0)
checkpoint("CalderaCheckpoint", "Caldera Pass", 264, 8, -122, 0)

---------------------------------------------------------------- the glacier wing and the Titan's throne

-- freezes a pack piece's water and glow to ice
local function freeze(m)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			local h, s = p.Color:ToHSV()
			if p.Material == Enum.Material.Neon or (s > 0.25 and h > 0.45 and h < 0.72) then
				p.Material = Enum.Material.Glass
				p.Color = K.iceDeep
				p.Transparency = math.max(p.Transparency, 0.15)
			end
		end
	end
end
local function onLake(x, z, pad)
	return inEllipse(x, z, -272, 4, 80 + pad, 64 + pad)
end
for _, t in { { -180, 120 }, { -214, 140 }, { -360, 132 }, { -384, 92 }, { -384, -10 }, { -378, -112 }, { -200, -124 },
	{ -168, -88 }, { -330, 140 }, { -252, 140 }, { -176, 60 }, { -380, 30 } } do
	if t[1] > -260 then -- the detailed pines by the trail, cheap ones further off
		pack("Frosted Tall Pine", t[1], ground(t[1], t[2]), t[2], { scale = rng:NextNumber(1.1, 1.5) }, "Glacier")
	else
		studPine(t[1], ground(t[1], t[2]), t[2], rng:NextNumber(1.3, 1.7), "Glacier")
	end
end
for _, t in { { -200, 100 }, { -350, 110 }, { -368, -62 }, { -232, -132 }, { -342, -132 }, { -162, 92 }, { -290, 132 } } do
	if t[1] > -260 then
		pack("Snowy Pine", t[1], ground(t[1], t[2]), t[2], { scale = rng:NextNumber(1.1, 1.4) }, "Glacier")
	else
		studPine(t[1], ground(t[1], t[2]), t[2], rng:NextNumber(1.2, 1.5), "Glacier")
	end
end
for _, t in { { -192, 74 }, { -310, 118 }, { -372, 50 }, { -244, -104 }, { -352, -100 }, { -172, -30 } } do
	pack("Snow Boulder", t[1], ground(t[1], t[2]), t[2], { scale = rng:NextNumber(1.1, 1.6) }, "Glacier")
end
for _, t in { { -250, -20 }, { -306, 18 }, { -226, 44 }, { -324, -34 }, { -270, 40 } } do -- crystals standing in the ice
	local piece = pack("Ice Crystal Cluster", t[1], 7.2, t[2], { recolor = "crystal", tone = "cyan", scale = rng:NextNumber(1.3, 2), noCollide = true }, "Glacier")
	lightUp(piece, C.crystal, 14, 0.8, 3)
end
for _, t in { { -392, 40, 90 }, { -214, -136, 0 } } do
	local mega = pack("Mega Crystal", t[1], 8, t[2], { recolor = "crystal", tone = "cyan", scale = 0.9, yaw = t[3] }, "Glacier")
	lightUp(mega, C.crystal, 28, 1, 6)
end
for _, z in { -40, 80 } do -- frozen waterfalls on the west cliff
	local fall = pack("Snow Waterfall Cliff 16", -388, 8, z, { yaw = 90 }, "Glacier")
	freeze(fall)
end
pack("Snow Rock Arch", -178, 8, 28, { yaw = 90 }, "Glacier")
do -- an abandoned camp by the lake: a tent, a cold fire, crates
	pack("Camp Tent", -352, 8, 108, { yaw = 160, scale = 1.25 }, "Glacier")
	for i = 0, 6 do
		local a = i / 7 * math.pi * 2
		span("Glacier", -336 + math.cos(a) * 2.6 - 0.6, 8, 88 + math.sin(a) * 2.6 - 0.6, -336 + math.cos(a) * 2.6 + 0.6, 8.9, 88 + math.sin(a) * 2.6 + 0.6, C.stoneDark)
	end
	block("Glacier", CFrame.new(L(-330, 9.2, 96)) * CFrame.Angles(0, 0.4, 0), Vector3.new(2.4, 2.4, 2.4), C.wood)
	block("Glacier", CFrame.new(L(-330, 10.55, 96)) * CFrame.Angles(0, 0.4, 0), Vector3.new(2.2, 0.3, 2.2), K.snow, { CanCollide = false })
end
-- the throne: the dais, the seat of ice, its towers and crystals
local TY = 20
disc("Throne", -296, TY, -262, 30, 0.8, K.ice, { Material = Enum.Material.Ice, CustomPhysicalProperties = PhysicalProperties.new(0.92, 0.5, 0.05, 1, 1) })
local ring = disc("Throne", -296, TY + 0.8, -262, 27, 0.12, K.iceGlow, { Material = Enum.Material.Neon, Transparency = 0.35, CanCollide = false })
disc("Throne", -296, TY + 0.82, -262, 25.6, 0.12, K.ice, { CanCollide = false, Material = Enum.Material.Ice })
light(ring, K.iceGlow, 34, 1)
do
	local GLASS = { Material = Enum.Material.Glass, Transparency = 0.12 }
	span("Throne", -306, TY, -326, -286, TY + 3, -312, K.iceDeep, GLASS)
	span("Throne", -306, TY + 3, -326, -286, TY + 24, -322, K.iceDeep, GLASS)
	span("Throne", -308, TY + 3, -324, -304, TY + 9, -312, K.ice, GLASS)
	span("Throne", -288, TY + 3, -324, -284, TY + 9, -312, K.ice, GLASS)
	local crown = pack("Ice Crystal Cluster", -296, TY + 24, -324, { recolor = "crystal", tone = "cyan", scale = 2.2, noCollide = true }, "Throne")
	lightUp(crown, C.crystal, 26, 1.2, 2)
end
for _, t in { { -360, -312 }, { -232, -312 } } do
	local tower = pack("Ice Castle Tower", t[1], TY, t[2], { yaw = 180, scale = 1.15 }, "Throne")
	lightUp(tower, K.iceGlow, 18, 0.9, 4)
end
for _, t in { { -378, -258 }, { -214, -258 } } do
	local mega = pack("Mega Crystal", t[1], TY, t[2], { recolor = "crystal", tone = "cyan", scale = 0.85 }, "Throne")
	lightUp(mega, C.crystal, 28, 1, 6)
end
for i, t in { { -384, -220 }, { -208, -216 }, { -380, -330 }, { -210, -330 }, { -330, -214 }, { -262, -214 } } do
	if i > 4 then
		pack("Frosted Tall Pine", t[1], TY, t[2], { scale = rng:NextNumber(1.1, 1.4) }, "Throne")
	else
		studPine(t[1], TY, t[2], rng:NextNumber(1.3, 1.6), "Throne")
	end
end
pack("Snow Rock Arch", -296, TY, -206, { yaw = 0, scale = 1.25 }, "Throne")

---------------------------------------------------------------- the caldera wing and the Djinn's forge

local function nearRiver(x, z, r)
	return riverDistance(x, z) < 10 + r
end
-- lava falls: from the forge's mountain into the river's head, from the east cliffs into the pools
for _, f in { { 236, -144, 0 }, { 390, -40, -90 }, { 390, 64, -90 } } do
	local fall = pack("Waterfall Cliff 16", f[1], 5, f[2], { yaw = f[3], recolor = "ember", noCollide = true, scale = 1.3 }, "Caldera")
	lightUp(fall, K.lava, 26, 1.2, 4)
end
-- the river's end: it runs into a tunnel under the mountain, to fall again over the necropolis
local tunnel = pack("Rock Arch Gate", 182, 5, 150, { yaw = 0, recolor = "ember", scale = 1.1 }, "Caldera")
lightUp(tunnel, K.lava, 20, 1, 3)
span("Caldera", 172, 5, 151, 192, 22, 151.8, Color3.fromRGB(14, 8, 8), { Studs = false, CanCollide = false })
-- the river's glow
for i = 1, #RIVER - 1 do
	local a, b = RIVER[i], RIVER[i + 1]
	for t = 0.25, 0.75, 0.5 do
		local spot = span("Caldera", a[1] + (b[1] - a[1]) * t - 0.5, 7, a[2] + (b[2] - a[2]) * t - 0.5,
			a[1] + (b[1] - a[1]) * t + 0.5, 8, a[2] + (b[2] - a[2]) * t + 0.5, K.lava, nocol({ Transparency = 1 }))
		light(spot, K.lava, 32, 1.4)
		motes(spot, K.ember, 6, 0.35, 4)
	end
end
-- vents that breathe smoke and embers
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local function smoke(p, rate, color)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Smoke"
	pe.Texture = SMOKE
	pe.Color = ColorSequence.new(color or Color3.fromRGB(70, 62, 60))
	pe.LightInfluence = 0.6
	pe.Rate = rate
	pe.Lifetime = NumberRange.new(4, 7)
	pe.Speed = NumberRange.new(4, 7)
	pe.SpreadAngle = Vector2.new(12, 12)
	pe.Acceleration = Vector3.new(0.6, 1, 0.3)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 9) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.55), NumberSequenceKeypoint.new(1, 1) })
	pe.RotSpeed = NumberRange.new(-20, 20)
	pe.Rotation = NumberRange.new(0, 360)
	pe.Parent = p
	return pe
end
for _, v in { { 312, -64 }, { 352, 28 }, { 292, 112 }, { 360, -108 }, { 196, -96 }, { 300, -8 } } do
	if not nearRiver(v[1], v[2], 6) then
		local vent = disc("Caldera", v[1], 8, v[2], 2.8, 0.2, K.lava, { Material = Enum.Material.Neon, CanCollide = false })
		disc("Caldera", v[1], 7.95, v[2], 4, 0.25, K.basaltDark, { CanCollide = false })
		light(vent, K.lava, 18, 1.2)
		motes(vent, K.ember, 8, 0.35, 5)
		smoke(vent, 3)
	end
end
-- obsidian: black glass spikes in clusters
for _, o in { { 320, -32 }, { 362, 84 }, { 268, -112 }, { 196, 56 }, { 380, -10 }, { 330, 130 } } do
	if not nearRiver(o[1], o[2], 6) then
		for k = 1, 3 do
			local h = rng:NextNumber(5, 10)
			block("Caldera", CFrame.new(L(o[1] + rng:NextNumber(-3, 3), 8 + h / 2 - 0.5, o[2] + rng:NextNumber(-3, 3)))
				* CFrame.Angles(rng:NextNumber(-0.25, 0.25), rng:NextNumber(0, 6), rng:NextNumber(-0.25, 0.25)),
				Vector3.new(rng:NextNumber(1.2, 2.2), h, rng:NextNumber(1.2, 2.2)), Color3.fromRGB(24, 18, 30),
				{ Material = Enum.Material.Glass, Reflectance = 0.15, Transparency = 0.05 })
		end
	end
end
for _, b in { { 180, -128 }, { 344, -134 }, { 384, 120 }, { 300, 146 }, { 210, 140 }, { 270, 30 }, { 376, -76 } } do
	if not nearRiver(b[1], b[2], 6) then
		pack(rng:NextNumber() < 0.5 and "Forest Boulder" or "Mossy Boulder", b[1], ground(b[1], b[2]), b[2], { recolor = "ember", scale = rng:NextNumber(1.1, 1.6) }, "Caldera")
	end
end
pack("Ruined Temple Hut", 340, 8, 104, { yaw = -120, recolor = "ember", scale = 1.2 }, "Caldera")
pack("Broken Pillar Ruins", 296, 8, 40, { yaw = 30, recolor = "ember" }, "Caldera")
pack("Fallen Ruin Column", 354, 8, -2, { yaw = 80, recolor = "ember", scale = 0.9 }, "Caldera")
for _, t in { { 176, 16 }, { 206, -6 }, { 268, -56 }, { 286, -112 }, { 214, 36 } } do
	local torch = pack("Tiki Torches", t[1], 8, t[2], { recolor = "ember", noCollide = true }, "Caldera")
	lightUp(torch, K.ember, 16, 1, 2)
end
-- the forge: the stepped temple, anvils with hot iron, braziers, the Djinn's circle, the arch at the ramp
local FY = 20
local temple = pack("Step Temple", 296, FY, -316, { yaw = 0, recolor = "ember" }, "Forge")
lightUp(temple, K.lava, 22, 1, 4)
for _, a in { { 270, -284 }, { 322, -284 } } do
	span("Forge", a[1] - 2, FY, a[2] - 1.4, a[1] + 2, FY + 2.6, a[2] + 1.4, Color3.fromRGB(46, 46, 52))
	span("Forge", a[1] - 3, FY + 2.6, a[2] - 1.6, a[1] + 3, FY + 3.6, a[2] + 1.6, Color3.fromRGB(64, 64, 72), { Material = Enum.Material.Metal, Studs = false })
	local iron = span("Forge", a[1] - 1.6, FY + 3.6, a[2] - 0.35, a[1] + 1.6, FY + 4, a[2] + 0.35, K.lava, { Material = Enum.Material.Neon, CanCollide = false })
	light(iron, K.lava, 12, 1.2)
end
for _, b in { { 252, -232 }, { 340, -232 }, { 252, -300 }, { 340, -300 } } do
	brazier(b[1], FY, b[2], FIRE, "Forge")
end
disc("Forge", 296, FY, -250, 26, 0.12, K.basaltDark, { CanCollide = false })
local forgeRing = disc("Forge", 296, FY + 0.1, -250, 24, 0.1, K.lava, { Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false })
disc("Forge", 296, FY + 0.12, -250, 22.6, 0.1, K.basaltDark, { CanCollide = false })
light(forgeRing, K.lava, 34, 1.1)
local forgeArch = pack("Rock Arch Gate", 296, FY, -206, { yaw = 0, recolor = "ember", scale = 1.25 }, "Forge")
lightUp(forgeArch, K.lava, 16, 0.8, 3)
for _, p in { { 226, -262 }, { 366, -262 } } do -- the pools' glow, and a rim nobody steps over
	local spot = span("Forge", p[1] - 0.5, 18, p[2] - 0.5, p[1] + 0.5, 19, p[2] + 0.5, K.lava, nocol({ Transparency = 1 }))
	light(spot, K.lava, 36, 1.4)
	motes(spot, K.ember, 10, 0.4, 5)
	smoke(spot, 2)
	-- (a wall that collides is hit by raycasts whatever its CanQuery: lava-coloured, it charts as lava on the minimap)
	bound(p[1] - 20, 20, p[2] - 34, p[1] + 20, 60, p[2] + 34).Color = K.lava
end
for _, b in { { 214, -214 }, { 380, -214 }, { 210, -330 }, { 384, -330 } } do
	pack(rng:NextNumber() < 0.5 and "Forest Boulder" or "Mossy Boulder", b[1], FY, b[2], { recolor = "ember", scale = rng:NextNumber(1.2, 1.6) }, "Forge")
end
-- the east falls' pools: nobody wades in
for _, p in POOLS do
	bound(p[1] - p[3] - 2, 8, p[2] - p[3] - 2, p[1] + p[3] + 2, 60, p[2] + p[3] + 2).Color = K.lava
end

---------------------------------------------------------------- the necropolis and the Lava Sluices

-- The Lava Sluices (PrismPuzzle.luau's lava style): the lava falls from the caldera into a basin; its spout sends a
-- stream south; three sluice gates turn 45 degrees at each press of E and each turns the stream as a mirror would.
-- Turned right (each at 45 degrees: south to east, east to south, south to east) they carry the lava to the Frozen
-- Crypt's door of ice, which melts.
local puzzle = Instance.new("Folder")
puzzle.Name = "SluicePuzzle"
puzzle.Parent = root
puzzle:SetAttribute("Area", L(224, 0, 252))
puzzle:SetAttribute("AreaRadius", 74)
puzzle:SetAttribute("BeamStyle", "lava")
puzzle:SetAttribute("BeamDrop", 0.75)
puzzle:SetAttribute("BeamWidth", 3)
puzzle:SetAttribute("HintText", "\"Turn the three sluice gates (E) and lead the lava to the crypt's door of ice.\"")
puzzle:SetAttribute("SolvedText", "The ice door has melted: the Frozen Crypt lies open to the east.")
local STREAM_Y = 1.0
local SLUICES = { { 184, 240, "West Sluice Gate" }, { 264, 240, "Middle Sluice Gate" }, { 264, 292, "East Sluice Gate" } }
-- the stream's true path, for the dry channels and to keep the props off it
local PATH = { { 184, 196, 184, 240 }, { 184, 240, 264, 240 }, { 264, 240, 264, 292 }, { 264, 292, 343, 292 } }
local function clearOfStream(x, z, r)
	for _, s in PATH do
		local a, b = Vector2.new(s[1], s[2]), Vector2.new(s[3], s[4])
		local ab = b - a
		local t = math.clamp((Vector2.new(x, z) - a):Dot(ab) / ab:Dot(ab), 0, 1)
		if (Vector2.new(x, z) - (a + ab * t)).Magnitude < r then
			return false
		end
	end
	return true
end
do
	-- the fall over the mountain into the basin, and the basin's rim (nobody wades in: a wall over it)
	local fall = pack("Waterfall Cliff 16", 184, -1, 180, { yaw = 180, recolor = "ember", noCollide = true, scale = 1.4 }, "Necropolis")
	lightUp(fall, K.lava, 26, 1.2, 4)
	for _, s in { { 166, 174, 168, 194 }, { 200, 174, 202, 194 }, { 166, 192, 180, 194 }, { 188, 192, 202, 194 } } do
		span("Necropolis", s[1], 0, s[2], s[3], 1.2, s[4], K.cryptDark, { CanQuery = false })
	end
	bound(166, 1.2, 174, 202, 40, 194).Color = K.lava
	local basinGlow = span("Necropolis", 183.5, 0, 183.5, 184.5, 1, 184.5, K.lava, nocol({ Transparency = 1 }))
	light(basinGlow, K.lava, 34, 1.5)
	smoke(basinGlow, 3)
	-- the spout: a stone mouth on the basin's south rim, the lava's glow in it (Source)
	span(puzzle, 180.5, 0, 193.5, 187.5, 2.4, 196, K.cryptStone, { CanQuery = false })
	local source = block(puzzle, CFrame.new(L(184, STREAM_Y, 196.4)), Vector3.new(2.2, 1.4, 1.4), K.lava,
		{ Material = Enum.Material.Neon, Name = "Source", CanCollide = false })
	source:SetAttribute("Dir", Vector3.new(0, 0, 1))
	light(source, K.lava, 14, 1.4)
	-- the sluice gates: a stone slab on a plinth that turns (Crystal), lit by the lava passing it
	local prisms = Instance.new("Folder")
	prisms.Name = "Prisms"
	prisms.Parent = puzzle
	for i, s in SLUICES do
		local m = Instance.new("Model")
		m.Name = "Sluice" .. i
		local x, z = s[1], s[2]
		local base = span(m, x - 2.8, 0, z - 2.8, x + 2.8, 0.9, z + 2.8, K.cryptDark)
		disc(m, x, 0.9, z, 2.9, 0.12, K.ember, { Material = Enum.Material.Neon, Transparency = 0.45, CanCollide = false })
		local gate = block(m, CFrame.new(L(x, 2.9, z)), Vector3.new(1, 4.6, 6.6), Color3.fromRGB(112, 102, 116),
			{ Material = Enum.Material.Slate, Name = "Crystal", CanCollide = false })
		light(gate, K.lava, 14, 1.2).Enabled = false
		local anchor = block(m, CFrame.new(L(x, 2.5, z)), Vector3.one, Color3.new(1, 1, 1),
			{ Transparency = 1, CanCollide = false, CanQuery = false, Name = "PromptAnchor", Studs = false })
		local pp = Instance.new("ProximityPrompt")
		pp.ActionText = "Turn the Sluice Gate"
		pp.ObjectText = s[3]
		pp.MaxActivationDistance = 11
		pp.RequiresLineOfSight = false
		pp.HoldDuration = 0
		pp.Parent = anchor
		m.PrimaryPart = base
		m:SetAttribute("CrystalAt", L(x, 2.9, z))
		m:SetAttribute("Turn", 0)
		m:SetAttribute("Solution", 1) -- 45 degrees: south to east, east to south
		m.Parent = prisms
	end
	-- the receiver: a frost rune on the ice door, where the lava must arrive
	block(puzzle, CFrame.new(L(343.2, STREAM_Y + 0.6, 292)), Vector3.new(0.5, 2.6, 2.6), K.iceGlow,
		{ Material = Enum.Material.Neon, Name = "Receiver", CanCollide = false })
	-- the seal: three slabs of ice in the doorway that melt (Melt); Wall blocks the way until then
	local seal = Instance.new("Model")
	seal.Name = "Seal"
	seal:SetAttribute("Melt", true)
	seal.Parent = puzzle
	block(seal, CFrame.new(L(346, 8, 292)), Vector3.new(4, 16, 24), Color3.new(1, 1, 1), { Name = "Wall", Transparency = 1, Studs = false })
	for k = 0, 2 do
		local slab = block(seal, CFrame.new(L(346 + (k == 1 and 0.3 or 0), 2.7 + k * 5.3, 292)), Vector3.new(3.4, 5.3, 23.4), shade(K.ice, 1 - k * 0.04),
			{ Name = "Ice", Material = Enum.Material.Glass, Transparency = 0.16, CanCollide = false })
		if k == 1 then
			light(slab, K.iceGlow, 18, 1)
			local steam = smoke(slab, 0, Color3.fromRGB(236, 244, 255))
			steam.Name = "Steam"
			steam.Speed = NumberRange.new(5, 10)
			steam.SpreadAngle = Vector2.new(60, 60)
			steam.Lifetime = NumberRange.new(2.5, 4)
		end
	end
	for _ = 1, 10 do -- frost on the ice
		block(seal, CFrame.new(L(343.9, rng:NextNumber(1, 15), 292 + rng:NextNumber(-10, 10))) * CFrame.Angles(rng:NextNumber(0, 6), 0, 0),
			Vector3.new(0.4, rng:NextNumber(1, 2.4), rng:NextNumber(1, 2.4)), K.snow, { Name = "Frost", CanCollide = false })
	end
	-- the tablet that explains it
	local tablet = Instance.new("Model")
	tablet.Name = "Tablet"
	tablet.Parent = puzzle
	block(tablet, CFrame.new(L(170, 3, 212)) * CFrame.Angles(math.rad(-12), math.rad(-90), 0), Vector3.new(6, 6, 1.2), K.cryptStone)
	span(tablet, 167, 0, 208.5, 174, 0.8, 215.5, K.cryptDark)
	block(tablet, CFrame.new(L(170.7, 3.4, 212)) * CFrame.Angles(math.rad(-12), math.rad(-90), 0), Vector3.new(4.4, 3.2, 0.2), K.lava,
		{ Material = Enum.Material.Neon, Transparency = 0.45, CanCollide = false })
	local tAnchor = block(tablet, CFrame.new(L(171, 3, 212)), Vector3.one, Color3.new(1, 1, 1),
		{ Transparency = 1, CanCollide = false, CanQuery = false, Name = "PromptAnchor", Studs = false })
	local read = Instance.new("ProximityPrompt")
	read.ActionText = "Read the Inscription"
	read.ObjectText = "The Lava Sluices"
	read.MaxActivationDistance = 10
	read.RequiresLineOfSight = false
	read.Parent = tAnchor
	-- dry channels of dark stone along the lava's true path, a hint for the eye
	for _, s in PATH do
		local a, b = L(s[1], 0.02, s[2]), L(s[3], 0.02, s[4])
		block(puzzle, CFrame.lookAt(a:Lerp(b, 0.5), b), Vector3.new(3.8, 0.06, (b - a).Magnitude + 3.8), Color3.fromRGB(72, 64, 70),
			nocol({ Name = "Channel" }))
	end
end
-- the gate from the snowfield: the pack's haunted zone gate, smaller, lamps either side
local necroGate = pack("Haunted Zone Gate", 152, 0, 232, { yaw = 90, scale = 0.75, recolor = "crypt" }, "Necropolis")
lightUp(necroGate, K.soul, 16, 0.8, 4)
-- graves, dead oaks, fenced plots, lamps of soulfire, the mausoleum and a crooked tower
local function haunt(name, x, z, popts)
	if clearOfStream(x, z, (popts and popts.clear) or 8) then
		local piece = pack(name, x, 0, z, popts, "Necropolis")
		lightUp(piece, K.soul, 14, 0.8, 3)
		return piece
	end
end
for _, t in { { 212, 206 }, { 300, 200 }, { 322, 226 }, { 214, 286 }, { 200, 324 }, { 240, 334 }, { 290, 330 }, { 322, 344 },
	{ 180, 300 }, { 304, 258 }, { 236, 210 }, { 176, 372 }, { 260, 372 } } do
	haunt("Tombstone Cluster", t[1], t[2], { recolor = "crypt", scale = rng:NextNumber(1, 1.3) })
end
for i, t in { { 160, 300 }, { 336, 192 }, { 300, 382 }, { 220, 364 }, { 330, 246 } } do
	if i <= 2 then
		haunt("Withered Oak", t[1], t[2], { recolor = "crypt", scale = rng:NextNumber(1.1, 1.5) })
	elseif clearOfStream(t[1], t[2], 8) then
		deadTree(t[1], 0, t[2], rng:NextNumber(1.1, 1.5), "Necropolis")
	end
end
for _, t in { { 166, 222 }, { 166, 244 }, { 206, 226 }, { 222, 256 }, { 278, 256 }, { 280, 282 }, { 302, 306 }, { 330, 278 }, { 330, 306 }, { 196, 352 } } do
	haunt("Haunted Lamp Post", t[1], t[2], { recolor = "crypt", yaw = 0, scale = 1.3, clear = 6 })
end
for _, t in { { 196, 336, 0 }, { 214, 336, 0 }, { 252, 350, 90 }, { 252, 366, 90 } } do
	haunt("Haunted Fence 16", t[1], t[2], { recolor = "crypt", yaw = t[3] })
end
haunt("Crypt Mausoleum", 236, 372, { recolor = "crypt", yaw = 0, clear = 20 })
haunt("Crooked Witch Tower", 328, 372, { recolor = "crypt", yaw = -30, clear = 12 })
do -- green wisps over the graves
	local field = span("Necropolis", 160, 3, 196, 336, 4, 388, Color3.new(1, 1, 1), nocol({ Transparency = 1 }))
	local pe = motes(field, K.soul, 10, 0.6, 0.4)
	pe.Shape = Enum.ParticleEmitterShape.Box
	pe.Lifetime = NumberRange.new(4, 7)
end
-- the Frozen Crypt: sarcophagi, soulfire braziers, a rune circle under the third key's chest
for _, s in { { 366, 276 }, { 366, 316 }, { 392, 276 }, { 392, 316 } } do
	span("Crypt", s[1] - 4, 0, s[2] - 2, s[1] + 4, 2.6, s[2] + 2, K.cryptStone)
	span("Crypt", s[1] - 4.3, 2.6, s[2] - 2.3, s[1] + 4.3, 3.4, s[2] + 2.3, K.cryptDark)
end
for _, b in { { 356, 296 }, { 402, 272 }, { 402, 320 } } do
	brazier(b[1], CRY, b[2], K.soul, "Crypt")
end
do
	local plate = span("Crypt", 380, 0.05, 284, 404, 0.1, 308, Color3.new(1, 1, 1), nocol({ Transparency = 1 }))
	local decal = Instance.new("Decal")
	decal.Texture = "rbxassetid://97916477338005"
	decal.Face = Enum.NormalId.Top
	decal.Color3 = K.soul
	decal.Parent = plate
end
for _ = 1, 8 do -- icicles from the crypt's walls: the Titan froze it shut
	local z = rng:NextNumber(268, 324)
	local h = rng:NextNumber(3, 6)
	block("Crypt", CFrame.new(L(348.6, 16 - h / 2, z)), Vector3.new(1, h, 1), K.iceGlow, nocol({ Material = Enum.Material.Glass, Transparency = 0.2 }))
end

---------------------------------------------------------------- the sanctum

-- the Lich's circle in the middle, a magic circle drawn on it
disc("Sanctum", 0, SY, -224, 15, 0.12, K.cryptDark, { CanCollide = false })
local soulRing = disc("Sanctum", 0, SY + 0.1, -224, 13.5, 0.1, K.soul, { Material = Enum.Material.Neon, Transparency = 0.25, CanCollide = false })
disc("Sanctum", 0, SY + 0.12, -224, 12.3, 0.1, K.cryptDark, { CanCollide = false })
light(soulRing, K.soul, 32, 1.3)
do
	local plate = span("Sanctum", -12, SY + 0.2, -236, 12, SY + 0.25, -212, Color3.new(1, 1, 1), nocol({ Transparency = 1 }))
	local decal = Instance.new("Decal")
	decal.Texture = "rbxassetid://97916477338005"
	decal.Face = Enum.NormalId.Top
	decal.Color3 = Color3.fromRGB(140, 255, 190)
	decal.Transparency = 0.2
	decal.Parent = plate
end
for i = 0, 11 do -- glyphs on the rune ring
	local a = math.rad(i * 30 + 15)
	local x, z = math.cos(a) * 43, -212 + math.sin(a) * 43
	block("Sanctum", CFrame.new(L(x, SY + 0.05, z)) * CFrame.Angles(0, -a, 0), Vector3.new(3.4, 0.12, 3.4), K.soul,
		nocol({ Material = Enum.Material.Neon, Transparency = 0.3 }))
end
-- crooked towers on the crags round the crater, graves inside the rim
for _, a in { 135, 45, 200, 340 } do
	local t = math.rad(a)
	local x, z = math.cos(t) * 112, -212 + math.sin(t) * 112
	local c = B.cellUnder(x, z)
	if c and c.zone == "mountain" then
		local tower = pack("Crooked Witch Tower", x, c.top, z, { recolor = "crypt", scale = 1.2 }, "Sanctum")
		lightUp(tower, K.soul, 20, 1, 3)
	end
end
for _, a in { 60, 120, 165, 15, 240, 300 } do
	local t = math.rad(a)
	pack("Tombstone Cluster", math.cos(t) * 70, SY, -212 + math.sin(t) * 70, { recolor = "crypt", scale = 1.1 }, "Sanctum")
end
do -- soul wisps over the crater
	local field = span("Sanctum", -70, SY + 3, -282, 70, SY + 4, -142, Color3.new(1, 1, 1), nocol({ Transparency = 1 }))
	local pe = motes(field, K.soul, 8, 0.6, 0.6)
	pe.Shape = Enum.ParticleEmitterShape.Box
end

---------------------------------------------------------------- the Reward Vault

local vault = Instance.new("Folder")
vault.Name = "Vault"
vault.Parent = root
do
	local VY = 28
	local vb = Instance.new("Model")
	vb.Name = "Barrier"
	vb.Parent = vault
	block(vb, CFrame.new(L(0, VY + 7, -306)), Vector3.new(24, 14, 3), Color3.new(1, 1, 1), { Name = "Wall", Transparency = 1, Studs = false })
	local field = block(vb, CFrame.new(L(0, VY + 6.5, -306)), Vector3.new(22, 13, 0.4), C.gold,
		{ Name = "Field", Material = Enum.Material.Neon, Transparency = 0.72, CanCollide = false })
	light(field, C.gold, 16, 1)
	for k = -4, 4 do
		block(vb, CFrame.new(L(k * 2.5, VY + 6.5, -306)), Vector3.new(0.5, 13, 0.5), C.gold,
			{ Name = "Bar", Material = Enum.Material.SmoothPlastic, CanCollide = false, Studs = false })
	end
	local chestArt = keyTemplate:FindFirstChild("Treasure Chest"):Clone()
	local chest = Instance.new("Model")
	chest.Name = "Chest"
	chestArt.Parent = chest
	chest.Parent = vault
	chestArt:ScaleTo(chestArt:GetScale() * 1.6)
	local ccf, csize = chestArt:GetBoundingBox()
	chestArt:PivotTo(chestArt:GetPivot() + (L(-12, VY, -326) - Vector3.new(ccf.Position.X, ccf.Position.Y - csize.Y / 2, ccf.Position.Z)))
	local anchor = block(chest, CFrame.new(L(-12, VY + 3, -326)), Vector3.one, Color3.new(1, 1, 1),
		{ Transparency = 1, CanCollide = false, CanQuery = false, Name = "PromptAnchor", Studs = false })
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Claim the Treasure"
	pp.ObjectText = "The Lich's Hoard"
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp.Enabled = false
	pp.Parent = anchor
	for i = 1, 9 do
		local a = i / 9 * math.pi * 2
		disc(vault, -12 + math.cos(a) * 5, VY, -326 + math.sin(a) * 4, rng:NextNumber(0.8, 1.5), rng:NextNumber(0.3, 1), C.gold,
			{ Material = Enum.Material.Metal, Reflectance = 0.2, CanCollide = false })
	end
	local portalArt = pack("Crystal Zone Portal", 12, VY, -332, { yaw = 0, recolor = "crypt" }, vault)
	portalArt.Name = "ExitPortal"
	local pcf = portalArt:GetBoundingBox()
	local trigger = block(portalArt, CFrame.new(Vector3.new(pcf.Position.X, L(0, VY, 0).Y + 6, pcf.Position.Z)), Vector3.new(10, 12, 6),
		Color3.new(1, 1, 1), { Name = "Trigger", Transparency = 1, CanCollide = false, CanQuery = false, Studs = false })
	light(trigger, K.soul, 22, 1.4).Enabled = false
	motes(trigger, K.soul, 14, 0.6, 2).Enabled = false
	for _, x in { -24, 24 } do
		span(vault, x - 2, VY + 6, -340.6, x + 2, VY + 12, -340, Color3.fromRGB(46, 120, 90), { Studs = false })
		span(vault, x - 2.3, VY + 12, -340.8, x + 2.3, VY + 12.6, -339.8, C.gold, { Studs = false })
	end
end

---------------------------------------------------------------- the catches: the ravine, the trench, the river, the pools

local catches = Instance.new("Folder")
catches.Name = "VoidCatches"
catches.Parent = root
local function catch(cf, size, back, damage, notice)
	local p = block(catches, cf, size, Color3.new(1, 1, 1),
		{ Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, Studs = false, Name = "Catch" })
	p:SetAttribute("Return", back)
	p:SetAttribute("Damage", damage)
	p:SetAttribute("Notice", notice)
end
local RAVINE, BURN = "You fell into the Frostbite Ravine!", "The lava burns! You scramble back out."
catch(CFrame.new(L(-140, -23, 40)), Vector3.new(24, 34, 224), L(-162, 9, 28), 15, RAVINE)
catch(CFrame.new(L(-116, -23, 40)), Vector3.new(24, 34, 224), L(-96, 9, 28), 15, RAVINE)
catch(CFrame.new(L(116, 1, 40)), Vector3.new(24, 6, 224), L(96, 9, 28), 25, BURN)
catch(CFrame.new(L(140, 1, 40)), Vector3.new(24, 6, 224), L(164, 9, 28), 25, BURN)
for i = 1, #RIVER - 1 do -- the river, segment by segment: back onto its west bank
	local a, b = L(RIVER[i][1], 6.75, RIVER[i][2]), L(RIVER[i + 1][1], 6.75, RIVER[i + 1][2])
	local along = (b - a).Unit
	local west = Vector3.new(along.Z, 0, -along.X)
	if west.X > 0 then
		west = -west
	end
	local mid = a:Lerp(b, 0.5)
	catch(CFrame.lookAt(mid, b), Vector3.new(22, 5.5, (b - a).Magnitude + 4), mid + west * 18 + Vector3.new(0, 2.5, 0), 25, BURN)
end
for _, p in { { 226, -262 }, { 366, -262 } } do
	catch(CFrame.new(L(p[1], 19.75, p[2])), Vector3.new(40, 5.5, 68), L(296, 21, -250), 25, BURN)
end

---------------------------------------------------------------- the weather: snow over the cold side, embers over the hot

local function weather(name, x, y, z, sx, sz, color, rate, falling)
	local p = span("Weather", x - sx / 2, y, z - sz / 2, x + sx / 2, y + 1, z + sz / 2, Color3.new(1, 1, 1), nocol({ Transparency = 1, Name = name }))
	local pe = Instance.new("ParticleEmitter")
	pe.Shape = Enum.ParticleEmitterShape.Box
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new(color)
	pe.Rate = rate
	if falling then
		pe.EmissionDirection = Enum.NormalId.Bottom
		pe.Speed = NumberRange.new(3, 5)
		pe.Lifetime = NumberRange.new(12, 16)
		pe.Acceleration = Vector3.new(0.8, 0, 0.4)
		pe.LightEmission, pe.LightInfluence = 0.4, 0.5
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.22) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.08, 0.15), NumberSequenceKeypoint.new(0.9, 0.2), NumberSequenceKeypoint.new(1, 1) })
	else
		pe.EmissionDirection = Enum.NormalId.Top
		pe.Speed = NumberRange.new(2, 4)
		pe.Lifetime = NumberRange.new(4, 7)
		pe.Acceleration = Vector3.new(0.5, 1.2, 0.2)
		pe.LightEmission, pe.LightInfluence = 1, 0
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.28), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0), NumberSequenceKeypoint.new(1, 1) })
	end
	pe.SpreadAngle = Vector2.new(10, 10)
	pe.Parent = p
end
weather("Snow", 0, 70, 290, 300, 230, Color3.new(1, 1, 1), 70, true)
weather("Snow", -272, 80, 4, 240, 296, Color3.new(1, 1, 1), 80, true)
weather("Snow", -296, 92, -268, 192, 136, Color3.new(1, 1, 1), 40, true)
weather("Snow", 0, 64, 40, 208, 224, Color3.new(1, 1, 1), 40, true)
weather("Embers", 272, 9, 4, 240, 296, K.ember, 45, false)
weather("Embers", 296, 21, -268, 192, 136, K.ember, 30, false)

---------------------------------------------------------------- key chests, markers, arrival

B.keyBox(1, -296, TY, -300, 0)
B.keyBox(2, 296, FY, -292, 0)
B.keyBox(3, 396, CRY, 296, 90)

local markers = 0
local function marker(kind, x, y, z, mopts)
	local m = B.marker(kind, x, y, z, mopts)
	if mopts and mopts.strength then
		m:SetAttribute("Strength", mopts.strength)
	end
	if mopts and mopts.asleep then -- it waits in its circle until the seal's cinematic wakes it
		m:SetAttribute("Asleep", true)
	end
	markers += 1
end
-- the snowfield
marker("FrostShardling", -60, 0, 244, { yaw = 180 })
marker("FrostShardling", 64, 0, 200, { yaw = 180 })
marker("CinderScamp", -36, 0, 190, { yaw = 180 })
-- the hub
marker("CinderBrute", -52, HY, 60, { yaw = 180 })
marker("CryptWraith", 60, HY, -24, { yaw = 180 })
marker("CryptWraith", -62, HY, -44, { yaw = 180 })
-- the glacier wing
marker("FrostShardling", -196, 8, 60, { yaw = 90 })
marker("FrostShardling", -232, 8, -40, { yaw = 90 })
marker("FrostShardling", -300, 8, 96, { yaw = 90 })
marker("FrostShardling", -358, 8, 36, { yaw = 90 })
marker("FrostShardling", -338, 8, -84, { yaw = 90 })
marker("FrostShardling", -252, 8, -112, { yaw = 180 })
-- the throne: the Glacial Titan, weaker than in the tower (Strength), and two shardlings guard the first key
marker("GlacialTitan", -296, TY, -256, { yaw = 180, key = 1, aggro = 60, strength = 0.65 })
marker("FrostShardling", -330, TY, -240, { yaw = 180, key = 1, aggro = 44 })
marker("FrostShardling", -262, TY, -240, { yaw = 180, key = 1, aggro = 44 })
-- the caldera wing
marker("CinderScamp", 192, 8, 44, { yaw = -90 })
marker("CinderScamp", 270, 8, -30, { yaw = -90 })
marker("CinderScamp", 330, 8, 70, { yaw = -90 })
marker("CinderScamp", 356, 8, -10, { yaw = -90 })
marker("CinderScamp", 300, 8, -96, { yaw = 180 })
marker("CinderBrute", 290, 8, 120, { yaw = -90 })
marker("CinderBrute", 344, 8, -70, { yaw = -90 })
-- the forge: the Pyroclastic Djinn, weaker than in the tower, and two scamps guard the second key
marker("PyroclasticDjinn", 296, FY, -250, { yaw = 180, key = 2, aggro = 60, strength = 0.65 })
marker("CinderScamp", 262, FY, -236, { yaw = 180, key = 2, aggro = 44 })
marker("CinderScamp", 330, FY, -236, { yaw = 180, key = 2, aggro = 44 })
-- the necropolis
marker("CryptWraith", 214, 0, 318, { yaw = -90 })
marker("CryptWraith", 306, 0, 212, { yaw = -90 })
marker("CryptWraith", 318, 0, 360, { yaw = -90 })
marker("CryptWraith", 196, 0, 268, { yaw = -90 })
-- the Frozen Crypt: three wraiths guard the third key behind the ice
marker("CryptWraith", 380, CRY, 278, { yaw = -90, key = 3, aggro = 26 })
marker("CryptWraith", 380, CRY, 314, { yaw = -90, key = 3, aggro = 26 })
marker("CryptWraith", 372, CRY, 296, { yaw = -90, key = 3, aggro = 26 })
-- the sanctum: the Soulreaver Lich in its circle, facing the stairs
marker("SoulreaverLich", 0, SY, -224, { yaw = 180, asleep = true })

local count = B.finish(CFrame.lookAt(L(0, 3.5, 392), L(0, 3.5, 380)))
game:GetService("ChangeHistoryService"):SetWaypoint("Build Mission 4")
return string.format("Mission 4 built: %d parts (%d tiles, %d bodies, %d rock columns, %d cracks, %d terraced crags, %d grown on them), %d markers; %d flickering faces drawn back",
	count, tiles, bodies, columnCount, cracks, #terraces, grown, markers, B.unflickered)
