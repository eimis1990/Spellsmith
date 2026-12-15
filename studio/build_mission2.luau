-- Generates Mission 2: "Whispering Mire & Spore Hollow" (Expanded 2x Scale, ~540 x 656 studs)
-- at ORIGIN = (6000, 0, -3000) using modular pieces from ServerStorage.Spellsmith.StuddedPack
-- ("1000+ Studded Map Pack" by @EmperorDrJack).
--
-- Features 3 distinct stepped ground elevations so the world feels richly 3D rather than a flat plane:
--   * TIER 1 (Y =  0.0): Zone 1 Overgrown Trailhead & Ruins Gate + Zone 2 Emerald River & Waterfall
--   * TIER 2 (Y = +8.0): Zone 3 Great Lantern Mushroom Plaza, Zone 4A Sunken Bog & Lily Causeway
--                        (recessed bog water at Y = +6.6, elevated Drowned Temple Shrine at Y = +12.0 for Key 1),
--                        Zone 4B Fern Glade & Glowing Spore Grove (Spore Shrine Dais at Y = +9.2 for Key 2),
--                        and Zone 4C Misty Graveyard & Enclosed Haunted Crypt Courtyard (elevated at Y = +12.0 for Key 3)
--   * TIER 3 (Y = +16.0): Zone 5 Sovereign's Causeway & 3-Key Iron-Vine Boss Gate climbing over the Northern Gorge
--                         into Zone 6 Mycelium Overlord Sanctum (136-stud circular colosseum ringed by ruins & giant mushrooms)
--
-- Leaves Map.Lobby, original Mission 1, and Map.Mission1B completely untouched. No enemies are spawned yet.
-- Safe to re-run in Edit mode: deletes and rebuilds only Map.Mission2 and Map.Ground.Mission2.

local PACK = game:GetService("ServerStorage").Spellsmith:FindFirstChild("StuddedPack")
assert(PACK, "build_mission2: ServerStorage.Spellsmith.StuddedPack is missing")

local ORIGIN = Vector3.new(6000, 0, -3000)
local ARRIVAL_LOCAL = Vector3.new(0, 3.5, 236)

local map = workspace:WaitForChild("Map")
local ground = map:WaitForChild("Ground")

for _, pair in ipairs({ { map, "Mission2" }, { ground, "Mission2" } }) do
	local old = pair[1]:FindFirstChild(pair[2])
	if old then
		old:Destroy()
	end
end

local root = Instance.new("Folder")
root.Name = "Mission2"
root:SetAttribute("MissionId", 2)
root:SetAttribute("Arrival", CFrame.new(ORIGIN + ARRIVAL_LOCAL))
root.Parent = map

local groundM2 = Instance.new("Folder")
groundM2.Name = "Mission2"
groundM2.Parent = ground

local function sub(name, parent)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent or root
	return f
end

local F_PATHS = sub("Paths", groundM2) -- inside Map.Ground so GroundSurface & AimIndicator hit every path/bridge/stair!
local F_TERRACES = sub("Terraces", groundM2)
local F_STRUCTURES = sub("Structures")
local F_MUSHROOMS = sub("Mushrooms")
local F_FOREST = sub("Forest")
local F_PROPS = sub("Props")
local F_BOUNDS = sub("Bounds")
local F_KEYBOXES = sub("KeyBoxes")

local rng = Random.new(20261212)
local placed = 0
local function tickWait()
	placed += 1
	if placed % 45 == 0 then
		task.wait()
	end
end

local function worldCF(lx, ly, lz, yawDeg)
	return CFrame.new(ORIGIN.X + lx, ORIGIN.Y + (ly or 0), ORIGIN.Z + lz) * CFrame.Angles(0, math.rad(yawDeg or 0), 0)
end

---------------------------------------------------------------- KEEP-CLEAR REGISTRY (ZERO OVERLAPS!)
local keepClear = {}
local function keep(lx, lz, r)
	table.insert(keepClear, { lx, lz, r })
end
local function keepRect(x0, z0, x1, z1, pad)
	pad = pad or 0
	if x0 > x1 then x0, x1 = x1, x0 end
	if z0 > z1 then z0, z1 = z1, z0 end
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

---------------------------------------------------------------- PACK CLONING, TUNING & RECOLORING
local function clonePack(name)
	local tpl = PACK:FindFirstChild(name)
	assert(tpl, "build_mission2: missing StuddedPack piece: " .. name)
	local m = tpl:Clone()
	m.PrimaryPart = nil
	m.WorldPivot = CFrame.identity
	return m
end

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
				if not opts.keepClutter and lp.Y > 4.03 and not string.find(m.Name, "Stairs") then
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
					-- Solid walkable paths so players and enemies always step ON TOP of them!
					if lp.Y > 1.45 then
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
					local isWood = (c.R > c.B * 1.12 and c.R >= c.G * 0.95 and c.R < 0.66 and c.G < 0.48)
					if not isWood or lp.Y > 7.5 then
						p.CanCollide = false
						p.CanQuery = false
						p.CanTouch = false
					end
				elseif opts.isGiantMushroom then
					-- Solid stem up to head height, walk-through overhanging cap so camera & movement stay smooth
					if lp.Y > 7.5 then
						p.CanCollide = false
						p.CanQuery = false
						p.CanTouch = false
					end
				elseif opts.isSolidProp then
					-- keep solid (e.g. crystal spires, fallen columns)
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

-- Recolors Ice Castle Tower into an overgrown mossy ruin watchtower matching Zone 2
local function recolorMossyTower(m)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local c = p.Color
			if c.R > 0.85 and c.G > 0.72 and c.B < 0.65 then
				p.Color = Color3.fromRGB(238, 200, 102)
			elseif c.B > c.R + 0.12 and c.G < 0.55 then
				p.Color = Color3.fromRGB(82, 114, 72) -- mossy lichen trim
			elseif c.B > 0.75 and c.G > 0.75 then
				p.Color = Color3.fromRGB(142, 148, 138)
			else
				p.Color = Color3.fromRGB(108, 114, 104)
			end
			if p.Material == Enum.Material.Ice or p.Material == Enum.Material.Glass then
				p.Material = Enum.Material.Plastic
			end
		end
	end
end

-- Recolors Giant Red Mushroom into the royal-purple & glowing-cyan bioluminescent giant mushroom from our concept art!
local function recolorPurpleCyanMushroom(m)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local c = p.Color
			if c.R > 0.82 and c.G > 0.80 and c.B > 0.75 then
				-- White spots / stem: high parts on cap become glowing cyan spots; lower stem stays warm ivory
				if p.Position.Y > 7.2 then
					p.Color = Color3.fromRGB(104, 240, 255)
					p.Material = Enum.Material.Neon
				else
					p.Color = Color3.fromRGB(224, 214, 232)
				end
			elseif c.R > c.B * 1.35 and c.R > 0.52 then
				-- Red cap -> vivid royal bioluminescent purple
				local shade = math.clamp((c.R - 0.5) * 1.5, 0, 1)
				p.Color = Color3.fromRGB(106, 52, 172):Lerp(Color3.fromRGB(154, 86, 224), shade)
			end
		end
	end
end

-- Makes Tall Blue Mushroom's spots subtly self-luminous cyan
local function recolorCyanMushroom(m)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local c = p.Color
			if c.R > 0.80 and c.G > 0.85 and c.B > 0.85 and p.Position.Y > 8.0 then
				p.Color = Color3.fromRGB(150, 250, 255)
				p.Material = Enum.Material.Neon
			end
		end
	end
end

-- Tints Mushroom Tile 32's purple turf to deep mossy forest-emerald so Zone 4B blends naturally with the green mire
local function recolorMossyMushroomTurf(m)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local c = p.Color
			if p.Position.Y >= 2.6 or c.B > c.G then
				p.Color = Color3.fromRGB(84, 138, 66)
			else
				p.Color = Color3.fromRGB(82, 72, 58)
			end
		end
	end
end

-- Tints Haunted Zone Gate into the mossy Iron-Vine Boss Gate with glowing violet rune highlights
local function recolorIronVineGate(m)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local c = p.Color
			if p.Material == Enum.Material.Neon or (c.R > 0.75 and c.G > 0.45 and c.B < 0.35) then
				p.Color = Color3.fromRGB(186, 98, 255)
				p.Material = Enum.Material.Neon
			elseif c.R < 0.25 and c.G < 0.25 and c.B < 0.28 then
				p.Color = Color3.fromRGB(54, 58, 64)
			else
				p.Color = Color3.fromRGB(104, 112, 102)
			end
		end
	end
end

---------------------------------------------------------------- PRIMITIVE BUILDERS (STUDDED SLABS, STAIRS & BOARDWALKS)
local COLOR_MOSS_STONE = Color3.fromRGB(126, 134, 124)
local COLOR_LIGHT_STONE = Color3.fromRGB(156, 160, 148)
local COLOR_DARK_STONE = Color3.fromRGB(92, 98, 92)
local COLOR_CRYPT_STONE = Color3.fromRGB(104, 108, 114)
local COLOR_EARTH_CLIFF = Color3.fromRGB(88, 78, 62)
local COLOR_WOOD_DECK = Color3.fromRGB(132, 94, 58)
local COLOR_WOOD_TRIM = Color3.fromRGB(96, 66, 40)
local COLOR_BOG_WATER = Color3.fromRGB(46, 116, 98)

local function studPart(parent, name, lx, ly, lz, sx, sy, sz, color, yawDeg, opts)
	opts = opts or {}
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = opts.collide ~= false
	p.CanQuery = opts.query ~= false
	p.CanTouch = false
	if opts.shape then
		p.Shape = opts.shape
	end
	p.Size = Vector3.new(sx, sy, sz)
	p.CFrame = worldCF(lx, ly, lz, yawDeg) * (opts.tilt or CFrame.identity)
	p.Color = color
	p.Material = opts.material or Enum.Material.SmoothPlastic
	if not opts.material then
		p.MaterialVariant = "Studs"
	end
	if opts.transparency then
		p.Transparency = opts.transparency
	end
	if opts.spellsPass then
		p:SetAttribute("SpellsPass", true)
	end
	p.Parent = parent
	return p
end

local function studDisc(parent, name, lx, topY, lz, diameter, thickness, color)
	thickness = thickness or 0.24
	return studPart(
		parent,
		name,
		lx,
		topY - thickness * 0.5,
		lz,
		thickness,
		diameter,
		diameter,
		color,
		0,
		{ shape = Enum.PartType.Cylinder, tilt = CFrame.Angles(0, 0, math.rad(90)) }
	)
end

-- Builds a butter-smooth studded stone stairway rising `riseY` studs (4 or 8) in the direction `yawDeg`
-- (yawDeg = 0 climbs toward -Z / North; 180 toward +Z / South; 90 toward -X / West; -90 toward +X / East),
-- backed by an invisible smooth wedge ramp inside `groundM2` so Humanoids & GroundSurface glide cleanly!
local function buildStoneStairs(name, lx, baseY, lz, width, riseY, depth, yawDeg)
	local mdl = Instance.new("Model")
	mdl.Name = name
	mdl.Parent = F_TERRACES

	local steps = math.max(4, math.round(riseY))
	local stepH = riseY / steps
	local stepD = depth / steps
	local cf0 = worldCF(lx, baseY, lz, yawDeg)

	local function addLocal(subName, ox, oy, oz, sx, sy, sz, col, invis)
		local p = Instance.new("Part")
		p.Name = subName
		p.Anchored = true
		p.CanCollide = true
		p.CanQuery = true
		p.CanTouch = false
		p.Size = Vector3.new(sx, sy, sz)
		p.CFrame = cf0 * CFrame.new(ox, oy, oz)
		p.Color = col
		if invis then
			p.Transparency = 1
		else
			p.Material = Enum.Material.SmoothPlastic
			p.MaterialVariant = "Studs"
		end
		p.Parent = mdl
		return p
	end

	for i = 1, steps do
		local h = i * stepH
		local oz = (depth * 0.5) - (i - 0.5) * stepD
		local col = (i % 2 == 0) and COLOR_LIGHT_STONE or COLOR_MOSS_STONE
		addLocal("Step" .. i, 0, h * 0.5, oz, width, h, stepD + 0.05, col, false)
	end
	-- Flanking mossy stone cheek walls
	for _, sgn in ipairs({ -1, 1 }) do
		addLocal("CheekLow", sgn * (width * 0.5 + 1.1), riseY * 0.32, depth * 0.25, 2.2, riseY * 0.64 + 1.0, depth * 0.5, COLOR_DARK_STONE, false)
		addLocal("CheekHigh", sgn * (width * 0.5 + 1.1), riseY * 0.55, -depth * 0.25, 2.2, riseY + 1.0, depth * 0.5, COLOR_DARK_STONE, false)
		addLocal("CheekMoss", sgn * (width * 0.5 + 1.1), riseY + 0.65, -depth * 0.25, 2.4, 0.35, depth * 0.52, Color3.fromRGB(92, 146, 68), false)
	end
	-- Invisible smooth WedgePart ramp matching exact slope for snag-free walking & ground-circle projection
	local wedge = Instance.new("WedgePart")
	wedge.Name = "SmoothRamp"
	wedge.Anchored = true
	wedge.Transparency = 1
	wedge.CanCollide = true
	wedge.CanQuery = true
	wedge.CanTouch = false
	wedge.Size = Vector3.new(width, riseY, depth)
	-- WedgePart slopes up toward -Z in its own local space!
	wedge.CFrame = cf0 * CFrame.new(0, riseY * 0.5, 0)
	wedge.Parent = mdl

	keep(lx, lz, math.max(width, depth) * 0.7 + 4)
	return mdl
end

-- Builds a solid walkable wooden boardwalk segment along X or Z at exact deck top Y, with timber curbs & corner posts
local function buildBoardwalk(name, x1, z1, x2, z2, topY, width)
	width = width or 12
	local cx, cz = (x1 + x2) * 0.5, (z1 + z2) * 0.5
	local dx, dz = x2 - x1, z2 - z1
	local len = math.sqrt(dx * dx + dz * dz)
	local yaw = math.deg(math.atan2(-dx, -dz))

	local mdl = Instance.new("Model")
	mdl.Name = name
	mdl.Parent = F_PATHS

	-- Main solid walkable plank deck
	studPart(mdl, "Deck", cx, topY - 0.3, cz, width, 0.6, len, COLOR_WOOD_DECK, yaw)
	-- Low side timber curbs (SpellsPass so projectiles fly cleanly over rails!)
	local cf0 = worldCF(cx, topY, cz, yaw)
	for _, sgn in ipairs({ -1, 1 }) do
		local curb = Instance.new("Part")
		curb.Name = "Curb"
		curb.Anchored = true
		curb.CanCollide = false
		curb.CanQuery = false
		curb.Size = Vector3.new(0.8, 0.5, len)
		curb.CFrame = cf0 * CFrame.new(sgn * (width * 0.5 - 0.4), 0.25, 0)
		curb.Color = COLOR_WOOD_TRIM
		curb.Material = Enum.Material.SmoothPlastic
		curb.MaterialVariant = "Studs"
		curb:SetAttribute("SpellsPass", true)
		curb.Parent = mdl
	end
	-- Support pilings into the bog water every ~14 studs
	local posts = math.max(2, math.floor(len / 14) + 1)
	for i = 0, posts - 1 do
		local t = (posts == 1) and 0.5 or (i / (posts - 1))
		local oz = -len * 0.5 + 1.2 + t * (len - 2.4)
		for _, sgn in ipairs({ -1, 1 }) do
			local post = Instance.new("Part")
			post.Name = "Piling"
			post.Anchored = true
			post.CanCollide = false
			post.CanQuery = false
			post.Size = Vector3.new(1.1, 4.4, 1.1)
			post.CFrame = cf0 * CFrame.new(sgn * (width * 0.5 - 0.4), -1.1, oz)
			post.Color = COLOR_WOOD_TRIM
			post.Material = Enum.Material.SmoothPlastic
			post.MaterialVariant = "Studs"
			post:SetAttribute("SpellsPass", true)
			post.Parent = mdl
		end
	end
	keepRect(math.min(x1, x2) - width * 0.6, math.min(z1, z2) - width * 0.6, math.max(x1, x2) + width * 0.6, math.max(z1, z2) + width * 0.6, 3)
	return mdl
end

-- Places a 16x16 modular path tile flush on a given floor Y (`floorY - 0.05` so zero gap ever shows underneath)
local function pathAtY(pieceName, lx, floorY, lz, yawDeg, opts)
	placePack(pieceName, F_PATHS, lx, floorY - 0.05, lz, yawDeg, opts)
	keep(lx, lz, 10.5)
end

---------------------------------------------------------------- 1. OUTER HORIZON BASE & TIER 1 (Y = 0.0): ARRIVAL & EMERALD RIVER
-- Deep emerald valley floor far below all water channels so the horizon never shows void
local farBase = Instance.new("Part")
farBase.Name = "GroundBaseM2"
farBase.Anchored = true
farBase.CanCollide = false
farBase.CanQuery = false
farBase.Size = Vector3.new(1500, 2, 1600)
farBase.CFrame = worldCF(0, -5.5, -60, 0)
farBase.Color = Color3.fromRGB(64, 114, 54)
farBase.Material = Enum.Material.SmoothPlastic
farBase.Parent = groundM2

-- TIER 1 (Y = 0.0): South Arrival Forest Mainland (gx = -6..6, gz = 5..8 -> lx = -192..192, lz = +160..+256)
for gx = -6, 6 do
	for gz = 5, 8 do
		placePack("Grass Tile 32", groundM2, gx * 32, -4.0, gz * 32, 0, { stripAbove = 4.02 })
	end
end

-- ZONE 2 RIVER: Emerald River running East-West at gz = 4 (lz = +128, z = +112..+144, water surface near Y = -0.8)
for gx = -6, 6 do
	placePack("River Straight 32", groundM2, gx * 32, -4.0, 128, 90)
end
-- North riverbank landing strip at Y = 0.0 (lz = +96..+112) at the foot of Tier 2's sculpted South cliff escarpment
for gx = -6, 6 do
	placePack("Grass Tile 32", groundM2, gx * 32, -4.0, 96, 0, { stripAbove = 4.02 })
end
-- Cascading Emerald Waterfall feeding the river from the West cliff
placePack("Waterfall Cliff 16", F_STRUCTURES, -184, -0.6, 128, -90, { name = "EmeraldWaterfall" })
keep(-184, 128, 18)

-- Zone 1 Trail (Y = 0.0): Overgrown Trailhead (0, +236) -> Ruins Gate (0, +212) -> Watchpost Bridge (0, +144)
for _, lz in ipairs({ 240, 224, 208, 192, 176, 160 }) do
	pathAtY("Dirt Path Straight", 0, 0.0, lz, 0)
end
keep(0, 236, 22)

-- Hero Ruins Gate Archway & Symmetric Ruined Mossy Colonnade (matching Zone 1 of our approved concept map!)
placePack("Jungle Rock Arch", F_STRUCTURES, 0, 0.0, 212, 0, { name = "OvergrownRuinsGate" })
placePack("Stone Pillar Lantern", F_PROPS, -14, 0.0, 214, 0)
placePack("Stone Pillar Lantern", F_PROPS, 14, 0.0, 214, 0)
keep(0, 212, 18)

-- Left & Right symmetric mossy ruin bays flanking the arrival meadow (clean, architectural, zero random rock piles!)
placePack("Stone Wall 16", F_STRUCTURES, -46, 0.0, 214, 35)
placePack("Vine Wall 16", F_STRUCTURES, -58, 0.0, 200, 75)
placePack("Fallen Ruin Column", F_PROPS, -38, 0.0, 186, 22, { isSolidProp = true })
keep(-48, 204, 22)

placePack("Stone Wall 16", F_STRUCTURES, 46, 0.0, 214, -35)
placePack("Vine Wall 16", F_STRUCTURES, 58, 0.0, 200, -75)
placePack("Fallen Ruin Column", F_PROPS, 38, 0.0, 186, -24, { isSolidProp = true })
keep(48, 204, 22)

-- Twin Ruined Watchtowers guarding the South approach to Watchpost Bridge
placePack("Ice Castle Tower", F_STRUCTURES, -34, 0.0, 156, 15, { scale = 0.96, recolor = recolorMossyTower, name = "SouthWestWatchtower" })
placePack("Ice Castle Tower", F_STRUCTURES, 34, 0.0, 156, -15, { scale = 0.96, recolor = recolorMossyTower, name = "SouthEastWatchtower" })
keep(-34, 156, 16)
keep(34, 156, 16)

-- Watchpost Wooden Bridge spanning the Emerald River (lz = +146 -> +110 at Y = +0.35, 16 studs wide!)
buildBoardwalk("EmeraldWatchpostBridge", 0, 146, 0, 108, 0.45, 16)
-- Gentle stone threshold slabs tapering the 0.45-stud bridge deck smoothly onto Y = 0.0 at both ends
studPart(F_PATHS, "BridgeSouthRamp", 0, 0.16, 147.5, 16, 0.32, 4, COLOR_MOSS_STONE, 0)
studPart(F_PATHS, "BridgeNorthLanding", 0, 0.16, 105.0, 20, 0.32, 10, COLOR_MOSS_STONE, 0)
for _, bp in ipairs({ { -10, 146 }, { 10, 146 }, { -10, 110 }, { 10, 110 } }) do
	placePack("Swamp Pillar Lamp", F_PROPS, bp[1], 0.0, bp[2], 0)
end

-- Tier 1 Visible Rocky Cliff Borders (South lz = +266, West lx = -178, East lx = +178)
for lx = -168, 168, 16 do
	placePack("Cliff Wall 16", F_STRUCTURES, lx, 0.0, 266, 0)
	keep(lx, 266, 10)
end
for lz = 152, 256, 16 do
	placePack("Cliff Wall 16", F_STRUCTURES, -178, 0.0, lz, -90)
	placePack("Cliff Wall 16", F_STRUCTURES, 178, 0.0, lz, 90)
	keep(-178, lz, 10)
	keep(178, lz, 10)
end

---------------------------------------------------------------- 2. CLIMB TO TIER 2 (Y = +8.0) & MIDLAND PLATEAU TILES
-- Grand Watchpost Staircase at (0, +94): climbs cleanly from Y = 0.0 (lz = +100) UP to Tier 2 Y = +8.0 (lz = +88)!
buildStoneStairs("WatchpostGrandStairs", 0, 0.0, 94, 16, 8.0, 12, 0)

-- Solid earth cliff backing under Tier 2 Midland Plateau (stops cleanly south of Eastern Gorge Stream lz = -82!)
studPart(F_TERRACES, "Tier2EarthCoreEast", 92, 1.0, 3, 296, 6.0, 170, COLOR_EARTH_CLIFF, 0)
studPart(F_TERRACES, "Tier2EarthCoreCenter", 0, 1.0, -28, 128, 6.0, 224, COLOR_EARTH_CLIFF, 0)
studPart(F_TERRACES, "Tier2BogBedWest", -160, 1.25, -28, 176, 6.5, 224, Color3.fromRGB(52, 64, 48), 0)

-- Tier 2 Tile Grid (top surface at EXACT Y = +8.000 -> placed at ly = +4.0!)
-- gx = -7..+7 (lx = -224..+224), gz = -4..+2 (lz = -128..+64)
for gx = -7, 7 do
	for gz = -4, 2 do
		local lx, lz = gx * 32, gz * 32
		-- Skip the recessed Sunken Bog Lagoon interior (gx = -7..-3, gz = -3..+1) except the Central Lily Island (-5, -1 / 0)
		local inBogWater = (gx >= -7 and gx <= -3 and gz >= -3 and gz <= 1)
			and not (gx == -5 and (gz == -1 or gz == 0))
			and not (gx == -6 and gz == -4)
		-- Skip the Eastern Gorge Stream channel at gz = -3, gx >= 2 (separating Zone 4B Spore Grove from Zone 4C Crypt Terrace)
		local inEastStream = (gz == -3 and gx >= 2)
		-- Skip Zone 4C Elevated Crypt Terrace footprint (gx >= 2, gz <= -4) which sits higher at Y = +12.0
		local inCryptTerrace = (gx >= 2 and gz <= -4)

		if not inBogWater and not inEastStream and not inCryptTerrace then
			if gz == 2 then
				-- South cliff rim of Tier 2 overlooking the Emerald River (sculpted hanging cliff rocks!)
				if gx == 0 then
					placePack("Grass Tile 32", groundM2, lx, 4.0, lz, 0, { stripAbove = 4.02 })
				elseif gx == -7 then
					placePack("Swamp Island Corner 32", groundM2, lx, 4.0, lz, -90, { stripAbove = 4.02 })
				elseif gx == 7 then
					placePack("Island Corner 32", groundM2, lx, 4.0, lz, 180, { stripAbove = 4.02 })
				elseif gx < 0 then
					placePack("Swamp Island Edge 32", groundM2, lx, 4.0, lz, 180, { stripAbove = 4.02 })
				else
					placePack("Island Edge 32", groundM2, lx, 4.0, lz, 180, { stripAbove = 4.02 })
				end
			elseif gz == -4 and gx >= -2 and gx <= 1 then
				-- North cliff rim of Tier 2 overlooking the Northern Emerald Gorge
				placePack("Swamp Island Edge 32", groundM2, lx, 4.0, lz, 0, { stripAbove = 4.02 })
			elseif gx >= 4 and gz >= -2 and gz <= 1 then
				-- Zone 4B Glowing Spore Grove mossy emerald turf (strip raised bumps above 4.00 so paths stay 100% clean)
				placePack("Mushroom Tile 32", groundM2, lx, 4.0, lz, 0, { stripAbove = 4.005, recolor = recolorMossyMushroomTurf })
			elseif gx <= -3 then
				-- Zone 4A Swamp turf
				placePack("Swamp Tile 32", groundM2, lx, 4.0, lz, 0, { stripAbove = 4.02 })
			else
				placePack("Grass Tile 32", groundM2, lx, 4.0, lz, 0, { stripAbove = 4.02 })
			end
		end
	end
end

-- Bridge-head terrace extension connecting WatchpostGrandStairs top (lz = +88) smoothly to gz = +2 tiles (z = +80)
studPart(F_TERRACES, "Tier2StairCrest", 0, 6.0, 84, 72, 4.0, 10, COLOR_MOSS_STONE, 0)
-- Sculpted cliff blocks flanking WatchpostGrandStairs along lz = +86 so the +8.0 cliff wall is 100% continuous
for _, lx in ipairs({ -160, -144, -128, -112, -96, -80, -64, -48, -32, -18, 18, 32, 48, 64, 80, 96, 112, 128, 144, 160 }) do
	placePack(lx < 0 and "Swamp Cliff Wall 16" or "Cliff Wall 16", F_STRUCTURES, lx, 0.0, 88, 180)
end

-- Twin Upper Ruined Watchpost Towers perched atop the Tier 2 cliff crest (Y = +8.0) overlooking the river!
placePack("Ice Castle Tower", F_STRUCTURES, -28, 8.0, 74, 0, { scale = 0.9, recolor = recolorMossyTower, name = "UpperWestWatchpost" })
placePack("Ice Castle Tower", F_STRUCTURES, 28, 8.0, 74, 0, { scale = 0.9, recolor = recolorMossyTower, name = "UpperEastWatchpost" })
keep(-28, 74, 15)
keep(28, 74, 15)

---------------------------------------------------------------- 3. ZONE 3: GREAT LANTERN MUSHROOM PLAZA (0, +8.0, -16)
studDisc(F_TERRACES, "MushroomPlazaOuter", 0, 8.04, -16, 76, 0.2, COLOR_DARK_STONE)
studDisc(F_TERRACES, "MushroomPlazaInner", 0, 8.08, -16, 66, 0.2, COLOR_LIGHT_STONE)
studDisc(F_TERRACES, "MushroomPlazaMedallion", 0, 8.12, -16, 26, 0.2, Color3.fromRGB(132, 122, 152))
keep(0, -16, 46)

-- Promenade from Stair Crest (0, +80) into Great Lantern Mushroom Plaza (0, -16) & north to Sovereign's Causeway (0, -124)
for _, lz in ipairs({ 76, 60, 44, 28 }) do
	pathAtY("Forest Paved Path", 0, 8.0, lz, 0)
end
for _, lz in ipairs({ -60, -76, -92, -108 }) do
	pathAtY("Forest Paved Path", 0, 8.0, lz, 0)
end
-- Northern Convergence Mini-Plaza at the foot of Sovereign's Causeway (0, +8.0, -122)
studDisc(F_TERRACES, "CausewaySouthPlaza", 0, 8.05, -122, 34, 0.2, COLOR_LIGHT_STONE)
keep(0, -122, 22)

-- 8 Alternating Giant Bioluminescent Cyan & Royal-Purple Mushrooms + 8 Lanterns around the Plaza rim
-- (carefully angled at 24°, 66°, 114°, 156°, 204°, 246°, 294°, 336° so all N/S/E/W/NE roads stay wide open!)
local plazaAngles = { 24, 66, 114, 156, 204, 246, 294, 318 }
for idx, deg in ipairs(plazaAngles) do
	local rad = math.rad(deg)
	local mx = math.sin(rad) * 42
	local mz = -16 + math.cos(rad) * 42
	if idx % 2 == 1 then
		placePack("Tall Blue Mushroom", F_MUSHROOMS, mx, 8.0, mz, deg, { scale = 1.25, isGiantMushroom = true, recolor = recolorCyanMushroom })
	else
		placePack("Giant Red Mushroom", F_MUSHROOMS, mx, 8.0, mz, deg, { scale = 1.25, isGiantMushroom = true, recolor = recolorPurpleCyanMushroom })
	end
	local lx = math.sin(rad) * 35
	local lz = -16 + math.cos(rad) * 35
	placePack("Mushroom Pillar Lamp", F_PROPS, lx, 8.0, lz, 0)
end

---------------------------------------------------------------- 4A. WEST WING: SUNKEN BOG, LILY CAUSEWAY & DROWNED TEMPLE (KEY 1)
-- Recessed Sunken Bog Lagoon (lx = -244..-78, lz = -134..+74): water surface at Y = +6.6 (1.4 studs below Y = +8.0 shore!)
local bogWater = Instance.new("Part")
bogWater.Name = "SunkenBogWater"
bogWater.Anchored = true
bogWater.CanCollide = false
bogWater.CanQuery = false
bogWater.Size = Vector3.new(170, 2.2, 212)
bogWater.CFrame = worldCF(-162, 5.5, -30, 0)
bogWater.Color = COLOR_BOG_WATER
bogWater.Material = Enum.Material.SmoothPlastic
bogWater.Transparency = 0.16
bogWater.Parent = F_STRUCTURES

-- Walkable shallow bog riverbed at Y = +6.1 so if a player hops off a boardwalk they stand ankle-deep and can jump right back!
studPart(F_TERRACES, "SunkenBogShallowBed", -162, 5.3, -30, 170, 1.6, 212, Color3.fromRGB(58, 76, 56), 0)

-- Central Lily Pad Island (-160, +8.0, -16): spacious 58-stud mossy combat island in the middle of the lagoon
studDisc(F_TERRACES, "LilyIslandTurf", -160, 8.02, -16, 56, 3.6, Color3.fromRGB(88, 122, 58))
studDisc(F_TERRACES, "LilyIslandStoneCenter", -160, 8.06, -16, 34, 0.2, COLOR_MOSS_STONE)
keep(-160, -16, 32)

-- West Plaza Pier (-76, +8.0, -16) & Path from Great Mushroom Plaza (-40..-72, -16)
pathAtY("Swamp Path Straight", -44, 8.0, -16, 90)
pathAtY("Swamp Path Straight", -60, 8.0, -16, 90)
studPart(F_TERRACES, "WestBogPier", -76, 6.01, -16, 16, 4.02, 18, COLOR_MOSS_STONE, 0)
placePack("Swamp Pillar Lamp", F_PROPS, -70, 8.0, -24, 0)
placePack("Swamp Pillar Lamp", F_PROPS, -70, 8.0, -8, 0)

-- Zigzagging Wooden Boardwalks (Y = +8.15, 12 studs wide, solid ground!):
-- Span 1: West Pier (-78, -16) -> South-West corner (-78, +38) -> West across lagoon (-160, +38) -> North onto Lily Island (-160, +10)
buildBoardwalk("BogBoardwalk1A", -78, -22, -78, 40, 8.15, 12)
buildBoardwalk("BogBoardwalk1B", -74, 38, -164, 38, 8.15, 12)
buildBoardwalk("BogBoardwalk1C", -160, 40, -160, 8, 8.15, 12)

-- Span 2: Lily Island North (-160, -40) -> West-North (-196, -40) -> North (-196, -96) straight to Drowned Temple Stairs!
buildBoardwalk("BogBoardwalk2A", -156, -42, -200, -42, 8.15, 12)
buildBoardwalk("BogBoardwalk2B", -196, -38, -196, -96, 8.15, 12)

-- Intentional Lily Pads, Cattails & 3 Glowing Bubbling Bog Pits inside the open water lagoons (zero overlap with boardwalks!)
for _, lp in ipairs({
	{ -118, 12, 1.3 }, { -132, -4, 1.15 }, { -114, -22, 1.25 },
	{ -212, 12, 1.2 }, { -218, -18, 1.3 }, { -126, -68, 1.2 }, { -152, -76, 1.15 },
}) do
	placePack("Lily Pad Puddle", F_PROPS, lp[1], 6.62, lp[2], rng:NextNumber(0, 360), { scale = lp[3] })
end
for _, bp in ipairs({ { -116, 56 }, { -218, -8 }, { -138, -62 } }) do
	placePack("Bubbling Bog Pit", F_PROPS, bp[1], 6.5, bp[2], rng:NextNumber(0, 360), { scale = 1.15 })
end
for _, ct in ipairs({ { -92, 52 }, { -186, 54 }, { -224, 24 }, { -222, -62 }, { -102, -52 } }) do
	placePack("Cattail Clump", F_PROPS, ct[1], 6.55, ct[2], rng:NextNumber(0, 360), { scale = 1.1 })
end

-- ELEVATED DROWNED TEMPLE SHRINE TERRACE (Y = +12.0, lx = -232..-156, lz = -168..-104) — +4 stud step above Tier 2!
studPart(F_TERRACES, "DrownedTemplePlinth", -194, 8.0, -136, 76, 8.0, 64, COLOR_DARK_STONE, 0)
studPart(F_TERRACES, "DrownedTempleFloor", -194, 12.04, -136, 72, 0.16, 60, COLOR_LIGHT_STONE, 0)
-- Sculpted Swamp Cliff skirting around the Drowned Temple Terrace
for lx = -224, -164, 16 do
	placePack("Swamp Cliff Wall 16", F_STRUCTURES, lx, 4.0, -168, 0)
end
for lz = -160, -112, 16 do
	placePack("Swamp Cliff Wall 16", F_STRUCTURES, -232, 4.0, lz, -90)
end
-- 4-stud Stone Stair climbing North from Boardwalk2B (-196, Y = +8.0, lz = -96) up onto Drowned Temple Floor (Y = +12.0, lz = -104)!
buildStoneStairs("DrownedTempleSouthStairs", -196, 8.0, -100, 14, 4.0, 8, 0)

-- Drowned Temple Architecture (`Step Temple` backdrop + symmetric mossy ruin colonnade + KeyBox1 plinth)
placePack("Step Temple", F_STRUCTURES, -196, 12.0, -152, 180, { scale = 1.05, name = "DrownedStepTemple" })
placePack("Vine Wall 16", F_STRUCTURES, -220, 12.0, -132, 90)
placePack("Stone Wall 16", F_STRUCTURES, -220, 12.0, -116, 90)
placePack("Vine Wall 16", F_STRUCTURES, -160, 12.0, -148, 90)
placePack("Stone Pillar Lantern", F_PROPS, -206, 12.0, -108, 0)
placePack("Stone Pillar Lantern", F_PROPS, -186, 12.0, -108, 0)
studPart(F_TERRACES, "Key1AltarDais", -196, 12.16, -128, 12, 0.28, 12, Color3.fromRGB(168, 174, 162), 0)
keepRect(-238, -174, -150, -96, 4)

-- NORTHERN STONE ARCH LOOP-BACK BRIDGE (Drowned Temple East exit -> Sovereign's Causeway Plaza, zero backtracking!)
-- Step down 4 studs East from (-158, Y = +12.0, -122) to (-150, Y = +8.0, -122), then cross Stone Arch Bridge over bog neck!
buildStoneStairs("DrownedTempleEastStairs", -152, 8.0, -122, 12, 4.0, 8, -90)
studPart(F_TERRACES, "WestLoopBankWest", -138, 6.0, -122, 20, 4.0, 18, COLOR_MOSS_STONE, 0)
placePack("Stone Arch Bridge 16", F_STRUCTURES, -120, 7.7, -122, 90, { isBridge = true, name = "BogNorthArchBridge" })
studPart(F_PATHS, "BogNorthArchDeck", -120, 8.2, -122, 18, 0.4, 10, COLOR_LIGHT_STONE, 0, { transparency = 1 })
for _, lx in ipairs({ -102, -86, -70, -54, -38, -22 }) do
	pathAtY("Cobble Path Straight", lx, 8.0, -122, 90)
end
keepRect(-156, -134, -18, -110, 3)

-- West Wing Outer Visible Swamp Cliff Border (lx = -244, lz = -104..+80)
for lz = -96, 76, 16 do
	placePack("Swamp Cliff Wall 16", F_STRUCTURES, -244, 4.0, lz, -90)
	keep(-244, lz, 10)
end

---------------------------------------------------------------- 4B. EAST WING: FERN GLADE & GLOWING SPORE GROVE (KEY 2)
-- Seamless Paved Stone Trail from Great Mushroom Plaza East (+40, -16) -> Fern Glade (+88, +24) -> Glowing Spore Grove (+180, -48)
-- Uses continuous orthogonal Mushroom Paved Path runs joined by circular stone turn medallions so ZERO wedge gap ever appears!
pathAtY("Mushroom Paved Path", 44, 8.0, -16, 90)
pathAtY("Mushroom Paved Path", 60, 8.0, -16, 90)
pathAtY("Mushroom Paved Path", 76, 8.0, -16, 90)
studDisc(F_PATHS, "SporeTurn1", 84, 8.10, -16, 13, 0.22, Color3.fromRGB(134, 128, 152))
pathAtY("Mushroom Paved Path", 84, 8.0, -2, 0)
pathAtY("Mushroom Paved Path", 84, 8.0, 14, 0)
studDisc(F_PATHS, "SporeTurn2", 84, 8.10, 24, 14, 0.22, Color3.fromRGB(134, 128, 152))
for _, lx in ipairs({ 98, 114, 130, 146, 162, 174 }) do
	pathAtY("Mushroom Paved Path", lx, 8.0, 24, 90)
end
studDisc(F_PATHS, "SporeTurn3", 180, 8.10, 24, 14, 0.22, Color3.fromRGB(134, 128, 152))
for _, lz in ipairs({ 10, -6, -22 }) do
	pathAtY("Mushroom Paved Path", 180, 8.0, lz, 0)
end

-- Mossy Ruins Colonnade & Fern Glade around (+84..+120, +24..+54): clean architectural ruins, zero scattered rocks!
placePack("Jungle Rock Arch", F_STRUCTURES, 84, 8.0, 2, 0, { name = "FernGladeRuinArch" })
placePack("Vine Wall 16", F_STRUCTURES, 66, 8.0, 34, 25)
placePack("Stone Wall 16", F_STRUCTURES, 96, 8.0, 50, -10)
placePack("Fallen Ruin Column", F_PROPS, 118, 8.0, 46, -28, { isSolidProp = true })
for _, fn in ipairs({ { 64, 24 }, { 102, 54 }, { 128, 44 } }) do
	placePack("Swamp Fern", F_PROPS, fn[1], 8.0, fn[2], rng:NextNumber(0, 360), { scale = 1.1 })
end
keep(94, 30, 30)

-- Bioluminescent Spore Hollow Clearing (+180, +8.0, -48): 64-stud mossy stone & spore circle + elevated Key 2 Dais!
studDisc(F_TERRACES, "SporeHollowOuter", 180, 8.04, -48, 60, 0.2, Color3.fromRGB(92, 108, 114))
studDisc(F_TERRACES, "SporeHollowInner", 180, 8.08, -48, 48, 0.2, Color3.fromRGB(122, 136, 138))
-- Two-stepped Spore Shrine Dais at (+180, +9.0, -60) for KeyBox2
studDisc(F_TERRACES, "SporeShrineStep1", 180, 8.55, -60, 22, 0.95, COLOR_MOSS_STONE)
studDisc(F_TERRACES, "SporeShrineStep2", 180, 9.10, -60, 14, 1.10, Color3.fromRGB(148, 142, 176))
keep(180, -48, 38)

-- Two Glowing Turquoise Fairy Ring Spore Pools tucked intentionally beside the Spore Grove trail (matching bottom-right of map!)
placePack("Fairy Ring Pool", F_STRUCTURES, 154, 8.0, 44, 15, { scale = 1.35, name = "SouthSporePool" })
placePack("Fairy Ring Pool", F_STRUCTURES, 214, 8.0, -10, -25, { scale = 1.35, name = "EastSporePool" })
keep(154, 44, 14)
keep(214, -10, 14)

-- Intentional Canopy of Giant Bioluminescent Cyan & Royal-Purple Mushrooms framing Zone 4B (outside the fighting clearings!)
local sporeGiants = {
	{ 138, 56, "Giant Red Mushroom", 1.55, 20 },
	{ 176, 58, "Tall Blue Mushroom", 1.50, -35 },
	{ 208, 36, "Giant Red Mushroom", 1.65, 50 },
	{ 218, 10, "Tall Blue Mushroom", 1.45, 110 },
	{ 220, -34, "Giant Red Mushroom", 1.60, -70 },
	{ 212, -68, "Tall Blue Mushroom", 1.55, 140 },
	{ 152, -70, "Giant Red Mushroom", 1.55, 45 },
	{ 140, -36, "Tall Blue Mushroom", 1.45, -15 },
	{ 144, -6, "Mushroom Cluster", 1.25, 30 },
	{ 204, -52, "Mushroom Cluster", 1.20, -40 },
}
for _, sg in ipairs(sporeGiants) do
	local isRed = sg[3] == "Giant Red Mushroom"
	local isBlue = sg[3] == "Tall Blue Mushroom"
	placePack(sg[3], F_MUSHROOMS, sg[1], 8.0, sg[2], sg[5], {
		scale = sg[4],
		isGiantMushroom = (isRed or isBlue),
		recolor = isRed and recolorPurpleCyanMushroom or (isBlue and recolorCyanMushroom or nil),
	})
	keep(sg[1], sg[2], 9)
end
for _, lp in ipairs({ { 164, -26 }, { 196, -26 }, { 166, -64 }, { 194, -64 } }) do
	placePack("Mushroom Lamp Post", F_PROPS, lp[1], 8.0, lp[2], 0)
end

-- East Wing Outer Visible Mushroom Cliff Border (lx = +238, lz = -76..+76)
for lz = -72, 76, 16 do
	placePack("Mushroom Cliff Wall 16", F_STRUCTURES, 238, 8.0, lz, 90)
	keep(238, lz, 10)
end

---------------------------------------------------------------- 4C. NORTH-EAST WING: ELEVATED HAUNTED CRYPT COURTYARD (Y = +12.0, KEY 3)
-- Eastern Gorge Stream at gz = -3 (lz = -96, lx = +56..+242): shimmering emerald stream at Y = +6.2 right under CryptGorgeArchBridge!
local eastStream = Instance.new("Part")
eastStream.Name = "EasternGorgeStream"
eastStream.Anchored = true
eastStream.CanCollide = false
eastStream.CanQuery = false
eastStream.Size = Vector3.new(192, 2.2, 32)
eastStream.CFrame = worldCF(148, 5.1, -96, 0)
eastStream.Color = Color3.fromRGB(48, 146, 168)
eastStream.Material = Enum.Material.SmoothPlastic
eastStream.Transparency = 0.14
eastStream.Parent = F_STRUCTURES
studPart(F_TERRACES, "EasternGorgeBed", 148, 3.6, -96, 192, 1.2, 32, Color3.fromRGB(54, 78, 72), 0)
-- South bank cliff of Eastern Gorge Stream along North edge of Spore Grove (lz = -82)
for lx = 88, 232, 16 do
	placePack("Mushroom Cliff Wall 16", F_STRUCTURES, lx, 8.0, -82, 0)
end

-- ELEVATED CRYPT TERRACE (Y = +12.0, lx = +56..+240, lz = -232..-112) — +4 studs above Tier 2!
-- Core sits strictly UNDER the Swamp Tile 32 turf (top at Y = +8.0) so rich green swamp grass shows cleanly everywhere!
studPart(F_TERRACES, "CryptTerraceCore", 148, 3.8, -174, 184, 8.4, 116, COLOR_EARTH_CLIFF, 0)
for gx = 2, 7 do
	for gz = -7, -4 do
		local lx, lz = gx * 32, gz * 32
		if gz == -4 then
			-- Sculpted hanging cliff facing South over the Eastern Gorge Stream
			placePack("Swamp Island Edge 32", groundM2, lx, 8.0, lz, 180, { stripAbove = 4.02 })
		elseif gx == 2 then
			-- Sculpted West edge facing Sovereign's Causeway
			placePack("Swamp Island Edge 32", groundM2, lx, 8.0, lz, -90, { stripAbove = 4.02 })
		else
			placePack("Swamp Tile 32", groundM2, lx, 8.0, lz, 0, { stripAbove = 4.02 })
		end
	end
end

-- Continuous Stone Road from Great Mushroom Plaza (+36, -36) -> Stone Arch Bridge across Eastern Gorge Stream (+66, -96) -> Climb to Y = +12.0!
studPart(F_PATHS, "PlazaToCryptWalk1", 46, 8.05, -52, 11, 0.14, 38, COLOR_CRYPT_STONE, -38)
studDisc(F_PATHS, "PlazaToCryptTurn", 66, 8.07, -72, 13, 0.16, COLOR_CRYPT_STONE)
pathAtY("Haunted Paved Path", 66, 8.0, -78, 0)
studPart(F_TERRACES, "CryptBridgeSouthAbutment", 66, 6.0, -82, 16, 4.0, 10, COLOR_DARK_STONE, 0)
-- Arched Stone Bridge spanning the Eastern Gorge Stream at (+66, Y = +8.2, lz = -96)
placePack("Haunted Stone Bridge 16", F_STRUCTURES, 66, 7.8, -96, 0, { isBridge = true, name = "CryptGorgeArchBridge" })
studPart(F_PATHS, "CryptBridgeDeck", 66, 8.2, -96, 11, 0.4, 18, COLOR_CRYPT_STONE, 0, { transparency = 1 })
-- 4-stud Stone Stair climbing North from bridge exit (+66, Y = +8.0, lz = -104) onto Crypt Terrace (+66, Y = +12.0, lz = -112)!
buildStoneStairs("CryptTerraceSouthStairs", 66, 8.0, -108, 12, 4.0, 8, 0)

-- West Loop-Back Stairs descending from Crypt Terrace (+52, Y = +12.0, -122) to Sovereign's Causeway Plaza (+16, Y = +8.0, -122)!
buildStoneStairs("CryptTerraceWestStairs", 48, 8.0, -122, 12, 4.0, 8, 90)
pathAtY("Haunted Paved Path", 36, 8.0, -122, 90)
pathAtY("Haunted Paved Path", 22, 8.0, -122, 90)
studPart(F_PATHS, "CryptWestUpperLanding", 60, 12.05, -122, 18, 0.14, 12, COLOR_CRYPT_STONE, 0)

-- Continuous Gap-Free Misty Graveyard Road on Y = +12.0 (+66, -114 -> +66, -172 -> East straight into Front Crypt Gate +132, -172!)
for _, lz in ipairs({ -120, -136, -152, -166 }) do
	pathAtY("Haunted Paved Path", 66, 12.0, lz, 0)
end
studDisc(F_PATHS, "GraveyardRoadCorner", 66, 12.08, -172, 14, 0.18, COLOR_CRYPT_STONE)
for _, lx in ipairs({ 78, 94, 110, 124 }) do
	pathAtY("Haunted Paved Path", lx, 12.0, -172, 90)
end
placePack("Jungle Rock Arch", F_STRUCTURES, 66, 12.0, -142, 0, { name = "GraveyardRoadArch" })
placePack("Tombstone Cluster", F_PROPS, 84, 12.0, -154, 15)
placePack("Tombstone Cluster", F_PROPS, 88, 12.0, -190, -20)
placePack("Withered Oak", F_FOREST, 56, 12.0, -196, 30, { scale = 1.45, isTree = true })
placePack("Withered Oak", F_FOREST, 108, 12.0, -206, -40, { scale = 1.5, isTree = true })
keepRect(44, -214, 130, -112, 4)

-- FULLY ENCLOSED HAUNTED CRYPT COURTYARD (lx = +132..+228, lz = -216..-128, 96 x 88 studs at Y = +12.0!)
-- Only ONE front wrought-iron gateway at (lx = +132, lz = -172) — flush walls all around so zero sneaking from behind!
studPart(F_TERRACES, "CryptCourtyardFloor", 180, 12.04, -172, 96, 0.16, 88, COLOR_CRYPT_STONE, 0)
studPart(F_TERRACES, "CryptCentralWalk", 160, 12.08, -172, 52, 0.14, 14, Color3.fromRGB(132, 136, 144), 0)

-- North & South Graveyard Walls (lz = -216 and lz = -128, lx = 140..220 in clean 16-stud bays)
for _, lx in ipairs({ 140, 156, 172, 188, 204, 220 }) do
	local piece = (lx == 156 or lx == 188) and "Haunted Fence 16" or "Graveyard Wall 16"
	placePack(piece, F_STRUCTURES, lx, 12.0, -216, 0)
	placePack(piece, F_STRUCTURES, lx, 12.0, -128, 0)
end
-- East Back Wall behind the Mausoleum (lx = +228, lz = -208..-136)
for _, lz in ipairs({ -208, -192, -176, -160, -144, -136 }) do
	placePack("Graveyard Wall 16", F_STRUCTURES, 228, 12.0, lz, 90)
end
-- West Front Wall (lx = +132) with ONE central Wrought-Iron Gateway at lz = -172 (clear 11-stud opening lz = -177.5..-166.5!)
for _, lz in ipairs({ -208, -192 }) do
	placePack("Haunted Fence 16", F_STRUCTURES, 132, 12.0, lz, 90)
end
for _, lz in ipairs({ -152, -136 }) do
	placePack("Haunted Fence 16", F_STRUCTURES, 132, 12.0, lz, 90)
end
-- Twin glowing Haunted Pillar Lamps framing the single open Wrought-Iron Crypt Entrance
placePack("Haunted Pillar Lamp", F_PROPS, 132, 12.0, -180, 0)
placePack("Haunted Pillar Lamp", F_PROPS, 132, 12.0, -164, 0)
-- Grand Crypt Mausoleum against the East wall & stepped stone altar in front of it holding KeyBox3!
placePack("Crypt Mausoleum", F_STRUCTURES, 212, 12.0, -172, -90, { scale = 1.05, name = "HauntedCryptMausoleum" })
studPart(F_TERRACES, "Key3CryptAltar1", 188, 12.18, -172, 16, 0.32, 16, COLOR_DARK_STONE, 0)
studPart(F_TERRACES, "Key3CryptAltar2", 188, 12.38, -172, 11, 0.36, 11, Color3.fromRGB(142, 146, 156), 0)
-- Neat symmetrical Tombstone rows tucked strictly along the North & South courtyard walls (wide open 60x56 center arena!)
for _, lx in ipairs({ 152, 174, 196 }) do
	placePack("Tombstone Cluster", F_PROPS, lx, 12.0, -204, 0)
	placePack("Tombstone Cluster", F_PROPS, lx, 12.0, -140, 180)
end
placePack("Haunted Lamp Post", F_PROPS, 196, 12.0, -186, 0)
placePack("Haunted Lamp Post", F_PROPS, 196, 12.0, -158, 0)
-- Outer rocky cliffs backing North & East edges of Crypt Terrace
for lx = 64, 232, 16 do
	placePack("Swamp Cliff Wall 16", F_STRUCTURES, lx, 12.0, -230, 0)
end
for lz = -224, -120, 16 do
	placePack("Swamp Cliff Wall 16", F_STRUCTURES, 238, 12.0, lz, 90)
end
keepRect(126, -236, 244, -122, 4)

---------------------------------------------------------------- 5. NORTHERN GORGE, SOVEREIGN'S CAUSEWAY & TIER 3 (Y = +16.0)
-- Wide Unified Northern Emerald Gorge River (lz = -194..-136, water surface at Y = -0.4, zero mid-river grass strip!)
local gorgeWater = Instance.new("Part")
gorgeWater.Name = "NorthernGorgeRiver"
gorgeWater.Anchored = true
gorgeWater.CanCollide = false
gorgeWater.CanQuery = false
gorgeWater.Size = Vector3.new(380, 2.4, 60)
gorgeWater.CFrame = worldCF(-70, -1.6, -166, 0)
gorgeWater.Color = Color3.fromRGB(48, 146, 168)
gorgeWater.Material = Enum.Material.SmoothPlastic
gorgeWater.Transparency = 0.14
gorgeWater.Parent = F_STRUCTURES
studPart(F_TERRACES, "NorthernGorgeBed", -70, -3.2, -166, 380, 1.2, 60, Color3.fromRGB(54, 78, 72), 0)
placePack("Swamp Waterfall Cliff 16", F_STRUCTURES, -176, -0.6, -166, -90, { name = "NorthGorgeWestFalls" })

-- SOVEREIGN'S CAUSEWAY: Monumental two-flight stone viaduct climbing smoothly from Tier 2 (Y = +8.0 at lz = -132)
-- across the Gorge (viaduct deck at Y = +12.0, lz = -140..-180) up onto Tier 3 Boss Forecourt (Y = +16.0 at lz = -188)!
buildStoneStairs("SovereignLowerStairs", 0, 8.0, -136, 18, 4.0, 8, 0)

-- Viaduct stone bridge deck (lz = -140..-180, top at Y = +12.0, supported on 2 massive stone gorge piers in the water!)
studPart(F_TERRACES, "CausewayViaductDeck", 0, 11.1, -160, 20, 1.8, 40, COLOR_LIGHT_STONE, 0)
studPart(F_PATHS, "CausewayWalkRunner", 0, 12.04, -160, 14, 0.12, 40, Color3.fromRGB(168, 164, 180), 0)
for _, pz in ipairs({ -148, -172 }) do
	studPart(F_STRUCTURES, "CausewayGorgePier", 0, 5.0, pz, 18, 13.0, 7, COLOR_DARK_STONE, 0)
end
for _, sgn in ipairs({ -1, 1 }) do
	studPart(F_STRUCTURES, "CausewayParapet", sgn * 9.3, 12.75, -160, 1.4, 1.5, 40, COLOR_MOSS_STONE, 0, { spellsPass = true })
	placePack("Mushroom Pillar Lamp", F_PROPS, sgn * 9.3, 13.5, -148, 0)
	placePack("Mushroom Pillar Lamp", F_PROPS, sgn * 9.3, 13.5, -172, 0)
end

buildStoneStairs("SovereignUpperStairs", 0, 12.0, -184, 18, 4.0, 8, 0)
keepRect(-24, -204, 24, -126, 4)

-- TIER 3 (Y = +16.0): Elevated Northern Boss Cliff Island (lx = -112..+112, lz = -400..-176, 224 x 224 studs!)
-- Full-width dark-stone mountain core from Y = -3 to Y = +12 across the ENTIRE 220 x 216 island footprint so zero gap ever shows below hanging rocks!
studPart(F_TERRACES, "Tier3CliffCore", 0, 4.5, -284, 220, 15.0, 214, COLOR_DARK_STONE, 0)
-- Double-stacked lower sculpted cliff plinth (Y = -1..+10) around the entire South, West & East bases of Tier 3
for lx = -104, 104, 16 do
	if math.abs(lx) >= 18 then
		placePack("Swamp Cliff Wall 16", F_STRUCTURES, lx, -1.0, -178, 180)
		placePack("Swamp Cliff Wall 16", F_STRUCTURES, lx, 5.5, -178, 180)
	end
end
for lz = -384, -184, 16 do
	placePack("Swamp Cliff Wall 16", F_STRUCTURES, -110, -1.0, lz, -90)
	placePack("Swamp Cliff Wall 16", F_STRUCTURES, -110, 5.5, lz, -90)
	placePack("Swamp Cliff Wall 16", F_STRUCTURES, 110, -1.0, lz, 90)
	placePack("Swamp Cliff Wall 16", F_STRUCTURES, 110, 5.5, lz, 90)
end

-- Tier 3 Top Ground Tiles at EXACT Y = +16.000 (placed at ly = +12.0!)
for gx = -3, 3 do
	for gz = -12, -6 do
		local lx, lz = gx * 32, gz * 32
		if gz == -6 then
			if gx == 0 then
				placePack("Swamp Tile 32", groundM2, lx, 12.0, lz, 0, { stripAbove = 4.02 })
			elseif gx == -3 then
				placePack("Swamp Island Corner 32", groundM2, lx, 12.0, lz, -90, { stripAbove = 4.02 })
			elseif gx == 3 then
				placePack("Swamp Island Corner 32", groundM2, lx, 12.0, lz, 180, { stripAbove = 4.02 })
			else
				placePack("Swamp Island Edge 32", groundM2, lx, 12.0, lz, 180, { stripAbove = 4.02 })
			end
		elseif gx == -3 then
			placePack("Swamp Island Edge 32", groundM2, lx, 12.0, lz, -90, { stripAbove = 4.02 })
		elseif gx == 3 then
			placePack("Swamp Island Edge 32", groundM2, lx, 12.0, lz, 90, { stripAbove = 4.02 })
		else
			placePack("Swamp Tile 32", groundM2, lx, 12.0, lz, 0, { stripAbove = 4.02 })
		end
	end
end
-- Forecourt landing slab joining Upper Causeway Stairs (lz = -188) seamlessly to Tier 3 tiles (z = -176..-208)
studPart(F_TERRACES, "BossGateForecourt", 0, 14.0, -198, 44, 4.0, 22, COLOR_LIGHT_STONE, 0)

---------------------------------------------------------------- 5B. 3-KEY IRON-VINE BOSS GATE (0, +16.0, -210)
local bossGateFolder = Instance.new("Folder")
bossGateFolder.Name = "BossGate"
bossGateFolder.Parent = root
bossGateFolder:SetAttribute("ArenaMin", ORIGIN + Vector3.new(-68, 8, -356))
bossGateFolder:SetAttribute("ArenaMax", ORIGIN + Vector3.new(68, 96, -222))

local gateArch = placePack("Haunted Zone Gate", bossGateFolder, 0, 16.0, -210, 180, {
	name = "GateArch",
	recolor = recolorIronVineGate,
})
-- Lift any low hanging emblem parts cleanly onto the top stone lintel so the doorway has 100% unobstructed clearance!
if gateArch then
	for _, p in ipairs(gateArch:GetDescendants()) do
		if p:IsA("BasePart") then
			local dx = math.abs(p.Position.X - ORIGIN.X)
			local dz = math.abs(p.Position.Z - (ORIGIN.Z - 210))
			local relY = p.Position.Y - 16.0
			if dx < 5.0 and dz < 2.5 and relY >= 5.2 and relY <= 11.0 then
				if p.Size.Y >= 1.5 and p.Size.X < 0.6 and p.Size.Z < 0.6 then
					p:Destroy()
				elseif p.Size.Y < 4.2 then
					p.CFrame += Vector3.new(0, 6.2, 0)
					p.CanCollide = false
				end
			end
		end
	end
end
-- Glowing bioluminescent vine & mushroom clusters framing the Boss Gate piers
placePack("Tall Blue Mushroom", F_MUSHROOMS, -18, 16.0, -206, 20, { scale = 0.95, isGiantMushroom = true, recolor = recolorCyanMushroom })
placePack("Giant Red Mushroom", F_MUSHROOMS, 18, 16.0, -206, -20, { scale = 0.95, isGiantMushroom = true, recolor = recolorPurpleCyanMushroom })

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
gateWall.CFrame = worldCF(0, 25.0, -210, 0)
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
gateField.CFrame = worldCF(0, 22.4, -210, 0)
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
	bar.CFrame = worldCF(bx, 22.4, -210, 0)
	bar.Parent = barrier
end
for _, by in ipairs({ 20.2, 24.8 }) do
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
	band.CFrame = worldCF(0, by, -210, 0)
	band.Parent = barrier
end

local gateLight = Instance.new("PointLight")
gateLight.Color = Color3.fromRGB(246, 186, 48)
gateLight.Range = 26
gateLight.Brightness = 2
gateLight.Parent = gateField

local gatePromptAnchor = Instance.new("Part")
gatePromptAnchor.Name = "PromptAnchor"
gatePromptAnchor.Anchored = true
gatePromptAnchor.Transparency = 1
gatePromptAnchor.CanCollide = false
gatePromptAnchor.CanQuery = false
gatePromptAnchor.Size = Vector3.new(2, 2, 2)
gatePromptAnchor.CFrame = worldCF(0, 20.2, -207.5, 0)
gatePromptAnchor.Parent = barrier

local gatePrompt = Instance.new("ProximityPrompt")
gatePrompt.Name = "BossGatePrompt"
gatePrompt.ObjectText = "Boss Gate (0 / 3 Keys)"
gatePrompt.ActionText = "Locked — Find Golden Keys"
gatePrompt.KeyboardKeyCode = Enum.KeyCode.E
gatePrompt.MaxActivationDistance = 16
gatePrompt.RequiresLineOfSight = false
gatePrompt.Parent = gatePromptAnchor

---------------------------------------------------------------- 6. ZONE 6: MYCELIUM OVERLORD SANCTUM — BOSS ARENA (0, +16.0, -288)
local ARENA_Z = -288
studDisc(F_TERRACES, "SanctumOuterRing", 0, 16.05, ARENA_Z, 134, 0.22, COLOR_DARK_STONE)
studDisc(F_TERRACES, "SanctumMainFloor", 0, 16.09, ARENA_Z, 120, 0.22, COLOR_LIGHT_STONE)
studDisc(F_TERRACES, "SanctumInnerRing", 0, 16.13, ARENA_Z, 84, 0.20, Color3.fromRGB(132, 138, 126))
studDisc(F_TERRACES, "SanctumOverlordDais", 0, 16.18, ARENA_Z, 36, 0.24, Color3.fromRGB(134, 114, 164))
studPart(F_PATHS, "SanctumEntryWalk", 0, 16.07, -220, 16, 0.18, 22, COLOR_LIGHT_STONE, 0)

-- Ancient Circular Ruined Stone Colonnade around the 134-stud Sanctum perimeter (radius = 67, leaving South Boss Gate & North Sealed Gate open!)
local colonnadeAngles = { 24, 46, 68, 90, 112, 134, 156, 204, 226, 248, 270, 292, 314, 336 }
for idx, deg in ipairs(colonnadeAngles) do
	local rad = math.rad(deg)
	local wx = math.sin(rad) * 67
	local wz = ARENA_Z + math.cos(rad) * 67
	local wallPiece = (idx % 2 == 0) and "Vine Wall 16" or "Stone Wall 16"
	placePack(wallPiece, F_STRUCTURES, wx, 16.0, wz, deg)
	-- Tall mossy stone colonnade pillar between bays
	studPart(F_STRUCTURES, "SanctumPillar", math.sin(rad) * 66.5, 22.5, ARENA_Z + math.cos(rad) * 66.5, 3.6, 13.0, 3.6, COLOR_MOSS_STONE, deg)
	studPart(F_STRUCTURES, "SanctumPillarCap", math.sin(rad) * 66.5, 29.3, ARENA_Z + math.cos(rad) * 66.5, 4.4, 0.8, 4.4, COLOR_LIGHT_STONE, deg)
end
-- Connect Boss Gate piers (0, -210) cleanly to the South ends of the Sanctum Colonnade (±27, -226)
placePack("Vine Wall 16", F_STRUCTURES, -18, 16.0, -218, 28)
placePack("Vine Wall 16", F_STRUCTURES, 18, 16.0, -218, -28)

-- Sealed Northern Ancient Stone Portal at (0, +16.0, -356)
placePack("Jungle Zone Portal", F_STRUCTURES, 0, 16.0, -356, 0, { name = "SealedMission3Gate" })
placePack("Stone Wall 16", F_STRUCTURES, -18, 16.0, -352, -20)
placePack("Stone Wall 16", F_STRUCTURES, 18, 16.0, -352, 20)

-- Colossal Bioluminescent Giant Mushrooms & Glowing Crystals OUTSIDE the Sanctum Colonnade (radius = 80..86)
local sanctumGiants = {
	{ -78, -242, "Tall Blue Mushroom", 1.85, 30 },
	{ 78, -242, "Giant Red Mushroom", 1.90, -30 },
	{ -86, -288, "Giant Red Mushroom", 1.95, 85 },
	{ 86, -288, "Tall Blue Mushroom", 1.90, -85 },
	{ -72, -336, "Tall Blue Mushroom", 1.95, 140 },
	{ 72, -336, "Giant Red Mushroom", 2.00, -140 },
}
for _, sg in ipairs(sanctumGiants) do
	local isRed = sg[3] == "Giant Red Mushroom"
	placePack(sg[3], F_MUSHROOMS, sg[1], 16.0, sg[2], sg[5], {
		scale = sg[4],
		isGiantMushroom = true,
		recolor = isRed and recolorPurpleCyanMushroom or recolorCyanMushroom,
	})
end
for _, cr in ipairs({
	{ -62, -224, "Purple Crystal Tree", 1.2 },
	{ 62, -224, "Blue Crystal Spire", 1.2 },
	{ -80, -264, "Blue Crystal Spire", 1.25 },
	{ 80, -264, "Purple Crystal Tree", 1.25 },
	{ -52, -350, "Purple Crystal Tree", 1.25 },
	{ 52, -350, "Blue Crystal Spire", 1.25 },
}) do
	placePack(cr[3], F_PROPS, cr[1], 16.0, cr[2], rng:NextNumber(0, 360), { scale = cr[4], isSolidProp = true })
end

-- Towering Grounded Double-Tier Northern Backdrop Cliffs behind the Boss Sanctum (lz = -374, rising to Y = +34!)
studPart(F_TERRACES, "NorthBackdropRidge", 0, 20.5, -384, 232, 9.0, 22, COLOR_DARK_STONE, 0)
studPart(F_TERRACES, "NorthBackdropRidgeTop", 0, 25.1, -384, 232, 0.4, 22, Color3.fromRGB(78, 122, 58), 0)
for lx = -104, 104, 16 do
	placePack("Cliff Wall 16", F_STRUCTURES, lx, 16.0, -374, 0)
	placePack("Swamp Cliff Wall 16", F_STRUCTURES, lx, 24.5, -378, 0)
end
keepRect(-118, -396, 118, -196, 6)

---------------------------------------------------------------- 7. THREE GOLDEN KEY CHESTS (PRESS E — UNWARDED WHILE 0 ENEMIES)
local CREATOR = game:GetService("ServerStorage").Spellsmith:FindFirstChild("CreatorAssets")
local CHEST_TPL = CREATOR and CREATOR:FindFirstChild("TreasureChest")

local WARD_COLORS = {
	[1] = Color3.fromRGB(82, 228, 168), -- Emerald Bog Ward
	[2] = Color3.fromRGB(106, 232, 255), -- Cyan Spore Ward
	[3] = Color3.fromRGB(196, 98, 255), -- Violet Crypt Ward
}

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
	light.Range = 22
	light.Brightness = 2.2
	light.Parent = beacon

	local wardColor = WARD_COLORS[keyIndex] or Color3.fromRGB(96, 210, 255)
	local ward = Instance.new("Part")
	ward.Name = "Ward"
	ward.Shape = Enum.PartType.Ball
	ward.Anchored = true
	ward.CanCollide = false
	ward.CanQuery = false
	ward.CastShadow = false
	ward.Material = Enum.Material.ForceField
	ward.Color = wardColor
	ward.Transparency = 1 -- hidden while 0 guardians exist; activates automatically once GuardKey enemies are added!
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
	wardRing.Transparency = 1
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

-- KeyBox 1: Far West Wing — Elevated Drowned Temple Shrine (Y = +12.3, facing South toward the temple stairs!)
makeKeyBox("KeyBox1", 1, -196, 12.30, -128, 0)
-- KeyBox 2: Far East Wing — Bioluminescent Spore Shrine Dais (Y = +9.1, facing South into the Spore Hollow!)
makeKeyBox("KeyBox2", 2, 180, 9.12, -60, 0)
-- KeyBox 3: North-East Wing — Enclosed Haunted Crypt Courtyard Altar (Y = +12.56, facing West toward the iron gate!)
makeKeyBox("KeyBox3", 3, 188, 12.56, -172, -90)

---------------------------------------------------------------- 8. CLEAN, INTENTIONAL FOREST FRAMING (ZERO CLUTTER!)
-- Keep rivers, lagoons, gorges, and every fighting clearing 100% open!
keepRect(-196, 104, 196, 148, 6) -- Emerald River
keepRect(-248, -118, -74, 80, 6) -- Sunken Bog Lagoon
keepRect(48, -110, 248, -82, 6) -- Eastern Gorge Stream
keepRect(-240, -196, 60, -138, 6) -- Northern Emerald Gorge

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

local function surfaceYForTree(lx, lz)
	if lz >= 92 then
		return 0.0
	elseif lz <= -380 and math.abs(lx) <= 112 then
		return 25.2
	elseif lz <= -196 then
		if math.abs(lx) <= 108 then
			return 16.0
		end
		return -4.0
	elseif lx >= 56 and lz <= -110 then
		if lx <= 240 and lz >= -232 then
			return 12.0
		end
		return -4.0
	elseif math.abs(lx) <= 244 and lz >= -138 and lz <= 86 then
		return 8.0
	else
		return -4.0
	end
end

local function addTreeAt(lx, lz, scale)
	local ty = surfaceYForTree(lx, lz)
	local kind
	if lx >= 132 and lz >= -82 and lz <= 68 then
		-- Spore Grove periphery: bioluminescent giant mushrooms & shelf trees instead of plain pines
		kind = (rng:NextNumber() < 0.5) and "Tall Blue Mushroom" or "Giant Red Mushroom"
		local isRed = kind == "Giant Red Mushroom"
		placePack(kind, F_MUSHROOMS, lx, ty, lz, rng:NextNumber(0, 360), {
			scale = scale * 0.72,
			isGiantMushroom = true,
			recolor = isRed and recolorPurpleCyanMushroom or recolorCyanMushroom,
		})
	elseif lx <= -70 and lz < 88 then
		kind = (rng:NextNumber() < 0.6) and "Weeping Willow" or "Mangrove Tree"
		placePack(kind, F_FOREST, lx, ty, lz, rng:NextNumber(0, 360), { scale = scale * 0.9, isTree = true })
	elseif lx >= 56 and lz <= -110 then
		kind = (rng:NextNumber() < 0.65) and "Withered Oak" or "Tall Pine"
		placePack(kind, F_FOREST, lx, ty, lz, rng:NextNumber(0, 360), { scale = scale * 0.9, isTree = true })
	else
		local r = rng:NextNumber()
		kind = (r < 0.48) and "Oak Tree" or ((r < 0.80) and "Tall Pine" or "Birch Tree")
		placePack(kind, F_FOREST, lx, ty, lz, rng:NextNumber(0, 360), { scale = scale, isTree = true })
	end
	table.insert(placedTrees, { lx, lz })
end

-- Spacious trees inside playable meadows (spacing 38 studs!) and lush framing canopy outside the cliff rims (spacing 18!)
for _ = 1, 6000 do
	local lx = rng:NextNumber(-330, 330)
	local lz = rng:NextNumber(-440, 320)
	local inPlay = (lz > 148 and lz < 258 and math.abs(lx) < 168)
		or (lz > -136 and lz < 82 and lx > -68 and lx < 228)
	local spacing = inPlay and 38 or 18
	local scale = inPlay and rng:NextNumber(1.75, 2.25) or rng:NextNumber(2.15, 2.75)
	if isClear(lx, lz, 9.5) and not nearTree(lx, lz, spacing) then
		addTreeAt(lx, lz, scale)
	end
end

---------------------------------------------------------------- 9. BACKUP COLLIDERS TUCKED STRICTLY INSIDE VISIBLE CLIFFS/WALLS
local function boundWall(x1, z1, x2, z2, baseY)
	baseY = baseY or 0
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
		Vector3.new(ORIGIN.X + (x1 + x2) / 2, baseY + 30, ORIGIN.Z + (z1 + z2) / 2),
		Vector3.new(ORIGIN.X + x2, baseY + 30, ORIGIN.Z + z2)
	)
	w.Parent = F_BOUNDS
end

-- Tier 1 South & Side Cliff Borders + Emerald River Banks (open only at Watchpost Bridge lx = -9..+9!)
boundWall(-178, 266, 178, 266, 0)
boundWall(-178, 144, -178, 266, 0)
boundWall(178, 144, 178, 266, 0)
boundWall(-178, 144, -9, 144, 0)
boundWall(9, 144, 178, 144, 0)
boundWall(-9, 144, -9, 88, 0)
boundWall(9, 144, 9, 88, 0)

-- Tier 2 South Cliff Escarpment (lz = +88, open at WatchpostGrandStairs lx = -9..+9)
boundWall(-244, 88, -9, 88, 4)
boundWall(9, 88, 238, 88, 4)

-- Tier 2 West Cliff Border & Drowned Temple Outer Cliffs
boundWall(-244, 88, -244, -104, 4)
boundWall(-244, -104, -232, -104, 8)
boundWall(-232, -104, -232, -168, 8)
boundWall(-232, -168, -156, -168, 8)
boundWall(-156, -168, -156, -128, 8)

-- Tier 2 East Spore Grove Cliff Border & Eastern Gorge Stream (open only at CryptGorgeArchBridge lx = 60..72)
boundWall(238, 88, 238, -82, 4)
boundWall(72, -82, 238, -82, 4)

-- Zone 4C Crypt Terrace Outer Borders & Enclosed Haunted Crypt Courtyard (open ONLY at single West Gate lx = 132, lz = -178..-166!)
boundWall(238, -110, 238, -230, 8)
boundWall(52, -230, 238, -230, 8)
boundWall(132, -216, 228, -216, 12)
boundWall(228, -216, 228, -128, 12)
boundWall(132, -128, 228, -128, 12)
boundWall(132, -216, 132, -178, 12)
boundWall(132, -166, 132, -128, 12)

-- Tier 2 North Gorge Rim (open at Sovereign's Causeway lx = -10..+10)
boundWall(-156, -138, -10, -138, 4)
boundWall(10, -138, 52, -138, 4)
boundWall(-10, -138, -10, -212, 8)
boundWall(10, -138, 10, -212, 8)

-- Tier 3 Mycelium Overlord Sanctum Circular Perimeter Ring (radius = 67 around (0, -288), open only at South Boss Gate!)
local ringPts = {}
local RING_N = 16
for i = 0, RING_N do
	local a = math.rad(16 + (328 * i / RING_N)) -- from +16° (east of Boss Gate) around North to 344° (west of Boss Gate)
	table.insert(ringPts, { math.sin(a) * 67, ARENA_Z + math.cos(a) * 67 })
end
boundWall(10, -212, ringPts[1][1], ringPts[1][2], 16)
for i = 1, #ringPts - 1 do
	boundWall(ringPts[i][1], ringPts[i][2], ringPts[i + 1][1], ringPts[i + 1][2], 16)
end
boundWall(ringPts[#ringPts][1], ringPts[#ringPts][2], -10, -212, 16)

return string.format(
	"Mission 2 'Whispering Mire & Spore Hollow' built at (%.0f, %.0f): models=%d trees=%d keyBoxes=%d tiers=[0, +8/+12, +16]",
	ORIGIN.X, ORIGIN.Z, placed, #placedTrees, #F_KEYBOXES:GetChildren()
)
