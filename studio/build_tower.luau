-- Generates the endless tower (wiki/entities/tower-map.md, since 2026-12-15): a chain of sixty octagonal arenas running
-- north from the lobby's stream, after the owner's top-down sketch (a chain of rounded arenas between side walls,
-- "smth like steal an egg"). From the stream's far bank a funnel narrows into the first neck; each neck (two tiles
-- wide, one long) joins one arena to the next and holds that arena's gate, a wall of light each client colours from
-- its own progress (green and open up to its highest stage plus one, red and solid past it: TowerController.luau),
-- with a glowing post on the wall at each end. Behind the last arena a short strip past gate 61 leads round to the
-- first arena again (TowerService.luau's lap). Each ten arenas has its colours: the forest's for 1 to 10, the mire's for
-- 11 to 20, the grotto's for 21 to 30, and since 2026-12-16 (thirty arenas until then) the inferno's for 31 to 40, the
-- glacier's for 41 to 50, the crypt's for 51 to 60.
--
-- The walls (since the owner's reference of 2026-12-15, raw/2026-12-15-feedback-tower-changes.md): a cliff of brown
-- blocks in two shades under a layer of grass blocks, every face studded. The ground is MapBuilder's grid of 8-stud
-- tiles (src/ServerStorage/Spellsmith/MapBuilder.luau): the floors at height 0, and every other cell of the tower's
-- corridor (|x| < 72) a rock cell 28, 32 or 36 high, so the walls are a solid ridge with the arenas sunk in it, too
-- high to see over or climb. Each rock cell is finished here (`skin`): its body the theme's brown, its top 4 studs (8 in
-- places, where the grass hangs lower) the theme's grass, its lip 0.4 out over a floor, and over every face that shows
-- the checks texture (tools/vfx/tower_textures.py), 4-stud checks laid by world position so they run on from block to
-- block. Heights are whole multiples of 4, so the rows of checks meet the grass. The grass's lower edge is uneven (the
-- owner, 2026-12-15: "at the top of the wall they have that green pattern not equal line"): under the lip, column by
-- 4-stud column, the grass hangs on 0, 4 or 8 studs further down the face (a plate of grass 0.4 thick, the lip's).
--
-- The stage ground (since 2026-12-15, the owner: "our green ground should be same as in our training grounds, green
-- grid like, also make stud for this ground to be universal"): every floor tile of the tower in its theme's colour, no
-- tile lighter or darker than the next, under 4-stud checks (the forest's the training lawn's two greens: the Battle
-- Arena's checker over (128, 168, 36)), with the Universal studs of the Resurface plugin (by cxmeel), a MaterialVariant
-- made here if the place has none.
--
-- The caves: two to four in each arena's side walls, by how many enemies its stage has (3: two, 4 or 5: three, 6:
-- four); a boss arena has a lair, a cave big enough for its boss, on its west side and two caves on its east side. A
-- cave is a black hole in the wall, a pixel arch (its top corners stepped) outlined by a frame of pale blocks, after the
-- owner's reference; behind a black veil a stud inside its mouth it is hollow, and an invisible door in its mouth
-- (collision group TowerDoor: EnemyService.luau) keeps wizards out and lets their enemies walk out. The veil is solid in
-- the same group (since 2026-12-15): the camera stops at it rather than sliding into the dark, and spells pass it
-- (SpellsPass). Map.Tower.Caves
-- holds a marker for each, where its enemies appear, facing out (attributes Arena, Lair, Mouth: a point 10 studs out in
-- the arena): TowerService.luau sends each stage's enemies out of its arena's caves.
--
-- The game reads its marks (CastZones.luau's tower(), arenaCentre(), towerArena()): on Map.Tower the attributes Origin
-- (arena 1's centre), Gate1, Pitch, Radius, Arenas, Bank (the z where the funnel meets the stream: south of it a player
-- is back in the lobby), Entrance (the bridge's south end, facing the tower) and Lobby (over the lobby's spawn, facing
-- the tower: where the Lobby button puts a player); Map.Tower.Gates.Gate1 to Gate31 (attribute Arena) with their Post
-- parts; Map.Tower.Caves; Map.Tower.JumpStone with its JumpPrompt; Map.Tower.ContinuePad with its ContinuePrompt
-- and Sign. Props come from the owner's bought map pack in ServerStorage.Spellsmith.StuddedPack (licensed for use, not
-- redistribution: wiki/entities/studded-map-pack.md).
--
-- Run in Studio, Edit mode, through the Roblox Studio MCP `execute_luau` tool or the command bar, after
-- studio/build_map.luau (the lobby leaves the tower's corridor empty). Safe to re-run: it rebuilds only Map.Tower and
-- Map.Ground.Tower.
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PhysicsService = game:GetService("PhysicsService")
-- clones, since Studio caches a module's first require
local MapBuilder = require(ServerStorage.Spellsmith.MapBuilder:Clone())
local Config = require(ReplicatedStorage.Spellsmith.Config:Clone())
local T = Config.Tower

local CHECKS = "rbxassetid://98697947308276" -- tools/vfx/tower_textures.py: 2 x 2 checks, the dark ones black
local FIELD = "rbxassetid://111431083977336" -- the gates' force field, white on nothing
local LAWN_CHECKS = "rbxassetid://109564228413130" -- tools/vfx/arena_textures.py's checker: over (128, 168, 36) its dark
-- checks come out at (100, 145, 30), the training lawn's two greens (assets/kit/kit.py's tg_grass_light and _dark)
local LAWN = Color3.fromRGB(128, 168, 36)
local UNIVERSAL = "Universal" -- the stage ground's studs: the Resurface plugin's Universal surface maps
do
	local variant = game:GetService("MaterialService"):FindFirstChild(UNIVERSAL)
	if not variant then
		variant = Instance.new("MaterialVariant")
		variant.Name = UNIVERSAL
		variant.Parent = game:GetService("MaterialService")
	end
	variant.BaseMaterial = Enum.Material.SmoothPlastic
	variant.ColorMap = "rbxassetid://10509840768"
	variant.NormalMap = "rbxassetid://10509840812"
	variant.RoughnessMap = ""
	variant.StudsPerTile = 2 -- each image holds a universal stud and its inlet, 2 studs a side
end

if not PhysicsService:IsCollisionGroupRegistered("TowerDoor") then
	PhysicsService:RegisterCollisionGroup("TowerDoor")
end

local B = MapBuilder.new({ origin = Vector3.zero, name = "Tower", missionId = 0, seed = 51 }) -- local = world
-- missionId 0: B.clear() deletes the enemy markers of that id, and the tower has none (nil would match the dummies')
B.clear()
local C, shade = MapBuilder.C, MapBuilder.shade
local region, setCell, cellAt, land = B.region, B.setCell, B.cellAt, B.land
local span, block, bound, pack = B.span, B.block, B.bound, B.pack

local R, PITCH, NECK = T.radius, T.pitch, T.neck -- 48, 104, 16
local CUT = 68 -- an arena's diagonal walls: cells with |x| + |dz| up to this (about R * sqrt 2)
local CORRIDOR = 72 -- the tower's rock fills |x| < 72 (build_map.luau keeps the lobby's trees out of it)
local BANK = 16 -- the stream's far bank: the funnel starts here
local FUNNEL = 34 -- the funnel: |x| + (BANK - z) up to this, so 68 wide at the bank and the neck's 16 at z -8
local Z1 = -64 -- arena 1's centre
local GATE_H = 24 -- a gate's height
local FACE = 48 -- an arena's flat side walls stand at x = ±48, from 24 south of its middle to 24 north
local OVER = 0.4 -- how far the grass's lip reaches out over a floor
local function centreZ(i)
	return Z1 - PITCH * (i - 1)
end
local function gateZ(i) -- gate i stands in the neck south of arena i
	return centreZ(i) + R + (PITCH - 2 * R) / 2
end
local LAST = centreZ(T.arenas) - R - (PITCH - 2 * R) -- the end of the last neck (61)
local STRIP = 16 -- the strip behind the last gate (61) where the lap begins
local END_Z = LAST - STRIP

-- Each ten arenas: { floor cap for its first five and cap2 for its last five (lawn: the training lawn's checks over the
-- first), floor side, path, the walls' colour and their grass and how dark their dark checks are (a Texture's
-- Transparency: 1 = no checks), the caves' frame, props }. Since 2026-12-15 (the owner: "we should have some different
-- color ground and a bit walls so players would memorize that with a stage number") each ten's walls are their own:
-- the forest's brown under bright grass, the mire's dark mud under moss, the grotto's blue-grey stone under crystal blue.
local LOOKS = {
	Forest = { cap = LAWN, lawn = true, cap2 = Color3.fromRGB(104, 172, 84), side = C.dirtDark, path = C.dirt, wall = Color3.fromRGB(150, 94, 56), grass = Color3.fromRGB(96, 178, 60),
		wallChecks = 0.8, grassChecks = 0.84, trim = Color3.fromRGB(140, 200, 246),
		props = { "Mossy Boulder", "Fern Cluster", "Mushroom Cluster", "Round Bush" } },
	Mire = { cap = C.marsh, cap2 = Color3.fromRGB(64, 128, 116), side = C.mud, path = shade(C.dirtDark, 0.9), wall = Color3.fromRGB(92, 70, 52),
		grass = Color3.fromRGB(116, 142, 50),
		wallChecks = 0.8, grassChecks = 0.84, trim = Color3.fromRGB(176, 208, 168),
		props = { "Swamp Fern", "Cattail Clump", "Glow Spore Bush", "Mossy Stump" }, recolor = "mire" },
	Grotto = { cap = C.caveLight, cap2 = Color3.fromRGB(80, 96, 152), side = C.cave, path = C.rune, wall = Color3.fromRGB(96, 104, 132),
		grass = Color3.fromRGB(118, 204, 236),
		wallChecks = 0.8, grassChecks = 0.84, trim = Color3.fromRGB(196, 178, 250),
		props = { "Ice Crystal Cluster", "Crystal Shrub", "Blue Crystal Spire", "Gem Sprouts" }, recolor = "crystal" },
	-- since 2026-12-16 (wiki/entities/tower-enemies.md): the inferno's charred basalt under a crust of glowing lava, the
	-- glacier's blue ice under snow, the crypt's violet grave stone under ghostly moss
	Inferno = { cap = Color3.fromRGB(74, 60, 56), cap2 = Color3.fromRGB(98, 54, 44), side = Color3.fromRGB(40, 30, 28), path = Color3.fromRGB(122, 98, 86),
		wall = Color3.fromRGB(64, 46, 42), grass = Color3.fromRGB(214, 92, 38),
		wallChecks = 0.78, grassChecks = 0.84, trim = Color3.fromRGB(255, 168, 80),
		props = { "Forest Boulder", "Tiki Torches", "Fallen Crystal", "Broken Pillar Ruins" }, recolor = "ember" },
	Glacier = { cap = Color3.fromRGB(196, 222, 240), cap2 = Color3.fromRGB(150, 196, 232), side = Color3.fromRGB(120, 150, 182),
		path = Color3.fromRGB(232, 242, 250), wall = Color3.fromRGB(118, 146, 178), grass = Color3.fromRGB(238, 246, 255),
		wallChecks = 0.82, grassChecks = 0.88, trim = Color3.fromRGB(170, 230, 255),
		props = { "Snow Boulder", "Snowy Pine", "Frosted Tall Pine", "Ice Crystal Cluster" } },
	Crypt = { cap = Color3.fromRGB(70, 64, 84), cap2 = Color3.fromRGB(58, 76, 72), side = Color3.fromRGB(40, 36, 50), path = Color3.fromRGB(98, 92, 110),
		wall = Color3.fromRGB(60, 54, 74), grass = Color3.fromRGB(88, 176, 128),
		wallChecks = 0.8, grassChecks = 0.84, trim = Color3.fromRGB(140, 255, 190),
		props = { "Tombstone Cluster", "Haunted Pillar Lamp", "Fallen Ruin Column", "Broken Pillar Ruins" }, recolor = "crypt" },
}
local function lookOf(i) -- arena i's look (0: the funnel, the forest's)
	local theme = T.themes[math.clamp((math.max(i, 1) - 1) // 10 + 1, 1, #T.themes)]
	return LOOKS[theme.name]
end
-- which arena a cell's z belongs to (for its colours): the funnel is 0
local function arenaOfZ(z)
	if z > gateZ(1) then
		return 0
	end
	return math.clamp(math.floor((gateZ(1) - z) / PITCH) + 1, 1, T.arenas)
end

---------------------------------------------------------------- the caves: where they go

-- How many enemies arena i's stage sends (TowerStages.enemies, the boss not counted), and its caves: { side (1: the
-- east wall), dz (the cave's middle from the arena's), lair }. Cave footprints sit on the 8-stud grid: a cave is two
-- cells wide and two deep, a lair four wide and three deep.
local function enemyCount(i)
	if i % 10 == 0 then
		return T.bossMinions
	end
	local n = 0
	for _, k in ipairs(T.mix[(i - 1) % 10 + 1]) do
		n += k
	end
	return math.min(n, T.maxEnemies)
end
local function caveSlots(i)
	if i % 10 == 0 then
		return { { side = -1, dz = 0, lair = true }, { side = 1, dz = -16 }, { side = 1, dz = 16 } }
	end
	local n = enemyCount(i)
	local pair = if i % 2 == 0 then 1 else -1 -- on a three-cave arena, the side with two
	if n <= 3 then
		return { { side = -1, dz = 0 }, { side = 1, dz = 0 } }
	elseif n <= 5 then
		return { { side = -pair, dz = 0 }, { side = pair, dz = -16 }, { side = pair, dz = 16 } }
	end
	return { { side = -1, dz = -16 }, { side = -1, dz = 16 }, { side = 1, dz = -16 }, { side = 1, dz = 16 } }
end
local caves = {}
for i = 1, T.arenas do
	for _, slot in ipairs(caveSlots(i)) do
		local lair = slot.lair == true
		table.insert(caves, { arena = i, side = slot.side, z = centreZ(i) + slot.dz, lair = lair,
			W = if lair then 32 else 16, D = if lair then 24 else 16, -- footprint along the wall, depth into the rock
			w = if lair then 18 else 10, h = if lair then 30 else 14, -- the opening
			top = if lair then 40 else 36 })
	end
end
-- a cave's footprint in cells, and the cells round it (their rock is raised to the cave's height, so the ridge is flush)
local function cellsOf(cave, margin)
	local xa, xb = math.min(cave.side * FACE, cave.side * (FACE + cave.D)), math.max(cave.side * FACE, cave.side * (FACE + cave.D))
	local list = {}
	for ix = math.floor((xa - margin) / 8), math.floor((xb + margin) / 8) - 1 do
		for iz = math.floor((cave.z - cave.W / 2 - margin) / 8), math.floor((cave.z + cave.W / 2 + margin) / 8) - 1 do
			table.insert(list, { ix, iz })
		end
	end
	return list
end
local caveCell, forcedTop = {}, {}
for _, cave in ipairs(caves) do
	for _, c in ipairs(cellsOf(cave, 8)) do
		local k = c[1] .. "," .. c[2]
		forcedTop[k] = math.max(forcedTop[k] or 0, cave.top)
	end
	for _, c in ipairs(cellsOf(cave, 0)) do
		caveCell[c[1] .. "," .. c[2]] = true
	end
end

---------------------------------------------------------------- the ground: floors, then rock round them

local floors = 0
local function floorCell(ix, iz, i, path)
	local look = lookOf(i)
	local c = land(0, if path then look.path else look.cap, look.side, "tower")
	c.look, c.path = look, path
	c.second = i >= 1 and (i - 1) % 10 >= 5 -- the last five arenas of a ten: its second ground
	setCell(ix, iz, c)
	floors += 1
end
-- the funnel from the bank to the first neck
region(-FUNNEL, -8, FUNNEL, BANK, function(ix, iz, cx, cz)
	if math.abs(cx) + (BANK - cz) <= FUNNEL then
		floorCell(ix, iz, 0, math.abs(cx) < 8)
	end
end)
for i = 1, T.arenas do
	local zc = centreZ(i)
	-- the neck south of the arena (gate i), and the arena
	region(-NECK / 2, zc + R, NECK / 2, zc + R + (PITCH - 2 * R), function(ix, iz)
		floorCell(ix, iz, i, true)
	end)
	region(-R, zc - R, R, zc + R, function(ix, iz, cx, cz)
		if math.abs(cx) + math.abs(cz - zc) <= CUT then
			floorCell(ix, iz, i, math.abs(cx) < 8)
		end
	end)
end
-- the last neck (61) behind the last arena, and the strip where the lap begins
region(-NECK / 2, END_Z, NECK / 2, centreZ(T.arenas) - R, function(ix, iz)
	floorCell(ix, iz, T.arenas, true)
end)
-- rock: every other cell of the corridor, from the bank to past the end, 28, 32 or 36 high by a smooth noise (as high as
-- its cave round a cave), but not where a cave is: the caves build their own
local rocks = 0
local passages = { { -CORRIDOR, BANK, CORRIDOR, BANK + 24 } } -- the stream's strip south of the bank is the lobby's
region(-CORRIDOR, END_Z - 24, CORRIDOR, BANK, function(ix, iz, cx, cz)
	local k = ix .. "," .. iz
	if not cellAt(ix, iz) and not caveCell[k] then
		local level = math.clamp(math.floor((math.noise(cx / 36, cz / 36, 7.3) + 0.5) * 3), 0, 2)
		local top = forcedTop[k] or (28 + 4 * level)
		local c = land(top, C.rock, C.rock, "rock")
		c.look = lookOf(arenaOfZ(cz))
		setCell(ix, iz, c)
		rocks += 1
	end
end)
for _, cave in ipairs(caves) do -- no column on a cave's cells
	local xa, xb = math.min(cave.side * FACE, cave.side * (FACE + cave.D)), math.max(cave.side * FACE, cave.side * (FACE + cave.D))
	table.insert(passages, { xa, cave.z - cave.W / 2, xb, cave.z + cave.W / 2 })
end

-- The checks over a face of a part: 2 x 2 checks a tile of `tile` studs, laid by world position (a side face's U runs
-- along it as seen from outside, from its left edge; V down from its top), so they run on across neighbouring parts.
local textures = 0
local function checks(part, face, transparency, tile)
	local cf, s = part.CFrame, part.Size
	local x0, x1, y1, z0, z1 = cf.X - s.X / 2, cf.X + s.X / 2, cf.Y + s.Y / 2, cf.Z - s.Z / 2, cf.Z + s.Z / 2
	local w0 = if face == Enum.NormalId.Right then -z1 elseif face == Enum.NormalId.Left then z0 elseif face == Enum.NormalId.Back then x0 else -x1
	local t = Instance.new("Texture")
	t.Name = "Checks"
	t.Texture = CHECKS
	t.Face = face
	t.StudsPerTileU, t.StudsPerTileV = tile, tile
	t.OffsetStudsU, t.OffsetStudsV = w0 % tile, (-y1) % tile
	t.Transparency = transparency
	t.Parent = part
	textures += 1
	return t
end

-- A cell's finish (MapBuilder's onCell). A floor tile: its theme's colour, no lighter or darker than the next, checks
-- over its top (8 studs a tile: a tile holds four checks, so the checks run on whatever corner the texture starts
-- from), Universal studs. A rock cell: grass on top, brown below, checks on what shows, and under the grass's lip on a
-- face over a floor, column by 4-stud column, the grass hanging on 0, 4 or 8 studs further.
local FACES = { { 1, 0, Enum.NormalId.Right }, { -1, 0, Enum.NormalId.Left }, { 0, 1, Enum.NormalId.Back }, { 0, -1, Enum.NormalId.Front } }
local skinRng = Random.new(77)
local plates = 0
local function hang(look, face, x0, z0, x1, z1, from, most) -- a plate of grass from `from` down, on a face over a floor
	local r = skinRng:NextNumber()
	local depth = math.min(if r < 0.4 then 0 elseif r < 0.82 then 4 else 8, most or 8)
	if depth > 0 then
		local p = span("Floors", x0, from - depth, z0, x1, from, z1, look.grass)
		checks(p, face, look.grassChecks, 8)
		plates += 1
	end
end
-- the columns of a face over a floor, 4 studs each, along it: on side k (FACES) of the cell at (x0, z0) whose grass's
-- lower edge is at `from`; d0, d1: how far the face runs (0 to 8: the cell's own side)
local function hangAlong(look, k, x0, z0, from, d0, d1)
	local d = FACES[k]
	for a = d0, d1 - 4, 4 do
		if d[1] ~= 0 then -- a face across x: the plate stands just outside it, its columns along z
			local fx = if d[1] > 0 then x0 + 8 else x0
			local px0, px1 = if d[1] > 0 then fx else fx - OVER, if d[1] > 0 then fx + OVER else fx
			hang(look, d[3], px0, z0 + a, px1, z0 + a + 4, from)
		else
			local fz = if d[2] > 0 then z0 + 8 else z0
			local pz0, pz1 = if d[2] > 0 then fz else fz - OVER, if d[2] > 0 then fz + OVER else fz
			hang(look, d[3], x0 + a, pz0, x0 + a + 4, pz1, from)
		end
	end
end
local function floorSkin(c, cap)
	local look = c.look
	cap.Color = if c.path then look.path elseif c.second then look.cap2 else look.cap
	cap.MaterialVariant = UNIVERSAL
	local t = Instance.new("Texture")
	t.Name = "Checks"
	t.Face = Enum.NormalId.Top
	t.StudsPerTileU, t.StudsPerTileV = 8, 8
	if look.lawn and not c.path and not c.second then
		t.Texture = LAWN_CHECKS
	else
		t.Texture = CHECKS
		t.Transparency = if c.path then 0.9 else 0.84
	end
	t.Parent = cap
	textures += 1
end
local function skin(c, cap, body, low)
	if c.zone == "tower" and c.look then
		floorSkin(c, cap)
		return
	end
	if c.zone ~= "rock" then
		return
	end
	local look = c.look
	local x0, z0 = c.ix * 8, c.iz * 8
	local shows, floorSide = {}, {}
	for k, d in ipairs(FACES) do
		local n = cellAt(c.ix + d[1], c.iz + d[2])
		if n == nil then
			shows[k] = not caveCell[(c.ix + d[1]) .. "," .. (c.iz + d[2])] -- the edge of the ridge (a cave covers its own)
		elseif n.zone ~= "rock" then
			shows[k], floorSide[k] = true, true
		elseif n.top < c.top then
			shows[k] = true
		end
	end
	local gx0, gx1, gz0, gz1 = x0, x0 + 8, z0, z0 + 8
	gx1 += if floorSide[1] then OVER else 0
	gx0 -= if floorSide[2] then OVER else 0
	gz1 += if floorSide[3] then OVER else 0
	gz0 -= if floorSide[4] then OVER else 0
	cap.Size = Vector3.new(gx1 - gx0, 4, gz1 - gz0)
	cap.CFrame = CFrame.new((gx0 + gx1) / 2, c.top - 2, (gz0 + gz1) / 2)
	cap.Color = look.grass
	if body then
		local bottom, upper = low - 0.6, c.top - 4
		body.Size = Vector3.new(8, upper - bottom, 8)
		body.CFrame = CFrame.new(x0 + 4, (bottom + upper) / 2, z0 + 4)
		body.Color = look.wall
		if c.top - low >= 16 then -- a tall face: the grass's uneven edge on every side over a floor
			for k in ipairs(FACES) do
				if floorSide[k] then
					hangAlong(look, k, x0, z0, c.top - 4, 0, 8)
				end
			end
		end
	end
	for k, f in ipairs(FACES) do
		if shows[k] then
			checks(cap, f[3], look.grassChecks, 8)
			if body then
				checks(body, f[3], look.wallChecks, 8)
			end
		end
	end
end
local tiles, bodies = B.buildGround({ ownWalls = { rock = true }, deep = { rock = 40, tower = 10 },
	columns = { default = { 26, 34, C.rock, shade(C.grass, 0.72) } }, passages = passages, onCell = skin })

---------------------------------------------------------------- the caves: built

local cavesFolder = B.group("Caves")
local function caveBox(group, s, d0, d1, y0, y1, z0, z1, color, extra)
	-- local depth d into the rock from the wall's face, on side s (1: the east wall)
	local xa, xb = s * (FACE + d0), s * (FACE + d1)
	return span(group, math.min(xa, xb), y0, z0, math.max(xa, xb), y1, z1, color, extra)
end
local DARK = Color3.fromRGB(14, 10, 12)
local function dark(extra)
	local e = { Studs = false, CastShadow = false }
	for k, v in extra or {} do
		e[k] = v
	end
	return e
end
local function buildCave(cave)
	local s, look = cave.side, lookOf(cave.arena)
	local zc, W, D, w, h, top = cave.z, cave.W, cave.D, cave.w, cave.h, cave.top
	local z0, z1, oz0, oz1 = zc - W / 2, zc + W / 2, zc - w / 2, zc + w / 2
	local face = if s > 0 then Enum.NormalId.Left else Enum.NormalId.Right -- the face that looks into the arena
	-- the wall round the mouth (piers and lintel, the arch's stepped corners), the walls' own brown and checks
	for _, p in {
		caveBox("Caves", s, 0, 2, -0.6, top - 4, z0, oz0, look.wall),
		caveBox("Caves", s, 0, 2, -0.6, top - 4, oz1, z1, look.wall),
		caveBox("Caves", s, 0, 2, h, top - 4, oz0, oz1, look.wall),
	} do
		checks(p, face, look.wallChecks, 8)
	end
	caveBox("Caves", s, 0, 2, h - 2, h, oz0, oz0 + 2, look.wall)
	caveBox("Caves", s, 0, 2, h - 2, h, oz1 - 2, oz1, look.wall)
	-- the grass over it, its lip over the arena, its lower edge uneven as the walls'
	checks(caveBox("Caves", s, -OVER, D, top - 4, top, z0, z1, look.grass), face, look.grassChecks, 8)
	for a = z0, z1 - 4, 4 do -- never down onto the frame round the arch (its top at h + 2)
		local fx = s * FACE
		hang(look, face, math.min(fx, fx - s * OVER), a, math.max(fx, fx - s * OVER), a + 4, top - 4, top - 4 - (h + 2))
	end
	-- the dark inside: the rock over it, its side and back walls, its floor; a black veil a stud inside the mouth
	caveBox("Caves", s, 2, D, h, top - 4, z0, z1, DARK, dark())
	caveBox("Caves", s, 2, D, -0.6, h, z0, oz0, DARK, dark())
	caveBox("Caves", s, 2, D, -0.6, h, oz1, z1, DARK, dark())
	caveBox("Caves", s, D - 2, D, -0.6, h, oz0, oz1, DARK, dark())
	caveBox("Floors", s, 0, D, -4, 0, z0, z1, DARK, dark())
	-- solid in TowerDoor, so the camera (which stops only at solid parts) never slides into the dark, while the enemies
	-- walk through it and spells pass it
	local veil = caveBox("Caves", s, 3, 3.2, 0, h, oz0, oz1, Color3.new(0, 0, 0),
		dark({ Name = "Veil", CanTouch = false, CollisionGroup = "TowerDoor" }))
	veil:SetAttribute("SpellsPass", true)
	-- the door: wizards meet it, their enemies walk through (collision group TowerDoor)
	caveBox("Caves", s, 0.5, 1, 0, h, oz0, oz1, Color3.new(1, 1, 1),
		dark({ Name = "Door", Transparency = 1, CanQuery = false, CanTouch = false, CollisionGroup = "TowerDoor" }))
	-- the frame of pale blocks round the arch: up each side, in over the stepped corners, across the top
	for _, r in {
		{ oz0 - 2, oz0, 0, h }, { oz0, oz0 + 2, h - 2, h + 2 }, { oz0 + 2, oz1 - 2, h, h + 2 },
		{ oz1 - 2, oz1, h - 2, h + 2 }, { oz1, oz1 + 2, 0, h },
	} do
		checks(caveBox("Caves", s, -0.5, 0.5, r[3], r[4], r[1], r[2], look.trim), face, 0.86, 4)
	end
	-- where its enemies appear: inside, behind the veil, facing out
	local marker = Instance.new("Part")
	marker.Name = if cave.lair then "Lair" else "Cave"
	marker.Anchored, marker.CanCollide, marker.CanQuery, marker.CanTouch = true, false, false, false
	marker.Transparency = 1
	marker.Size = Vector3.one
	local inside = Vector3.new(s * (FACE + D - (if cave.lair then 10 else 6)), 0, zc)
	marker.CFrame = CFrame.lookAt(inside, inside - Vector3.new(s, 0, 0))
	marker:SetAttribute("Arena", cave.arena)
	marker:SetAttribute("Lair", cave.lair)
	marker:SetAttribute("Mouth", Vector3.new(s * (FACE - 10), 0, zc))
	marker.Parent = cavesFolder
end
for _, cave in ipairs(caves) do
	buildCave(cave)
end

-- A meadow slab under the ridge's whole length, beyond the lobby's (which reaches z -320): from a high camera the tower
-- stands on ground, not in the sky. In parts of 1600 (a part is at most 2048 long) to 400 past the end: four for sixty
-- arenas (two, ending at z -3520, until 2026-12-16, when the slab stopped halfway along the longer tower).
local slabFrom = -320
while slabFrom > END_Z - 400 do
	local slabTo = math.max(slabFrom - 1600, END_Z - 400)
	span("Floors", -420, -2.2, slabTo, 420, -0.2, slabFrom, Color3.fromRGB(150, 196, 66), { Studs = false, CanQuery = false })
	slabFrom = slabTo
end
-- the ridge's outer sides and its far end: invisible walls (the rock is too high to climb, but levitation and teleports
-- should meet a wall, not a ledge)
bound(-CORRIDOR - 1, 0, END_Z - 24, -CORRIDOR, 90, BANK)
bound(CORRIDOR, 0, END_Z - 24, CORRIDOR + 1, 90, BANK)
bound(-CORRIDOR, 0, END_Z - 25, CORRIDOR, 90, END_Z - 24)

---------------------------------------------------------------- gates

-- Gate i: a wall of light across the neck south of arena i, red and solid as built; each client opens and colours its
-- own (TowerController.luau), its two posts with it, and scrolls its field. The last gate (61) closes arena 60's far side.
local gates = B.group("Gates")
for i = 1, T.arenas + 1 do
	local z = if i <= T.arenas then gateZ(i) else centreZ(T.arenas) - R - (PITCH - 2 * R) / 2
	local g = block(gates, CFrame.new(0, GATE_H / 2, z), Vector3.new(NECK, GATE_H, 0.6), Color3.fromRGB(255, 40, 50),
		{ Studs = false, Material = Enum.Material.Neon, Transparency = 0.3, CastShadow = false, CanTouch = false })
	g.Name = "Gate" .. i
	g:SetAttribute("Arena", i)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local field = Instance.new("Texture")
		field.Name = "Field"
		field.Texture = FIELD
		field.Face = face
		field.StudsPerTileU, field.StudsPerTileV = 16, 16
		field.Transparency = 0.05
		field.Parent = g
	end
	-- a glowing post on the wall at each end of the gate, the gate's colour; a gold sill and lintel across the neck
	for _, side in { -1, 1 } do
		local post = block(g, CFrame.new(side * (NECK / 2 - 0.35), GATE_H / 2 + 0.5, z), Vector3.new(0.7, GATE_H + 1, 2.4),
			Color3.fromRGB(255, 40, 50), { Studs = false, Material = Enum.Material.Neon, CastShadow = false, CanCollide = false, CanTouch = false, CanQuery = false })
		post.Name = "Post"
	end
	block(gates, CFrame.new(0, 0.15, z), Vector3.new(NECK, 0.3, 1.6), Color3.fromRGB(236, 182, 64), { Studs = false, Name = "Sill" .. i })
	block(gates, CFrame.new(0, GATE_H + 0.5, z), Vector3.new(NECK, 1, 1.6), Color3.fromRGB(236, 182, 64), { Studs = false, Name = "Lintel" .. i })
end

---------------------------------------------------------------- props: a couple in each arena's corners

-- in the corners by the diagonal walls, clear of the caves' mouths and the path
local rng = B.rng
for i = 1, T.arenas do
	local zc, look = centreZ(i), lookOf(i)
	for k = 1, 2 do
		local side = if (i + k) % 2 == 0 then -1 else 1
		local front = if k == 1 then 1 else -1
		local name = look.props[rng:NextInteger(1, #look.props)]
		local m = pack(name, side * 24, 0, zc + front * 34, { scale = rng:NextNumber(1.1, 1.4), recolor = look.recolor })
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p:SetAttribute("SpellsPass", true) -- decoration: spells fly on
			end
		end
	end
end

---------------------------------------------------------------- the jump stone, by the bridge's south end

-- A standing stone on the lawn east of the walk to the bridge: its prompt opens the list of stages a player may jump
-- to (their next one and every boss stage they have beaten: TowerStages.jumps).
local stone = Instance.new("Model")
stone.Name = "JumpStone"
local STONE = Vector3.new(20, 0, 44)
local base = block(stone, CFrame.new(STONE + Vector3.new(0, 0.6, 0)), Vector3.new(6, 1.2, 6), C.stoneDark)
base.Name = "Base"
local slab = block(stone, CFrame.new(STONE + Vector3.new(0, 5.7, 0)) * CFrame.Angles(0, math.rad(-90), 0), Vector3.new(3.6, 9, 1.8), C.stone)
slab.Name = "Stone"
block(stone, CFrame.new(STONE + Vector3.new(0, 10.6, 0)) * CFrame.Angles(0, math.rad(-90), 0), Vector3.new(4.2, 0.8, 2.4), C.stoneLight).Name = "Cap"
for _, s in { -1, 1 } do -- the rune on both faces, in gold (not glowing: in the lobby only the crystals and the portal glow)
	block(stone, CFrame.new(STONE + Vector3.new(s * 0.95, 6.2, 0)) * CFrame.Angles(0, math.rad(-90), 0), Vector3.new(1.4, 3.6, 0.12),
		C.gold, { Studs = false, CanCollide = false, Name = "Rune" })
end
local prompt = Instance.new("ProximityPrompt")
prompt.Name = "JumpPrompt"
prompt.ActionText = "Jump to a stage"
prompt.ObjectText = "Tower Stone"
prompt.HoldDuration = 0
prompt.MaxActivationDistance = 10
prompt.RequiresLineOfSight = false
prompt.Parent = slab
stone.Parent = B.root

---------------------------------------------------------------- the Continue hologram, past the bridge

-- A hologram on the funnel's floor just past the bridge, right of the path (since 2026-12-15, the owner: "should be
-- behind the brige ... on right side of a path and make it like with a hologram, floating Stage number"): a dark round
-- base with a glowing ring, a column of light rising from it (a Beam, its field of bands scrolling up), sparks rising in
-- it, and over it a floating sign each client writes ("CONTINUE", the furthest open stage) and bobs. Its prompt takes a
-- player to that stage (TowerService's "continue"); each client hides the sign, the light and the prompt from a player
-- who has cleared nothing yet (TowerController.luau). For a few hours that evening it was a plain pad on the walk south
-- of the bridge.
local HOLO = Vector3.new(18, 0, 6)
local CYAN = Color3.fromRGB(90, 235, 255)
local UP = CFrame.Angles(0, 0, math.pi / 2) -- a cylinder's axis (its X) turned up
local pad = block(B.root, CFrame.new(HOLO + Vector3.new(0, 0.3, 0)) * UP, Vector3.new(0.6, 8, 8), Color3.fromRGB(44, 52, 80),
	{ Shape = Enum.PartType.Cylinder, Studs = false, CanTouch = false, Name = "ContinuePad" })
block(pad, CFrame.new(HOLO + Vector3.new(0, 0.13, 0)) * UP, Vector3.new(0.26, 8.8, 8.8), CYAN,
	{ Shape = Enum.PartType.Cylinder, Studs = false, Material = Enum.Material.Neon, CanCollide = false, CanTouch = false, CanQuery = false,
		CastShadow = false, Name = "Ring" })
block(pad, CFrame.new(HOLO + Vector3.new(0, 0.66, 0)) * UP, Vector3.new(0.06, 5.6, 5.6), CYAN,
	{ Shape = Enum.PartType.Cylinder, Studs = false, Material = Enum.Material.Neon, Transparency = 0.25, CanCollide = false, CanTouch = false,
		CanQuery = false, CastShadow = false, Name = "Lens" })
local function attach(name, up)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = Vector3.new(up, 0, 0) -- the pad's X is up: `up` studs over its middle
	a.Parent = pad
	return a
end
local bottom, top = attach("BeamBottom", 0.4), attach("BeamTop", 11)
local column = Instance.new("Beam")
column.Name = "Column"
column.Attachment0, column.Attachment1 = top, bottom -- a Beam draws its image's top at Attachment0
column.Texture = FIELD
column.TextureMode = Enum.TextureMode.Wrap
column.TextureLength = 6
column.TextureSpeed = -0.5 -- the bands rise
column.Width0, column.Width1 = 5.6, 7
column.FaceCamera = true
column.LightEmission = 1
column.LightInfluence = 0
column.Color = ColorSequence.new(CYAN)
column.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.5), NumberSequenceKeypoint.new(1, 0.22) })
column.Parent = pad
local sparks = Instance.new("ParticleEmitter")
sparks.Name = "Sparks"
sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
sparks.Color = ColorSequence.new(CYAN, Color3.fromRGB(220, 255, 255))
sparks.LightEmission = 1
sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.6), NumberSequenceKeypoint.new(1, 0) })
sparks.Transparency = NumberSequence.new(0.2, 1)
sparks.Lifetime = NumberRange.new(1.8, 3)
sparks.Speed = NumberRange.new(2, 4)
sparks.EmissionDirection = Enum.NormalId.Right -- up, as the pad lies
sparks.SpreadAngle = Vector2.new(12, 12)
sparks.Rate = 16
sparks.Parent = bottom
local glow = Instance.new("PointLight")
glow.Color, glow.Range, glow.Brightness, glow.Shadows = CYAN, 14, 1.2, false
glow.Parent = top
attach("Sign", 7.6)
local go = Instance.new("ProximityPrompt")
go.Name = "ContinuePrompt"
go.ActionText = "Continue"
go.ObjectText = "Endless Tower"
go.HoldDuration = 0
go.MaxActivationDistance = 10
go.RequiresLineOfSight = false
go.Parent = pad

---------------------------------------------------------------- the marks

local root = B.root
root:SetAttribute("Origin", Vector3.new(0, 0, Z1))
root:SetAttribute("Gate1", Vector3.new(0, 0, gateZ(1)))
root:SetAttribute("Pitch", PITCH)
root:SetAttribute("Radius", R)
root:SetAttribute("Arenas", T.arenas)
root:SetAttribute("Bank", BANK)
root:SetAttribute("Entrance", CFrame.lookAt(Vector3.new(0, 3.5, 36), Vector3.new(0, 3.5, 0)))
local spawn = workspace:FindFirstChild("SpawnLocation")
local home = if spawn then spawn.Position + Vector3.new(0, 3.5, 0) else Vector3.new(0, 3.5, 96)
root:SetAttribute("Lobby", CFrame.lookAt(home, home + Vector3.new(0, 0, -10)))
local count = B.finish(CFrame.lookAt(Vector3.new(0, 3.5, 36), Vector3.new(0, 3.5, 0)))
-- the gates and the stone stream in with the arena they stand in; Map.Tower itself is a Folder, so its attributes are
-- always on every client
game:GetService("ChangeHistoryService"):SetWaypoint("Build the tower")
local lairs = 0
for _, cave in ipairs(caves) do
	lairs += if cave.lair then 1 else 0
end
return string.format("tower built: %d arenas, %d gates, %d caves (%d lairs), %d floor cells, %d rock cells, %d parts (%d tiles, %d bodies, %d grass plates), %d check textures; %d flickering faces drawn back; the end at z %d",
	T.arenas, #gates:GetChildren() // 3, #caves, lairs, floors, rocks, count, tiles, bodies, plates, textures, B.unflickered, END_Z)
