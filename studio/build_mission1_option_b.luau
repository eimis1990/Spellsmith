-- Generates the Option B Mission 1 prototype ("Ancient Crossroads & Twin-Route Valley") at ORIGIN = (3000, 0, -3000)
-- using modular pieces from ServerStorage.Spellsmith.StuddedPack ("1000+ Studded Map Pack" by @EmperorDrJack).
-- Does NOT delete or alter Map.Lobby or the original Mission 1 (at z = -3041..-3512): it builds into
-- Map.Mission1B and Map.Ground.Mission1B, archives the old Mission 1 enemy markers into EnemySpawns_OldMission1,
-- places Option B's enemy markers into EnemySpawns, and points PortalTrigger.Arrival to Option B's Arrival Glade.
--
-- Safe to re-run in Edit mode: deletes and rebuilds only Map.Mission1B, Map.Ground.Mission1B, and Option B's markers.
-- Kept for the record since 2026-12-15: Map.Mission1B is the Mission 1 made in Studio since 2026-12-11, and the place
-- holds its only copy. A run would delete it and build the prototype of 2026-12-10 in its place, so it refuses.
if workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Mission1B") then
	return "refused: Map.Mission1B is the map made in Studio since 2026-12-11, and the place holds its only copy"
end

local PACK = game:GetService("ServerStorage").Spellsmith:FindFirstChild("StuddedPack")
assert(PACK, "build_mission1_option_b: ServerStorage.Spellsmith.StuddedPack is missing")

local ORIGIN = Vector3.new(3000, 0, -3000)
local ARRIVAL_LOCAL = Vector3.new(0, 3.5, 48)
local map = workspace:WaitForChild("Map")
local ground = map:WaitForChild("Ground")

-- Clean up only previous Option B output (leave Lobby and original Mission 1 completely untouched)
for _, pair in ipairs({ { map, "Mission1B" }, { ground, "Mission1B" } }) do
	local old = pair[1]:FindFirstChild(pair[2])
	if old then
		old:Destroy()
	end
end

local root = Instance.new("Folder")
root.Name = "Mission1B"
root.Parent = map

local groundB = Instance.new("Folder")
groundB.Name = "Mission1B"
groundB.Parent = ground

local function sub(name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = root
	return f
end

local F_PATHS = Instance.new("Folder")
F_PATHS.Name = "Paths"
F_PATHS.Parent = groundB -- inside Map.Ground so AimIndicator hits walkable path surfaces cleanly!
local F_STRUCTURES = sub("Structures")
local F_FOREST = sub("Forest")
local F_PROPS = sub("Props")
local F_BOUNDS = sub("Bounds")
local F_KEYBOXES = sub("KeyBoxes")

local rng = Random.new(20261211)
local placed = 0
local function tickWait()
	placed += 1
	if placed % 40 == 0 then
		task.wait()
	end
end

local function worldCF(lx, ly, lz, yawDeg)
	return CFrame.new(ORIGIN.X + lx, ORIGIN.Y + (ly or 0), ORIGIN.Z + lz) * CFrame.Angles(0, math.rad(yawDeg or 0), 0)
end

-- Keep-clear registry for trees and scatter props: circles { lx, lz, r } or rectangles { rect=true, x0, z0, x1, z1 }
local keepClear = {}
local function keep(lx, lz, r)
	table.insert(keepClear, { lx, lz, r })
end
local function keepRect(x0, z0, x1, z1, pad)
	pad = pad or 0
	table.insert(keepClear, { rect = true, x0 = x0 - pad, z0 = z0 - pad, x1 = x1 + pad, z1 = z1 + pad })
end
local function isClear(lx, lz, r)
	for _, c in ipairs(keepClear) do
		if c.rect then
			if lx + r > c.x0 and lx - r < c.x1 and lz + r > c.z0 and lz - r < c.z1 then
				return false
			end
		else
			local dx, dz = lx - c[1], lz - c[2]
			if dx * dx + dz * dz < (c[3] + r) * (c[3] + r) then
				return false
			end
		end
	end
	return true
end

-- Clone a StuddedPack piece and ALWAYS normalize its pivot to CFrame.identity (clearing PrimaryPart so a tile's
-- Body at y=1.5 or a corner's Body at z=-2.4 NEVER shifts the piece off the ground or off the 16-stud grid!).
local function clonePack(name)
	local tpl = PACK:FindFirstChild(name)
	assert(tpl, "build_mission1_option_b: missing StuddedPack piece: " .. name)
	local m = tpl:Clone()
	m.PrimaryPart = nil
	m.WorldPivot = CFrame.identity
	return m
end

-- Adjust physics/gameplay attributes on placed pack pieces so canopies, grass blades and water reeds never snag
-- players or block spells, while trunks, boulders, walls and ground slabs stay solid.
local function tunePiece(m, opts)
	opts = opts or {}
	local kind = m:GetAttribute("Kind")
	local piv = m:GetPivot()
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
			local lp = piv:PointToObjectSpace(p.Position)
			if opts.stripAbove and lp.Y > opts.stripAbove then
				p:Destroy()
				continue
			end
			if opts.noCollideAll then
				p.CanCollide = false
				p.CanQuery = opts.queryGround == true
				p.CanTouch = false
			elseif kind == "Terrain" then
				-- Ground tiles are 32x32x4 (top at localY = 4); anything above 4.02 is small decorative clutter
				if lp.Y > 4.02 then
					p.CanCollide = false
					p.CanQuery = false
					p.CanTouch = false
				end
			elseif kind == "Water" then
				if p.Name == "Water" then
					p.CanCollide = false
					p.CanQuery = false
				elseif math.min(p.Size.X, p.Size.Z) < 1.2 and lp.Y > 4.02 then
					p.CanCollide = false
					p:SetAttribute("SpellsPass", true)
				end
			elseif kind == "Path" then
				if opts.isBridge then
					if lp.Y > 2.2 then
						p:SetAttribute("SpellsPass", true)
					end
				else
					-- Solid, real walkable ground so both players and enemies step ON TOP of every path!
					-- Only tiny raised decorative grass tufts (> 0.68) stay non-colliding so they never snag.
					if lp.Y > 0.68 then
						p.CanCollide = false
						p.CanQuery = false
						p.CanTouch = false
					else
						p.CanCollide = true
						p.CanQuery = true
						p.CanTouch = true
					end
				end
			elseif kind == "Plant" then
				if opts.isTree then
					local c = p.Color
					local isWood = (c.R > c.B * 1.15 and c.R > c.G and c.R < 0.65 and c.G < 0.45)
					if not isWood or lp.Y > 7.5 then
						p.CanCollide = false
						p.CanQuery = false
						p.CanTouch = false
					end
				elseif opts.isCrystal then
					-- Crystal spires & clusters stay solid and keep their glow
				else
					p.CanCollide = false
					p.CanQuery = false
					p.CanTouch = false
				end
			end
		end
	end
end

local function placePack(name, parent, lx, ly, lz, yawDeg, opts)
	opts = opts or {}
	local m = clonePack(name)
	if opts.name then
		m.Name = opts.name
	end
	if opts.scale and opts.scale ~= 1 then
		m:ScaleTo(opts.scale)
	end
	if opts.recolor then
		opts.recolor(m)
	end
	m:PivotTo(worldCF(lx, ly, lz, yawDeg))
	tunePiece(m, opts)
	m.Parent = parent
	tickWait()
	return m
end

-- Recolors Ice Castle Tower into an overgrown mossy slate-stone watchtower for the East Keep
local function recolorCastleStone(m)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local c = p.Color
			if c.R > 0.85 and c.G > 0.72 and c.B < 0.65 then
				p.Color = Color3.fromRGB(235, 192, 92)
			elseif c.B > c.R + 0.12 and c.G < 0.55 then
				p.Color = Color3.fromRGB(82, 68, 114)
			elseif c.B > 0.75 and c.G > 0.75 then
				p.Color = Color3.fromRGB(148, 148, 158)
			else
				p.Color = Color3.fromRGB(112, 114, 126)
			end
			if p.Material == Enum.Material.Ice or p.Material == Enum.Material.Glass then
				p.Material = Enum.Material.Plastic
			end
		end
	end
end

-- Recolors a dirt path corner/junction into matching cobblestone grey for the East Keep road
local function recolorCobble(m)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local c = p.Color
			if c.R > c.B * 1.15 then
				local lum = 0.50 + 0.14 * (c.R - 0.5)
				p.Color = Color3.new(lum, lum * 1.01, lum * 1.05)
			end
		end
	end
end

-- Creates a crisp studded paving block (SmoothPlastic + Studs MaterialVariant) flush on y = 0
local function stoneSlab(parent, name, lx, ly, lz, sx, sy, sz, color, yawDeg, noCollide)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = not noCollide
	p.CanQuery = true
	p.CanTouch = false
	p.Size = Vector3.new(sx, sy, sz)
	p.CFrame = worldCF(lx, ly, lz, yawDeg)
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.MaterialVariant = "Studs"
	p.Parent = parent
	return p
end

---------------------------------------------------------------- 1. GROUND GRID (32x32 tiles, 100% flush at y = 0.0)
-- Every tile has slab top at localY = 4.0 and WorldPivot = CFrame.identity, so placing at y = -4.0 puts ALL ground
-- and river banks at EXACT y = 0.000! Strip small protruding ground clutter inside the playable valley so combat
-- ground is crisp, clean, and readable.

local function tileSpec(gx, gz)
	-- Row gz = -6 (lz = -192): Gorge River running East-West across the whole valley
	if gz == -6 then
		if gx == -4 then
			return "Snow River Corner 32", 0, false -- connects Frozen Brook South (+Z) <-> Gorge River East (+X)
		elseif gx <= -5 then
			return "Snow Tile 32", 0, true
		elseif gx == -3 or gx == -2 then
			return "Snow River Straight 32", 90, false
		else
			return "River Straight 32", 90, false
		end
	end

	-- Frozen Brook column gx = -4 (lx = -128) flowing South from the Gorge Corner (-128, -192)
	if gx == -4 and gz >= -5 and gz <= 3 then
		return "Snow River Straight 32", 0, false
	end

	-- Boss Island & Crystal Guardian Court (gz = -12..-7)
	if gz <= -7 then
		if gx >= -2 and gx <= 2 and gz >= -10 and gz <= -7 then
			return "Crystal Tile 32", 0, true
		elseif gx <= -3 then
			return "Snow Tile 32", 0, true
		else
			return "Grass Tile 32", 0, true
		end
	end

	-- West Wing (3A: Frozen Brook & Frost Glade + Ice Cavern Alcove): gx <= -2, gz = -5..-1
	if gx <= -2 and gz >= -5 and gz <= -1 then
		return "Snow Tile 32", 0, true
	end
	if gx <= -5 and gz >= 0 then
		return "Snow Tile 32", 0, true
	end

	-- East Wing, Center & Arrival Glade: crisp clean studded grass (surface tufts stripped for uncluttered ground)
	return "Grass Tile 32", 0, true
end

for gx = -6, 6 do
	for gz = -12, 3 do
		local lx, lz = gx * 32, gz * 32
		local pieceName, yaw, strip = tileSpec(gx, gz)
		-- Strip parts above 4.02 on Terrain tiles (3.6 on Crystal Tile 32) so only the flat 32x32 studded floor remains
		local opts = strip and { stripAbove = (pieceName == "Crystal Tile 32" and 3.6 or 4.02) } or nil
		placePack(pieceName, groundB, lx, -4, lz, yaw, opts)
	end
end

-- Seamless outer meadow/valley slab well beneath y = 0 so the horizon never shows void
local farBase = Instance.new("Part")
farBase.Name = "GroundBaseB"
farBase.Anchored = true
farBase.CanCollide = false
farBase.CanQuery = false
farBase.Size = Vector3.new(1100, 2, 1200)
farBase.CFrame = worldCF(0, -5.2, -140, 0)
farBase.Color = Color3.fromRGB(92, 158, 60)
farBase.Material = Enum.Material.SmoothPlastic
farBase.Parent = groundB

---------------------------------------------------------------- 2. ZONE 2: THE GREAT BLOSSOM CROSSROADS (0, -32)
local plazaModel = Instance.new("Model")
plazaModel.Name = "BlossomCrossroads"
plazaModel.Parent = F_STRUCTURES

local plazaOuter = Instance.new("Part")
plazaOuter.Name = "PlazaOuter"
plazaOuter.Shape = Enum.PartType.Cylinder
plazaOuter.Anchored = true
plazaOuter.CanCollide = true
plazaOuter.CanQuery = true
plazaOuter.Size = Vector3.new(0.18, 56, 56)
plazaOuter.CFrame = worldCF(0, 0.02, -32, 0) * CFrame.Angles(0, 0, math.rad(90))
plazaOuter.Color = Color3.fromRGB(132, 134, 146)
plazaOuter.Material = Enum.Material.SmoothPlastic
plazaOuter.MaterialVariant = "Studs"
plazaOuter.Parent = groundB

local plazaInner = Instance.new("Part")
plazaInner.Name = "PlazaInner"
plazaInner.Shape = Enum.PartType.Cylinder
plazaInner.Anchored = true
plazaInner.CanCollide = true
plazaInner.CanQuery = true
plazaInner.Size = Vector3.new(0.22, 50, 50)
plazaInner.CFrame = worldCF(0, 0.04, -32, 0) * CFrame.Angles(0, 0, math.rad(90))
plazaInner.Color = Color3.fromRGB(178, 174, 168)
plazaInner.Material = Enum.Material.SmoothPlastic
plazaInner.MaterialVariant = "Studs"
plazaInner.Parent = groundB

local planter = Instance.new("Part")
planter.Name = "BlossomPlanter"
planter.Shape = Enum.PartType.Cylinder
planter.Anchored = true
planter.CanCollide = true
planter.Size = Vector3.new(1.5, 13.5, 13.5)
planter.CFrame = worldCF(0, 0.75, -32, 0) * CFrame.Angles(0, 0, math.rad(90))
planter.Color = Color3.fromRGB(142, 140, 148)
planter.Material = Enum.Material.SmoothPlastic
planter.MaterialVariant = "Studs"
planter.Parent = plazaModel

local planterSoil = Instance.new("Part")
planterSoil.Name = "BlossomSoil"
planterSoil.Shape = Enum.PartType.Cylinder
planterSoil.Anchored = true
planterSoil.CanCollide = true
planterSoil.Size = Vector3.new(1.65, 11.2, 11.2)
planterSoil.CFrame = worldCF(0, 0.78, -32, 0) * CFrame.Angles(0, 0, math.rad(90))
planterSoil.Color = Color3.fromRGB(110, 82, 56)
planterSoil.Material = Enum.Material.SmoothPlastic
planterSoil.MaterialVariant = "Studs"
planterSoil.Parent = plazaModel

-- Hero Great Cherry Blossom Tree (scale 2.6, canopy walk-through)
placePack("Cherry Blossom Tree", F_FOREST, 0, 1.4, -32, 22, { scale = 2.6, isTree = true, name = "GreatBlossomTree" })

-- Peony patches & 4 Stone Lanterns framing the Blossom Crossroads diagonals
for _, d in ipairs({ { -18, -14 }, { 18, -14 }, { -18, -50 }, { 18, -50 } }) do
	placePack("Stone Lantern", F_PROPS, d[1], 0, d[2], 0)
end
for _, d in ipairs({ { -9, -24 }, { 9, -24 }, { -9, -40 }, { 9, -40 } }) do
	placePack("Peony Patch", F_PROPS, d[1], 0.1, d[2], rng:NextNumber(0, 360), { scale = 0.75 })
end
keep(0, -32, 34)

---------------------------------------------------------------- 3. SEAMLESS MODULAR PATHS (16-stud grid, flush on y = 0!)
-- With WorldPivot = CFrame.identity on all path pieces, every Straight, Corner, and T Junction lies flush on y = 0.0
-- (sunk -0.04 so zero gap ever shows beneath it) and connects edge-to-edge at exact +-8.0 studs with ZERO breaks!
local function pathAt(pieceName, lx, lz, yawDeg, opts)
	placePack(pieceName, F_PATHS, lx, -0.06, lz, yawDeg, opts)
	keep(lx, lz, 11)
end
local function cobbleAt(pieceName, lx, lz, yawDeg)
	pathAt(pieceName, lx, lz, yawDeg, { recolor = recolorCobble })
end

-- Arrival Glade -> Blossom Crossroads (South to North along lx = 0)
for _, lz in ipairs({ 48, 32, 16, 0 }) do
	pathAt("Dirt Path Straight", 0, lz, 0)
end
keep(0, 48, 18)

-- West Route (3A: Frozen Brook & Frost Glade)
pathAt("Dirt Path Straight", -32, -32, 90)
pathAt("Dirt Path Straight", -48, -32, 90)
pathAt("Snow Path Straight", -64, -32, 90)
pathAt("Snow Path Corner", -80, -32, 0) -- connects East (+X) <-> North (-Z)
pathAt("Snow Path Straight", -80, -48, 0)
pathAt("Snow Path Straight", -80, -64, 0)
pathAt("Snow Path Straight", -80, -80, 0)
pathAt("Snow Path T Junction", -80, -96, 180) -- N-S + West branch (-X) to Frozen Brook Bridge & Ice Cavern
pathAt("Snow Path Straight", -96, -96, 90)
pathAt("Snow Path Straight", -112, -96, 90)
pathAt("Snow Path Straight", -144, -96, 90) -- west bank straight into Ice Cavern Alcove
pathAt("Snow Path Straight", -80, -112, 0)
pathAt("Snow Path Straight", -80, -128, 0)
pathAt("Snow Path Corner", -80, -144, -90) -- connects South (+Z) <-> East (+X)
pathAt("Snow Path Straight", -64, -144, 90)
pathAt("Snow Path Straight", -48, -144, 90)
pathAt("Dirt Path Straight", -32, -144, 90)
pathAt("Dirt Path Straight", -16, -144, 90)

-- East Route (3B: Overgrown Watchtower & Keep + Sunken Reliquary)
pathAt("Dirt Path Straight", 32, -32, 90)
pathAt("Dirt Path Straight", 48, -32, 90)
pathAt("Cobble Path Straight", 64, -32, 90)
cobbleAt("Dirt Path Corner", 80, -32, 90) -- connects West (-X) <-> North (-Z)
pathAt("Cobble Path Straight", 80, -48, 0)
pathAt("Cobble Path Straight", 80, -64, 0)
pathAt("Cobble Path Straight", 80, -80, 0)
pathAt("Cobble Path Straight", 80, -96, 0)
cobbleAt("Dirt Path T Junction", 80, -112, 0) -- N-S + East branch (+X) into Sunken Reliquary
pathAt("Cobble Path Straight", 96, -112, 90)
pathAt("Cobble Path Straight", 80, -128, 0)
cobbleAt("Dirt Path Corner", 80, -144, 180) -- connects South (+Z) <-> West (-X)
pathAt("Cobble Path Straight", 64, -144, 90)
pathAt("Dirt Path Straight", 48, -144, 90)
pathAt("Dirt Path Straight", 32, -144, 90)
pathAt("Dirt Path Straight", 16, -144, 90)

-- Central Convergence -> Rune-Stone Bridge -> Through Boss Gate into Boss Arena
pathAt("Dirt Path T Junction", 0, -144, 90) -- E-W + North (-Z)
pathAt("Cobble Path Straight", 0, -160, 0)
pathAt("Cobble Path Straight", 0, -176, 0)
pathAt("Cobble Path Straight", 0, -208, 0) -- north bridge exit straight through Boss Gate arch
pathAt("Cobble Path Straight", 0, -222, 0) -- joins seamlessly into the Boss Arena circular floor

keepRect(-26, -132, 26, -64, 2)

---------------------------------------------------------------- 4. ZONE 3A: ICE CAVERN ALCOVE & FROZEN BROOK BRIDGE
-- Snow Plank Bridge spanning Frozen Brook at (-128, -96), East-West (flush with banks at y = 0!)
placePack("Snow Plank Bridge 16", F_STRUCTURES, -128, -0.35, -96, 90, { isBridge = true, name = "FrozenBrookBridge" })
local snowBridgeDeck = Instance.new("Part")
snowBridgeDeck.Name = "SnowBridgeDeck"
snowBridgeDeck.Anchored = true
snowBridgeDeck.Transparency = 1
snowBridgeDeck.CanCollide = true
snowBridgeDeck.CanQuery = true
snowBridgeDeck.Size = Vector3.new(18, 0.4, 8)
snowBridgeDeck.CFrame = worldCF(-128, 0.25, -96, 0)
snowBridgeDeck.Parent = groundB
keep(-128, -96, 14)

-- Snow Waterfall feeding the Gorge River Corner at (-141, -192)
placePack("Snow Waterfall Cliff 16", F_STRUCTURES, -141, -0.6, -192, -90)
keep(-141, -192, 16)

-- Ice Cavern Alcove around (-158, -96): Snow Rock Arch mouth + Snow Cliff Walls wrapping seamlessly around the back
placePack("Snow Rock Arch", F_STRUCTURES, -147, 0, -96, 90, { name = "IceCavernArch" })
placePack("Snow Cliff Wall 16", F_STRUCTURES, -174, 0, -96, 90)
placePack("Snow Cliff Corner Inner", F_STRUCTURES, -170, 0, -112, 0)
placePack("Snow Cliff Corner Inner", F_STRUCTURES, -170, 0, -80, 90)
placePack("Snow Cliff Wall 16", F_STRUCTURES, -158, 0, -114, 0)
placePack("Snow Cliff Wall 16", F_STRUCTURES, -158, 0, -78, 180)
-- Intentional Ice Crystals framing ONLY the cavern entrance & brook landmarks (no scattered clutter!)
for _, ic in ipairs({
	{ -150, -85, 1.1 }, { -150, -107, 1.15 }, { -166, -104, 1.0 }, { -166, -88, 1.0 },
	{ -112, -78, 1.2 }, { -112, -114, 1.2 },
}) do
	placePack("Ice Crystal Cluster", F_PROPS, ic[1], 0, ic[2], rng:NextNumber(0, 360), { scale = ic[3], isCrystal = true })
	keep(ic[1], ic[2], 7)
end
keepRect(-178, -118, -138, -74, 4)

---------------------------------------------------------------- 5. ZONE 3B: COHESIVE OVERGROWN CASTLE RUINS & SUNKEN RELIQUARY
-- Architectural Ruined Keep Courtyard (clean studded stone paving + continuous castle walls + 2 watchtowers + Sunken Reliquary)
-- Keep Courtyard Stone Floor (lx = 64..122, lz = -100..-24) so the Keep reads immediately as a real ruined castle!
stoneSlab(groundB, "KeepCourtyardFloor", 93, 0.01, -62, 58, 0.14, 76, Color3.fromRGB(132, 134, 144), 0, false)

-- South Keep Curtain Wall (lz = -22): continuous stone + vine castle wall from corner lx = 62 to SouthWatchtower
for _, lx in ipairs({ 70, 86, 102 }) do
	placePack(lx == 86 and "Stone Wall 16" or "Vine Wall 16", F_STRUCTURES, lx, 0, -22, 0)
end
-- East Keep Curtain Wall (lx = 124): connects SouthWatchtower (122, -24) straight North to EastWatchtower (124, -84)
placePack("Vine Wall 16", F_STRUCTURES, 124, 0, -44, 90)
placePack("Stone Wall 16", F_STRUCTURES, 124, 0, -60, 90)

-- West Keep Wall (lx = 62): intentional entrance opening at lz = -32 (framed by pillar lanterns!) & solid ruined wall north of it
placePack("Stone Wall 16", F_STRUCTURES, 62, 0, -52, 90)
placePack("Vine Wall 16", F_STRUCTURES, 62, 0, -68, 90)
placePack("Stone Wall 16", F_STRUCTURES, 62, 0, -84, 90)

-- North Keep Dividing Wall (lz = -100): separates Keep Courtyard from Sunken Reliquary approach (clean opening at lx = 80 for cobble road!)
-- Extends all the way across lx = 98..138 so it meets the East Reliquary wall cleanly with ZERO back-door gap.
placePack("Stone Wall 16", F_STRUCTURES, 106, 0, -100, 0)
placePack("Vine Wall 16", F_STRUCTURES, 122, 0, -100, 0)
placePack("Stone Wall 16", F_STRUCTURES, 130, 0, -100, 0)

-- Two Overgrown Stone Watchtowers anchoring the Keep's East corners
placePack("Ice Castle Tower", F_STRUCTURES, 122, 0, -24, -45, { scale = 1.0, recolor = recolorCastleStone, name = "SouthWatchtower" })
placePack("Ice Castle Tower", F_STRUCTURES, 124, 0, -84, -90, { scale = 1.08, recolor = recolorCastleStone, name = "EastWatchtower" })

-- Ruined Interior Keep Colonnade & Single Fallen Ruin Column (architectural cover for Golem fights, zero random rocks!)
placePack("Stone Wall 16", F_STRUCTURES, 98, 0, -58, 90) -- broken hall wall splitting courtyard
placePack("Fallen Ruin Column", F_PROPS, 104, 0, -42, 22) -- dramatic fallen column beside the hall wall
for _, lp in ipairs({
	{ 62, -24 }, { 62, -40 }, -- Keep West Gate lanterns
	{ 72, -100 }, { 88, -100 }, -- North Keep Exit lanterns
}) do
	placePack("Stone Pillar Lantern", F_PROPS, lp[1], 0, lp[2], 0)
end

-- Sunken Reliquary Temple Sanctuary (lx = 98..136, lz = -146..-100): fully enclosed walled shrine housing KeyBox2,
-- leaving ONLY ONE front doorway at (lx = 98, lz = -112) guarded directly by the two Armored Golems!
stoneSlab(groundB, "ReliquaryFloor", 117, 0.02, -123, 38, 0.16, 46, Color3.fromRGB(148, 144, 152), 0, false)
-- Low temple dais directly under KeyBox2
stoneSlab(groundB, "ReliquaryDais", 118, 0.14, -126, 12, 0.24, 12, Color3.fromRGB(168, 162, 174), 0, false)
-- Solid North Wall (lz = -146, lx = 98..138)
placePack("Vine Wall 16", F_STRUCTURES, 106, 0, -146, 0)
placePack("Stone Wall 16", F_STRUCTURES, 122, 0, -146, 0)
placePack("Vine Wall 16", F_STRUCTURES, 130, 0, -146, 0)
-- Solid East Wall (lx = 136, lz = -146..-98)
placePack("Stone Wall 16", F_STRUCTURES, 136, 0, -138, 90)
placePack("Vine Wall 16", F_STRUCTURES, 136, 0, -122, 90)
placePack("Stone Wall 16", F_STRUCTURES, 136, 0, -106, 90)
-- Solid West Sanctuary Wall (lx = 98) north of the doorway (lz = -146..-118), leaving ONE doorway at lz = -118..-105!
placePack("Stone Wall 16", F_STRUCTURES, 98, 0, -138, 90)
placePack("Vine Wall 16", F_STRUCTURES, 98, 0, -126, 90)
placePack("Ruined Temple Hut", F_STRUCTURES, 125, 0, -135, -135, { scale = 0.86, name = "SunkenReliquaryShrine" })
for _, lp in ipairs({
	{ 98, -104 }, { 98, -119 }, -- single Reliquary front doorway lanterns
	{ 130, -108 },
}) do
	placePack("Stone Pillar Lantern", F_PROPS, lp[1], 0, lp[2], 0)
end
keepRect(56, -152, 144, -14, 4)

---------------------------------------------------------------- 6. VISIBLE ROCKY CLIFF MAP BORDERS (NO INVISIBLE WALL FEEL!)
-- Continuous visible rocky cliffs & stone borders wrap the entire playable valley so the player ALWAYS sees
-- natural physical boundaries instead of walking into invisible air!

-- South Valley Cliff Border (lz = +64): sculpted rocky front facing North (yaw = 0) into the valley
for lx = -114, 146, 16 do
	local piece = lx < -58 and "Snow Cliff Wall 16" or "Cliff Wall 16"
	placePack(piece, F_STRUCTURES, lx, 0, 64, 0)
	keep(lx, 64, 9)
end
-- East Valley Cliff Border (lx = +146): sculpted rocky front facing West (yaw = 90) into the valley
for lz = 56, -184, -16 do
	placePack("Cliff Wall 16", F_STRUCTURES, 146, 0, lz, 90)
	keep(146, lz, 9)
end
-- West Valley Cliff Border (west bank of Frozen Brook at lx = -142): sculpted rocky front facing East (yaw = -90)
for lz = 56, -184, -16 do
	if lz > -74 or lz < -118 then
		placePack("Snow Cliff Wall 16", F_STRUCTURES, -142, 0, lz, -90)
		keep(-142, lz, 9)
	end
end
-- Low visible stone/snow border along the south bank of the Gorge River (lz = -179) so it's unmistakable you cross via the Bridge!
for lx = -116, -20, 16 do
	placePack(lx < -52 and "Snow Cliff Wall 16" or "Stone Wall 16", F_STRUCTURES, lx, 0, -179, lx < -52 and 180 or 0)
	keep(lx, -179, 8)
end
for lx = 20, 140, 16 do
	placePack("Stone Wall 16", F_STRUCTURES, lx, 0, -179, 0)
	keep(lx, -179, 8)
end

---------------------------------------------------------------- 7. ZONE 4: RUNE-STONE BRIDGE, GORGE CLIFFS & BOSS GATE
-- Gorge Cliffs along North side of the Gorge River (lz = -207): sculpted rocky front facing South (yaw = 180)
for lx = -168, -24, 16 do
	local piece = lx <= -56 and "Snow Cliff Wall 16" or "Cliff Wall 16"
	placePack(piece, F_STRUCTURES, lx, 0, -207, 180)
	keep(lx, -207, 10)
end
for lx = 24, 168, 16 do
	placePack("Cliff Wall 16", F_STRUCTURES, lx, 0, -207, 180)
	keep(lx, -207, 10)
end

-- Rune-Stone Bridge across the Gorge River at (0, -192): widened Crystal Stone Bridge 16 (+4 studs wider!)
local bridge = clonePack("Crystal Stone Bridge 16")
bridge.Name = "RuneStoneBridge"
for _, p in ipairs(bridge:GetDescendants()) do
	if p:IsA("BasePart") then
		if math.abs(p.Position.X) < 3.2 then
			p.Size += Vector3.new(4, 0, 0)
		else
			p.CFrame += Vector3.new(math.sign(p.Position.X) * 2, 0, 0)
		end
	end
end
bridge:PivotTo(worldCF(0, 0, -192, 0))
tunePiece(bridge, { isBridge = true })
bridge.Parent = F_STRUCTURES
local bridgeDeck = Instance.new("Part")
bridgeDeck.Name = "RuneBridgeDeck"
bridgeDeck.Anchored = true
bridgeDeck.Transparency = 1
bridgeDeck.CanCollide = true
bridgeDeck.CanQuery = true
bridgeDeck.Size = Vector3.new(13, 0.4, 18)
bridgeDeck.CFrame = worldCF(0, 0.3, -192, 0)
bridgeDeck.Parent = groundB

for _, lp in ipairs({ { -9, -182 }, { 9, -182 }, { -9, -202 }, { 9, -202 } }) do
	placePack("Crystal Pillar Lamp", F_PROPS, lp[1], 0, lp[2], 0)
end
keepRect(-18, -218, 18, -172, 4)

-- Boss Arena Gate: Crystal Zone Gate at (0, -212) with dynamic Locked / Open / Sealed Barrier
local bossGateFolder = Instance.new("Folder")
bossGateFolder.Name = "BossGate"
bossGateFolder.Parent = root
bossGateFolder:SetAttribute("ArenaMin", ORIGIN + Vector3.new(-54, -10, -332))
bossGateFolder:SetAttribute("ArenaMax", ORIGIN + Vector3.new(54, 80, -225))

local gateArch = placePack("Crystal Zone Gate", bossGateFolder, 0, 0, -212, 180, { name = "GateArch" })
-- Raise the hanging crystal emblem sign cleanly onto the top stone crest of the gate arch (facing South toward the
-- player!) and remove its two low hanging rods so the archway has full unobstructed clearance underneath.
if gateArch then
	for _, p in ipairs(gateArch:GetDescendants()) do
		if p:IsA("BasePart") then
			local dx = math.abs(p.Position.X - ORIGIN.X)
			local dz = math.abs(p.Position.Z - (ORIGIN.Z - 212))
			if dx < 4.8 and dz < 2.2 and p.Position.Y >= 5.5 and p.Position.Y <= 10.7 then
				if p.Size.Y >= 1.5 and p.Size.X < 0.5 and p.Size.Z < 0.5 then
					p:Destroy() -- hanging rods no longer needed once crest sits atop the stone beam
				elseif p.Size.Y < 4.0 then
					p.CFrame += Vector3.new(0, 6.2, 0)
					p.CanCollide = false
				end
			end
		end
	end
end

local barrier = Instance.new("Model")
barrier.Name = "Barrier"
barrier.Parent = bossGateFolder

local gateWall = Instance.new("Part")
gateWall.Name = "Wall"
gateWall.Anchored = true
gateWall.Transparency = 1
gateWall.CanCollide = true
gateWall.CanQuery = true
gateWall.Size = Vector3.new(13, 18, 3)
gateWall.CFrame = worldCF(0, 9, -212, 0)
gateWall.Parent = barrier

local gateField = Instance.new("Part")
gateField.Name = "Field"
gateField.Anchored = true
gateField.CanCollide = false
gateField.CanQuery = false
gateField.CastShadow = false
gateField.Material = Enum.Material.Neon
gateField.Color = Color3.fromRGB(242, 178, 60)
gateField.Transparency = 0.68
gateField.Size = Vector3.new(10.6, 12.6, 0.35)
gateField.CFrame = worldCF(0, 6.4, -212, 0)
gateField.Parent = barrier

for bx = -4.2, 4.2, 2.1 do
	local bar = Instance.new("Part")
	bar.Name = "Bar"
	bar.Anchored = true
	bar.CanCollide = false
	bar.CanQuery = false
	bar.CastShadow = false
	bar.Material = Enum.Material.Neon
	bar.Color = Color3.fromRGB(246, 186, 48)
	bar.Transparency = 0.08
	bar.Size = Vector3.new(0.38, 12.6, 0.38)
	bar.CFrame = worldCF(bx, 6.4, -212, 0)
	bar.Parent = barrier
end
for _, by in ipairs({ 4.2, 8.8 }) do
	local band = Instance.new("Part")
	band.Name = "Band"
	band.Anchored = true
	band.CanCollide = false
	band.CanQuery = false
	band.CastShadow = false
	band.Material = Enum.Material.Neon
	band.Color = Color3.fromRGB(246, 186, 48)
	band.Transparency = 0.08
	band.Size = Vector3.new(10.8, 0.45, 0.45)
	band.CFrame = worldCF(0, by, -212, 0)
	band.Parent = barrier
end

local gateLight = Instance.new("PointLight")
gateLight.Color = Color3.fromRGB(246, 186, 48)
gateLight.Range = 24
gateLight.Brightness = 2
gateLight.Parent = gateField

local gatePromptAnchor = Instance.new("Part")
gatePromptAnchor.Name = "PromptAnchor"
gatePromptAnchor.Anchored = true
gatePromptAnchor.Transparency = 1
gatePromptAnchor.CanCollide = false
gatePromptAnchor.CanQuery = false
gatePromptAnchor.Size = Vector3.new(2, 2, 2)
gatePromptAnchor.CFrame = worldCF(0, 4.2, -209.5, 0)
gatePromptAnchor.Parent = barrier

local gatePrompt = Instance.new("ProximityPrompt")
gatePrompt.Name = "BossGatePrompt"
gatePrompt.ObjectText = "Boss Gate (0 / 2 Keys)"
gatePrompt.ActionText = "Locked — Find Golden Keys"
gatePrompt.KeyboardKeyCode = Enum.KeyCode.E
gatePrompt.MaxActivationDistance = 16
gatePrompt.RequiresLineOfSight = false
gatePrompt.Parent = gatePromptAnchor

---------------------------------------------------------------- 8. ZONE 5: LARGE BOSS ARENA — CRYSTAL GUARDIAN COURT
local ARENA_Z = -276
local arenaDisc = Instance.new("Part")
arenaDisc.Name = "BossArenaFloor"
arenaDisc.Shape = Enum.PartType.Cylinder
arenaDisc.Anchored = true
arenaDisc.CanCollide = true
arenaDisc.CanQuery = true
arenaDisc.Size = Vector3.new(0.22, 98, 98)
arenaDisc.CFrame = worldCF(0, 0.05, ARENA_Z, 0) * CFrame.Angles(0, 0, math.rad(90))
arenaDisc.Color = Color3.fromRGB(140, 136, 158)
arenaDisc.Material = Enum.Material.SmoothPlastic
arenaDisc.MaterialVariant = "Studs"
arenaDisc.Parent = groundB

local arenaInner = Instance.new("Part")
arenaInner.Name = "BossArenaCenter"
arenaInner.Shape = Enum.PartType.Cylinder
arenaInner.Anchored = true
arenaInner.CanCollide = true
arenaInner.CanQuery = true
arenaInner.Size = Vector3.new(0.26, 46, 46)
arenaInner.CFrame = worldCF(0, 0.08, ARENA_Z, 0) * CFrame.Angles(0, 0, math.rad(90))
arenaInner.Color = Color3.fromRGB(168, 160, 184)
arenaInner.Material = Enum.Material.SmoothPlastic
arenaInner.MaterialVariant = "Studs"
arenaInner.Parent = groundB

-- Octagonal Crystal Wall perimeter around the 112-stud Boss Arena
placePack("Crystal Wall 16", F_STRUCTURES, -24, 0, -218, 0)
placePack("Crystal Wall 16", F_STRUCTURES, 24, 0, -218, 0)
placePack("Crystal Wall 16", F_STRUCTURES, -24, 0, -334, 0)
placePack("Crystal Wall 16", F_STRUCTURES, 24, 0, -334, 0)
for _, lz in ipairs({ -292, -276, -260 }) do
	placePack("Crystal Wall 16", F_STRUCTURES, -58, 0, lz, 90)
	placePack("Crystal Wall 16", F_STRUCTURES, 58, 0, lz, 90)
end
local diagWalls = {
	{ -39, -227, 45 }, { -51, -239, 45 },
	{ 39, -227, -45 }, { 51, -239, -45 },
	{ -39, -325, -45 }, { -51, -313, -45 },
	{ 39, -325, 45 }, { 51, -313, 45 },
}
for _, dw in ipairs(diagWalls) do
	placePack("Crystal Wall 16", F_STRUCTURES, dw[1], 0, dw[2], dw[3])
end

local bossCrystals = {
	{ -34, -224, "Blue Crystal Spire", 1.25 },
	{ 34, -224, "Purple Crystal Tree", 1.25 },
	{ -54, -250, "Purple Crystal Tree", 1.3 },
	{ 54, -250, "Blue Crystal Spire", 1.3 },
	{ -54, -302, "Blue Crystal Spire", 1.3 },
	{ 54, -302, "Purple Crystal Tree", 1.3 },
	{ -34, -328, "Purple Crystal Tree", 1.25 },
	{ 34, -328, "Blue Crystal Spire", 1.25 },
}
for _, bc in ipairs(bossCrystals) do
	placePack(bc[3], F_PROPS, bc[1], 0, bc[2], rng:NextNumber(0, 360), { scale = bc[4], isCrystal = true })
end
for _, lp in ipairs({
	{ -46, -276 }, { 46, -276 }, { -38, -242 }, { 38, -242 }, { -38, -310 }, { 38, -310 },
}) do
	placePack("Crystal Pillar Lamp", F_PROPS, lp[1], 0, lp[2], 0)
end

-- Sealed Mission 2 Gate at the North end of the Boss Arena (0, -334) + dramatic Mega Crystals & Cliffs
placePack("Crystal Zone Portal", F_STRUCTURES, 0, 0, -334, 0, { name = "SealedMission2Gate" })
placePack("Mega Crystal", F_PROPS, -48, 0, -348, 25, { scale = 1.1, isCrystal = true })
placePack("Mega Crystal", F_PROPS, 48, 0, -348, -30, { scale = 1.1, isCrystal = true })
for lx = -120, 120, 16 do
	if math.abs(lx) >= 24 then
		placePack(lx < -40 and "Snow Cliff Wall 16" or "Cliff Wall 16", F_STRUCTURES, lx, 0, -354, 0)
	end
end
keepRect(-70, -364, 70, -206, 4)

---------------------------------------------------------------- 9. THE TWO GOLDEN KEY LOOT BOXES (PRESS E)
-- Uses the owner's Creator Store Treasure Chest (assetId 118016628427330, ServerStorage.Spellsmith.CreatorAssets.TreasureChest)
local CREATOR = game:GetService("ServerStorage").Spellsmith:FindFirstChild("CreatorAssets")
local CHEST_TPL = CREATOR and CREATOR:FindFirstChild("TreasureChest")
local function makeKeyBox(name, keyIndex, lx, ly, lz, yawDeg)
	local chest
	if CHEST_TPL then
		chest = CHEST_TPL:Clone()
		chest.Name = name
		for _, p in ipairs(chest:GetDescendants()) do
			if p:IsA("BasePart") then
				p.Anchored = true
				p.CanCollide = true
				p.CanQuery = true
			end
		end
		chest:ScaleTo(1.85)
		local cf, sz = chest:GetBoundingBox()
		chest.PrimaryPart = nil
		chest.WorldPivot = CFrame.new(cf.X, cf.Y - sz.Y / 2, cf.Z)
		chest:PivotTo(worldCF(lx, ly, lz, yawDeg))
		chest.Parent = F_KEYBOXES
	else
		chest = placePack("Treasure Chest", F_KEYBOXES, lx, ly, lz, yawDeg, { name = name })
	end
	chest:SetAttribute("KeyIndex", keyIndex)
	chest:SetAttribute("Opened", false)

	local beacon = Instance.new("Part")
	beacon.Name = "KeyBeacon"
	beacon.Anchored = true
	beacon.CanCollide = false
	beacon.CanQuery = false
	beacon.CastShadow = false
	beacon.Material = Enum.Material.Neon
	beacon.Color = Color3.fromRGB(255, 214, 74)
	beacon.Transparency = 0.15
	beacon.Size = Vector3.new(1.1, 1.8, 1.1)
	beacon.CFrame = worldCF(lx, ly + 6.8, lz, 45) * CFrame.Angles(math.rad(35), 0, math.rad(45))
	beacon.Parent = chest

	local glow = Instance.new("Part")
	glow.Name = "KeyGlow"
	glow.Shape = Enum.PartType.Ball
	glow.Anchored = true
	glow.CanCollide = false
	glow.CanQuery = false
	glow.CastShadow = false
	glow.Material = Enum.Material.Neon
	glow.Color = Color3.fromRGB(255, 224, 110)
	glow.Transparency = 0.55
	glow.Size = Vector3.new(2.4, 2.4, 2.4)
	glow.CFrame = worldCF(lx, ly + 6.8, lz, 0)
	glow.Parent = chest

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 214, 80)
	light.Range = 20
	light.Brightness = 2.2
	light.Parent = beacon

	-- Translucent protective magical Ward dome + ground rune ring (visible while guardians are alive; shatters when clear)
	local wardColor = keyIndex == 2 and Color3.fromRGB(196, 98, 255) or Color3.fromRGB(96, 210, 255)
	local ward = Instance.new("Part")
	ward.Name = "Ward"
	ward.Shape = Enum.PartType.Ball
	ward.Anchored = true
	ward.CanCollide = false
	ward.CanQuery = false
	ward.CastShadow = false
	ward.Material = Enum.Material.ForceField
	ward.Color = wardColor
	ward.Transparency = 0.15
	ward.Size = Vector3.new(10.5, 10.5, 10.5)
	ward.CFrame = worldCF(lx, ly + 3.0, lz, 0)
	ward.Parent = chest

	local wardRing = Instance.new("Part")
	wardRing.Name = "WardRing"
	wardRing.Shape = Enum.PartType.Cylinder
	wardRing.Anchored = true
	wardRing.CanCollide = false
	wardRing.CanQuery = false
	wardRing.CastShadow = false
	wardRing.Material = Enum.Material.Neon
	wardRing.Color = wardColor
	wardRing.Transparency = 0.28
	wardRing.Size = Vector3.new(0.24, 10.4, 10.4)
	wardRing.CFrame = worldCF(lx, ly + 0.14, lz, 0) * CFrame.Angles(0, 0, math.rad(90))
	wardRing.Parent = chest

	local anchor = Instance.new("Part")
	anchor.Name = "PromptAnchor"
	anchor.Anchored = true
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.Size = Vector3.new(2, 2, 2)
	anchor.CFrame = worldCF(lx, ly + 3.2, lz, 0)
	anchor.Parent = chest

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "OpenChestPrompt"
	prompt.ObjectText = "Golden Key Chest"
	prompt.ActionText = "Open Chest"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 11
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor

	keep(lx, lz, 10)
	return chest
end

-- KeyBox 1: West Wing — inside the Ice Cavern Alcove past the Frozen Brook Bridge, keyhole facing East (+X)
makeKeyBox("KeyBox1", 1, -158, 0, -96, 90)
-- KeyBox 2: East Wing — centered on the stone dais inside the enclosed Sunken Reliquary sanctuary
makeKeyBox("KeyBox2", 2, 118, 0.26, -126, -45)

---------------------------------------------------------------- 10. ENEMY SPAWN MARKERS (Archive old M1 markers safely)
-- Optional 4th entry tags this enemy as a Chest Guardian (GuardKey = 1 or 2): the matching chest's magical Ward stays
-- active and blocks opening until every tagged guardian for that chest has been defeated.
local enemyHomes = {
	-- Zone 1 & Central Meadow: 5 Green Slimes
	{ "GreenSlime", -14, 24 },
	{ "GreenSlime", 14, 22 },
	{ "GreenSlime", 0, 10 },
	{ "GreenSlime", -18, -92 },
	{ "GreenSlime", 20, -96 },
	-- Zone 3A (West Wing — Frozen Brook & Frost Glade): 1 trail Frost Slime + 3 Key 1 Guardian Frost Slimes
	{ "FrostSlime", -78, -58 },
	{ "FrostSlime", -104, -90, 1 }, -- guards Frozen Brook Bridge approach (North side)
	{ "FrostSlime", -110, -100, 1 }, -- guards Frozen Brook Bridge approach (South side)
	{ "FrostSlime", -144, -96, 1 }, -- guards Ice Cavern Arch mouth directly in front of KeyBox1
	-- Zone 3B (East Wing — Overgrown Castle Ruins & Sunken Reliquary): 2 Green Slimes + 1 Keep Golem + 2 Key 2 Guardian Golems
	{ "GreenSlime", 50, -32 },
	{ "GreenSlime", 48, -142 },
	{ "Golem", 80, -56 }, -- Ruined Keep Courtyard sentinel
	{ "Golem", 98, -112, 2 }, -- Sunken Reliquary single doorway guardian
	{ "Golem", 110, -122, 2 }, -- Sunken Reliquary inner shrine guardian in front of KeyBox2
	-- Zone 5 (Large Boss Arena): Crystal Guardian
	{ "Guardian", 0, ARENA_Z },
}
for _, h in ipairs(enemyHomes) do
	keep(h[2], h[3], 9)
end

local spawns = workspace:WaitForChild("EnemySpawns")
local archive = workspace:FindFirstChild("EnemySpawns_OldMission1")
if not archive then
	archive = Instance.new("Folder")
	archive.Name = "EnemySpawns_OldMission1"
	archive.Parent = workspace
end
for _, s in ipairs(spawns:GetChildren()) do
	if s:GetAttribute("EnemyType") ~= "Dummy" then
		if s:GetAttribute("OptionB") then
			s:Destroy()
		else
			s.Parent = archive
		end
	end
end
for _, h in ipairs(enemyHomes) do
	local m = Instance.new("Part")
	m.Name = h[1]
	m.Anchored = true
	m.Size = Vector3.one
	m.Transparency = 1
	m.CanCollide = false
	m.CanQuery = false
	m.CanTouch = false
	m.CFrame = worldCF(h[2], 0.5, h[3], 180)
	m:SetAttribute("EnemyType", h[1])
	m:SetAttribute("OptionB", true)
	if h[4] then
		m:SetAttribute("GuardKey", h[4])
	end
	m.Parent = spawns
end

---------------------------------------------------------------- 11. CLEAN FOREST FRAMING & TASTEFUL PROPS (UNCLUTTERED!)
keepRect(-146, -196, -110, 112, 6) -- Frozen Brook
keepRect(-208, -208, 208, -172, 6) -- Gorge River

local placedTrees = {}
local function nearTree(lx, lz, minDist)
	local d2 = minDist * minDist
	for _, t in ipairs(placedTrees) do
		local dx, dz = lx - t[1], lz - t[2]
		if dx * dx + dz * dz < d2 then
			return true
		end
	end
	return false
end

local function addForestTree(lx, lz, scale)
	local isSnow = (lx < -52 and lz < 16) or (lx < -76 and lz < -196)
	local kind
	if isSnow then
		kind = rng:NextNumber() < 0.55 and "Frosted Tall Pine" or "Snowy Pine"
	else
		local r = rng:NextNumber()
		if r < 0.44 then
			kind = "Oak Tree"
		elseif r < 0.72 then
			kind = "Tall Pine"
		else
			kind = "Birch Tree"
		end
	end
	placePack(kind, F_FOREST, lx, 0, lz, rng:NextNumber(0, 360), { scale = scale, isTree = true })
	table.insert(placedTrees, { lx, lz })
end

-- Dense lush forest OUTSIDE the rocky cliff borders (framing every horizon cleanly) and spacious trees inside the valley
for _ = 1, 5000 do
	local lx = rng:NextNumber(-202, 202)
	local lz = rng:NextNumber(-394, 102)
	local inPlay = lx > -120 and lx < 140 and lz > -176 and lz < 58
	-- Keep playable meadow & frost glade spacious and uncluttered (spacing 30 inside play, dense 15 outside cliffs!)
	local spacing = inPlay and 30 or 15
	local scale = rng:NextNumber(1.7, 2.35)
	if isClear(lx, lz, 8.0) and not nearTree(lx, lz, spacing) then
		addForestTree(lx, lz, scale)
	end
end

-- Extra dense backdrop behind the Sealed Mission 2 Gate
for _ = 1, 800 do
	local lx = rng:NextNumber(-190, 190)
	local lz = rng:NextNumber(-396, -362)
	if not nearTree(lx, lz, 14) then
		addForestTree(lx, lz, rng:NextNumber(1.85, 2.45))
	end
end

-- Minimal, clean, intentional ground accents ONLY near Arrival Glade & quiet corners (no random rocks everywhere!)
local cleanAccents = {
	-- Arrival Glade flowers & bushes
	{ "Flower Patch", -22, 42, 1.0 },
	{ "Flower Patch", 24, 38, 1.0 },
	{ "Round Bush", -32, 50, 1.1 },
	{ "Round Bush", 34, 48, 1.1 },
	{ "Fern Cluster", -16, 52, 1.0 },
	{ "Fern Cluster", 18, 52, 1.0 },
	-- Central meadow light accents (leaving plenty of open grass!)
	{ "Flower Patch", -34, -8, 0.95 },
	{ "Flower Patch", 36, -6, 0.95 },
	{ "Round Bush", -36, -68, 1.0 },
	{ "Round Bush", 38, -74, 1.0 },
	{ "Flower Patch", -28, -118, 0.95 },
	{ "Flower Patch", 30, -118, 0.95 },
	{ "Fern Cluster", -18, -162, 1.0 },
	{ "Fern Cluster", 20, -162, 1.0 },
	-- West Frost Glade clean snowdrop & snow boulder accents (tucked away from paths)
	{ "Snowdrop Patch", -62, -56, 1.0 },
	{ "Snowdrop Patch", -64, -116, 1.0 },
	{ "Snow Boulder", -104, -56, 1.0 },
	{ "Snow Boulder", -104, -128, 1.0 },
}
for _, a in ipairs(cleanAccents) do
	if isClear(a[2], a[3], 4) then
		placePack(a[1], F_PROPS, a[2], 0, a[3], rng:NextNumber(0, 360), { scale = a[4] })
	end
end

---------------------------------------------------------------- 12. BACKUP COLLIDERS TUCKED INSIDE PHYSICAL CLIFFS/WALLS
-- Every boundary below sits directly inside a visible Cliff Wall, Stone Wall, Crystal Wall, or River bank so the
-- player never runs into unexplained invisible air.
local function boundWall(x1, z1, x2, z2)
	local len = math.sqrt((x2 - x1) ^ 2 + (z2 - z1) ^ 2)
	local w = Instance.new("Part")
	w.Name = "BoundWall"
	w.Anchored = true
	w.Transparency = 1
	w.CanCollide = true
	w.CanQuery = false
	w.CastShadow = false
	w.Size = Vector3.new(1.5, 64, len + 1)
	w.CFrame = CFrame.lookAt(
		Vector3.new(ORIGIN.X + (x1 + x2) / 2, 32, ORIGIN.Z + (z1 + z2) / 2),
		Vector3.new(ORIGIN.X + x2, 32, ORIGIN.Z + z2)
	)
	w.Parent = F_BOUNDS
end

-- Tucked inside the physical South Cliff Wall (lz = +64) & East Cliff Wall (lx = +146)
boundWall(-122, 64, 146, 64)
boundWall(146, 64, 146, -179)

-- Tucked along Frozen Brook channel (lx = -122) leaving the Snow Plank Bridge open (lz = -102..-90)
boundWall(-122, 64, -122, -90)
boundWall(-122, -102, -122, -179)
-- Tucked inside Ice Cavern Alcove physical Snow Cliff Walls
boundWall(-122, -90, -174, -90)
boundWall(-122, -102, -174, -102)
boundWall(-174, -102, -174, -90)

-- Tucked inside physical Gorge South Wall (lz = -179), open at Rune-Stone Bridge (lx = -8..+8)
boundWall(-122, -179, -8, -179)
boundWall(8, -179, 146, -179)
boundWall(-8, -179, -8, -214)
boundWall(8, -179, 8, -214)

-- Tucked inside the physical Sunken Reliquary stone walls (North, East, South, and West-north) so players
-- must enter through the single Golem-guarded front doorway at (lx = 98, lz = -118..-105)
boundWall(98, -146, 136, -146)
boundWall(136, -146, 136, -100)
boundWall(98, -100, 136, -100)
boundWall(98, -146, 98, -118)

-- Tucked inside physical Boss Arena Octagonal Crystal Walls
boundWall(-34, -218, -8, -218)
boundWall(8, -218, 34, -218)
boundWall(-34, -218, -58, -248)
boundWall(34, -218, 58, -248)
boundWall(-58, -248, -58, -304)
boundWall(58, -248, 58, -304)
boundWall(-58, -304, -34, -334)
boundWall(58, -304, 34, -334)
boundWall(-34, -334, 34, -334)

---------------------------------------------------------------- 13. MYSTICAL FOREST FANTASY SKY (Creator Store 73534733857981)
local Lighting = game:GetService("Lighting")
local skyTpl = CREATOR and CREATOR:FindFirstChild("ForestFantasySky")
if skyTpl and skyTpl:IsA("Sky") then
	for _, oldSky in ipairs(Lighting:GetChildren()) do
		if oldSky:IsA("Sky") then
			oldSky:Destroy()
		end
	end
	local sky = skyTpl:Clone()
	sky.Name = "ForestFantasySky"
	sky.Parent = Lighting
end

---------------------------------------------------------------- 14. REDIRECT LOBBY PORTAL TO OPTION B
local portalTrigger = map.Lobby.MissionPortal.PortalTrigger
portalTrigger:SetAttribute("Arrival", worldCF(ARRIVAL_LOCAL.X, ARRIVAL_LOCAL.Y, ARRIVAL_LOCAL.Z, 0))

return string.format("Option B v2 built at (%.0f, %.0f): models=%d trees=%d accents=%d enemies=%d arrival=%s",
	ORIGIN.X, ORIGIN.Z, placed, #placedTrees, #cleanAccents, #enemyHomes, tostring(portalTrigger:GetAttribute("Arrival")))
