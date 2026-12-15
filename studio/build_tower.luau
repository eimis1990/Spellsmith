-- Generates the endless tower (wiki/entities/tower-map.md, since 2026-12-15): a chain of thirty octagonal arenas running
-- north from the lobby's stream, after the owner's top-down sketch (a chain of rounded arenas between side walls,
-- "smth like steal an egg"). From the stream's far bank a funnel narrows into the first neck; each neck (two tiles
-- wide, one long) joins one arena to the next and holds that arena's gate, a holographic wall each client colours from
-- its own progress (green and open up to its highest stage plus one, red and solid past it: TowerController.luau).
-- Behind the last arena a short strip past gate 31 leads round to the first arena again (TowerService.luau's lap).
-- Arenas are clean: a floor with a path down its middle, the rock of the walls round it, a prop or two in the corners.
-- Each ten arenas has its colours: the forest's for 1 to 10, the mire's for 11 to 20, the grotto's for 21 to 30.
--
-- The ground is MapBuilder's grid of 8-stud tiles (src/ServerStorage/Spellsmith/MapBuilder.luau): the floors at height
-- 0, and every other cell of the tower's corridor (|x| < 72) a rock cell 26 to 36 high, so the walls are a solid ridge
-- with the arenas sunk in it, too high to see over or climb. Props come from the owner's bought map pack in
-- ServerStorage.Spellsmith.StuddedPack (licensed for use, not redistribution: wiki/entities/studded-map-pack.md).
--
-- The game reads its marks (CastZones.luau's tower(), arenaCentre(), towerArena()): on Map.Tower the attributes Origin
-- (arena 1's centre), Gate1, Pitch, Radius, Arenas and Entrance (where Leave puts a player: the bridge's south end,
-- facing the tower); Map.Tower.Gates.Gate1 to Gate31 (attribute Arena); Map.Tower.JumpStone with its JumpPrompt.
--
-- Run in Studio, Edit mode, through the Roblox Studio MCP `execute_luau` tool or the command bar, after
-- studio/build_map.luau (the lobby leaves the tower's corridor empty). Safe to re-run: it rebuilds only Map.Tower and
-- Map.Ground.Tower.
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
-- clones, since Studio caches a module's first require
local MapBuilder = require(ServerStorage.Spellsmith.MapBuilder:Clone())
local Config = require(ReplicatedStorage.Spellsmith.Config:Clone())
local T = Config.Tower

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
local function centreZ(i)
	return Z1 - PITCH * (i - 1)
end
local function gateZ(i) -- gate i stands in the neck south of arena i
	return centreZ(i) + R + (PITCH - 2 * R) / 2
end
local LAST = centreZ(T.arenas) - R - (PITCH - 2 * R) -- the end of neck 31
local STRIP = 16 -- the strip behind gate 31 where the lap begins
local END_Z = LAST - STRIP

-- Each ten arenas: { floor cap, floor side, path, rock cap, rock side, props }
local LOOKS = {
	Forest = { cap = C.grass, side = C.dirtDark, path = C.dirt, rockCap = shade(C.grass, 0.72), rockSide = C.rock,
		props = { "Mossy Boulder", "Fern Cluster", "Mushroom Cluster", "Round Bush" } },
	Mire = { cap = C.marsh, side = C.mud, path = shade(C.dirtDark, 0.9), rockCap = C.mossRock, rockSide = C.rockDark,
		props = { "Swamp Fern", "Cattail Clump", "Glow Spore Bush", "Mossy Stump" }, recolor = "mire" },
	Grotto = { cap = C.caveLight, side = C.cave, path = C.rune, rockCap = C.caveRock, rockSide = C.cave,
		props = { "Ice Crystal Cluster", "Crystal Shrub", "Blue Crystal Spire", "Gem Sprouts" }, recolor = "crystal" },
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

---------------------------------------------------------------- the ground: floors, then rock round them

local floors = 0
local function floorCell(ix, iz, i, path)
	local look = lookOf(i)
	setCell(ix, iz, land(0, if path then look.path else look.cap, look.side, "tower"))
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
-- neck 31 behind the last arena, and the strip where the lap begins
region(-NECK / 2, END_Z, NECK / 2, centreZ(T.arenas) - R, function(ix, iz)
	floorCell(ix, iz, T.arenas, true)
end)
-- rock: every other cell of the corridor, from the bank to past the end, stepped by a smooth noise
local rocks = 0
region(-CORRIDOR, END_Z - 24, CORRIDOR, BANK, function(ix, iz, cx, cz)
	if not cellAt(ix, iz) then
		local look = lookOf(arenaOfZ(cz))
		local top = 26 + math.floor((math.noise(cx / 36, cz / 36, 7.3) + 0.5) * 10)
		setCell(ix, iz, land(math.clamp(top, 26, 36), look.rockCap, look.rockSide, "rock"))
		rocks += 1
	end
end)
-- (the stream's strip south of the bank is the lobby's: no column stands there, beside the funnel's first row)
local tiles, bodies = B.buildGround({ ownWalls = { rock = true }, deep = { rock = 40, tower = 10 },
	columns = { default = { 26, 34, C.rock, shade(C.grass, 0.72) } }, passages = { { -CORRIDOR, BANK, CORRIDOR, BANK + 24 } } })

-- A meadow slab under the ridge's whole length, beyond the lobby's (which reaches z -320): from a high camera the tower
-- stands on ground, not in the sky. Two parts: a part is at most 2048 long.
for k = 0, 1 do
	local z0, z1 = -320 - k * 1600, -320 - (k + 1) * 1600
	if z1 < END_Z - 400 then
		z1 = END_Z - 400
	end
	span("Floors", -420, -2.2, z1, 420, -0.2, z0, Color3.fromRGB(150, 196, 66), { Studs = false, CanQuery = false })
end
-- the ridge's outer sides and its far end: invisible walls (the rock is too high to climb, but levitation and teleports
-- should meet a wall, not a ledge)
bound(-CORRIDOR - 1, 0, END_Z - 24, -CORRIDOR, 90, BANK)
bound(CORRIDOR, 0, END_Z - 24, CORRIDOR + 1, 90, BANK)
bound(-CORRIDOR, 0, END_Z - 25, CORRIDOR, 90, END_Z - 24)

---------------------------------------------------------------- gates

-- Gate i: a translucent wall across the neck south of arena i, red and solid as built; each client opens and colours
-- its own (TowerController.luau). Gate 31 closes arena 30's far side.
local gates = B.group("Gates")
for i = 1, T.arenas + 1 do
	local z = if i <= T.arenas then gateZ(i) else centreZ(T.arenas) - R - (PITCH - 2 * R) / 2
	local g = block(gates, CFrame.new(0, GATE_H / 2, z), Vector3.new(NECK, GATE_H, 0.6), Color3.fromRGB(255, 70, 80),
		{ Studs = false, Material = Enum.Material.Neon, Transparency = 0.55, CastShadow = false, CanTouch = false })
	g.Name = "Gate" .. i
	g:SetAttribute("Arena", i)
	-- a glowing sill and lintel across the neck, so an open gate's place still reads
	block(gates, CFrame.new(0, 0.15, z), Vector3.new(NECK, 0.3, 1.6), Color3.fromRGB(236, 182, 64), { Studs = false, Name = "Sill" .. i })
	block(gates, CFrame.new(0, GATE_H + 0.5, z), Vector3.new(NECK, 1, 1.6), Color3.fromRGB(236, 182, 64), { Studs = false, Name = "Lintel" .. i })
end

---------------------------------------------------------------- props: a couple in each arena's corners

local rng = B.rng
for i = 1, T.arenas do
	local zc, look = centreZ(i), lookOf(i)
	for k = 1, 2 do
		local side = if (i + k) % 2 == 0 then -1 else 1
		local front = if k == 1 then 1 else -1
		local name = look.props[rng:NextInteger(1, #look.props)]
		local m = pack(name, side * 34, 0, zc + front * 22, { scale = rng:NextNumber(1.1, 1.4), recolor = look.recolor })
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

---------------------------------------------------------------- the marks

local root = B.root
root:SetAttribute("Origin", Vector3.new(0, 0, Z1))
root:SetAttribute("Gate1", Vector3.new(0, 0, gateZ(1)))
root:SetAttribute("Pitch", PITCH)
root:SetAttribute("Radius", R)
root:SetAttribute("Arenas", T.arenas)
root:SetAttribute("Entrance", CFrame.lookAt(Vector3.new(0, 3.5, 36), Vector3.new(0, 3.5, 0)))
local count = B.finish(CFrame.lookAt(Vector3.new(0, 3.5, 36), Vector3.new(0, 3.5, 0)))
-- the gates and the stone stream in with the arena they stand in; Map.Tower itself is a Folder, so its attributes are
-- always on every client
game:GetService("ChangeHistoryService"):SetWaypoint("Build the tower")
return string.format("tower built: %d arenas, %d gates, %d floor cells, %d rock cells, %d parts (%d tiles, %d bodies); %d flickering faces drawn back; the end at z %d",
	T.arenas, #gates:GetChildren() // 3, floors, rocks, count, tiles, bodies, B.unflickered, END_Z)
