-- Generates the Spellsmith world from Lantern Court and box-kit assets: the lobby (spawn ground, the mission
-- gate on its dais, the Spells Market and Wands & Staffs) and Mission 1, "Forest Path", up to its sealed end gate. Also
-- places the player spawn, the enemy spawn markers, the stud material and the lighting. The world is NOT stored
-- as an asset; this script is the world. Change it here, re-run it, and record the change in the wiki
-- (wiki/entities/lobby.md, wiki/entities/lobby-layout-plan.md, wiki/entities/mission-1-forest-path.md).
--
-- Mission 1 is a magical forest to explore. Trails (layout option B of 2026-12-07: a fork round an old
-- grove, side pockets, a ruined keep that splits the way, a rocky gorge) lead through it, but the forest
-- between them is open ground under big trees, so players can leave the trail and wander.
--
-- Needs ServerStorage.Spellsmith.Kit (studio/import_scripts.luau or Rojo puts it there) and the Lantern Court
-- library at ServerStorage.Spellsmith.LanternCourt (it lives only in the place). The lobby's stream, pond, bridge,
-- paths, gate stairs and some of its trees come from the owner's bought map pack, copied into
-- ServerStorage.Spellsmith.StuddedPack ("1000+ Studded Map Pack" by @EmperorDrJack; its licence forbids sharing
-- the pieces, so they too live only in the place: wiki/entities/studded-map-pack.md). The lobby and Mission 1 are
-- still one place; the portal moves players inside it (PortalService.luau) until they become separate places.
-- Run in Studio, Edit mode: through the Roblox Studio MCP `execute_luau` tool or pasted into the command bar.
-- Safe to re-run: it deletes and rebuilds its own output (Map, EnemySpawns, SpawnLocation).
local Lighting = game:GetService("Lighting")
-- require a fresh copy: Studio caches a module's first result for the whole edit session, so freshly
-- imported code would otherwise be ignored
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

-- The stud look (wiki/concepts/art-style.md): a MaterialVariant on SmoothPlastic that draws one small classic stud
-- per stud of surface on every face. Kit.build gives it to every solid part. The colour and normal maps are the
-- classic Studs surface maps that the Resurface plugin (by cxmeel) puts in its own Studs MaterialVariant.
local studs = game:GetService("MaterialService"):FindFirstChild(Kit.STUDS) or Instance.new("MaterialVariant")
studs.Name = Kit.STUDS
studs.BaseMaterial = Enum.Material.SmoothPlastic
studs.ColorMap = "rbxassetid://10509831729"
studs.NormalMap = "rbxassetid://10509831753"
studs.RoughnessMap = ""
studs.StudsPerTile = 1 -- each image holds one stud
studs.MaterialPattern = Enum.MaterialPattern.Regular
studs.Parent = game:GetService("MaterialService")

local rng = Random.new(11) -- fixed seed: the same world every run
local lobbyRng = Random.new(23) -- the lobby draws its own numbers, so changing it never reshuffles Mission 1
local TILE = 8 -- ground tiles are 8 x 8; their corners sit on multiples of 8
local GATE_Z = -40 -- the back of the lobby: the mission gate's back wall, where Mission 1 begins
local LOBBY_Z1 = 96 -- the lobby's south edge (80 until the stream came; see FOREST_Z1)
local FOREST_Z1 = 80 -- the forest is scattered round the lobby's first south edge, so Mission 1's random trees stay
-- exactly where they were; trees that land in the lobby's later extension are taken out again after the scatter
local END_Z = -512 -- far edge of Mission 1
local END_GATE_Z = -500 -- the sealed gate in the end wall
local HALF_WIDTH = 64 -- play area: x from -64 to 64 (the lobby and Mission 1)

-- The lobby (wiki/entities/lobby-layout-plan.md). Coordinates (x, z) in studs; -Z, the gate, is north.
-- South of the stream (the owner, 2026-12-11): the west 40% is the square training ground, the east 60% a ground of
-- loam ("sand") with a thin border of lawn, and the spawn in the middle of it.
local SAND_X0, SAND_Z0, SAND_X1, SAND_Z1 = -8, 40, 56, 88 -- tile corners of loam; one tile of lawn round it to the
-- walls and the stream, and a loam neck (x -8 to 8, z 32 to 40) up to the bridge
local SAND_GRASS = { { 50, 47, 8 }, { 54, 84, 8 } } -- {x, z, r}: lawn kept round the willow's and the maple's trunks
local SPAWN_X, SPAWN_Z = 24, 64 -- the spawn sigil, in the middle of the loam
local GATE_SCALE = 1.25 -- the mission gate's size: its landing is 8.1 up, level with the dais wings
local GATE_CENTRE_Z = -32 -- the portal's surface; the gate fills z -40 to -20
local YARD_X, YARD_Z = -36.5, 64 -- the training ground (kit.py's training_square) with the training dummy in the middle
local YARD_HALF = 22.5 -- half its lawn's side: x -59 to -14, z 41.5 to 86.5; in the lobby spells work only on that
-- lawn (CastZones.luau)
-- The stream (map pack water pieces): from a waterfall at the west edge east across the lobby, under the plank
-- bridge on the main path, into the pond in the east corner. Pack tiles are 32 x 32 and 4 thick; set 4 down, their
-- tops are level with the ground. The river tiles are trimmed to their 12-wide channel and 2 studs of bank a side.
local STREAM_Z = 24 -- the stream's centre line: channel z 18 to 30, banks to z 16 and 32
local POND_X = 48 -- the pond tile's centre (on the stream's line): x 32 to 64, z 8 to 40, its outlet facing west
local WATER = { { -64, 16, 32, 32 }, { 32, 8, 64, 40 } } -- {x0, z0, x1, z1}: pack tiles here, no ground tiles
local function inWater(x, z, pad)
	pad = pad or 0
	for _, r in ipairs(WATER) do
		if x > r[1] - pad and x < r[3] + pad and z > r[2] - pad and z < r[4] + pad then
			return true
		end
	end
	return false
end
local YARD_SINK = 0.3 - 0.03 -- its lawn (0.3 thick) is sunk so its top is 0.03 above the ground and ground effects
-- still show on it
local ARRIVAL = CFrame.new(0, 3.5, -48) -- where the portal puts players: Mission 1's trail head, facing -Z
-- The market stalls stand at the ends of the crossroads' two branches (z = -8), turned to face along them: each branch
-- ends at x = +-40, under the front of the counter (3.7 in front of the stall's centre).
local MARKET_X, MARKET_Z = 43.4, -8
local MARKETS = {
	{ name = "SpellForge", text = "Spells Market", goods = "stall_goods_spells", x = -MARKET_X, z = MARKET_Z },
	{ name = "WandsMarket", text = "Wands & Staffs", goods = "stall_goods_wands", x = MARKET_X, z = MARKET_Z }, -- renamed from Wands Market on 2026-12-08: it sells staffs too
}
local function frontYaw(x, z, tx, tz) -- yaw (degrees) that turns a box-kit model's front (-Z) towards (tx, tz)
	return math.deg(math.atan2(-(tx - x), -(tz - z)))
end
for _, m in ipairs(MARKETS) do
	m.cf = CFrame.new(m.x, 0, m.z) * CFrame.Angles(0, math.rad(frontYaw(m.x, m.z, 0, m.z)), 0) -- the counter faces the path
end
local function inLobby(x, z, pad, z1)
	pad = pad or 0
	return math.abs(x) <= HALF_WIDTH + pad and z >= GATE_Z - pad and z <= (z1 or LOBBY_Z1) + pad
end

local FROST_LEAF = Color3.fromRGB(184, 216, 230) -- flat tint on the spruces round the frost glade and the ice hollow

---------------------------------------------------------------- layout
-- Trails: smooth curves through these (x, z) points; w is the half-width of the loam.
-- (The lobby's walks are map pack path pieces, placed in the lobby section, not trails.)
local TRAILS = {
	-- Mission 1
	{ w = 8, pts = { { 0, -40 }, { 0, -62 }, { -4, -84 }, { -4, -106 } } }, -- trail head to the slime clearing and the fork
	{ w = 7, pts = { { -4, -106 }, { -26, -124 }, { -36, -150 }, { -26, -176 }, { 0, -186 } } }, -- west fork, through the fern hollow
	{ w = 7, pts = { { -4, -106 }, { 20, -122 }, { 34, -148 }, { 26, -176 }, { 0, -186 } } }, -- east fork
	{ w = 8, pts = { { 0, -186 }, { 0, -214 }, { -8, -244 }, { 4, -266 }, { 30, -276 }, { 38, -294 }, { 10, -292 } } }, -- frost glade
	{ w = 6, pts = { { -10, -230 }, { -30, -248 }, { -42, -262 } } }, -- side path to the ice hollow
	{ w = 7, pts = { { 10, -292 }, { -14, -300 }, { -22, -322 }, { -18, -346 }, { -8, -362 } } }, -- ruins, west of the keep wall
	{ w = 7, pts = { { 10, -292 }, { 22, -308 }, { 24, -330 }, { 12, -352 }, { -8, -362 } } }, -- ruins, east of the keep wall
	{ w = 6, pts = { { 23, -332 }, { 34, -342 }, { 44, -350 } } }, -- side path to the tower nook
	{ w = 8, pts = { { -8, -362 }, { -22, -376 }, { -14, -392 }, { 10, -402 }, { 14, -424 }, { 0, -452 }, { 0, -504 } } }, -- the gorge
}

-- Open ground: no trees stand here.
local CLEARINGS = {
	{ name = "Slime clearing", x = -4, z = -84, r = 24 },
	{ name = "Fern hollow", x = -36, z = -150, r = 12 },
	{ name = "Frost glade", x = 0, z = -214, r = 30 },
	{ name = "Ice hollow", x = -44, z = -264, r = 12 },
	{ name = "Ruins", x = 0, z = -320, r = 30 },
	{ name = "Tower nook", x = 46, z = -352, r = 11 },
	{ name = "Guardian court", x = 0, z = -452, r = 36 },
}

local enemyHomes = {
	{ "GreenSlime", -12, -72 }, { "GreenSlime", 6, -76 }, { "GreenSlime", -4, -90 },
	{ "GreenSlime", -16, -98 }, { "GreenSlime", 8, -100 },
	{ "GreenSlime", -40, -146 }, { "GreenSlime", -34, -156 }, -- fern hollow
	{ "FrostSlime", -12, -206 }, { "FrostSlime", 12, -210 }, { "FrostSlime", 0, -226 },
	{ "FrostSlime", -46, -266 }, -- ice hollow
	{ "Golem", -20, -322 }, { "Golem", 20, -326 },
	{ "Guardian", 0, -452 },
}

---------------------------------------------------------------- helpers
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
local function put(model, groupName)
	model.Parent = group(groupName)
	placedCount += 1
	if placedCount % 100 == 0 then
		task.wait() -- keep Studio responsive while building
	end
	return model
end
local function at(x, z, yawDeg, y)
	return CFrame.new(x, y or 0, z) * CFrame.Angles(0, math.rad(yawDeg or 0), 0)
end
local function place(assetName, groupName, x, z, yawDeg, opts)
	return put(Kit.build(assetName, at(x, z, yawDeg), opts), groupName)
end

local function dist(x, z, cx, cz)
	return math.sqrt((x - cx) ^ 2 + (z - cz) ^ 2)
end
local function noise(x, z, size, seed) -- smooth noise, about -0.5 to 0.5
	return math.noise(x / size, z / size, seed)
end
local function key(cx, cz)
	return (cx + 512) * 2048 + (cz + 1024)
end

-- Trail curves (Catmull-Rom) cut into short segments, bucketed by 16-stud cells for distance queries.
local CELL, REACH = 16, 30
local segments, buckets = {}, {}
local function catmull(a, b, c, d, t)
	return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
end
for _, trail in ipairs(TRAILS) do
	local pts = trail.pts
	local px, pz = pts[1][1], pts[1][2]
	for i = 1, #pts - 1 do
		local p0, p1, p2, p3 = pts[math.max(i - 1, 1)], pts[i], pts[i + 1], pts[math.min(i + 2, #pts)]
		for s = 1, 8 do
			local t = s / 8
			local x, z = catmull(p0[1], p1[1], p2[1], p3[1], t), catmull(p0[2], p1[2], p2[2], p3[2], t)
			table.insert(segments, { px, pz, x, z, trail.w })
			px, pz = x, z
		end
	end
end
for _, s in ipairs(segments) do
	for cx = math.floor((math.min(s[1], s[3]) - REACH) / CELL), math.floor((math.max(s[1], s[3]) + REACH) / CELL) do
		for cz = math.floor((math.min(s[2], s[4]) - REACH) / CELL), math.floor((math.max(s[2], s[4]) + REACH) / CELL) do
			local k = key(cx, cz)
			buckets[k] = buckets[k] or {}
			table.insert(buckets[k], s)
		end
	end
end
-- How far (x, z) is outside the nearest trail's edge; negative on the trail. Capped at 18.
local function trailEdge(x, z)
	local best = 18
	local list = buckets[key(math.floor(x / CELL), math.floor(z / CELL))]
	if list then
		for _, s in ipairs(list) do
			local dx, dz = s[3] - s[1], s[4] - s[2]
			local len2 = dx * dx + dz * dz
			local t = len2 > 0 and math.clamp(((x - s[1]) * dx + (z - s[2]) * dz) / len2, 0, 1) or 0
			local d = dist(x, z, s[1] + dx * t, s[2] + dz * t) - s[5]
			if d < best then
				best = d
			end
		end
	end
	return best
end

-- Spots no tree trunk may stand in: {x, z, r}
local keepClear = {}
local function keep(x, z, r)
	table.insert(keepClear, { x, z, r })
end
local function clearOf(x, z, r, z1)
	if inLobby(x, z, r + 2, z1 or FOREST_Z1) then
		return false -- the lobby has its own trees
	end
	for _, c in ipairs(keepClear) do
		if dist(x, z, c[1], c[2]) < c[3] + r then
			return false
		end
	end
	return true
end
for _, c in ipairs(CLEARINGS) do
	keep(c.x, c.z, c.r + 2)
end
for _, home in ipairs(enemyHomes) do
	keep(home[2], home[3], 9)
end
keep(0, -52, 14) -- the view from the trail head to the first slimes
keep(0, -66, 14)

---------------------------------------------------------------- ground
-- Lantern Court tiles over the whole visible world. Each tile corner gets a material (meadow, loam trail or
-- paving); a tile whose corners differ is a transition tile, picked and turned by its corner mask.
local M, L, P = 1, 2, 3
local BASE_TILE = { "lc_tile_meadow", "lc_tile_loam", "lc_tile_paver" }
local PAIR = { [M * 4 + L] = "lc_meadow_loam_", [L * 4 + P] = "lc_loam_paver_", [M * 4 + P] = "lc_meadow_paver_" }
-- A transition tile's mask has a bit per corner holding its second material: SW = 1, SE = 2, NE = 4, NW = 8
-- (north is -Z). Turning a tile a quarter (+90 degrees yaw) moves each corner one step: SW to SE to NE to NW.
local function rotl(m, k)
	return bit32.band(bit32.bor(bit32.lshift(m, k), bit32.rshift(m, 4 - k)), 15)
end
local SHAPE = {} -- mask -> {tile suffix, quarter-turns}
for base, suffix in pairs({ [1] = "corner", [3] = "edge", [5] = "diagonal", [14] = "inset" }) do
	for k = 0, 3 do
		SHAPE[rotl(base, k)] = SHAPE[rotl(base, k)] or { suffix, k }
	end
end

local function lobbyMaterial(x, z)
	if math.abs(x) <= 8 and z >= 32 and z <= 40 then
		return L -- the neck from the bridge to the spawn ground
	end
	if x >= SAND_X0 and x <= SAND_X1 and z >= SAND_Z0 and z <= SAND_Z1 and not (z <= SAND_Z0 and x >= 32) then
		for _, g in ipairs(SAND_GRASS) do
			if dist(x, z, g[1], g[2]) < g[3] then
				return M
			end
		end
		return L -- the spawn ground: loam, like the walk that leaves it (not on the pond's bank)
	end
	return M -- lawn: the walks are map pack path pieces lying on it, and the market stalls stand on it
end

local function cornerMaterial(x, z)
	if inLobby(x, z) then
		return lobbyMaterial(x, z)
	elseif dist(x, z, 0, -320) <= 24 + 8 * noise(x, z, 14, 1.7) then
		return P -- the ruins' broken plaza
	elseif dist(x, z, 0, -452) <= 27 then
		return P -- guardian court
	elseif math.abs(x) <= 8 and z <= -452 and z >= -504 then
		return P -- the way from the court to the sealed gate
	elseif trailEdge(x, z) <= 0 then
		return L
	end
	return M
end

local I0, I1, J0, J1 = -16, 16, -70, 14 -- corner index range: x = 8i from -128 to 128, z = 8j from -560 to 112
local corner = {}
for i = I0, I1 do
	corner[i] = {}
	for j = J0, J1 do
		corner[i][j] = cornerMaterial(i * TILE, j * TILE)
	end
end
for i = I0, I1 - 1 do
	for j = J0, J1 - 1 do
		local sw, se, ne, nw = corner[i][j + 1], corner[i + 1][j + 1], corner[i + 1][j], corner[i][j]
		local x, z = i * TILE + TILE / 2, j * TILE + TILE / 2
		local lo, hi = math.min(sw, se, ne, nw), math.max(sw, se, ne, nw)
		if lo == M and hi == P and (sw == L or se == L or ne == L or nw == L) then
			-- no tile pairs all three materials: where a trail meets paving, this tile draws its meadow as trail
			sw, se, ne, nw = math.max(sw, L), math.max(se, L), math.max(ne, L), math.max(nw, L)
			lo = L
		end
		if inWater(x, z) then
			-- a map pack water tile covers this one (lobby section)
		elseif lo == hi then
			local name = BASE_TILE[lo]
			local tr = Random.new(key(i, j)) -- each tile its own numbers: a change elsewhere never reshuffles it
			if lo == L and tr:NextNumber() < 0.14 then
				name = "lc_tile_gravelly_loam"
			elseif lo == P and tr:NextNumber() < (dist(x, z, 0, -320) < 34 and 0.4 or (inLobby(x, z) and 0.03 or 0.06)) then
				name = "lc_tile_fractured_paver"
			end
			place(name, "Ground", x, z, tr:NextInteger(0, 3) * 90)
		else
			local mask = (sw == hi and 1 or 0) + (se == hi and 2 or 0) + (ne == hi and 4 or 0) + (nw == hi and 8 or 0)
			local shape = SHAPE[mask]
			place(PAIR[lo * 4 + hi] .. shape[1], "Ground", x, z, shape[2] * 90)
		end
	end
end

-- A meadow-green slab under everything, just below the tiles' tops, for the haze-hidden distance beyond them. Its
-- top is above the stream's water, so it leaves out the band the water tiles stand in (x -64 to 64, z 8 to 40),
-- in four parts round it.
local HOLE_X0, HOLE_Z0, HOLE_X1, HOLE_Z1 = -HALF_WIDTH, 8, HALF_WIDTH, 40
local function slab(x0, z0, x1, z1)
	local base = Instance.new("Part")
	base.Name = "GroundBase"
	base.Anchored = true
	base.Size = Vector3.new(x1 - x0, 2, z1 - z0)
	base.CFrame = CFrame.new((x0 + x1) / 2, -1.2, (z0 + z1) / 2)
	base.Color = Color3.fromRGB(150, 196, 66)
	base.Material = Enum.Material.SmoothPlastic
	base.TopSurface = Enum.SurfaceType.Smooth
	base.BottomSurface = Enum.SurfaceType.Smooth
	base.Parent = group("Ground")
end
slab(-350, -780, 350, HOLE_Z0) -- the old single slab was 700 x 1100 centred on (0, -230)
slab(-350, HOLE_Z1, 350, 320)
slab(-350, HOLE_Z0, HOLE_X0, HOLE_Z1)
slab(HOLE_X1, HOLE_Z0, 350, HOLE_Z1)

---------------------------------------------------------------- stonework helpers
local function pier(tall, groupName, x, z, yawDeg, banner, tint)
	local cf = at(x, z, yawDeg)
	put(Kit.build(tall and "lc_pier_tall" or "lc_pier_low", cf, tint and { tint = tint } or nil), groupName)
	if banner then -- the star faces the pier's front (+Z)
		put(Kit.build("lc_banner_north_star", cf * CFrame.new(0, 13.28, 3.312)), groupName)
	end
	return cf
end
local function ivy(pierCf, tall, sideDeg, groupName) -- greenery spilling over one face of a pier's cap
	put(Kit.build("lc_ivy_coping_spill", pierCf * CFrame.Angles(0, math.rad(sideDeg), 0) * CFrame.new(0, tall and 16.24 or 7.68, 4)), groupName)
end
-- A wall bay runs from the post at (x1, z1) to the next post 32 studs away at (x2, z2).
local function bay(name, groupName, x1, z1, x2, z2)
	local yaw = math.atan2(-(z2 - z1), x2 - x1) -- the bay runs along its local +X
	return put(Kit.build(name, CFrame.new(x1, 0, z1) * CFrame.Angles(0, yaw, 0)), groupName)
end
local function faceYaw(x, z, tx, tz) -- yaw (degrees) that turns a model's front (+Z) towards (tx, tz)
	return math.deg(math.atan2(tx - x, tz - z))
end

local rocks = {} -- {x, z, r}
local function rock(x, z, scale, groupName)
	local m = place("lc_rock_fieldstones", groupName or "Rocks", x, z, rng:NextNumber(0, 360), { scale = scale })
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then -- boulders are solid and stop spells, like trunks
			p.CanCollide = scale >= 1.6
			p.CanQuery = scale >= 1.6
			p.CanTouch = false
		end
	end
	keep(x, z, 2.6 * scale)
	table.insert(rocks, { x, z, 2.6 * scale })
	return m
end

---------------------------------------------------------------- lobby
-- After the owner's lobby reference: the mission gate on a stair dais at the back, a path from the spawn ground over
-- a stream to its stairs, the Spells Market (the Spell Forge) on the left, Wands & Staffs on the right, the
-- square training ground beside the spawn ground, a pond in the east corner. Only the pink crystals glow (the owner,
-- 2026-12-07).
local lobbyBusy = {} -- {x, z, r}: spots lobby pieces stand on, kept free of flowers and bushes
local function busy(x, z, r)
	table.insert(lobbyBusy, { x, z, r })
end
local edges = {} -- {x, z, r}: the lobby's edge pieces (cliffs, wall piers, trees), which get grass at their feet
local function edge(x, z, r)
	busy(x, z, r)
	table.insert(edges, { x, z, r })
end
local function kitAt(name, cf, opts, groupName)
	return put(Kit.build(name, cf, opts), groupName or "Lobby")
end

-- The owner's bought map pack (wiki/entities/studded-map-pack.md), copied into the place: anchored Plastic parts with
-- Studs surfaces, placed as they are (no stud texture; their Neon is made matt by the glow rule below).
local PACK = game:GetService("ServerStorage").Spellsmith:FindFirstChild("StuddedPack")
assert(PACK, "build_map: ServerStorage.Spellsmith.StuddedPack (the map pack pieces) is missing; it lives only in the place")
-- Three colour changes fit the pieces to the lobby: the water pieces' grass takes the lawn's green (the pack's is
-- darker and framed the pond in a square); the swamp paths are 30% lighter (their browns, made for brighter light,
-- went near black in the lobby's tree shade); and glowing parts take the kit's lantern-glass colour, since the glow
-- rule below makes them matt and the bridge's lime globes then read as green balls. The water pieces' reeds and
-- stems carry SpellsPass, like the training ground's fence, so Test Spell from the forge flies over the stream; the
-- trees' leaves (orange or green, where bark is a dull brown) do not collide. The swamp paths lose their loose boards
-- and stones (every part under 4 studs across), so the walk is clean plank (the owner, 2026-12-11).
local LAWN = Color3.fromRGB(150, 196, 66) -- the meadow tiles' green as it renders (also GroundBase)
local PACK_GRASS = Color3.fromRGB(58, 152, 54)
local function packLook(m)
	local kind, isPath = m:GetAttribute("Kind"), m.Name:find("Path") ~= nil
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and isPath and math.max(p.Size.X, p.Size.Z) < 4 then
			p:Destroy()
		elseif p:IsA("BasePart") then
			local c = p.Color
			if p.Material == Enum.Material.Neon then
				p.Color = Kit.palette.lantern_glow
			elseif kind == "Water" and c:ToHex() == PACK_GRASS:ToHex() and math.min(p.Size.X, p.Size.Z) >= 1.5 then -- turf, not reed leaves
				p.Color = LAWN
			elseif isPath and c.R > c.G and c.G > c.B then
				p.Color = Color3.new(math.min(c.R * 1.3, 1), math.min(c.G * 1.3, 1), math.min(c.B * 1.3, 1))
			end
			if kind == "Water" and p.Name ~= "Water" and math.min(p.Size.X, p.Size.Z) < 1 then
				p:SetAttribute("SpellsPass", true)
			end
			if kind == "Plant" and (c.G > c.R or (c.R - c.B) / math.max(c.R, 0.01) > 0.7) then -- leaves, not bark
				p.CanCollide = false -- like every canopy in the world: walk-through, and spells, aim and camera pass
				p.CanQuery = false
				p.CanTouch = false
			end
		end
	end
end
local function packPiece(name) -- a loose copy, pivot at the origin, no primary part (so trimming cannot move it)
	local template = PACK:FindFirstChild(name)
	assert(template, "build_map: map pack piece missing: " .. name)
	local m = template:Clone()
	local pivot = m:GetPivot()
	m.PrimaryPart = nil
	m.WorldPivot = pivot
	packLook(m)
	return m
end
local function packAt(name, cf, opts, groupName)
	local m = packPiece(name)
	if opts and opts.scale then
		m:ScaleTo(opts.scale)
	end
	m:PivotTo(cf)
	return put(m, groupName or "Lobby")
end
-- Cuts a pack piece still at the origin down to |x| <= half: parts wholly outside go, straight blocks that cross the
-- line are shortened to it, turned parts that cross it stay if their centre is inside.
local function trimX(m, half)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local cf, size = p.CFrame, p.Size
			local straight = cf.Rotation:FuzzyEq(CFrame.identity, 1e-4)
			local ex = (math.abs(cf.RightVector.X) * size.X + math.abs(cf.UpVector.X) * size.Y + math.abs(cf.LookVector.X) * size.Z) / 2
			local x0, x1 = cf.X - ex, cf.X + ex
			if x1 <= -half or x0 >= half then
				p:Destroy()
			elseif x0 < -half or x1 > half then
				if straight then
					local a, b = math.max(x0, -half), math.min(x1, half)
					p.Size = Vector3.new(b - a, size.Y, size.Z)
					p.CFrame = CFrame.new((a + b) / 2, cf.Y, cf.Z)
				elseif math.abs(cf.X) > half then
					p:Destroy()
				end
			end
		end
	end
end

-- The stream: three river tiles trimmed to 16 wide from a waterfall at the west edge, the pond at the east end. The
-- waterfall stands as in the pack's own Grassland zone: 13 beyond its river tile's centre and 3.4 higher.
for _, x in ipairs({ -48, -16, 16 }) do
	local river = packPiece("River Straight 32")
	trimX(river, 8)
	river:PivotTo(at(x, STREAM_Z, 90, -4)) -- turned 90: the channel runs along x
	put(river, "Lobby")
end
packAt("Pond Tile 32", at(POND_X, STREAM_Z, -90, -4)) -- turned -90: its outlet faces west, into the stream
packAt("Waterfall Cliff 16", at(-61, STREAM_Z, -90, -0.6)) -- its water falls east, into the stream
edge(-61, STREAM_Z, 9)

-- Real water (the owner, 2026-12-11): the stream's and the pond's blue slabs (2 thick, tops 0.8 below the ground) give
-- way to Terrain water in the same places. Terrain is drawn in 4-stud cells, so each slab's box is widened to the cell
-- grid (the extra lies under the banks' parts and does not show) and filled from y -4 to the slab's top, which leaves
-- the cell 80% full and the surface where the slab's top was. The waterfall's falling sheet and its top pool stay
-- parts: Terrain cannot fall. The place had no other Terrain on 2026-12-11; this band of it is cleared first.
local Terrain = workspace.Terrain
Terrain:FillBlock(CFrame.new(0, -4, 24), Vector3.new(136, 16, 48), Enum.Material.Air)
Terrain.WaterColor = Color3.fromRGB(46, 140, 190)
Terrain.WaterTransparency = 0.55
Terrain.WaterReflectance = 0.35
Terrain.WaterWaveSize = 0.08
Terrain.WaterWaveSpeed = 8
local SLAB_BLUE = Color3.fromRGB(60, 150, 230):ToHex()
local waterSlabs = 0
for _, piece in ipairs(group("Lobby"):GetChildren()) do
	if piece.Name == "River Straight 32" or piece.Name == "Pond Tile 32" then
		for _, p in ipairs(piece:GetDescendants()) do
			if p:IsA("BasePart") and p.Color:ToHex() == SLAB_BLUE and p.Transparency > 0.1 and math.min(p.Size.X, p.Size.Y, p.Size.Z) > 1.9 and math.min(p.Size.X, p.Size.Y, p.Size.Z) < 2.1 then
				local cf, s = p.CFrame, p.Size / 2 -- the slab's box on the world axes (the pond tile is turned)
				local e = Vector3.new(
					math.abs(cf.RightVector.X) * s.X + math.abs(cf.UpVector.X) * s.Y + math.abs(cf.LookVector.X) * s.Z,
					math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z,
					math.abs(cf.RightVector.Z) * s.X + math.abs(cf.UpVector.Z) * s.Y + math.abs(cf.LookVector.Z) * s.Z)
				local lo, hi = p.Position - e, p.Position + e
				local x0, x1 = math.floor(lo.X / 4) * 4, math.ceil(hi.X / 4) * 4
				local z0, z1 = math.floor(lo.Z / 4) * 4, math.ceil(hi.Z / 4) * 4
				Terrain:FillBlock(CFrame.new((x0 + x1) / 2, (-4 + hi.Y) / 2, (z0 + z1) / 2), Vector3.new(x1 - x0, hi.Y + 4, z1 - z0), Enum.Material.Water)
				p:Destroy()
				waterSlabs += 1
			end
		end
	end
end
if waterSlabs ~= 5 then
	warn(("build_map: expected 5 water slabs (three river tiles, the pond and its outlet), turned %d into Terrain water"):format(waterSlabs))
end

-- The walks: the pack's swamp path pieces on the 16-stud grid, lying on the lawn. From the spawn ground the main walk
-- crosses the stream on the plank bridge, passes a crossroads (branches that run up to the two markets' counters) and runs into
-- the gate's stairs; its last straight carries on under the stairs, out of sight.
local WALKS = { { -4.5, 16, 4.5, 32 }, { -4, -32, 4, 16 }, { -8, -16, 8, 0 }, { -40, -12, 40, -4 } } -- {x0, z0, x1, z1}
packAt("Swamp Plank Bridge 16", at(0, STREAM_Z, 0))
packAt("Swamp Path Straight", at(0, 8, 0))
packAt("Swamp Path Cross", at(0, -8, 0))
packAt("Swamp Path Straight", at(0, -24, 0))
for _, s in ipairs({ -1, 1 }) do
	packAt("Swamp Path Straight", at(s * 16, MARKET_Z, 90))
	packAt("Swamp Path Straight", at(s * 32, MARKET_Z, 90)) -- its far end is under the market's counter
	packAt("Swamp Pillar Lamp", at(s * 10.5, 2.5, 0)) -- either side of the walk where it leaves the crossroads
	busy(s * 10.5, 2.5, 3)
end

-- The mission gate faces the spawn and stands against the high wall (below): the wall, the gate with its stairs, and a
-- bannered tall pier on each side with a crystal cluster on top are the whole back of the lobby. Until 2026-12-08 the
-- gate's landing ran on into Lantern Court blocks, a dais 80 wide, with corner cliffs beside it; the owner found that
-- "many different walls and blocks just thrown into one place".
local gateCf = at(0, GATE_CENTRE_Z, 180)
local gate = kitAt("mission_gate", gateCf, { scale = GATE_SCALE, text = "Mission 1" })
gate.Name = "MissionPortal"
busy(0, -30, 22)
-- Its stairs are the pack's Grass Stairs (rise 8, 8 deep), widened to the gate's stair opening: steps 16 wide, the
-- grass-topped cheeks moved out to the side slabs. The gate's own stairs and stringers go: in the gate's frame they
-- are the 30 parts wholly in front of its landing (z <= -4.375 at this scale) between the side slabs (|x| <= 10.55).
local gateStairs = 0
for _, p in ipairs(gate:GetDescendants()) do
	if p:IsA("BasePart") then
		local lp = gateCf:PointToObjectSpace(p.Position)
		if lp.Z + p.Size.Z / 2 <= -4.37 and math.abs(lp.X) + p.Size.X / 2 <= 10.56 then
			p:Destroy()
			gateStairs += 1
		end
	end
end
if gateStairs ~= 30 then
	warn(("build_map: expected the gate's 30 stair parts, removed %d; check the mission gate in kit.py"):format(gateStairs))
end
local stairs = packPiece("Grass Stairs 16")
for _, p in ipairs(stairs:GetDescendants()) do
	if p:IsA("BasePart") then
		if math.abs(p.Position.X) < 1 then
			p.Size += Vector3.new(5, 0, 0) -- the steps and their edge strips
		else
			p.CFrame += Vector3.new(math.sign(p.Position.X) * 2.5, 0, 0) -- the cheeks
		end
	end
end
-- The steps' cool grey stone takes the wall's warm concrete (2026-12-11), each part as light as it was: a grey of
-- brightness b becomes the concrete scaled by b / 132 (the steps' middle grey).
for _, p in ipairs(stairs:GetDescendants()) do
	if p:IsA("BasePart") then
		local c = p.Color
		local hi, lo = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
		if hi - lo < 0.12 and c.B >= c.R then -- grey or bluish grey: stone, not the grass, soil or wood
			local k = (c.R + c.G + c.B) / 3 / (132 / 255)
			local w = Kit.palette.wall_concrete
			p.Color = Color3.new(math.min(w.R * k, 1), math.min(w.G * k, 1), math.min(w.B * k, 1))
		end
	end
end
stairs:PivotTo(gateCf * CFrame.new(0, 0, -8.375)) -- rising towards the portal; the top step meets the landing
stairs.Name = "GateStairs"
put(stairs, "Lobby")
busy(0, -23.6, 11)
-- Stepping into the portal is noticed by this part (PortalService.luau); its attributes say where it leads.
local trigger = Instance.new("Part")
trigger.Name = "PortalTrigger"
trigger.Anchored = true
trigger.CanCollide = false
trigger.CanQuery = false
trigger.CanTouch = true
trigger.CastShadow = false
trigger.Transparency = 1
trigger.Size = Vector3.new(12, 14.5, 2.4) * Vector3.new(GATE_SCALE, GATE_SCALE, 1) -- the opening
trigger.CFrame = gateCf * CFrame.new(0, (6.5 + 7.25) * GATE_SCALE, 0)
trigger:SetAttribute("Mission", 1)
trigger:SetAttribute("Arrival", ARRIVAL)
trigger.Parent = gate
for _, s in ipairs({ -1, 1 }) do
	pier(true, "Lobby", s * 40, -36, 0, true, Kit.palette.wall_concrete) -- against the high wall, the banner facing
	-- the spawn; in the wall's warm concrete since 2026-12-11 (the owner), not Lantern Court's lilac stone
	kitAt("crystal_cluster_large", at(s * 40, -36, s * 12, 16.24), { colors = { rock = "wall_concrete_light", rock_dark = "wall_concrete" } })
	-- on the pier's cap, its rock base in the pier's concrete
	-- lanterns on stone pedestals either side of the stair foot (the owner moved them out from x +-11.5, 2026-12-08)
	kitAt("gate_pillar", at(s * 17.5, -16.5, 180), { scale = 1.2 })
	busy(s * 40, -36, 6)
	busy(s * 17.5, -16.5, 3)
end

-- The markets: a stall, its goods, a crate stack on its south side and a crate on its north side, both clear of the
-- stall's posts and lanterns. Each merchant's prompt opens its shop (Salesmen.server.luau); the forge opens from the HUD.
for _, m in ipairs(MARKETS) do
	local stall = Instance.new("Model")
	stall.Name = m.name
	local shell = Kit.build(if m.name == "WandsMarket" then "wand_market_stall" else "market_stall", m.cf, { text = m.text })
	shell.Name, shell.Parent = "market_stall", stall
	local goods = Kit.build(m.goods, m.cf)
	goods.Parent = stall
	if m.name == "WandsMarket" then
		local storage = game:GetService("ServerStorage").Spellsmith
		local display = require(storage.WandDisplay:Clone())
		display.populate(goods, storage:FindFirstChild("Wands"))
		display.populateStaffs(goods, storage:FindFirstChild("Staffs"))
	end
	local south = m.cf:VectorToObjectSpace(Vector3.new(0, 0, 1)).X > 0 and 1 or -1 -- the stall's local x side to the south
	-- crate_stack reaches from 1.2 left of its origin to 3.9 right of it: turned to reach away from the stall
	Kit.build("crate_stack", m.cf * CFrame.new(south * 10.6, 0, 1.2) * CFrame.Angles(0, math.rad(south > 0 and 8 or 188), 0)).Parent = stall
	Kit.build("crate", m.cf * CFrame.new(-south * 10.1, 0, -1.2) * CFrame.Angles(0, math.rad(-20), 0)).Parent = stall
	put(stall, "Lobby")
	busy(m.x, m.z, 13)
end

-- The spawn ground: loam (lobbyMaterial) with the gold sigil in its middle. No lanterns since 2026-12-11.
kitAt("spawn_sigil", at(SPAWN_X, SPAWN_Z, 0))
busy(SPAWN_X, SPAWN_Z, 6)

-- The training ground west of the spawn ground: kit.py's fenced, checkered square yard without its dummy, its gap
-- facing the spawn. The game's dummy (an enemy record, EnemyService.luau) stands in the middle at the Dummy marker
-- (below). Spells pass through the fence (SpellsPass: SpellService's wall test skips it; CanQuery cannot be switched
-- off on a part players collide with), so Test Spell reaches the dummy from the forge.
local yard = kitAt("training_square", CFrame.new(YARD_X, -YARD_SINK, YARD_Z) * CFrame.Angles(0, math.rad(frontYaw(YARD_X, YARD_Z, SPAWN_X, YARD_Z)), 0))
yard.Name = "TrainingGround"
for _, p in ipairs(yard:GetDescendants()) do
	if p:IsA("BasePart") and p.Position.Y > 0.35 - YARD_SINK then -- above the lawn: posts, rails, dressing
		p:SetAttribute("SpellsPass", true)
	end
end
busy(YARD_X, YARD_Z, YARD_HALF * 1.45)

-- Edges: the lobby wall down both sides and along the south edge, in front of the invisible walls (bounds, below), and
-- the high wall behind the gate; the waterfall stands against the west wall. (The corner cliffs went on 2026-12-08.)
-- The lobby wall (kit.py's lobby_wall and lobby_wall_pier, in the gate's stone): 9.8 high, piers 12.9, so a player
-- cannot jump onto it (a jump is 7.2); the invisible walls behind it are 60 high. It runs from z = -32 down both
-- sides and along the south edge, a pier every 16 studs; one more section in each north corner
-- runs on to the high wall, so the stone is unbroken all round. Every other section is turned round, so the blocks'
-- pattern does not repeat.
local WALL_N = -32 -- the side walls' last pier before the corner section
local wallSections = 0
local function wallRun(x1, z1, x2, z2, nx, nz, endPiers) -- (nx, nz): towards the lobby
	local n = math.round(dist(x1, z1, x2, z2) / 16)
	for i = 0, n do
		local x, z = x1 + (x2 - x1) * i / n, z1 + (z2 - z1) * i / n
		if endPiers or (i > 0 and i < n) then
			kitAt("lobby_wall_pier", at(x, z, 0))
			edge(x, z, 2.4)
		end
		if i < n then
			local mx, mz = x + (x2 - x1) / n / 2, z + (z2 - z1) / n / 2
			wallSections += 1
			kitAt("lobby_wall", at(mx, mz, frontYaw(mx, mz, mx + nx, mz + nz) + (wallSections % 2) * 180))
		end
	end
end
wallRun(-HALF_WIDTH, WALL_N, -HALF_WIDTH, LOBBY_Z1, 1, 0, true)
wallRun(HALF_WIDTH, WALL_N, HALF_WIDTH, LOBBY_Z1, -1, 0, true)
wallRun(-HALF_WIDTH, LOBBY_Z1, HALF_WIDTH, LOBBY_Z1, 0, -1, false) -- its corner piers belong to the side walls
for _, s in ipairs({ -1, 1 }) do
	-- z -48 to -32: inside the high wall's end pier at -41, its last 5 studs stand in Mission 1's side forest
	kitAt("lobby_wall", at(s * HALF_WIDTH, WALL_N - 8, -s * 90))
end
-- The high wall (kit.py's lobby_wall_high, 19.8, piers 22.9) right behind the dais and the gate, on the invisible
-- wall's line: from the dais (top 8) a player looked over the invisible wall into Mission 1 and saw its slimes. It
-- runs the whole width, since the gate's arch is narrower than its platform; the arch and sign rise above it. From
-- Mission 1's trail head it is the lobby's back wall. Mission 1's trees keep 2 studs north of z -40 (inLobby).
local HIGH_WALL_Z = GATE_Z - 1
for i = 0, 8 do
	local x = -HALF_WIDTH + 16 * i
	kitAt("lobby_wall_pier_high", at(x, HIGH_WALL_Z, 0))
	if i < 8 then
		kitAt("lobby_wall_high", at(x + 8, HIGH_WALL_Z, i % 2 * 180)) -- every other section turned round
	end
end

---------------------------------------------------------------- Mission 1: landmarks
-- The trees placed here are registered with the forest below, so its trees keep their distance.
local trees = {} -- {x, z, kind, trunk radius}
local treeGrid = {}
local function nearTree(x, z, spacing)
	local cx, cz, reach = math.floor(x / 16), math.floor(z / 16), math.ceil(spacing / 16)
	for gx = cx - reach, cx + reach do
		for gz = cz - reach, cz + reach do
			for _, t in ipairs(treeGrid[key(gx, gz)] or {}) do
				if (t[1] - x) ^ 2 + (t[2] - z) ^ 2 < spacing * spacing then
					return true
				end
			end
		end
	end
	return false
end
local function addTree(kind, x, z, scale, leafColor, random)
	random = random or rng
	local cf = at(x, z, random:NextNumber(0, 360))
	local model = put(Kit.tree(kind, cf, { scale = scale, seed = random:NextInteger(1, 1000000), leafColor = leafColor }), "Forest")
	local t = { x, z, kind, 2.8 * scale, model }
	table.insert(trees, t)
	local k = key(math.floor(x / 16), math.floor(z / 16))
	treeGrid[k] = treeGrid[k] or {}
	table.insert(treeGrid[k], t)
end
local function petals(cx, cz, count, r0, r1)
	for _ = 1, count do
		local a, r = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(r0, r1)
		place("lc_bloom_fallen_petals", "Foliage", cx + math.cos(a) * r, cz + math.sin(a) * r, rng:NextNumber(0, 360))
	end
end

-- The old grove between the two forks: a ring of tall oaks round a blossom tree.
local GROVE_X, GROVE_Z = 2, -152
addTree("blossom", GROVE_X, GROVE_Z, 1.55)
petals(GROVE_X, GROVE_Z, 9, 3, 11)
rock(GROVE_X + 5, GROVE_Z + 4, 1.3)
for k = 0, 4 do
	local a = math.rad(k * 72 + 20)
	local x, z = GROVE_X + math.cos(a) * 15, GROVE_Z + math.sin(a) * 15
	if trailEdge(x, z) > 9 then
		addTree("tall_oak", x, z, 1.75)
	end
end
keep(GROVE_X, GROVE_Z, 20)

-- Blossom trees mark the slime clearing and the tower nook.
addTree("blossom", 28, -74, 1.45)
petals(28, -74, 6, 3, 9)

-- Ruins: a ruined keep wall splits the way in two, one golem on each side; broken piers ring the plaza.
local north = pier(true, "Stonework", 0, -310, 0, true) -- banner towards players arriving from the glade
local south = pier(true, "Stonework", 0, -342, 180, true)
bay("lc_wall_crenellated_bay", "Stonework", 0, -310, 0, -342)
ivy(north, true, 90, "Stonework")
ivy(south, true, -90, "Stonework")
for k = 0, 9 do
	local a = math.rad(k * 36 + 8)
	local x, z = math.cos(a) * 27, -320 + math.sin(a) * 27
	if trailEdge(x, z) > 4 and dist(x, z, 0, -310) > 12 and dist(x, z, 0, -342) > 12 then
		local cf = pier(k % 4 == 1, "Stonework", x, z, faceYaw(x, z, 0, -320) + rng:NextNumber(-8, 8), false)
		if k % 3 == 0 then
			ivy(cf, k % 4 == 1, 180, "Stonework")
		end
	end
end

-- Tower nook: the stump of a watchtower and a blossom tree, off the east path.
local tower = pier(true, "Stonework", 52, -357, 25, false)
ivy(tower, true, 200, "Stonework")
pier(false, "Stonework", 44, -362, 10, false)
rock(39, -362, 1.4)
addTree("blossom", 57, -342, 1.3)
petals(55, -346, 5, 2, 7)

-- The gorge: boulder outcrops the trail winds between, and rocks among the trees on both sides.
local function fittedRock(x, z, scale) -- as big as fits beside the trail
	while scale > 1.6 and trailEdge(x, z) < 2.6 * scale + 1 do
		scale -= 0.3
	end
	if scale > 1.6 then
		rock(x, z, scale)
	end
end
for _, outcrop in ipairs({ { 8, -380 }, { -14, -416 } }) do
	fittedRock(outcrop[1], outcrop[2], 4.6)
	fittedRock(outcrop[1] + 6, outcrop[2] - 5, 3.2)
	fittedRock(outcrop[1] - 5, outcrop[2] + 4, 2.4)
end
local boulders = 0
for _ = 1, 400 do
	if boulders >= 12 then
		break
	end
	local x, z = rng:NextNumber(-60, 60), rng:NextNumber(-440, -356)
	local scale = rng:NextNumber(2.2, 4.4)
	if math.abs(x) > 20 and trailEdge(x, z) > 3 + 2.6 * scale and clearOf(x, z, 2.6 * scale) then
		rock(x, z, scale)
		boulders += 1
	end
end

-- Guardian court: a ring of tall bannered piers round the paved court, open where the trail comes in and
-- towards the end gate.
for k = 0, 9 do
	local a = math.rad(k * 36 + 18)
	local x, z = math.cos(a) * 33, -452 + math.sin(a) * 33
	if trailEdge(x, z) > 5 and not (math.abs(x) < 14 and z < -452) then
		pier(true, "Stonework", x, z, faceYaw(x, z, 0, -452), true)
	end
end

-- The end wall: crenellated bays between tall piers right across the strip; the bay between the two
-- bannered piers in the middle is the sealed gate (Mission 2 does not exist yet).
local wallXs = { -80, -48, -16, 16, 48, 80 }
for k, x in ipairs(wallXs) do
	pier(true, "Stonework", x, END_GATE_Z, 0, x == -16 or x == 16)
	if k < #wallXs then
		bay("lc_wall_crenellated_bay", "Stonework", x, END_GATE_Z, wallXs[k + 1], END_GATE_Z)
	end
end
for x = -88, 88, 8 do
	keep(x, END_GATE_Z, 6)
end

-- Cliffs of great boulders behind the end wall close the view.
for x = -132, 132, 20 do
	rock(x + rng:NextNumber(-4, 4), -522 + rng:NextNumber(-3, 3), rng:NextNumber(7, 9.5), "Cliffs")
end

-- A few stones in the hollows and along the forest floor.
rock(-46, -142, 1.5)
rock(-50, -272, 1.7)
local stones = 0
for _ = 1, 600 do
	if stones >= 16 then
		break
	end
	local x, z = rng:NextNumber(-58, 58), rng:NextNumber(-350, -60)
	local scale = rng:NextNumber(1, 2.2)
	if trailEdge(x, z) > 5 and clearOf(x, z, 4) then
		rock(x, z, scale)
		stones += 1
	end
end

---------------------------------------------------------------- the forest
-- Big trees stand apart, so the ground between them is open and walkable; a closer tree line hides the
-- side walls. Spruces grow round the frost glade (frosted near it) and in the gorge, oaks elsewhere.
local function frostness(x, z)
	return math.max(1 - (dist(x, z, 0, -214) - 44) / 30, 1 - (dist(x, z, -44, -264) - 20) / 16)
end
local function species(x, z)
	if rng:NextNumber() < frostness(x, z) then
		return "spruce", rng:NextNumber(1.3, 1.6), FROST_LEAF
	end
	local roll = rng:NextNumber()
	if (z < -160 and z > -300) or (z < -350 and z > -445) then
		if roll < 0.55 then
			return "spruce", rng:NextNumber(1.3, 1.65)
		elseif roll < 0.8 then
			return "tall_oak", rng:NextNumber(1.4, 1.7)
		end
		return "oak", rng:NextNumber(1.45, 1.75)
	end
	if roll < 0.42 then
		return "oak", rng:NextNumber(1.45, 1.8)
	elseif roll < 0.82 then
		return "tall_oak", rng:NextNumber(1.4, 1.75)
	end
	return "spruce", rng:NextNumber(1.3, 1.6)
end
local function spacingAt(x, z)
	local ax = math.abs(x)
	if z < GATE_Z and z > END_Z and ax > 54 and ax < 76 then
		return 14 -- tree line along the side walls
	elseif ax >= 76 or z >= GATE_Z or z <= END_Z then
		return 19 -- out of reach: seen only between the trunks
	end
	return 22 + 14 * noise(x, z, 60, 9.3) -- groves and open stands: about 15 to 29 studs apart
end
for _ = 1, 16000 do
	local x, z = rng:NextNumber(-126, 126), rng:NextNumber(-556, 108)
	local kind, scale, leaf = species(x, z)
	local r = 2.8 * scale
	if clearOf(x, z, r) and trailEdge(x, z) > 4 + r and not nearTree(x, z, spacingAt(x, z)) then
		addTree(kind, x, z, scale, leaf)
	end
end
-- Younger trees between them, inside the play area only.
for _ = 1, 5000 do
	local x, z = rng:NextNumber(-56, 56), rng:NextNumber(-490, -46)
	if frostness(x, z) < 0.2 and clearOf(x, z, 3.5) and trailEdge(x, z) > 7 and not nearTree(x, z, 13) and rng:NextNumber() < 0.5 then
		addTree("young", x, z, rng:NextNumber(1.05, 1.3))
	end
end
-- The lobby reaches further south than the edge the forest was scattered round (FOREST_Z1): take out the trees
-- standing in the extension, then close the new south edge with trees of its own numbers (edgeRng), so nothing
-- in Mission 1 moves.
for i = #trees, 1, -1 do
	local t = trees[i]
	if inLobby(t[1], t[2], t[4] + 2) then
		t[5]:Destroy()
		table.remove(trees, i)
		local cell = treeGrid[key(math.floor(t[1] / 16), math.floor(t[2] / 16))]
		table.remove(cell, table.find(cell, t))
	end
end
local edgeRng = Random.new(31)
for _ = 1, 800 do
	local x, z = edgeRng:NextNumber(-126, 126), edgeRng:NextNumber(LOBBY_Z1, LOBBY_Z1 + 40)
	local roll = edgeRng:NextNumber()
	local kind = roll < 0.42 and "oak" or (roll < 0.82 and "tall_oak" or "spruce")
	local scale = edgeRng:NextNumber(1.4, 1.75)
	local r = 2.8 * scale
	if clearOf(x, z, r, LOBBY_Z1) and not nearTree(x, z, 14) then -- as close as the tree line along the side walls
		addTree(kind, x, z, scale, nil, edgeRng)
	end
end

-- Grass at the feet of the trees and rocks in the play area, on meadow only.
local function meadowAt(x, z)
	return cornerMaterial(x, z) == M
end
local tufts = 0
local function tuftsAround(x, z, r, chance)
	if math.abs(x) > HALF_WIDTH - 2 or z > GATE_Z - 4 or z < END_Z + 8 or rng:NextNumber() > chance then
		return
	end
	for _ = 1, rng:NextInteger(1, 2) do
		local a, d = rng:NextNumber(0, 2 * math.pi), r + rng:NextNumber(0.8, 2.6)
		local tx, tz = x + math.cos(a) * d, z + math.sin(a) * d
		if meadowAt(tx, tz) and trailEdge(tx, tz) > 1.5 then
			place("lc_grass_meadow_tuft", "Foliage", tx, tz, rng:NextNumber(0, 360), { scale = rng:NextNumber(0.9, 1.3) })
			tufts += 1
		end
	end
end
for _, t in ipairs(trees) do
	tuftsAround(t[1], t[2], t[4], 0.5)
end
for _, r in ipairs(rocks) do
	tuftsAround(r[1], r[2], r[3], 0.6)
end

---------------------------------------------------------------- lobby greenery and glow
-- Big oaks frame the lobby's north corners and the map pack's autumn maples its south corners; the pack's weeping
-- willow leans over the pond. White flowers dot the lawns, bushes sit along the edges.
for _, t in ipairs({ { -52, -24, 1.35 }, { 52, -24, 1.4 } }) do
	put(Kit.tree("tall_oak", at(t[1], t[2], lobbyRng:NextNumber(0, 360)), { scale = t[3], seed = lobbyRng:NextInteger(1, 1000000) }), "Lobby")
	edge(t[1], t[2], 2.8 * t[3] + 1)
end
for _, t in ipairs({ { 54, 84, 150 } }) do -- the south-west one went on 2026-12-11, for the training ground
	packAt("Autumn Maple", at(t[1], t[2], t[3]), { scale = 2.6 }) -- about 40 tall and 30 across
	edge(t[1], t[2], 7)
end
packAt("Weeping Willow", at(50, 47, 200), { scale = 2.6 })
edge(50, 47, 7)
local function onWalk(x, z, pad)
	for _, w in ipairs(WALKS) do
		if x > w[1] - pad and x < w[3] + pad and z > w[2] - pad and z < w[4] + pad then
			return true
		end
	end
	return false
end
local function lawnFree(x, z, r)
	if math.abs(x) > HALF_WIDTH - 5 or z < GATE_Z + 6 or z > LOBBY_Z1 - 5 then -- clear of the wall
		return false
	end
	if inWater(x, z, r + 1) or onWalk(x, z, r + 1) then
		return false
	end
	for _, d in ipairs({ { 0, 0 }, { r, 0 }, { -r, 0 }, { 0, r }, { 0, -r } }) do
		if cornerMaterial(x + d[1], z + d[2]) ~= M then
			return false
		end
	end
	for _, b in ipairs(lobbyBusy) do
		if dist(x, z, b[1], b[2]) < b[3] + r then
			return false
		end
	end
	return true
end
local flowers, bushes = 0, 0
for _ = 1, 3000 do
	if flowers >= 44 then
		break
	end
	local x, z = lobbyRng:NextNumber(-61, 61), lobbyRng:NextNumber(-30, LOBBY_Z1 - 3)
	if lawnFree(x, z, 2.5) then
		kitAt("flower_patch", at(x, z, lobbyRng:NextNumber(0, 360)), { scale = lobbyRng:NextNumber(1.2, 1.6) })
		busy(x, z, 3)
		flowers += 1
	end
end
for _ = 1, 3000 do
	if bushes >= 14 then
		break
	end
	local x, z = lobbyRng:NextNumber(-61, 61), lobbyRng:NextNumber(-30, LOBBY_Z1 - 3)
	local edge = math.abs(x) > 50 or z > LOBBY_Z1 - 14 or z < -22
	if edge and lawnFree(x, z, 3) then
		kitAt("bush", at(x, z, lobbyRng:NextNumber(0, 360)), { scale = lobbyRng:NextNumber(1.1, 1.5) })
		busy(x, z, 4)
		bushes += 1
	end
end
for _ = 1, 40 do -- grass at the foot of the trees, the wall's piers and the cliffs
	local b = edges[lobbyRng:NextInteger(1, #edges)]
	local a = lobbyRng:NextNumber(0, 2 * math.pi)
	local x, z = b[1] + math.cos(a) * (b[3] + 0.5), b[2] + math.sin(a) * (b[3] + 0.5)
	if lawnFree(x, z, 1) then
		place("lc_grass_meadow_tuft", "Lobby", x, z, lobbyRng:NextNumber(0, 360), { scale = lobbyRng:NextNumber(0.8, 1.1) })
	end
end

-- Glow: in the lobby only the pink crystals and the mission gate's portal glow: its surface, swirl and gold trim
-- (the owner asked for a glowing portal on 2026-12-08). Every other Neon part (lantern glass, the map pack's lamps) is
-- matt. The only lights are the crystals' own, one in the tallest crystal of each cluster and planter (glass round a
-- glowing core since 2026-12-08); the portal's light comes with its animation, made by the client (PortalEffects.luau).
local GLOW = Kit.palette.crystal_pink
local PORTAL_GLOW = {}
for _, name in ipairs({ "portal_violet", "swirl_outer", "swirl_mid", "swirl", "swirl_light", "trim_glow" }) do
	PORTAL_GLOW[Kit.palette[name]:ToHex()] = true
end
for _, d in ipairs(group("Lobby"):GetDescendants()) do
	if d:IsA("Light") and not (d.Parent:IsA("BasePart") and d.Parent.Color == GLOW) then -- crystals keep their light
		d:Destroy()
	elseif d:IsA("BasePart") and d.Material == Enum.Material.Neon and d.Color ~= GLOW
		and not (d:IsDescendantOf(gate) and PORTAL_GLOW[d.Color:ToHex()]) then
		d.Material = Enum.Material.SmoothPlastic
	end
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
-- The lobby and Mission 1 share the side walls. The wall behind the mission gate keeps them apart, so the portal is
-- the way into Mission 1; players come back by respawning (until mission end gates teleport).
wall(-HALF_WIDTH, LOBBY_Z1, HALF_WIDTH, LOBBY_Z1)
wall(-HALF_WIDTH, LOBBY_Z1, -HALF_WIDTH, END_Z)
wall(HALF_WIDTH, LOBBY_Z1, HALF_WIDTH, END_Z)
wall(-HALF_WIDTH, GATE_Z - 1, HALF_WIDTH, GATE_Z - 1)
wall(-HALF_WIDTH, END_Z, HALF_WIDTH, END_Z)

-- Where spells may be cast (src/ReplicatedStorage/Spellsmith/CastZones.luau reads these): nowhere in the lobby's box
-- except on the training ground's square lawn.
group("Lobby"):SetAttribute("NoCastMin", Vector3.new(-HALF_WIDTH, -50, GATE_Z - 1))
group("Lobby"):SetAttribute("NoCastMax", Vector3.new(HALF_WIDTH, 200, LOBBY_Z1))
group("Lobby"):SetAttribute("CastCentre", Vector3.new(YARD_X, 0, YARD_Z))
group("Lobby"):SetAttribute("CastHalf", Vector3.new(YARD_HALF, 0, YARD_HALF))

---------------------------------------------------------------- spawn and enemy markers
local spawn = Instance.new("SpawnLocation")
spawn.Name = "SpawnLocation"
spawn.Anchored = true
spawn.Size = Vector3.new(8, 0.2, 8)
spawn.CFrame = CFrame.new(SPAWN_X, 0.05, SPAWN_Z) -- on the sigil, facing -Z: the mission gate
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
marker("Dummy", YARD_X, YARD_Z, frontYaw(YARD_X, YARD_Z, SPAWN_X, YARD_Z)) -- the training ground, facing its gap and the spawn
markers.Parent = workspace

---------------------------------------------------------------- lighting: the lobby's
-- The place's own Lighting is the lobby's: the owner's settings of 2026-12-11, a bright pink-lilac afternoon under the
-- "Strawberry Cream Cloudlight Sky", with fog instead of haze. A mission's own look (Mission 1: the forest afternoon
-- this section set until then) is in Config.Missions[n].look; the client swaps it in during a run (MissionLook.luau).
Lighting.ClockTime = 14
Lighting.GeographicLatitude = 40
Lighting.Brightness = 2
Lighting.Ambient = Color3.fromRGB(200, 160, 225)
Lighting.OutdoorAmbient = Color3.fromRGB(125, 100, 150)
Lighting.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
Lighting.ColorShift_Top = Color3.fromRGB(215, 190, 135)
Lighting.EnvironmentDiffuseScale = 0.3
Lighting.EnvironmentSpecularScale = 0.25
Lighting.ShadowSoftness = 0.2
Lighting.FogColor = Color3.fromRGB(200, 170, 250)
Lighting.FogStart = 0
Lighting.FogEnd = 2500
-- Technology can only be set where the script has plugin rights (the command bar); through the MCP it is refused, and
-- then it is set by hand in Lighting's properties.
if not pcall(function()
	Lighting.Technology = Enum.Technology.ShadowMap
end) then
	warn("build_map: set Lighting.Technology to ShadowMap by hand")
end
for _, d in ipairs(Lighting:GetChildren()) do
	if d:IsA("Atmosphere") or d:IsA("Sky") then
		d:Destroy() -- an Atmosphere hides the fog; the sky is made below
	end
end
local sky = Instance.new("Sky")
sky.Name = "LobbySky" -- "Strawberry Cream Cloudlight Sky", Creator Store asset 112182890716234
sky.SkyboxBk = "rbxassetid://80403614505548"
sky.SkyboxDn = "rbxassetid://123775700302282"
sky.SkyboxFt = "rbxassetid://70765772046863"
sky.SkyboxLf = "rbxassetid://82070602707442"
sky.SkyboxRt = "rbxassetid://136670714341236"
sky.SkyboxUp = "rbxassetid://124610619629033"
sky.SunAngularSize = 0
sky.MoonAngularSize = 11
sky.Parent = Lighting
local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect", Lighting)
bloom.Intensity = 0.25
bloom.Size = 24
bloom.Threshold = 1.8
local rays = Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect", Lighting)
rays.Intensity = 0.07
rays.Spread = 0.6
local grade = Lighting:FindFirstChild("Grade") or Lighting:FindFirstChild("ForestGrade") or Instance.new("ColorCorrectionEffect", Lighting)
grade.Name = "Grade" -- MissionLook.luau finds it by this name
grade.Brightness = 0.05
grade.Contrast = 0.1
grade.Saturation = 0.15
grade.TintColor = Color3.fromRGB(255, 249, 240)
local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
if dof then
	dof.Enabled = false
end
local clouds = workspace.Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds", workspace.Terrain)
clouds.Cover = 0.5
clouds.Density = 0.55

local parts, neon = 0, 0
for _, d in ipairs(map:GetDescendants()) do
	if d:IsA("BasePart") then
		parts += 1
		if d.Material == Enum.Material.Neon then
			neon += 1
		end
	end
end
local kinds = {}
for _, t in ipairs(trees) do
	kinds[t[3]] = (kinds[t[3]] or 0) + 1
end
local inside = 0
for _, t in ipairs(trees) do
	if math.abs(t[1]) < HALF_WIDTH and t[2] < GATE_Z and t[2] > END_Z then
		inside += 1
	end
end
local studded = 0
for _, d in ipairs(map:GetDescendants()) do
	if d:IsA("BasePart") and d.MaterialVariant == Kit.STUDS then
		studded += 1
	end
end
return string.format("models=%d parts=%d studded=%d neon=%d trees=%d (in play %d; oak %d, tall_oak %d, spruce %d, young %d, blossom %d) rocks=%d tufts=%d markers=%d lobby: flowers=%d bushes=%d",
	placedCount, parts, studded, neon, #trees, inside, kinds.oak or 0, kinds.tall_oak or 0, kinds.spruce or 0, kinds.young or 0, kinds.blossom or 0,
	#rocks, tufts, #markers:GetChildren(), flowers, bushes)
