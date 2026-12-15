-- Generates the Spellsmith lobby from Lantern Court and box-kit assets: the spawn ground and the training wing's four
-- yards, the stream and pond (Terrain water), the mission gate on its stairs with the portal, the Spells Market and
-- Wands & Staffs, the walls, and the forest round it. Also places the player spawn, the training dummies' markers, the stud
-- material and the lobby's lighting. The world is NOT stored as an asset; this script is the lobby. Change it here,
-- re-run it, and record the change in the wiki (wiki/entities/lobby.md, wiki/entities/lobby-layout-plan.md).
--
-- The missions are not built here. Mission1B (Mission 1, "Forest Path", since it moved to x 3000) and Mission2 were
-- made in Studio and live only in the place, in Map.Mission1B and Map.Mission2, with their enemy markers in
-- EnemySpawns. The first Mission 1, built by this script north of the lobby and later moved to z -3000, was deleted
-- on 2026-12-11 (wiki/concepts/missions.md).
--
-- Needs ServerStorage.Spellsmith.Kit (studio/import_scripts.luau or Rojo puts it there) and the Lantern Court
-- library at ServerStorage.Spellsmith.LanternCourt (it lives only in the place). The lobby's stream, pond, bridge,
-- paths, gate stairs and some of its trees come from the owner's bought map pack, copied into
-- ServerStorage.Spellsmith.StuddedPack ("1000+ Studded Map Pack" by @EmperorDrJack; its licence forbids sharing
-- the pieces, so they too live only in the place: wiki/entities/studded-map-pack.md).
-- Run in Studio, Edit mode: through the Roblox Studio MCP `execute_luau` tool or pasted into the command bar.
-- Safe to re-run: it rebuilds only what it makes (Map.Lobby, the loose parts and models in Map.Ground, Map.Forest
-- and Map.Bounds, the Dummy markers, SpawnLocation) and leaves the mission folders and their markers alone.
local Lighting = game:GetService("Lighting")
-- require a fresh copy: Studio caches a module's first result for the whole edit session, so freshly
-- imported code would otherwise be ignored
local Kit = require(game:GetService("ServerStorage").Spellsmith.Kit:Clone())
-- the Cape Hall's pieces and the capes' names (since 2026-12-14)
local CapeHall = require(game:GetService("ServerStorage").Spellsmith.CapeHall:Clone())
local Config = require(game:GetService("ReplicatedStorage").Spellsmith.Config:Clone())

for _, name in ipairs({ "Baseplate", "Arena", "SpawnLocation" }) do
	local old = workspace:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end
-- what this script made last time: the lobby folder, and the loose pieces (not the mission subfolders) of the shared
-- groups; and the training dummy's marker
local oldMap = workspace:FindFirstChild("Map")
if oldMap then
	local oldLobby = oldMap:FindFirstChild("Lobby")
	if oldLobby then
		oldLobby:Destroy()
	end
	for _, name in ipairs({ "Ground", "Forest", "Bounds" }) do
		local f = oldMap:FindFirstChild(name)
		for _, c in ipairs(f and f:GetChildren() or {}) do
			if not c:IsA("Folder") then
				c:Destroy()
			end
		end
	end
end
local oldMarkers = workspace:FindFirstChild("EnemySpawns")
for _, m in ipairs(oldMarkers and oldMarkers:GetChildren() or {}) do
	if m.Name == "Dummy" then
		m:Destroy()
	end
end
pcall(function()
	-- Instance streaming, since 2026-12-12 (wiki/concepts/architecture.md): the place holds the lobby, both missions and
	-- the Battle Arena, some 180,000 instances, and a client gets only what is near its character. The scripts that
	-- need far things whole have them made Persistent (Main.server.luau); every long move streams the place in first.
	-- Until then it was off: "compact world: everything is always loaded".
	workspace.StreamingEnabled = true
	workspace.StreamingMinRadius = 128 -- the spawn's surroundings, the markets and the gate, before anything else
	workspace.StreamingTargetRadius = 1024
	workspace.StreamOutBehavior = Enum.StreamOutBehavior.Opportunistic -- far areas (the missions, the arena) leave again
	workspace.StreamingIntegrityMode = Enum.StreamingIntegrityMode.PauseOutsideLoadedArea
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
local GATE_Z = -40 -- the back of the lobby: the mission gate's back wall
local LOBBY_Z1 = 96 -- the lobby's south edge (80 until the stream came; see FOREST_Z1)
local FOREST_Z1 = 80 -- the forest is scattered round the lobby's first south edge, so Mission 1's random trees stay
-- exactly where they were; trees that land in the lobby's later extension are taken out again after the scatter
local HALF_WIDTH = 64 -- the lobby: x from -64 to 64

-- The lobby (wiki/entities/lobby-layout-plan.md). Coordinates (x, z) in studs; -Z, the gate, is north.
-- South of the stream (the owner, 2026-12-11): the east 60% is a ground of loam ("sand") with a thin border of lawn,
-- and the spawn in the middle of it. West of it the training wing (the owner, 2026-12-12): the lobby's south-west
-- corner grown west and south, with four long training grounds in two rows of two, every gate on a lane of loam that
-- runs west from the spawn ground between the rows.
local SAND_X0, SAND_Z0, SAND_X1, SAND_Z1 = -8, 40, 56, 88 -- tile corners of loam; one tile of lawn round it to the
-- walls and the stream, and a loam neck (x -8 to 8, z 32 to 40) up to the bridge
local SAND_GRASS = { { 50, 47, 8 }, { 54, 84, 8 } } -- {x, z, r}: lawn kept round the willow's and the maple's trunks
local SPAWN_X, SPAWN_Z = 24, 64 -- the spawn sigil, in the middle of the loam
-- The Cape Hall (since 2026-12-14; the capes' podium stood at (46, 67) on the spawn ground before): the lobby's east
-- wing, x 64 to 192 and z 32 to 96, reached through an arch in the east wall straight east of the spawn. Its pieces are
-- CapeHall.luau's; its ground is paved (lobbyMaterial), walled, bounded and cleared of trees here.
local EAST_X0, EAST_Z0, EAST_X1, EAST_Z1 = CapeHall.X0, CapeHall.Z0, CapeHall.X1, CapeHall.Z1
local GATE_SCALE = 1.25 -- the mission gate's size: its landing is 8.1 up, level with the dais wings
local GATE_CENTRE_Z = -32 -- the portal's surface; the gate fills z -40 to -20
-- The training wing: x -176 to 0, z 32 to 160, walled. With the lobby's first box (x -64 to 64, z -40 to 96) it makes
-- an L; inLobby is the two boxes together.
local WING_X0, WING_Z0, WING_X1, WING_Z1 = -176, 32, 0, 160
local LANE_Z = 96 -- the training lane's centre line: loam tile corners x -160 to -8, z 88 to 104 (lobbyMaterial)
-- The training grounds (kit.py's training_long), each with a training dummy in the middle and its gate turned to the
-- lane: the north row's gates face south, the south row's north. Each lawn is 69 along its gate side and 45 deep
-- (YARD_HALF_X, YARD_HALF_Z); in the lobby spells work only on these lawns (CastZones.luau). The first stands where the
-- square yard stood (x -59 to -14, z 41.5 to 86.5, until 2026-12-12), its east edge on the same line.
local YARD_HALF_X, YARD_HALF_Z = 34.5, 22.5
local YARDS = { -- {x, z}: the centres; lawns x -83 to -14 and -162 to -93, z 41.5 to 86.5 and 105.5 to 150.5
	{ -48.5, 64 },
	{ -127.5, 64 },
	{ -48.5, 128 },
	{ -127.5, 128 },
}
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
local ARRIVAL = CFrame.new(3000, 3.5, -2952) -- where the portal puts players: Mission1B's trail head (made in Studio),
-- facing -Z; MissionService uses a mission folder's own Arrival attribute first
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
local function inMain(x, z, pad, z1) -- the lobby's first box, without the training wing
	pad = pad or 0
	return math.abs(x) <= HALF_WIDTH + pad and z >= GATE_Z - pad and z <= (z1 or LOBBY_Z1) + pad
end
local function inWing(x, z, pad)
	pad = pad or 0
	return x >= WING_X0 - pad and x <= WING_X1 + pad and z >= WING_Z0 - pad and z <= WING_Z1 + pad
end
local function inEast(x, z, pad) -- the Cape Hall's wing
	pad = pad or 0
	return x >= EAST_X0 - pad and x <= EAST_X1 + pad and z >= EAST_Z0 - pad and z <= EAST_Z1 + pad
end
local function inLobby(x, z, pad, z1)
	return inMain(x, z, pad, z1) or inWing(x, z, pad) or inEast(x, z, pad)
end
local function inYard(x, z, pad) -- on a training ground's lawn, or within pad of it
	pad = pad or 0
	for _, y in ipairs(YARDS) do
		if math.abs(x - y[1]) <= YARD_HALF_X + pad and math.abs(z - y[2]) <= YARD_HALF_Z + pad then
			return true
		end
	end
	return false
end


---------------------------------------------------------------- helpers
local map = workspace:FindFirstChild("Map") or Instance.new("Folder")
map.Name = "Map"
map.Parent = workspace
local groups = {}
local function group(name) -- the Map folder of that name, made if missing (the mission subfolders stay in them)
	if not groups[name] then
		local f = map:FindFirstChild(name) or Instance.new("Folder")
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

-- Spots no tree trunk may stand in: {x, z, r}
local keepClear = {}
local function keep(x, z, r)
	table.insert(keepClear, { x, z, r })
end
-- wing: keep out of the training wing too. The forest's first two scatters leave it out, so their trees fall where
-- they did before the wing; the ones standing in it are taken out after them (the forest, below).
local function clearOf(x, z, r, z1, wing)
	if inMain(x, z, r + 2, z1 or FOREST_Z1) or (wing and inWing(x, z, r + 2)) then
		return false -- the lobby has its own trees
	end
	for _, c in ipairs(keepClear) do
		if dist(x, z, c[1], c[2]) < c[3] + r then
			return false
		end
	end
	return true
end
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
	if x > EAST_X0 and inEast(x, z) then
		return P -- the Cape Hall: paved from its arch to the altar (since 2026-12-14)
	end
	if math.abs(x) <= 8 and z >= 32 and z <= 40 then
		return L -- the neck from the bridge to the spawn ground
	end
	if x >= WING_X0 + 16 and x <= -8 and math.abs(z - LANE_Z) <= 8 then
		return L -- the training lane, from the spawn ground's south-west corner west between the yards' gates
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
	end
	return M -- meadow round the lobby
end

local I0, I1, J0, J1 = -27, 30, -20, 25 -- corner index range: x = 8i from -216 to 240, z = 8j from -160 to 200
local function tiled(x, z) -- tile centres that get a tile: the lobby, its forest belt and the backdrop behind its
	-- back wall (x -128 to 128, z -160 to 136), and the training wing with a belt of 40 studs round it
	return (math.abs(x) < 128 and z > -160 and z < 136) or inWing(x, z, 40) or inEast(x, z, 40)
end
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
		if inWater(x, z) or not tiled(x, z) then
			-- a map pack water tile covers this one (lobby section), or the haze-hidden slab does
		elseif lo == hi then
			local name = BASE_TILE[lo]
			local tr = Random.new(key(i, j)) -- each tile its own numbers: a change elsewhere never reshuffles it
			if lo == L and tr:NextNumber() < 0.14 then
				name = "lc_tile_gravelly_loam"
			elseif lo == P and tr:NextNumber() < (inLobby(x, z) and 0.03 or 0.06) then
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
slab(-350, -300, 350, HOLE_Z0)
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

-- The Cape Hall (CapeHall.luau; wiki/entities/wizard-capes.md), since 2026-12-14: twenty stands in two rows, the arch,
-- the carpet, the Rebirth Altar, the leaderboards and the shop's displays. CapeService floats a cape over each stand
-- (Stand_<cape id>). Until then the capes' podium (kit.py's cape_podium) stood on the loam east of the spawn at (46, 67).
CapeHall.build(Kit, Config.Capes, group("Lobby"))
for _, b in CapeHall.BOARDS do
	busy(b[2], b[3], 8)
end

-- The training grounds in the training wing, west of the spawn ground: kit.py's fenced, checkered long yard without
-- its dummy, its gap (the gate) turned to the lane. The game's dummies (enemy records, EnemyService.luau) stand in the
-- middles at the Dummy markers (below). Spells pass through the fences (SpellsPass: SpellService's wall test skips
-- them; CanQuery cannot be switched off on a part players collide with), so Test Spell reaches a dummy from outside.
for i, y in ipairs(YARDS) do
	local yard = kitAt("training_long", CFrame.new(y[1], -YARD_SINK, y[2]) * CFrame.Angles(0, math.rad(frontYaw(y[1], y[2], y[1], LANE_Z)), 0))
	yard.Name = "TrainingGround" .. i
	for _, p in ipairs(yard:GetDescendants()) do
		if p:IsA("BasePart") and p.Position.Y > 0.35 - YARD_SINK then -- above the lawn: posts, rails, dressing
			p:SetAttribute("SpellsPass", true)
		end
	end
end

-- Edges: the lobby wall round the lobby and its training wing, in front of the invisible walls (bounds, below), and
-- the high wall behind the gate; the waterfall stands against the west wall. (The corner cliffs went on 2026-12-08.)
-- The lobby wall (kit.py's lobby_wall and lobby_wall_pier, in the gate's stone): 9.8 high, piers 12.9, so a player
-- cannot jump onto it (a jump is 7.2); the invisible walls behind it are 60 high. It runs from z = -32 round the
-- lobby, a pier every 16 studs: down the west side to the stream's bank, round the training wing, along the south
-- edge of the spawn ground and up the east side. One more section in each north corner runs on to the high wall, so
-- the stone is unbroken all round. Every other section is turned round, so the blocks' pattern does not repeat: which
-- ones goes by where a section stands, so the sections that stood before the wing kept their turn.
local WALL_N = -32 -- the side walls' last pier before the corner section
local function wallRun(x1, z1, x2, z2, nx, nz, lastPier, noFirstPier) -- (nx, nz): towards the lobby; a run places
	-- its first pier unless noFirstPier (another run's, or the Cape Hall arch's, stands there)
	local n = math.round(dist(x1, z1, x2, z2) / 16)
	for i = 0, n do
		local x, z = x1 + (x2 - x1) * i / n, z1 + (z2 - z1) * i / n
		if (i < n or lastPier) and not (i == 0 and noFirstPier) then
			kitAt("lobby_wall_pier", at(x, z, 0))
			edge(x, z, 2.4)
		end
		if i < n then
			local mx, mz = x + (x2 - x1) / n / 2, z + (z2 - z1) / n / 2
			local turned = math.round(((x1 == x2 and mz or mx) - 8) / 16) % 2 == 0
			kitAt("lobby_wall", at(mx, mz, frontYaw(mx, mz, mx + nx, mz + nz) + (turned and 180 or 0)))
		end
	end
end
-- round the lobby from the north-west corner; each corner's pier belongs to the run that starts there
wallRun(-HALF_WIDTH, WALL_N, -HALF_WIDTH, WING_Z0, 1, 0) -- the west side, to the stream's south bank
wallRun(-HALF_WIDTH, WING_Z0, WING_X0, WING_Z0, 0, 1) -- the training wing: its north side, west of the waterfall
wallRun(WING_X0, WING_Z0, WING_X0, WING_Z1, 1, 0) -- its west side
wallRun(WING_X0, WING_Z1, WING_X1, WING_Z1, 0, -1) -- its south side
wallRun(WING_X1, WING_Z1, WING_X1, LOBBY_Z1, -1, 0) -- its east side, behind the training lane's south row
wallRun(WING_X1, LOBBY_Z1, HALF_WIDTH, LOBBY_Z1, 0, -1) -- the spawn ground's south edge
-- the east side, opened between z 48 and 80 for the Cape Hall's arch (whose piers stand at both ends of the gap)
wallRun(HALF_WIDTH, LOBBY_Z1, HALF_WIDTH, CapeHall.ENTRY_Z1, -1, 0) -- z 96 to 80
wallRun(HALF_WIDTH, CapeHall.ENTRY_Z0, HALF_WIDTH, WALL_N, -1, 0, true, true) -- z 48 to -32, the gap's pier the arch's
-- the Cape Hall's wing round to the lobby's south-east corner: its north side, east end and south side
wallRun(EAST_X0, EAST_Z0, EAST_X1, EAST_Z0, 0, 1, true, true)
wallRun(EAST_X1, EAST_Z0, EAST_X1, EAST_Z1, -1, 0, true, true)
wallRun(EAST_X1, EAST_Z1, EAST_X0, EAST_Z1, 0, -1, false, true)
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

---------------------------------------------------------------- trees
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
---------------------------------------------------------------- the forest round the lobby
-- Big trees stand apart round the lobby, on all sides and behind its back wall, seen over the walls and between the
-- trunks; a closer line along the south wall. Oaks and tall oaks, a few spruces. (Until 2026-12-11 this was the
-- forest of the first Mission 1 too, and reached z -556.)
local function species()
	local roll = rng:NextNumber()
	if roll < 0.42 then
		return "oak", rng:NextNumber(1.45, 1.8)
	elseif roll < 0.82 then
		return "tall_oak", rng:NextNumber(1.4, 1.75)
	end
	return "spruce", rng:NextNumber(1.3, 1.6)
end
for _ = 1, 6000 do
	local x, z = rng:NextNumber(-126, 126), rng:NextNumber(-104, 108)
	local kind, scale = species()
	local r = 2.8 * scale
	if clearOf(x, z, r, LOBBY_Z1) and not nearTree(x, z, 19) then
		addTree(kind, x, z, scale)
	end
end
local edgeRng = Random.new(31)
for _ = 1, 800 do
	local x, z = edgeRng:NextNumber(-126, 126), edgeRng:NextNumber(LOBBY_Z1, LOBBY_Z1 + 40)
	local roll = edgeRng:NextNumber()
	local kind = roll < 0.42 and "oak" or (roll < 0.82 and "tall_oak" or "spruce")
	local scale = edgeRng:NextNumber(1.4, 1.75)
	local r = 2.8 * scale
	if clearOf(x, z, r, LOBBY_Z1) and not nearTree(x, z, 14) then -- a close line along the south wall
		addTree(kind, x, z, scale, nil, edgeRng)
	end
end
-- The training wing (2026-12-12): the trees the two scatters above put in it go, and a close line like the south
-- wall's stands round its west and south walls and north of it, beyond the waterfall.
for i = #trees, 1, -1 do
	local t = trees[i]
	if inWing(t[1], t[2], t[4] + 2) then
		t[5]:Destroy()
		table.remove(trees, i)
		local cell = treeGrid[key(math.floor(t[1] / 16), math.floor(t[2] / 16))]
		table.remove(cell, table.find(cell, t))
	end
end
-- The Cape Hall's wing (2026-12-14) likewise: the trees standing in it go, and a close line stands round it.
for i = #trees, 1, -1 do
	local t = trees[i]
	if inEast(t[1], t[2], t[4] + 2) then
		t[5]:Destroy()
		table.remove(trees, i)
		local cell = treeGrid[key(math.floor(t[1] / 16), math.floor(t[2] / 16))]
		table.remove(cell, table.find(cell, t))
	end
end
local eastRng = Random.new(47)
for _ = 1, 600 do
	local x, z = eastRng:NextNumber(EAST_X0, EAST_X1 + 40), eastRng:NextNumber(EAST_Z0 - 40, EAST_Z1 + 40)
	local roll = eastRng:NextNumber()
	local kind = roll < 0.42 and "oak" or (roll < 0.82 and "tall_oak" or "spruce")
	local scale = eastRng:NextNumber(1.4, 1.75)
	local r = 2.8 * scale
	if not inEast(x, z, r + 2) and clearOf(x, z, r, LOBBY_Z1, true) and not nearTree(x, z, 14) then
		addTree(kind, x, z, scale, nil, eastRng)
	end
end
local wingRng = Random.new(43)
for _ = 1, 800 do
	local x, z = wingRng:NextNumber(WING_X0 - 40, WING_X1 + 24), wingRng:NextNumber(WING_Z0 - 24, WING_Z1 + 40)
	local roll = wingRng:NextNumber()
	local kind = roll < 0.42 and "oak" or (roll < 0.82 and "tall_oak" or "spruce")
	local scale = wingRng:NextNumber(1.4, 1.75)
	local r = 2.8 * scale
	if clearOf(x, z, r, LOBBY_Z1, true) and not nearTree(x, z, 14) then
		addTree(kind, x, z, scale, nil, wingRng)
	end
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
	if not inLobby(x, z, -5) or z < GATE_Z + 6 then -- clear of the wall
		return false
	end
	if inWater(x, z, r + 1) or onWalk(x, z, r + 1) or inYard(x, z, r + 1) then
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
for _ = 1, 4000 do
	if flowers >= 56 then -- 44 before the training wing
		break
	end
	local x, z = lobbyRng:NextNumber(WING_X0 + 3, 61), lobbyRng:NextNumber(-30, WING_Z1 - 3)
	if lawnFree(x, z, 2.5) then
		kitAt("flower_patch", at(x, z, lobbyRng:NextNumber(0, 360)), { scale = lobbyRng:NextNumber(1.2, 1.6) })
		busy(x, z, 3)
		flowers += 1
	end
end
for _ = 1, 4000 do
	if bushes >= 20 then -- 14 before the training wing
		break
	end
	local x, z = lobbyRng:NextNumber(WING_X0 + 3, 61), lobbyRng:NextNumber(-30, WING_Z1 - 3)
	local edge = not inLobby(x, z, -14) or z < -22 -- within 14 of a wall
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
-- Round the lobby, its training wing and the Cape Hall, in the walls' lines; the portal is the way out.
wall(-HALF_WIDTH, GATE_Z - 1, HALF_WIDTH, GATE_Z - 1)
wall(HALF_WIDTH, GATE_Z - 1, HALF_WIDTH, EAST_Z0)
wall(EAST_X0, EAST_Z0, EAST_X1, EAST_Z0)
wall(EAST_X1, EAST_Z0, EAST_X1, EAST_Z1)
wall(WING_X1, LOBBY_Z1, EAST_X1, LOBBY_Z1)
wall(WING_X1, LOBBY_Z1, WING_X1, WING_Z1)
wall(WING_X0, WING_Z1, WING_X1, WING_Z1)
wall(WING_X0, WING_Z0, WING_X0, WING_Z1)
wall(WING_X0, WING_Z0, -HALF_WIDTH, WING_Z0)
wall(-HALF_WIDTH, GATE_Z - 1, -HALF_WIDTH, WING_Z0)

-- Where spells may be cast (src/ReplicatedStorage/Spellsmith/CastZones.luau reads these): nowhere in a box round the
-- lobby and its training wing, except on the training grounds' lawns: CastCentre and CastHalf for the first,
-- CastCentre2 and CastHalf2 for the second, and so on. The box also holds forest beyond the walls, where no one goes.
group("Lobby"):SetAttribute("NoCastMin", Vector3.new(WING_X0, -50, GATE_Z - 1))
group("Lobby"):SetAttribute("NoCastMax", Vector3.new(EAST_X1, 200, WING_Z1)) -- with the Cape Hall since 2026-12-14
for i, y in ipairs(YARDS) do
	local suffix = i > 1 and tostring(i) or ""
	group("Lobby"):SetAttribute("CastCentre" .. suffix, Vector3.new(y[1], 0, y[2]))
	group("Lobby"):SetAttribute("CastHalf" .. suffix, Vector3.new(YARD_HALF_X, 0, YARD_HALF_Z)) -- the long side along x
end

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

-- The server spawns a dummy at each Dummy marker (Main.server.luau); the missions' markers in the same folder were
-- placed in Studio and are left as they are.
local markers = workspace:FindFirstChild("EnemySpawns") or Instance.new("Folder")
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
for _, y in ipairs(YARDS) do
	marker("Dummy", y[1], y[2], frontYaw(y[1], y[2], y[1], LANE_Z)) -- a training ground's middle, facing its gate and the lane
end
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
local studded = 0
for _, d in ipairs(map:GetDescendants()) do
	if d:IsA("BasePart") and d.MaterialVariant == Kit.STUDS then
		studded += 1
	end
end
return string.format("lobby built: models=%d parts=%d studded=%d neon=%d trees=%d (oak %d, tall_oak %d, spruce %d) markers=%d flowers=%d bushes=%d",
	placedCount, parts, studded, neon, #trees, kinds.oak or 0, kinds.tall_oak or 0, kinds.spruce or 0, #markers:GetChildren(), flowers, bushes)
