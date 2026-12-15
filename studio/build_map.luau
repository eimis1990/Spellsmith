-- Generates the Spellsmith lobby from Lantern Court and box-kit assets: the plaza with the spawn in its middle, the
-- training grounds, the stream and its bridge at the tower's entrance (Terrain water), the co-op portal (the mission
-- gate on its stairs), the Spells Market and Wands & Staffs, the Cape Hall, the shop's annex, the leaderboards, the
-- walls, and the forest round it. Also places the player spawn, the training dummies' markers, the stud material,
-- and the lobby's lighting on a place that has none. The world is NOT stored as an asset; this script is the lobby.
-- Change it here, re-run it, and record the change in the wiki (wiki/entities/lobby.md).
--
-- The endless tower north of the stream is studio/build_tower.luau's (Map.Tower). The missions are not built here
-- either: Mission1B (Mission 1, made in Studio) lives only in the place, Missions 2 and 3 are studio/build_mission2 and
-- build_mission3's, the Battle Arena studio/build_arena's; each in its own folders (Map.<name>, Map.Ground.<name>),
-- with its enemy markers in EnemySpawns, which this script leaves alone.
--
-- Needs ServerStorage.Spellsmith.Kit (studio/import_scripts.luau or Rojo puts it there) and the Lantern Court
-- library at ServerStorage.Spellsmith.LanternCourt (it lives only in the place). The lobby's stream, bridge, gate
-- stairs, waterfalls and two of its trees come from the owner's bought map pack, copied into
-- ServerStorage.Spellsmith.StuddedPack ("1000+ Studded Map Pack" by @EmperorDrJack; its licence forbids sharing
-- the pieces, so they too live only in the place: wiki/entities/studded-map-pack.md).
-- Run in Studio, Edit mode: through the Roblox Studio MCP `execute_luau` tool or pasted into the command bar.
-- Safe to re-run: it rebuilds only what it makes (Map.Lobby, the loose parts and models in Map.Ground, Map.Forest
-- and Map.Bounds, the Dummy markers, SpawnLocation), moves the salesmen in workspace.Salesmen with their stalls, and
-- leaves the mission, arena and tower folders and their markers alone.
local Lighting = game:GetService("Lighting")
-- require a fresh copy: Studio caches a module's first result for the whole edit session, so freshly
-- imported code would otherwise be ignored
local Kit = require(game:GetService("ServerStorage").Spellsmith.Kit:Clone())
-- the Cape Hall's, the boards' and the shop annex's pieces and places (since 2026-12-14)
local CapeHall = require(game:GetService("ServerStorage").Spellsmith.CapeHall:Clone())
local Config = require(game:GetService("ReplicatedStorage").Spellsmith.Config:Clone())

-- The salesmen stand outside Map (workspace.Salesmen, made in Studio): each keeps its place behind its stall's counter,
-- so the stalls' frames as they stand now are read before the lobby goes (the salesmen move with them, below).
local oldStalls = {}
do
	local oldLobby = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Lobby")
	for _, name in ipairs({ "SpellForge", "WandsMarket" }) do
		local stall = oldLobby and oldLobby:FindFirstChild(name)
		local shell = stall and stall:FindFirstChild("market_stall")
		if shell then
			oldStalls[name] = shell:GetPivot()
		end
	end
end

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
	-- Instance streaming, since 2026-12-12 (wiki/concepts/architecture.md): the place holds the lobby, the tower, the
	-- missions and the Battle Arena, some 180,000 instances, and a client gets only what is near its character. The
	-- scripts that need far things whole have them made Persistent (Main.server.luau); every long move streams the
	-- place in first. Until then it was off: "compact world: everything is always loaded".
	workspace.StreamingEnabled = true
	workspace.StreamingMinRadius = 128 -- the spawn's surroundings, before anything else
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
local lobbyRng = Random.new(23) -- the lobby's greenery draws its own numbers
local TILE = 8 -- ground tiles are 8 x 8; their corners sit on multiples of 8

-- The lobby (wiki/entities/lobby.md), since 2026-12-15 after the owner's sketch ("we need new layout, more clear and
-- better for players"): one wide walled plaza with the spawn in its middle, on the tower's line. Coordinates (x, z) in
-- studs; -Z is north, towards the tower.
--   * north of the spawn the stream runs across the tower's entrance between two waterfalls, crossed by the plank
--     bridge; the endless tower (studio/build_tower.luau) runs north from its far bank
--   * the co-op portal (the mission gate) stands north-west of the spawn, turned to face it
--   * the four training grounds fill the plaza's west part, their gates on the lane that runs west from the spawn
--   * the Spells Market and Wands & Staffs stand side by side in the north-east, their counters to the plaza
--   * the Cape Hall is the plaza's east end, its arch on the spawn's line, the walk east running into it
--   * the leaderboards stand along the south wall, facing the spawn; the shop's annex opens off the south-east
-- Until 2026-12-15 the lobby was a court north of the stream with the gate and both markets, the spawn ground south of
-- it, the training wing west and the Cape Hall east of that (x -176 to 192, z -40 to 160).
local LOBBY_X0, LOBBY_Z0, LOBBY_X1, LOBBY_Z1 = -240, 32, 224, 160 -- the plaza, walled
local SPAWN_X, SPAWN_Z = 0, 96 -- the spawn sigil, in the plaza's middle, facing the tower
local SPAWN_R = 26 -- the spawn ground: a round of loam (26 is the smallest radius that gives a round outline on the
-- 8-stud tile grid; 24 gives spikes at the four points)
local LANE_Z = 96 -- the lane west and the walk east: loam z 88 to 104, through the spawn ground
-- The stream (map pack water pieces) across the tower's entrance: four river tiles from a waterfall at the west end to
-- one at the east end, the bridge in the middle. Pack tiles are 32 x 32 and 4 thick; set 4 down, their tops are level
-- with the ground. The river tiles are trimmed to their 12-wide channel and 2 studs of bank a side.
local STREAM_X = 64 -- the stream runs from x -64 to 64, walled at both ends
local STREAM_Z = 24 -- its centre line: channel z 18 to 30, banks to z 16 and 32
local STREAM_Z0, STREAM_Z1 = 16, 32
local TOWER_HALF = 72 -- north of the stream, |x| < 72 is the tower's: no lobby tile or tree stands there
local WATER = { { -STREAM_X, STREAM_Z0, STREAM_X, STREAM_Z1 } } -- {x0, z0, x1, z1}: pack tiles here, no ground tiles
local function inWater(x, z, pad)
	pad = pad or 0
	for _, r in ipairs(WATER) do
		if x > r[1] - pad and x < r[3] + pad and z > r[2] - pad and z < r[4] + pad then
			return true
		end
	end
	return false
end
-- The Cape Hall: the plaza's east end, x 160 to 224, paved, its west wall with the arch on the spawn's line. Its pieces
-- are CapeHall.luau's; its ground is paved (lobbyMaterial) and walled here.
local EAST_X0, EAST_Z0, EAST_X1, EAST_Z1 = CapeHall.X0, CapeHall.Z0, CapeHall.X1, CapeHall.Z1
-- The shop's annex south of the plaza, open to it, paved; its plinths are CapeHall.luau's.
local ANNEX_X0, ANNEX_Z0, ANNEX_X1, ANNEX_Z1 = CapeHall.ANNEX_X0, CapeHall.ANNEX_Z0, CapeHall.ANNEX_X1, CapeHall.ANNEX_Z1
-- The co-op portal: the mission gate north-west of the spawn, its front turned to the spawn. Its sign reads "Missions"
-- until the co-op project renames it (docs/superpowers/plans/2026-12-15-redesign-roadmap.md).
local GATE_SCALE = 1.25 -- the mission gate's size: 40 wide, its landing 8.1 up
local PORTAL_X, PORTAL_Z = -48, 60
local PORTAL_TEXT = "Missions"
-- The training grounds (kit.py's training_long), each with a training dummy in the middle and its gate turned to the
-- lane: the north row's gates face south, the south row's north. Each lawn is 69 along its gate side and 45 deep
-- (YARD_HALF_X, YARD_HALF_Z); in the lobby spells work only on these lawns (CastZones.luau). Two columns, 10 studs of
-- lawn between them, 14.5 from the west wall; the east column's lawns end at x -77.5, clear of the portal.
local YARD_HALF_X, YARD_HALF_Z = 34.5, 22.5
local YARDS = { -- {x, z}: the centres; lawns x -146.5 to -77.5 and -225.5 to -156.5, z 41.5 to 86.5 and 105.5 to 150.5
	{ -112, 64 },
	{ -191, 64 },
	{ -112, 128 },
	{ -191, 128 },
}
local YARD_SINK = 0.3 - 0.03 -- its lawn (0.3 thick) is sunk so its top is 0.03 above the ground and ground effects
-- still show on it
local ARRIVAL = CFrame.new(3000, 3.5, -2952) -- where the portal puts players: Mission1B's trail head (made in Studio),
-- facing -Z; MissionService uses a mission folder's own Arrival attribute first
-- The market stalls stand side by side in the plaza's north-east, their backs to the north wall and their counters
-- to the plaza (south), a loam strip in front of both and a loam spur between them down to the walk east.
local MARKETS = {
	{ name = "SpellForge", text = "Spells Market", goods = "stall_goods_spells", x = 88, z = 40 },
	{ name = "WandsMarket", text = "Wands & Staffs", goods = "stall_goods_wands", x = 128, z = 40 }, -- renamed from Wands Market on 2026-12-08: it sells staffs too
}
local function frontYaw(x, z, tx, tz) -- yaw (degrees) that turns a box-kit model's front (-Z) towards (tx, tz)
	return math.deg(math.atan2(-(tx - x), -(tz - z)))
end
for _, m in ipairs(MARKETS) do
	m.cf = CFrame.new(m.x, 0, m.z) * CFrame.Angles(0, math.rad(frontYaw(m.x, m.z, m.x, m.z + 10)), 0) -- the counter faces south
end
local function inPlaza(x, z, pad)
	pad = pad or 0
	return x >= LOBBY_X0 - pad and x <= LOBBY_X1 + pad and z >= LOBBY_Z0 - pad and z <= LOBBY_Z1 + pad
end
local function inEast(x, z, pad) -- the Cape Hall
	pad = pad or 0
	return x >= EAST_X0 - pad and x <= EAST_X1 + pad and z >= EAST_Z0 - pad and z <= EAST_Z1 + pad
end
local function inAnnex(x, z, pad)
	pad = pad or 0
	return x >= ANNEX_X0 - pad and x <= ANNEX_X1 + pad and z >= ANNEX_Z0 - pad and z <= ANNEX_Z1 + pad
end
local function inStream(x, z, pad) -- the stream's strip between the plaza and the tower
	pad = pad or 0
	return math.abs(x) <= STREAM_X + pad and z >= STREAM_Z0 - pad and z <= STREAM_Z1 + pad
end
local function inLobby(x, z, pad)
	return inPlaza(x, z, pad) or inAnnex(x, z, pad) or inStream(x, z, pad)
end
local function inTower(x, z, pad) -- the tower's corridor north of the stream (studio/build_tower.luau)
	pad = pad or 0
	return math.abs(x) < TOWER_HALF + pad and z < STREAM_Z0 + pad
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
local function key(cx, cz)
	return (cx + 512) * 2048 + (cz + 1024)
end

-- Spots no tree trunk may stand in: {x, z, r}
local keepClear = {}
local function keep(x, z, r)
	table.insert(keepClear, { x, z, r })
end
local function clearOf(x, z, r)
	-- a trunk stands 14 studs beyond its own radius from the lobby's walls, so the crowns (an oak's is about 36 across)
	-- end at the wall instead of hanging over the boards, the markets and the annex
	if inLobby(x, z, r + 14) or inTower(x, z, r + 2) then
		return false -- the lobby has its own trees, and the tower's corridor none
	end
	for _, c in ipairs(keepClear) do
		if dist(x, z, c[1], c[2]) < c[3] + r then
			return false
		end
	end
	return true
end
---------------------------------------------------------------- ground
-- Lantern Court tiles over the lobby and a belt round it. Each tile corner gets a material (meadow, loam trail or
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

-- The plaza is lawn, with loam where players walk: the spawn ground, the walk north to the bridge, the lane west
-- between the training grounds and the walk east into the Cape Hall, a strip in front of the markets with a spur down
-- to the walk east, and a spur from that walk south to the shop's annex. The hall and the annex are paved.
local function lobbyMaterial(x, z)
	if (x > EAST_X0 and inEast(x, z)) or (z > ANNEX_Z0 and inAnnex(x, z)) then
		return P
	end
	if dist(x, z, SPAWN_X, SPAWN_Z) <= SPAWN_R then
		return L -- the spawn ground
	end
	if math.abs(x - SPAWN_X) <= 8 and z >= STREAM_Z1 and z <= SPAWN_Z then
		return L -- the walk north, from the spawn ground to the bridge
	end
	if math.abs(z - LANE_Z) <= 8 and x >= LOBBY_X0 + 16 and x <= EAST_X0 then
		return L -- the lane west between the training grounds' gates, and the walk east to the hall's arch
	end
	if (z >= 48 and z <= 56 and x >= 72 and x <= 144) or (x >= 104 and x <= 112 and z >= 48 and z <= LANE_Z) then
		return L -- in front of the markets' counters, and the spur between the stalls down to the walk east
	end
	if x >= 104 and x <= 120 and z >= LANE_Z and z <= ANNEX_Z0 then
		return L -- the spur south to the shop's annex
	end
	return M
end

local function cornerMaterial(x, z)
	if inLobby(x, z) then
		return lobbyMaterial(x, z)
	end
	return M -- meadow round the lobby
end

local I0, I1, J0, J1 = -36, 34, -4, 30 -- corner index range: x = 8i from -288 to 272, z = 8j from -32 to 240
local function tiled(x, z) -- tile centres that get a tile: the lobby and a belt of 40 studs round it, but not the
	-- tower's corridor north of the stream (the tower has its own ground)
	return inLobby(x, z, 40) and not inTower(x, z)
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
			-- a map pack water tile covers this one, or the haze-hidden slab does, or the tower's ground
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
-- top is above the stream's water, so it leaves out the stream's strip (x -64 to 64, z 16 to 32), in four parts round it.
local HOLE_X0, HOLE_Z0, HOLE_X1, HOLE_Z1 = -STREAM_X, STREAM_Z0, STREAM_X, STREAM_Z1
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
slab(-420, -320, 420, HOLE_Z0)
slab(-420, HOLE_Z1, 420, 380)
slab(-420, HOLE_Z0, HOLE_X0, HOLE_Z1)
slab(HOLE_X1, HOLE_Z0, 420, HOLE_Z1)

---------------------------------------------------------------- lobby
-- Only the pink crystals and the portal glow (the owner, 2026-12-07 and 2026-12-08).
local lobbyBusy = {} -- {x, z, r}: spots lobby pieces stand on, kept free of flowers and bushes
local function busy(x, z, r)
	table.insert(lobbyBusy, { x, z, r })
end
local edges = {} -- {x, z, r}: the lobby's edge pieces (wall piers, trees), which get grass at their feet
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
-- Two colour changes fit the pieces to the lobby: the water pieces' grass takes the lawn's green (the pack's is
-- darker), and glowing parts take the kit's lantern-glass colour, since the glow rule below makes them matt and the
-- bridge's lime globes then read as green balls. The water pieces' reeds and stems carry SpellsPass, like the
-- training ground's fence; the trees' leaves (orange or green, where bark is a dull brown) do not collide.
local LAWN = Color3.fromRGB(150, 196, 66) -- the meadow tiles' green as it renders (also GroundBase)
local PACK_GRASS = Color3.fromRGB(58, 152, 54)
local function packLook(m)
	local kind = m:GetAttribute("Kind")
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local c = p.Color
			if p.Material == Enum.Material.Neon then
				p.Color = Kit.palette.lantern_glow
			elseif kind == "Water" and c:ToHex() == PACK_GRASS:ToHex() and math.min(p.Size.X, p.Size.Z) >= 1.5 then -- turf, not reed leaves
				p.Color = LAWN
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

-- The stream: four river tiles trimmed to 16 wide, between a waterfall at each end, each against the wall that closes
-- the stream's strip there. A waterfall stands as in the pack's own Grassland zone: 13 beyond its river tile's centre
-- and 3.4 higher. (Until 2026-12-15 the stream ran from the west waterfall into a pond in the old lobby's east corner.)
for _, x in ipairs({ -48, -16, 16, 48 }) do
	local river = packPiece("River Straight 32")
	trimX(river, 8)
	river:PivotTo(at(x, STREAM_Z, 90, -4)) -- turned 90: the channel runs along x
	put(river, "Lobby")
end
for _, s in ipairs({ -1, 1 }) do
	packAt("Waterfall Cliff 16", at(s * (STREAM_X - 3), STREAM_Z, s * 90, -0.6)) -- its water falls towards the bridge
	edge(s * (STREAM_X - 3), STREAM_Z, 9)
end

-- Real water (the owner, 2026-12-11): the stream's blue slabs (2 thick, tops 0.8 below the ground) give way to Terrain
-- water in the same places. Terrain is drawn in 4-stud cells, so each slab's box is widened to the cell grid (the extra
-- lies under the banks' parts and does not show) and filled from y -4 to the slab's top, which leaves the cell 80% full
-- and the surface where the slab's top was. The waterfalls' falling sheets and top pools stay parts: Terrain cannot
-- fall. The band round the stream (and the old pond's place) is cleared of Terrain first.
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
	if piece.Name == "River Straight 32" then
		for _, p in ipairs(piece:GetDescendants()) do
			if p:IsA("BasePart") and p.Color:ToHex() == SLAB_BLUE and p.Transparency > 0.1 and math.min(p.Size.X, p.Size.Y, p.Size.Z) > 1.9 and math.min(p.Size.X, p.Size.Y, p.Size.Z) < 2.1 then
				local cf, s = p.CFrame, p.Size / 2 -- the slab's box on the world axes (the tile is turned)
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
if waterSlabs ~= 4 then
	warn(("build_map: expected 4 water slabs (the four river tiles), turned %d into Terrain water"):format(waterSlabs))
end

-- The plank bridge over the stream on the tower's line: the way from the spawn to the tower.
packAt("Swamp Plank Bridge 16", at(0, STREAM_Z, 0))
busy(0, STREAM_Z, 9)
busy(20, 44, 5) -- the tower's jump stone stands here (studio/build_tower.luau)

-- The co-op portal: the mission gate north-west of the spawn, its front turned to the spawn (the owner's sketch of
-- 2026-12-15 puts it at the corner where the plaza meets the tower). Until 2026-12-15 it stood against a high wall at
-- the old court's back, (0, -32), between two bannered piers with crystals on top; those piers and the wall are gone.
local gateCf = at(PORTAL_X, PORTAL_Z, frontYaw(PORTAL_X, PORTAL_Z, SPAWN_X, SPAWN_Z))
local gate = kitAt("mission_gate", gateCf, { scale = GATE_SCALE, text = PORTAL_TEXT })
gate.Name = "MissionPortal"
busy(PORTAL_X, PORTAL_Z, 22)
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
-- lanterns on stone pedestals either side of the stair foot, as at the old gate (the owner's x +-17.5, 2026-12-08)
for _, s in ipairs({ -1, 1 }) do
	local lantern = kitAt("gate_pillar", gateCf * CFrame.new(s * 17.5, 0, -15.5), { scale = 1.2 })
	local p = lantern:GetPivot().Position
	busy(p.X, p.Z, 3)
end

-- The markets: a stall, its goods, a crate stack on one side and a crate on the other, both clear of the stall's posts
-- and lanterns. Each merchant's prompt opens its shop (Salesmen.server.luau); the forge opens from the HUD.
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
	-- crate_stack reaches from 1.2 left of its origin to 3.9 right of it: turned to reach away from the stall
	Kit.build("crate_stack", m.cf * CFrame.new(-10.6, 0, 1.2) * CFrame.Angles(0, math.rad(188), 0)).Parent = stall
	Kit.build("crate", m.cf * CFrame.new(10.1, 0, -1.2) * CFrame.Angles(0, math.rad(-20), 0)).Parent = stall
	put(stall, "Lobby")
	busy(m.x, m.z, 14)
end
-- The salesmen (workspace.Salesmen, generated avatars made in Studio) keep their place behind their counters: each
-- moves with the stall it stood behind, by the stall's move.
local salesmen = workspace:FindFirstChild("Salesmen")
for _, npc in ipairs(salesmen and salesmen:GetChildren() or {}) do
	if npc:IsA("Model") then
		local best, bestD = nil, math.huge
		for _, m in ipairs(MARKETS) do
			local old = oldStalls[m.name]
			local d = old and (old.Position - npc:GetPivot().Position).Magnitude or math.huge
			if d < bestD then
				best, bestD = m, d
			end
		end
		if best and bestD < 16 then
			npc:PivotTo(best.cf * oldStalls[best.name]:ToObjectSpace(npc:GetPivot()))
		end
	end
end

-- The spawn ground: a round of loam (lobbyMaterial) with the gold sigil in its middle.
kitAt("spawn_sigil", at(SPAWN_X, SPAWN_Z, 0))
busy(SPAWN_X, SPAWN_Z, 6)

-- The Cape Hall (CapeHall.luau; wiki/entities/wizard-capes.md): twenty stands in two columns, the arch, the carpet,
-- the Rebirth Altar; the leaderboards along the south wall and the shop's displays in the annex. CapeService floats a
-- cape over each stand (Stand_<cape id>).
CapeHall.build(Kit, Config.Capes, group("Lobby"))
for _, b in CapeHall.BOARDS do
	busy(b[2], b[3], 10)
end

-- The training grounds in the plaza's west part: kit.py's fenced, checkered long yard without its dummy, its gap (the
-- gate) turned to the lane. The game's dummies (enemy records, EnemyService.luau) stand in the middles at the Dummy
-- markers (below). Spells pass through the fences (SpellsPass: SpellService's wall test skips them; CanQuery cannot be
-- switched off on a part players collide with), so Test Spell reaches a dummy from outside.
for i, y in ipairs(YARDS) do
	local yard = kitAt("training_long", CFrame.new(y[1], -YARD_SINK, y[2]) * CFrame.Angles(0, math.rad(frontYaw(y[1], y[2], y[1], LANE_Z)), 0))
	yard.Name = "TrainingGround" .. i
	for _, p in ipairs(yard:GetDescendants()) do
		if p:IsA("BasePart") and p.Position.Y > 0.35 - YARD_SINK then -- above the lawn: posts, rails, dressing
			p:SetAttribute("SpellsPass", true)
		end
	end
end

-- Edges: the lobby wall (kit.py's lobby_wall and lobby_wall_pier, in warm concrete with gold): 9.8 high, piers 12.9, so
-- a player cannot jump onto it (a jump is 7.2); the invisible walls behind it are 60 high. A pier every 16 studs. It
-- runs round the plaza, the annex and the stream's strip, whose two short walls close the stream behind its waterfalls
-- and meet the tower's walls at the far bank; and the Cape Hall's west wall parts the hall from the plaza, broken by
-- its arch. Every other section is turned round, so the blocks' pattern does not repeat. (The high wall behind the old
-- gate went on 2026-12-15 with the court it closed.)
local function wallRun(x1, z1, x2, z2, nx, nz, lastPier, noFirstPier) -- (nx, nz): towards the lobby; a run places
	-- its first pier unless noFirstPier (another run's, or an arch's, stands there)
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
-- round the lobby from the stream's west end; each corner's pier belongs to the run that starts there
wallRun(-STREAM_X, STREAM_Z0, -STREAM_X, STREAM_Z1, 1, 0) -- behind the west waterfall
wallRun(-STREAM_X, LOBBY_Z0, LOBBY_X0, LOBBY_Z0, 0, 1) -- the plaza's north side, west of the stream
wallRun(LOBBY_X0, LOBBY_Z0, LOBBY_X0, LOBBY_Z1, 1, 0) -- the west side
wallRun(LOBBY_X0, LOBBY_Z1, ANNEX_X0, LOBBY_Z1, 0, -1) -- the south side, to the annex
wallRun(ANNEX_X0, ANNEX_Z0, ANNEX_X0, ANNEX_Z1, 1, 0) -- the annex: its west side, its south side and its east side
wallRun(ANNEX_X0, ANNEX_Z1, ANNEX_X1, ANNEX_Z1, 0, -1)
wallRun(ANNEX_X1, ANNEX_Z1, ANNEX_X1, ANNEX_Z0, -1, 0)
wallRun(ANNEX_X1, LOBBY_Z1, LOBBY_X1, LOBBY_Z1, 0, -1) -- the south side, behind the Cape Hall
wallRun(LOBBY_X1, LOBBY_Z1, LOBBY_X1, LOBBY_Z0, -1, 0) -- the east side, the hall's back
wallRun(LOBBY_X1, LOBBY_Z0, STREAM_X, LOBBY_Z0, 0, 1) -- the plaza's north side, east of the stream
wallRun(STREAM_X, LOBBY_Z0, STREAM_X, STREAM_Z0, -1, 0, true) -- behind the east waterfall, to the far bank
-- the Cape Hall's west wall, broken between z 80 and 112 by the arch (whose piers stand at both ends of the gap)
wallRun(EAST_X0, EAST_Z0, EAST_X0, CapeHall.ENTRY_Z0, -1, 0, false, true)
wallRun(EAST_X0, CapeHall.ENTRY_Z1, EAST_X0, EAST_Z1, -1, 0, false, true)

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
-- Big trees stand apart round the lobby and beside the tower's first arenas, seen over the walls and between the
-- trunks; a closer line along every wall. Oaks and tall oaks, a few spruces.
local function species(random)
	local roll = random:NextNumber()
	if roll < 0.42 then
		return "oak", random:NextNumber(1.45, 1.8)
	elseif roll < 0.82 then
		return "tall_oak", random:NextNumber(1.4, 1.75)
	end
	return "spruce", random:NextNumber(1.3, 1.6)
end
for _ = 1, 9000 do
	local x, z = rng:NextNumber(LOBBY_X0 - 80, LOBBY_X1 + 80), rng:NextNumber(LOBBY_Z0 - 150, ANNEX_Z1 + 70)
	local kind, scale = species(rng)
	local r = 2.8 * scale
	if clearOf(x, z, r) and not nearTree(x, z, 19) then
		addTree(kind, x, z, scale)
	end
end
local edgeRng = Random.new(31)
for _ = 1, 3000 do
	local x, z = edgeRng:NextNumber(LOBBY_X0 - 40, LOBBY_X1 + 40), edgeRng:NextNumber(LOBBY_Z0 - 40, ANNEX_Z1 + 40)
	local kind, scale = species(edgeRng)
	local r = 2.8 * scale
	if clearOf(x, z, r) and inLobby(x, z, r + 30) and not nearTree(x, z, 14) then -- a close line along the walls
		addTree(kind, x, z, scale, nil, edgeRng)
	end
end

---------------------------------------------------------------- lobby greenery and glow
-- The map pack's weeping willow leans over the stream's east end; its autumn maple (the owner's "orange tree") stands
-- in the plaza's south-west, beside the boards. Both at 2.6 size, their leaves walk-through. White flowers dot the
-- lawns, bushes sit along the walls.
packAt("Weeping Willow", at(46, 48, 200), { scale = 2.6 })
edge(46, 48, 7)
packAt("Autumn Maple", at(-60, 136, 150), { scale = 2.6 }) -- about 40 tall and 30 across
edge(-60, 136, 7)
local function lawnFree(x, z, r)
	if not inPlaza(x, z, -5) then -- clear of the wall
		return false
	end
	if inWater(x, z, r + 1) or inYard(x, z, r + 1) or inEast(x, z, r) then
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
for _ = 1, 6000 do
	if flowers >= 64 then
		break
	end
	local x, z = lobbyRng:NextNumber(LOBBY_X0 + 3, LOBBY_X1 - 3), lobbyRng:NextNumber(LOBBY_Z0 + 3, LOBBY_Z1 - 3)
	if lawnFree(x, z, 2.5) then
		kitAt("flower_patch", at(x, z, lobbyRng:NextNumber(0, 360)), { scale = lobbyRng:NextNumber(1.2, 1.6) })
		busy(x, z, 3)
		flowers += 1
	end
end
for _ = 1, 6000 do
	if bushes >= 24 then
		break
	end
	local x, z = lobbyRng:NextNumber(LOBBY_X0 + 3, LOBBY_X1 - 3), lobbyRng:NextNumber(LOBBY_Z0 + 3, LOBBY_Z1 - 3)
	local nearWall = not inPlaza(x, z, -14) -- within 14 of a wall
	if nearWall and lawnFree(x, z, 3) then
		kitAt("bush", at(x, z, lobbyRng:NextNumber(0, 360)), { scale = lobbyRng:NextNumber(1.1, 1.5) })
		busy(x, z, 4)
		bushes += 1
	end
end
for _ = 1, 40 do -- grass at the foot of the trees, the wall's piers and the waterfalls
	local b = edges[lobbyRng:NextInteger(1, #edges)]
	local a = lobbyRng:NextNumber(0, 2 * math.pi)
	local x, z = b[1] + math.cos(a) * (b[3] + 0.5), b[2] + math.sin(a) * (b[3] + 0.5)
	if lawnFree(x, z, 1) then
		place("lc_grass_meadow_tuft", "Lobby", x, z, lobbyRng:NextNumber(0, 360), { scale = lobbyRng:NextNumber(0.8, 1.1) })
	end
end

-- Glow: in the lobby only the pink crystals and the mission gate's portal glow: its surface, swirl and gold trim
-- (the owner asked for a glowing portal on 2026-12-08). Every other Neon part (lantern glass, the map pack's lamps) is
-- matt. The only lights are the crystals' own; the portal's light comes with its animation, made by the client
-- (PortalEffects.luau).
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
-- Round the plaza, the annex and the stream's strip, in the walls' lines. North of the stream the tower's own walls
-- and bounds go on (studio/build_tower.luau): the tower and the portal are the ways out.
wall(-STREAM_X, STREAM_Z0, -STREAM_X, LOBBY_Z0)
wall(-STREAM_X, LOBBY_Z0, LOBBY_X0, LOBBY_Z0)
wall(LOBBY_X0, LOBBY_Z0, LOBBY_X0, LOBBY_Z1)
wall(LOBBY_X0, LOBBY_Z1, ANNEX_X0, LOBBY_Z1)
wall(ANNEX_X0, ANNEX_Z0, ANNEX_X0, ANNEX_Z1)
wall(ANNEX_X0, ANNEX_Z1, ANNEX_X1, ANNEX_Z1)
wall(ANNEX_X1, ANNEX_Z1, ANNEX_X1, ANNEX_Z0)
wall(ANNEX_X1, LOBBY_Z1, LOBBY_X1, LOBBY_Z1)
wall(LOBBY_X1, LOBBY_Z1, LOBBY_X1, LOBBY_Z0)
wall(LOBBY_X1, LOBBY_Z0, STREAM_X, LOBBY_Z0)
wall(STREAM_X, LOBBY_Z0, STREAM_X, STREAM_Z0)

-- Where spells may be cast (src/ReplicatedStorage/Spellsmith/CastZones.luau reads these): nowhere in a box round the
-- lobby, except on the training grounds' lawns: CastCentre and CastHalf for the first, CastCentre2 and CastHalf2 for
-- the second, and so on. The box ends at the stream's far bank, so spells work from the tower's first step; it also
-- holds forest beyond the walls, where no one goes.
group("Lobby"):SetAttribute("NoCastMin", Vector3.new(LOBBY_X0, -50, STREAM_Z0))
group("Lobby"):SetAttribute("NoCastMax", Vector3.new(LOBBY_X1, 200, ANNEX_Z1))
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
spawn.CFrame = CFrame.new(SPAWN_X, 0.05, SPAWN_Z) -- on the sigil, facing -Z: the tower
spawn.Transparency = 1
spawn.CanCollide = false
spawn.CanQuery = false
spawn.Neutral = true
spawn.Duration = 0
spawn.Parent = workspace

-- The server spawns a dummy at each Dummy marker (Main.server.luau); the missions' markers in the same folder were
-- placed by their own scripts or in Studio and are left as they are.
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
-- "Strawberry Cream Cloudlight Sky", with fog instead of haze. A mission's own look is in Config.Missions[n].look; the
-- client swaps it in during a run (MissionLook.luau). Since 2026-12-15 a place that already has a sky keeps its
-- lighting as it is: the owner tunes it in Studio, and a rebuild of the lobby should not undo that.
if not Lighting:FindFirstChildOfClass("Sky") then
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
	-- Technology can only be set where the script has plugin rights (the command bar); through the MCP it is refused,
	-- and then it is set by hand in Lighting's properties.
	if not pcall(function()
		Lighting.Technology = Enum.Technology.ShadowMap
	end) then
		warn("build_map: set Lighting.Technology to ShadowMap by hand")
	end
	for _, d in ipairs(Lighting:GetChildren()) do
		if d:IsA("Atmosphere") then
			d:Destroy() -- an Atmosphere hides the fog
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
end

local parts, neon = 0, 0
for _, d in ipairs(group("Lobby"):GetDescendants()) do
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
local tiles = 0
for _, c in ipairs(group("Ground"):GetChildren()) do
	if not c:IsA("Folder") then
		tiles += 1
	end
end
return string.format("lobby built: models=%d lobby parts=%d neon=%d ground pieces=%d trees=%d (oak %d, tall_oak %d, spruce %d) dummies=%d flowers=%d bushes=%d gate stairs removed=%d water slabs=%d salesmen moved=%s",
	placedCount, parts, neon, tiles, #trees, kinds.oak or 0, kinds.tall_oak or 0, kinds.spruce or 0, #YARDS, flowers, bushes, gateStairs, waterSlabs,
	tostring(next(oldStalls) ~= nil))
