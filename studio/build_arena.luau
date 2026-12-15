-- Generates the Battle Arena (wiki/entities/battle-arena-map.md, wiki/concepts/battle-arena.md) from the owner's concept art
-- (raw/2026-12-12-battle-arena-concept.webp): a large round arena at x -3000, far west of the lobby. A holographic ring
-- wall 130 studs from its centre divides the combat zone inside it, where players fight each other, from the safe zone
-- round it, where nobody can be hurt or cast. A square stone tournament stage stands in the middle, with steps on all
-- four sides and a spire at each corner; two watchtowers with winding stairs, two raised terraces, four L walls and four
-- rune obelisks give cover and high ground across the ring (since 2026-12-13). The safe zone has six spawn pads that
-- heal, the portal back to the lobby, market stalls and tents, two towers, spectator stands with a scoreboard, blocky
-- trees and a cliff wall round the edge.
--
-- The world is NOT stored as an asset; this script is the arena. Change it here, re-run it, and record the change in
-- the wiki. Like build_map.luau it uses pieces of the owner's bought map pack, copied into
-- ServerStorage.Spellsmith.StuddedPack ("1000+ Studded Map Pack" by @EmperorDrJack; its licence forbids sharing the
-- pieces, so they live only in the place: wiki/entities/studded-map-pack.md).
--
-- Run in Studio, Edit mode: through the Roblox Studio MCP `execute_luau` tool or pasted into the command bar.
-- Safe to re-run: it rebuilds only what it makes, Map.Arena and Map.Ground.Arena. build_map.luau leaves both alone.
--
-- The game reads its marks: Map.Arena's attributes ArenaCentre, RingRadius and ArenaRadius (CastZones.luau,
-- ArenaService.luau), the spawn pads in Map.Arena.Spawns, the portal's prompt in Map.Arena.ReturnPortal and the
-- scoreboard's text in Map.Arena.Scoreboard.
local ServerStorage = game:GetService("ServerStorage")

local PACK = ServerStorage.Spellsmith:FindFirstChild("StuddedPack")
assert(PACK, "build_arena: ServerStorage.Spellsmith.StuddedPack (the map pack pieces) is missing; it lives only in the place")
local STUDS = "Studs" -- the stud MaterialVariant build_map.luau makes (Kit.STUDS)

local CENTRE = Vector3.new(-3000, 0, 0)
local RING = 130 -- the holographic wall: inside it is the combat zone
local EDGE = 212 -- the playable edge: an invisible wall stands here, the cliffs just beyond
local STAGE = 84 -- the tournament stage's side
local STAGE_TOP = 5.4 -- its floor's height
local WALL_HEIGHT = 24
-- Textures drawn by tools/vfx/arena_textures.py and uploaded 2026-12-12, white on nothing and tinted here (the checks
-- see-through dark green): the rune strip, the streaks of light that flow up the ring wall, and the ground's checks.
local RUNE_BAND = "rbxassetid://79687611019646"
local FLOW = "rbxassetid://119001809109144"
local CHECKER = "rbxassetid://109564228413130"
-- Magic circles from MagicCircles.luau (tools/vfx/magic_circles.py), white on transparent.
local CIRCLES = {
	astral = { outer = "rbxassetid://97916477338005", inner = "rbxassetid://131979697181115" },
	frost = { outer = "rbxassetid://72811441904323", inner = "rbxassetid://138021376499004" },
	solar = { outer = "rbxassetid://120656868738154", inner = "rbxassetid://92554677935862" },
	grove = { outer = "rbxassetid://125257812603099", inner = "rbxassetid://137001634528471" }, -- the healing pads
}

local rng = Random.new(31) -- fixed seed: the same arena every run

local map = workspace:FindFirstChild("Map")
assert(map, "build_arena: workspace.Map is missing; run build_map.luau first")
for _, old in ipairs({ map:FindFirstChild("Arena"), map:FindFirstChild("Ground") and map.Ground:FindFirstChild("Arena") }) do
	if old then
		old:Destroy()
	end
end
local root = Instance.new("Folder")
root.Name = "Arena"
local floors = Instance.new("Folder") -- walkable surfaces: in Map.Ground, where spells look for the floor (SpellService)
floors.Name = "Arena"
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

-- A point of the arena: x and z from its centre, y from the ground.
local function at(x, y, z)
	return CENTRE + Vector3.new(x, y, z)
end
-- A point at angle a (degrees; 0 is east, 90 south) and distance r from the centre.
local function polar(a, r, y)
	local t = math.rad(a)
	return at(math.cos(t) * r, y or 0, math.sin(t) * r)
end
-- Standing at p and facing the centre.
local function facingCentre(p)
	local flat = Vector3.new(CENTRE.X, p.Y, CENTRE.Z)
	if (flat - p).Magnitude < 0.1 then
		return CFrame.new(p)
	end
	return CFrame.lookAt(p, flat)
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
	if props.Shape then -- first: a shape can reshape the size
		p.Shape = props.Shape
		props.Shape = nil
	end
	for k, v in pairs(props) do
		p[k] = v
	end
	if studs and p.Material == Enum.Material.SmoothPlastic then
		p.MaterialVariant = STUDS
	end
	p.Parent = group(groupName or "Decor")
	return p
end

local function luma(c)
	return 0.3 * c.R + 0.59 * c.G + 0.11 * c.B
end
local function shade(c, k)
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end

-- Recolours that fit a piece to the concept: a tree's leaves to purple, teal or gold; the ice castle to grey stone with
-- a purple roof; a crystal's colours to violet or cyan. Each keeps the piece's own light and dark.
local LEAVES = {
	purple = Color3.fromRGB(150, 92, 222),
	teal = Color3.fromRGB(46, 156, 160),
	gold = Color3.fromRGB(226, 172, 58),
}
local function isLeaf(c)
	return c.G > c.R and c.G > c.B * 0.9 -- green; bark is brown, birch bark white
end
local function isCrystal(c)
	local h, s = c:ToHSV()
	return s > 0.35 and (h > 0.5 and h < 0.95) -- blues, violets and pinks
end
local RECOLOR = {}
function RECOLOR.leaves(p, tone)
	if isLeaf(p.Color) then
		if tone then
			p.Color = shade(LEAVES[tone], 0.55 + luma(p.Color) * 0.9)
		end
		p.CanCollide = false -- like every canopy in the world: walk-through, and spells, aim and camera pass
		p.CanQuery = false
		p.CanTouch = false
	end
end
function RECOLOR.castle(p)
	local h, s = p.Color:ToHSV()
	if p.Material == Enum.Material.Neon then
		return
	elseif s > 0.45 and h > 0.55 and h < 0.7 then -- the dark blue roof
		p.Color = shade(Color3.fromRGB(108, 64, 168), 0.7 + luma(p.Color))
	else -- ice to stone
		local l = luma(p.Color)
		p.Color = Color3.new(0.42 + l * 0.42, 0.42 + l * 0.42, 0.46 + l * 0.42)
	end
end
function RECOLOR.crystal(p, tone)
	if isCrystal(p.Color) or p.Material == Enum.Material.Neon then
		local base = tone == "cyan" and Color3.fromRGB(84, 214, 255) or Color3.fromRGB(170, 96, 255)
		p.Color = shade(base, 0.6 + luma(p.Color) * 0.7)
	end
end

local function packAt(name, cf, opts, groupName)
	opts = opts or {}
	local template = PACK:FindFirstChild(name)
	assert(template, "build_arena: map pack piece missing: " .. name)
	local m = template:Clone()
	local pivot = m:GetPivot()
	m.PrimaryPart = nil
	m.WorldPivot = pivot
	if opts.scale then
		m:ScaleTo(opts.scale)
	end
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			if opts.recolor then
				RECOLOR[opts.recolor](p, opts.tone)
			elseif m:GetAttribute("Kind") == "Plant" and isLeaf(p.Color) then
				RECOLOR.leaves(p, nil)
			end
			if opts.noCollide then
				p.CanCollide = false
			end
		end
	end
	m:PivotTo(cf)
	m.Parent = group(groupName or "Decor")
	return m
end

-- A soft coloured light in a part, for the glowing crystals and pads.
local function glow(p, color, range, brightness)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness or 1.2
	light.Shadows = false
	light.Parent = p
	return light
end

-- A flat disc on the ground with a magic circle on it: two turning layers (the client turns them by their Spin
-- attribute, degrees a second: ArenaController).
local function circle(name, cf, diameter, design, color, groupName)
	local disc = part({ Name = name, Size = Vector3.new(diameter, 0.05, diameter), CFrame = cf, Transparency = 1, CanCollide = false,
		CanQuery = false, CanTouch = false, CastShadow = false, Studs = false }, groupName)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sigil"
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 0
	gui.Brightness = 2.2
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(512, 512)
	gui.Parent = disc
	for i, layer in ipairs({ "outer", "inner" }) do
		local image = Instance.new("ImageLabel")
		image.Name = layer == "outer" and "Outer" or "Inner"
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.Image = CIRCLES[design][layer]
		image.ImageColor3 = color
		image.ImageTransparency = i == 1 and 0.05 or 0.15
		image:SetAttribute("Spin", i == 1 and 8 or -14)
		image.Parent = gui
	end
	return disc
end

-- A sign board with words on both faces: `front` faces where the board looks, `back` the other way.
local function signText(board, face, text, size)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.LightInfluence = 0
	gui.Brightness = 1.6
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = board
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy)
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 222, 140)
	label.Text = text
	label.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0.14, 0)
	pad.PaddingBottom = UDim.new(0.14, 0)
	pad.PaddingLeft = UDim.new(0.06, 0)
	pad.PaddingRight = UDim.new(0.06, 0)
	pad.Parent = label
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(36, 18, 52)
	stroke.Thickness = 3
	stroke.Parent = label
	return label
end

---------------------------------------------------------------- ground

local LAWN = Color3.fromRGB(128, 168, 36) -- the training lawn's light checks (kit.py's tg_grass_light)
local STONE = Color3.fromRGB(196, 197, 206)
local STONE_DARK = Color3.fromRGB(150, 150, 164)
local GATES = { 45, 135, 225, 315 }
local GROUND_R = 256 -- a whole number of 16-stud tiles across, so a check corner is at the centre

-- A round island of checkered grass, as on the lobby's training lawn (the owner, 2026-12-12: "do a grass same chess
-- grid style like we have a training ground in lobby"): the stud ground in the lawn's light green under a texture of
-- see-through dark checks, 8 studs a check, so the studs still show through. Past the cliffs is the sky.
local ground = part({ Name = "Ground", Shape = Enum.PartType.Cylinder, Size = Vector3.new(4, GROUND_R * 2, GROUND_R * 2),
	CFrame = CFrame.new(at(0, -2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = LAWN }, "Floors")
local checks = Instance.new("Texture")
checks.Name = "Checks"
checks.Face = Enum.NormalId.Right -- the cylinder's end, turned up
checks.Texture = CHECKER
checks.StudsPerTileU = 16
checks.StudsPerTileV = 16
checks.Parent = ground

---------------------------------------------------------------- the tournament stage

-- A square stone stage on a plinth, as the owner asked ("that tournament arena"): 7 x 7 large tiles with dark joints,
-- steps in the middle of every side, a spire at each corner and a turning magic circle in the middle.
local half = STAGE / 2
part({ Name = "StageBase", Size = Vector3.new(STAGE, STAGE_TOP - 0.4, STAGE), CFrame = CFrame.new(at(0, (STAGE_TOP - 0.4) / 2, 0)),
	Color = Color3.fromRGB(122, 120, 132) }, "Floors")
local TILES = 7
local pitch = STAGE / TILES
for ix = 0, TILES - 1 do
	for iz = 0, TILES - 1 do
		local x, z = -half + pitch * (ix + 0.5), -half + pitch * (iz + 0.5)
		local tint = ((ix + iz) % 2 == 0) and STONE or Color3.fromRGB(188, 189, 199)
		part({ Name = "Tile", Size = Vector3.new(pitch - 0.45, 0.4, pitch - 0.45), CFrame = CFrame.new(at(x, STAGE_TOP - 0.2, z)),
			Color = tint, Studs = false }, "Floors")
	end
end
-- a raised lip of dark stone along the edge, broken where the steps meet it
for side = 0, 3 do
	local yaw = CFrame.Angles(0, math.rad(90 * side), 0)
	for _, seg in ipairs({ { -half, -12 }, { 12, half } }) do
		local a, b = seg[1], seg[2]
		local len = b - a
		part({ Name = "Lip", Size = Vector3.new(len, 0.5, 1.4), CFrame = CFrame.new(CENTRE) * yaw * CFrame.new((a + b) / 2, STAGE_TOP + 0.25, -half + 0.7),
			Color = STONE_DARK }, "Floors")
	end
end
-- the steps: five, 24 wide, from the ground to the floor
local STEPS = 5
for side = 0, 3 do
	local yaw = CFrame.Angles(0, math.rad(90 * side), 0)
	for i = 1, STEPS do
		local h = STAGE_TOP * i / STEPS
		local run = 2.4
		local out = half + (STEPS - i + 0.5) * run
		part({ Name = "Step", Size = Vector3.new(24, h, run), CFrame = CFrame.new(CENTRE) * yaw * CFrame.new(0, h / 2, -out),
			Color = i % 2 == 0 and STONE or Color3.fromRGB(184, 185, 196) }, "Floors")
	end
	-- low stone cheeks either side of the steps
	for _, sx in ipairs({ -13, 13 }) do
		part({ Name = "Cheek", Size = Vector3.new(2, STAGE_TOP + 0.8, STEPS * 2.4), CFrame = CFrame.new(CENTRE) * yaw * CFrame.new(sx, (STAGE_TOP + 0.8) / 2, -half - STEPS * 1.2),
			Color = STONE_DARK }, "Floors")
	end
end
-- the corner spires: a plinth, a shaft narrowing in three steps, and a pyramid point
local function spire(x, z)
	local base = at(x, STAGE_TOP, z)
	part({ Name = "SpirePlinth", Size = Vector3.new(8, 3.5, 8), CFrame = CFrame.new(base + Vector3.new(0, 1.75, 0)), Color = STONE_DARK }, "Stage")
	local y = 3.5
	for _, seg in ipairs({ { 5.6, 15 }, { 4.4, 12 }, { 3.3, 9 } }) do
		local w, h = seg[1], seg[2]
		part({ Name = "SpireShaft", Size = Vector3.new(w, h, w), CFrame = CFrame.new(base + Vector3.new(0, y + h / 2, 0)), Color = STONE }, "Stage")
		part({ Name = "SpireBand", Size = Vector3.new(w + 0.5, 0.6, w + 0.5), CFrame = CFrame.new(base + Vector3.new(0, y + h - 0.3, 0)), Color = STONE_DARK }, "Stage")
		y += h
	end
	-- the point: four corner wedges, their tall corners meeting at the top
	local w, h = 3.3, 9
	for q = 0, 3 do
		local yaw = CFrame.Angles(0, math.rad(90 * q), 0)
		part({ Class = "CornerWedgePart", Name = "SpirePoint", Size = Vector3.new(w / 2, h, w / 2),
			CFrame = CFrame.new(base + Vector3.new(0, y + h / 2, 0)) * yaw * CFrame.new(w / 4, 0, -w / 4) * CFrame.Angles(0, math.pi, 0), Color = STONE }, "Stage")
	end
end
for _, sx in ipairs({ -1, 1 }) do
	for _, sz in ipairs({ -1, 1 }) do
		spire(sx * (half - 4), sz * (half - 4))
	end
end
circle("StageCircle", CFrame.new(at(0, STAGE_TOP + 0.03, 0)), 46, "astral", Color3.fromRGB(206, 160, 255), "Stage")

---------------------------------------------------------------- the holographic ring wall

-- The ring wall round the combat zone (the owner, 2026-12-12: "make the magical wall more magical"): 96 panels of
-- glowing glass, gold to lilac, brightest at the foot; streaks of light streaming up them; two rings of runes circling
-- round them the opposite ways; sparkles rising from the glowing lip at their foot; a rune band on the ground inside
-- it; and a pillar of light over each crystal lamp. The client moves the streaks and the runes (ArenaController: every
-- Texture with a ScrollU or ScrollV attribute moves that many studs a second). Players walk through the wall; spells stop
-- on its glass (it is in Map and can be queried), so nothing cast inside reaches the safe zone.
local PANELS = 96
local PITCH = 2 * math.pi * RING / PANELS -- studs of wall per panel
local GOLD = Color3.fromRGB(255, 206, 120)
local LILAC = Color3.fromRGB(196, 140, 255)
local WHITE = Color3.new(1, 1, 1)
local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"
local function ks(...)
	local points = {}
	for i, v in ipairs({ ... }) do
		points[i] = NumberSequenceKeypoint.new(v[1], v[2])
	end
	return NumberSequence.new(points)
end
-- a texture on both faces of a see-through skin; along the ring the tiles carry on from panel to panel (the back face
-- runs the other way), and they scroll at `speed` studs a second along `axis`, the same way round seen from both sides
local function skinTexture(skin, image, tone, uTile, vTile, i, axis, speed, transparency)
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local tex = Instance.new("Texture")
		tex.Name = skin.Name
		tex.Face = face
		tex.Texture = image
		tex.Color3 = tone
		tex.Transparency = transparency
		tex.StudsPerTileU = uTile
		tex.StudsPerTileV = vTile
		local front = face == Enum.NormalId.Front
		tex.OffsetStudsU = (front and i * PITCH or -(i + 1) * PITCH) % uTile
		if axis == "U" then
			tex:SetAttribute("ScrollU", front and speed or -speed)
		else
			tex:SetAttribute("ScrollV", speed)
		end
		tex.Parent = skin
	end
end
for i = 0, PANELS - 1 do
	local a = (i + 0.5) * 360 / PANELS
	local width = PITCH + 0.2
	local k = (math.cos(math.rad(a - 90) * 2) + 1) / 2 -- gold at the north and south, lilac east and west
	local tone = GOLD:Lerp(LILAC, k)
	local bright = tone:Lerp(WHITE, 0.45)
	-- the glass: three bands, fading towards the top
	for band, t in ipairs({ 0.74, 0.83, 0.9 }) do
		local h = WALL_HEIGHT / 3
		part({ Name = "Holo", Size = Vector3.new(width, h, 0.3), CFrame = facingCentre(polar(a, RING, h * (band - 0.5))),
			Color = tone, Material = Enum.Material.Neon, Transparency = t, CanCollide = false, CanTouch = false,
			CastShadow = false, Studs = false }, "RingWall")
	end
	-- light streaming up (the flow texture keeps its shape: 256 x 512)
	local flow = part({ Name = "Flow", Size = Vector3.new(width, WALL_HEIGHT, 0.05), CFrame = facingCentre(polar(a, RING - 0.2, WALL_HEIGHT / 2)),
		Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Studs = false }, "RingWall")
	skinTexture(flow, FLOW, bright, 13, 26, i, "V", 6, 0.25)
	-- two rows of runes, the low one turning one way and the high one the other
	for _, row in ipairs({ { "RuneRowLow", 4.5, 2.5 }, { "RuneRowHigh", WALL_HEIGHT - 5, -2 } }) do
		local skin = part({ Name = row[1], Size = Vector3.new(width, 3, 0.05), CFrame = facingCentre(polar(a, RING - 0.35, row[2])),
			Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Studs = false }, "RingWall")
		skinTexture(skin, RUNE_BAND, bright, 24, 3, i, "U", row[3], 0.05)
	end
	part({ Name = "HoloEdge", Size = Vector3.new(width, 0.35, 0.4), CFrame = facingCentre(polar(a, RING, WALL_HEIGHT)),
		Color = bright, Material = Enum.Material.Neon, Transparency = 0.25, CanCollide = false, CanQuery = false, CanTouch = false,
		CastShadow = false, Studs = false }, "RingWall")
	-- the glowing lip on the ground under the wall, sparkles rising from every third piece
	local lip = part({ Name = "Lip", Size = Vector3.new(width, 0.5, 1.2), CFrame = facingCentre(polar(a, RING, 0.25)), Color = bright,
		Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, CastShadow = false, Studs = false }, "RingWall")
	if i % 3 == 0 then
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "Motes"
		pe.Texture = SPARKLES
		pe.Color = ColorSequence.new(bright, tone)
		pe.LightEmission = 1
		pe.LightInfluence = 0
		pe.Size = ks({ 0, 0.4 }, { 0.3, 0.8 }, { 1, 0 })
		pe.Transparency = ks({ 0, 0.1 }, { 0.75, 0.35 }, { 1, 1 })
		pe.Lifetime = NumberRange.new(2.5, 4)
		pe.Rate = 5
		pe.Speed = NumberRange.new(4, 7)
		pe.SpreadAngle = Vector2.new(6, 6)
		pe.EmissionDirection = Enum.NormalId.Top
		pe.Parent = lip
	end
	-- the rune band on the ground inside the wall, turning slowly
	local band = part({ Name = "RuneBand", Size = Vector3.new(width * (RING - 4) / RING, 0.18, 6), CFrame = facingCentre(polar(a, RING - 4, 0.1)),
		Color = Color3.fromRGB(46, 30, 78), Transparency = 0.25, CanCollide = false, CanQuery = false, CastShadow = false, Studs = false }, "RingWall")
	local tex = Instance.new("Texture")
	tex.Name = "Runes"
	tex.Face = Enum.NormalId.Top
	tex.Texture = RUNE_BAND
	tex.Color3 = bright
	tex.StudsPerTileU = 48
	tex.StudsPerTileV = 6
	tex.OffsetStudsU = (i * PITCH * (RING - 4) / RING) % 48
	tex:SetAttribute("ScrollU", 1.5)
	tex.Parent = band
end
-- crystal lamps round the wall, between the gates, each under a pillar of light; none in the south, where arriving
-- players look into the ring
for i = 0, 11 do
	local a = i * 30 -- the gates are at 45, 135, 225 and 315
	if a == 90 then
		continue
	end
	local m = packAt("Crystal Pillar Lamp", facingCentre(polar(a, RING + 2.5, 0)), { scale = 2.3 }, "RingWall")
	local box, size = m:GetBoundingBox()
	local bulb = part({ Name = "LampGlow", Size = Vector3.one * 0.2, CFrame = CFrame.new(box.Position + Vector3.new(0, size.Y / 2 - 1, 0)), Transparency = 1,
		CanCollide = false, CanQuery = false, Studs = false }, "RingWall")
	glow(bulb, Color3.fromRGB(196, 130, 255), 22, 1.4)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a1.Position = Vector3.new(0, 70, 0)
	a0.Parent, a1.Parent = bulb, bulb
	local beam = Instance.new("Beam")
	beam.Name = "LightPillar"
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Width0, beam.Width1 = 4, 1
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Color = ColorSequence.new(Color3.fromRGB(226, 196, 255), Color3.fromRGB(170, 110, 255))
	beam.Transparency = ks({ 0, 0.2 }, { 0.6, 0.75 }, { 1, 1 })
	beam.Texture = FLOW
	beam.TextureMode = Enum.TextureMode.Stretch
	beam.TextureSpeed = 0.5
	beam.Segments = 1
	beam.Parent = bulb
end
-- the four gates: two stone pillars and a board across them, "COMBAT ZONE" outside, "SAFE ZONE" inside
for _, a in ipairs(GATES) do
	local cf = facingCentre(polar(a, RING, 0)) -- looking in
	for _, sx in ipairs({ -10, 10 }) do
		part({ Name = "GatePillar", Size = Vector3.new(4, 20, 4), CFrame = cf * CFrame.new(sx, 10, 0), Color = STONE_DARK }, "Gates")
		part({ Name = "GateCap", Size = Vector3.new(5, 1.4, 5), CFrame = cf * CFrame.new(sx, 20.7, 0), Color = STONE }, "Gates")
		local orb = part({ Name = "GateCrystal", Size = Vector3.new(2.2, 3.2, 2.2), CFrame = cf * CFrame.new(sx, 23, 0) * CFrame.Angles(0, math.rad(45), 0),
			Color = Color3.fromRGB(110, 226, 255), Material = Enum.Material.Neon, Studs = false }, "Gates")
		glow(orb, Color3.fromRGB(110, 226, 255), 18, 1.2)
	end
	local board = part({ Name = "GateSign", Size = Vector3.new(20, 4.2, 0.8), CFrame = cf * CFrame.new(0, 16.5, 0),
		Color = Color3.fromRGB(26, 96, 104) }, "Gates")
	part({ Name = "GateSignTrim", Size = Vector3.new(21, 4.8, 0.6), CFrame = cf * CFrame.new(0, 16.5, 0), Color = Color3.fromRGB(214, 164, 70) }, "Gates")
	-- the board looks inwards: its front is read from inside the ring, its back from the safe zone
	signText(board, Enum.NormalId.Front, "SAFE ZONE", 1)
	signText(board, Enum.NormalId.Back, "COMBAT ZONE", 1)
end

---------------------------------------------------------------- the combat zone: cover

-- Since 2026-12-13 every piece in the ring is there to be used (the owner: "think of objects that would help to hide, to
-- climb up, maybe a tower with stairs circling around to reach a top"), built in stud stone like the stage, the same
-- all round: a watchtower east and west whose stairs wind round it to a crenellated top 24 up; a raised terrace north
-- and south with stairs at both ends and a parapet facing the stage; an L of walls with a window at each diagonal, the
-- corner towards the stage, with two stone blocks beside it; and four rune obelisks near the stage. Before, the ring
-- held a sparse set of the map pack's ruins, crystals and plateaus.
local TRIM = Color3.fromRGB(122, 96, 168) -- the lilac stone of trims and caps
local RUNE_GLOW = Color3.fromRGB(110, 220, 255)

-- A block in a piece's own frame (its -Z towards the centre), in the given group.
local function blockIn(frame, name, size, offset, color, groupName, extra)
	local props = { Name = name, Size = size, CFrame = frame * offset, Color = color }
	for k, v in pairs(extra or {}) do
		props[k] = v
	end
	return part(props, groupName)
end
local function runeStrip(frame, size, offset)
	local strip = blockIn(frame, "RuneStrip", size, offset, RUNE_GLOW, "Cover",
		{ Material = Enum.Material.Neon, CanCollide = false, CanQuery = false, CastShadow = false, Studs = false })
	return strip
end
-- A tilted rail from a to b (in the frame), its top `high` over the line.
local function rail(frame, a, b, high)
	local mid = (a + b) / 2 + Vector3.new(0, high / 2, 0)
	return blockIn(frame, "Rail", Vector3.new(0.6, high, (b - a).Magnitude + 0.6), CFrame.lookAt(mid, mid + (b - a)), TRIM, "Cover")
end

-- The watchtower: a square tower TOWER wide and TOWER_H tall, with four flights of stairs (twelve half-stud steps each)
-- winding round it, landings on pillars at three corners, a rail on the outside all the way up, and a crenellated top
-- reached from the last flight.
local TOWER, TOWER_H, FLIGHT_W = 12, 24, 4
local RAIL = 3.6 -- a rail's height: over a character's step (about its hip height, 2.3), so nobody walks over one
local function watchtower(a, r)
	local frame = facingCentre(polar(a, r, 0))
	local h = TOWER / 2
	blockIn(frame, "TowerCore", Vector3.new(TOWER, TOWER_H - 1, TOWER), CFrame.new(0, (TOWER_H - 1) / 2, 0), STONE, "Cover")
	blockIn(frame, "TowerTop", Vector3.new(TOWER + 1, 1, TOWER + 1), CFrame.new(0, TOWER_H - 0.5, 0), STONE_DARK, "Floors")
	for _, y in { 8, 16 } do
		blockIn(frame, "TowerBand", Vector3.new(TOWER + 0.5, 0.8, TOWER + 0.5), CFrame.new(0, y, 0), TRIM, "Cover")
	end
	for side = 0, 3 do -- a glowing rune strip round each face, under the top
		local yaw = CFrame.Angles(0, math.rad(90 * side), 0)
		runeStrip(frame * yaw, Vector3.new(TOWER - 3, 0.7, 0.2), CFrame.new(0, TOWER_H - 3, h + 0.35))
	end
	-- the flights: along +X (from z +h to -h), -Z, -X, +Z, each rising a quarter of the height
	local out = h + FLIGHT_W / 2
	local runs = {
		{ Vector3.new(out, 0, h), Vector3.new(out, 0, -h) },
		{ Vector3.new(h, 0, -out), Vector3.new(-h, 0, -out) },
		{ Vector3.new(-out, 0, -h), Vector3.new(-out, 0, h) },
		{ Vector3.new(-h, 0, out), Vector3.new(h, 0, out) },
	}
	local rise = TOWER_H / 4
	local steps = 12
	for f, run in ipairs(runs) do
		local y0 = (f - 1) * rise
		local dir = (run[2] - run[1]).Unit
		local across = Vector3.new(-dir.Z, 0, dir.X) -- the run's left; the tower is on the inner side
		local outward = if (run[1] + across).Magnitude > run[1].Magnitude then across else -across
		for i = 0, steps - 1 do
			local top = y0 + rise * (i + 1) / steps
			local foot = if f == 1 then 0 else top - 1.5
			local c = run[1] + dir * (i + 0.5) * (TOWER / steps)
			local size = Vector3.new(math.abs(dir.X) > 0.5 and TOWER / steps or FLIGHT_W, top - foot, math.abs(dir.Z) > 0.5 and TOWER / steps or FLIGHT_W)
			blockIn(frame, "Step", size, CFrame.new(c.X, (top + foot) / 2, c.Z), i % 2 == 0 and STONE or Color3.fromRGB(184, 185, 196), "Floors")
		end
		-- the rail along its outer edge
		local edge = outward * (FLIGHT_W / 2 - 0.3)
		rail(frame, run[1] + edge + Vector3.new(0, y0, 0), run[2] + edge + Vector3.new(0, y0 + rise, 0), RAIL)
		-- the landing at its end: a pillar from the ground (the last one is the top itself)
		if f < 4 then
			local corner = run[2] + dir * (FLIGHT_W / 2)
			local top = y0 + rise
			blockIn(frame, "Landing", Vector3.new(FLIGHT_W, top, FLIGHT_W), CFrame.new(corner.X, top / 2, corner.Z), STONE_DARK, "Floors")
			for _, wall in { dir, outward } do -- its two open sides get a low wall
				local w = corner + wall * (FLIGHT_W / 2 - 0.3)
				local long = Vector3.new(math.abs(wall.X) > 0.5 and 0.6 or FLIGHT_W, RAIL, math.abs(wall.Z) > 0.5 and 0.6 or FLIGHT_W)
				blockIn(frame, "LandingWall", long, CFrame.new(w.X, top + RAIL / 2, w.Z), TRIM, "Cover")
			end
		end
	end
	-- merlons round the top, but not where the last flight steps onto it (the +Z edge's east half)
	for side = 0, 3 do
		local yaw = CFrame.Angles(0, math.rad(90 * side), 0)
		for i = 0, 3 do
			local x = -h + 1.5 + i * 3
			if not (side == 0 and x > -1) then
				blockIn(frame, "Merlon", Vector3.new(2, 2.6, 1), yaw * CFrame.new(x, TOWER_H + 1.3, h + 0.2), STONE_DARK, "Cover")
			end
		end
	end
	-- a low wall across the end of the last flight, over the open corner where the first one starts
	blockIn(frame, "FlightEnd", Vector3.new(0.6, RAIL, FLIGHT_W), CFrame.new(h + 0.3, TOWER_H + RAIL / 2, out), TRIM, "Cover")
	-- a banner pole at the far corner
	local pole = Vector3.new(-h + 0.8, 0, -h + 0.8)
	blockIn(frame, "BannerPole", Vector3.new(0.6, 9, 0.6), CFrame.new(pole.X, TOWER_H + 4.5, pole.Z), Color3.fromRGB(96, 70, 48), "Cover")
	blockIn(frame, "Banner", Vector3.new(0.2, 3.4, 4.4), CFrame.new(pole.X, TOWER_H + 7, pole.Z + 2.4), a < 90 and Color3.fromRGB(196, 56, 56) or Color3.fromRGB(56, 96, 210),
		"Cover", { CanCollide = false })
end

-- The terrace: a block of stone TERRACE_L along the ring, TERRACE_D deep and `high` tall, its top walkable; stairs
-- down from both ends, a parapet of merlons along the stage side with gaps between, a low wall at its back.
local TERRACE_L, TERRACE_D = 32, 14
local function terrace(a, r, high)
	local frame = facingCentre(polar(a, r, 0))
	local hl, hd = TERRACE_L / 2, TERRACE_D / 2
	blockIn(frame, "TerraceBody", Vector3.new(TERRACE_L, high - 1, TERRACE_D), CFrame.new(0, (high - 1) / 2, 0), STONE_DARK, "Floors")
	blockIn(frame, "TerraceTop", Vector3.new(TERRACE_L + 0.6, 1, TERRACE_D + 0.6), CFrame.new(0, high - 0.5, 0), STONE, "Floors")
	runeStrip(frame, Vector3.new(TERRACE_L - 6, 0.7, 0.2), CFrame.new(0, high - 2.2, -hd - 0.35))
	for i = 0, 7 do -- the parapet: merlons 2.4 wide with 1.6 gaps
		blockIn(frame, "Merlon", Vector3.new(2.4, 3.2, 1.2), CFrame.new(-hl + 2 + i * 4, high + 1.6, -hd + 0.6), TRIM, "Cover")
	end
	blockIn(frame, "BackWall", Vector3.new(TERRACE_L, 3, 1), CFrame.new(0, high + 1.5, hd - 0.5), TRIM, "Cover")
	local steps = math.floor(high / 0.5 + 0.5)
	for _, side in { -1, 1 } do
		for i = 0, steps - 1 do
			local top = high - 0.5 * (i + 1) + 0.5
			local x = side * (hl + i + 0.5)
			blockIn(frame, "Step", Vector3.new(1, top, 8), CFrame.new(x, top / 2, 0), i % 2 == 0 and STONE or Color3.fromRGB(184, 185, 196), "Floors")
		end
		for _, z in { -4.3, 4.3 } do -- the stairs' rails
			rail(frame, Vector3.new(side * hl, high, z), Vector3.new(side * (hl + steps), 0.5, z), 3)
		end
	end
end

-- The L of walls: two arms ARM long and 9 tall, the corner towards the stage, a window in each arm, merlons on top, a
-- rune strip on the stage side; `turn` says which way its shelter opens. Two stone blocks stand in its shelter.
local ARM = 14
local function lwall(a, r, turn)
	local frame = facingCentre(polar(a, r, 0)) * CFrame.Angles(0, turn > 0 and 0 or math.pi / 2, 0)
	local function arm(offset)
		local f = frame * offset -- the arm runs along this frame's X, from 0 to ARM
		blockIn(f, "WallLow", Vector3.new(ARM, 4, 2), CFrame.new(ARM / 2, 2, 0), STONE, "Cover")
		blockIn(f, "WallHigh", Vector3.new(ARM, 2.5, 2), CFrame.new(ARM / 2, 7.75, 0), STONE, "Cover")
		blockIn(f, "WallPost", Vector3.new(4.5, 2.5, 2), CFrame.new(2.25, 5.25, 0), STONE, "Cover")
		blockIn(f, "WallPost", Vector3.new(ARM - 7.5, 2.5, 2), CFrame.new(7.5 + (ARM - 7.5) / 2, 5.25, 0), STONE, "Cover")
		for i = 0, 3 do
			blockIn(f, "Merlon", Vector3.new(2, 1.4, 2.3), CFrame.new(1.5 + i * 3.6, 9.7, 0), TRIM, "Cover")
		end
		runeStrip(f, Vector3.new(ARM - 2, 0.6, 0.2), CFrame.new(ARM / 2, 1.2, -1.15))
	end
	arm(CFrame.new(-1, 0, 0) * CFrame.Angles(0, math.pi, 0)) -- along the ring
	arm(CFrame.new(0, 0, 1) * CFrame.Angles(0, -math.pi / 2, 0)) -- outwards
	blockIn(frame, "WallCorner", Vector3.new(2, 9, 2), CFrame.new(0, 4.5, 0), STONE_DARK, "Cover")
	blockIn(frame, "Block", Vector3.new(4, 4, 4), CFrame.new(-6, 2, 7), STONE_DARK, "Cover")
	blockIn(frame, "Block", Vector3.new(3, 3, 3), CFrame.new(-9.5, 1.5, 9.5) * CFrame.Angles(0, math.rad(20), 0), TRIM, "Cover")
end

watchtower(0, 96)
watchtower(180, 96)
terrace(270, 98, 8)
terrace(90, 98, 6) -- lower in the south, where arriving players look into the ring
for i, a in ipairs({ 45, 135, 225, 315 }) do
	lwall(a, 84, i % 2 == 0 and 1 or -1)
end
-- rune obelisks near the stage: a square pillar with a glowing band and a crystal on top
for _, a in ipairs({ 22.5, 157.5, 202.5, 337.5 }) do
	local frame = facingCentre(polar(a, 72, 0))
	blockIn(frame, "ObeliskBase", Vector3.new(5, 1.6, 5), CFrame.new(0, 0.8, 0), STONE_DARK, "Cover")
	blockIn(frame, "Obelisk", Vector3.new(3.6, 13, 3.6), CFrame.new(0, 8.1, 0), STONE, "Cover")
	for side = 0, 3 do
		runeStrip(frame * CFrame.Angles(0, math.rad(90 * side), 0), Vector3.new(2.4, 0.6, 0.2), CFrame.new(0, 11.5, 1.9))
	end
	local gem = blockIn(frame, "ObeliskGem", Vector3.new(2, 2, 2), CFrame.new(0, 16, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), RUNE_GLOW,
		"Cover", { Material = Enum.Material.Neon, Transparency = 0.15, Studs = false })
	glow(gem, RUNE_GLOW, 16, 1.2)
end

---------------------------------------------------------------- the safe zone

-- Spawn pads: where a player arrives from the lobby and comes back after falling (ArenaService). Six, round the safe
-- zone, clear of the stands in the north. Since 2026-12-13 they heal (the owner: "those glowing circles on ground in
-- safe zone could be green and if player steps it starts healing player"): green, under the grove circle (leaves in a
-- heptagram), with soft green motes rising from them; ArenaService heals whoever stands on one (Config.Arena.heal).
local HEAL_GREEN = Color3.fromRGB(110, 240, 140)
local spawns = group("Spawns")
for i, a in ipairs({ 75, 105, 140, 180, 0, 40 }) do
	local p = polar(a, RING + 34, 0)
	part({ Name = "PadRim", Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.8, 15, 15),
		CFrame = CFrame.new(p + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = STONE_DARK }, "Floors")
	part({ Name = "PadTop", Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.85, 12.5, 12.5),
		CFrame = CFrame.new(p + Vector3.new(0, 0.43, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(34, 92, 58), Studs = false }, "Floors")
	part({ Name = "PadGlow", Class = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 14.2, 14.2),
		CFrame = CFrame.new(p + Vector3.new(0, 0.86, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = HEAL_GREEN, Material = Enum.Material.Neon,
		Transparency = 0.55, CanCollide = false, CanQuery = false, CastShadow = false, Studs = false }, "Decor")
	local pad = circle("Pad" .. i, facingCentre(p + Vector3.new(0, 0.9, 0)), 13, "grove", HEAL_GREEN, "Spawns")
	pad.Parent = spawns
	pad:SetAttribute("Spawn", true)
	pad:SetAttribute("Heal", true)
	glow(pad, HEAL_GREEN, 16, 1.3)
	local motes = Instance.new("ParticleEmitter")
	motes.Name = "HealMotes"
	motes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	motes.Color = ColorSequence.new(Color3.fromRGB(200, 255, 200), HEAL_GREEN)
	motes.LightEmission = 1
	motes.LightInfluence = 0
	motes.Rate = 6
	motes.Lifetime = NumberRange.new(1.6, 2.6)
	motes.Speed = NumberRange.new(1.5, 3)
	motes.EmissionDirection = Enum.NormalId.Top
	motes.Shape = Enum.ParticleEmitterShape.Box
	motes.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	motes.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0) })
	motes.Transparency = NumberSequence.new(0.2, 1)
	motes.Parent = pad
end

-- The portal back to the lobby, in the south: the pack's crystal portal arch on an orange circle, with a prompt.
do
	local p = polar(90, RING + 52, 0)
	local cf = facingCentre(p)
	local portal = Instance.new("Folder")
	portal.Name = "ReturnPortal"
	portal.Parent = root
	local arch = packAt("Crystal Zone Portal", cf, { scale = 1.5 }, "Decor")
	arch.Parent = portal
	circle("PortalCircle", cf * CFrame.new(0, 0.9, 0), 18, "solar", Color3.fromRGB(255, 170, 80), "Decor").Parent = portal
	local anchor = part({ Name = "PromptAnchor", Size = Vector3.new(6, 6, 2), CFrame = cf * CFrame.new(0, 4, 0), Transparency = 1,
		CanCollide = false, CanQuery = false, Studs = false }, "Decor")
	anchor.Parent = portal
	glow(anchor, Color3.fromRGB(255, 170, 90), 22, 1.6)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "Return"
	prompt.ActionText = "Return to the Lobby"
	prompt.ObjectText = "Lobby Portal"
	prompt.HoldDuration = 0.4
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = anchor
	local sign = part({ Name = "PortalSign", Size = Vector3.new(14, 3.4, 0.8), CFrame = cf * CFrame.new(0, 1.7, 9) * CFrame.Angles(0, math.rad(180), 0),
		Color = Color3.fromRGB(96, 52, 26) }, "Decor")
	sign.Parent = portal
	signText(sign, Enum.NormalId.Front, "TO THE LOBBY", 1)
	-- arriving players stand 26 studs in front of the arch, so the camera behind them is clear of its glowing gate
	root:SetAttribute("Arrival", CFrame.new(p + (CENTRE - p).Unit * 26 + Vector3.new(0, 3, 0), CENTRE + Vector3.new(0, 3, 0)))
end

-- The spectator stands in the north: six stone tiers with wooden benches, in straight runs round the arc.
do
	local runs = 9
	for i = 0, runs - 1 do
		local a = 270 + (i - (runs - 1) / 2) * 7.5
		local cf = facingCentre(polar(a, RING + 40, 0))
		for tier = 0, 5 do
			local y = 1.6 + tier * 2.4
			local back = tier * 3.4
			local width = 2 * math.pi * (RING + 40 + back) / 48 + 0.6
			part({ Name = "Tier", Size = Vector3.new(width, y, 3.4), CFrame = cf * CFrame.new(0, y / 2, back + 1.7), Color = tier % 2 == 0 and STONE_DARK or STONE }, "Stands")
			part({ Name = "Bench", Size = Vector3.new(width - 0.4, 0.6, 1.6), CFrame = cf * CFrame.new(0, y + 0.3, back + 2.2), Color = Color3.fromRGB(140, 92, 52) }, "Stands")
		end
	end
	-- the scoreboard above the stands, and a floodlight tower either side of it
	local cf = facingCentre(polar(270, RING + 74, 0))
	part({ Name = "BoardPost", Size = Vector3.new(3, 30, 3), CFrame = cf * CFrame.new(-16, 15, 0), Color = STONE_DARK }, "Stands")
	part({ Name = "BoardPost", Size = Vector3.new(3, 30, 3), CFrame = cf * CFrame.new(16, 15, 0), Color = STONE_DARK }, "Stands")
	part({ Name = "BoardFrame", Size = Vector3.new(46, 20, 1.2), CFrame = cf * CFrame.new(0, 38, 0), Color = Color3.fromRGB(214, 164, 70) }, "Stands")
	local board = part({ Name = "Board", Size = Vector3.new(44, 18, 1.4), CFrame = cf * CFrame.new(0, 38, 0), Color = Color3.fromRGB(18, 22, 40), Studs = false }, "Stands")
	board.Name = "Scoreboard"
	board.Parent = root
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Screen"
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.Brightness = 1.8
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 24
	gui.Parent = board
	local heavy = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy)
	local function line(name, text, y, h, color)
		local label = Instance.new("TextLabel")
		label.Name = name
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0.05, y)
		label.Size = UDim2.fromScale(0.9, h)
		label.FontFace = heavy
		label.TextScaled = true
		label.TextColor3 = color
		label.Text = text
		label.Parent = gui
		return label
	end
	line("Title", "WIZARDS BATTLE ARENA", 0.06, 0.22, Color3.fromRGB(255, 214, 120))
	line("Combatants", "ACTIVE COMBATANTS: 0", 0.34, 0.14, Color3.fromRGB(235, 235, 255))
	line("Match", "CURRENT MATCH: FREE-FOR-ALL", 0.52, 0.14, Color3.fromRGB(235, 235, 255))
	local track = Instance.new("Frame")
	track.Name = "Bar"
	track.Position = UDim2.fromScale(0.12, 0.71)
	track.Size = UDim2.fromScale(0.76, 0.06)
	track.BackgroundColor3 = Color3.fromRGB(40, 50, 80)
	track.BorderSizePixel = 0
	track.Parent = gui
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(0, 1)
	fill.BackgroundColor3 = Color3.fromRGB(90, 220, 170)
	fill.BorderSizePixel = 0
	fill.Parent = track
	line("Rule", "SAFE ZONE OUTSIDE RING", 0.82, 0.12, Color3.fromRGB(120, 230, 210))
	for _, sx in ipairs({ -1, 1 }) do
		local base = cf * CFrame.new(sx * 34, 0, 4)
		part({ Name = "LightPole", Size = Vector3.new(2, 44, 2), CFrame = base * CFrame.new(0, 22, 0), Color = STONE_DARK }, "Stands")
		part({ Name = "LightHead", Size = Vector3.new(10, 6, 1.6), CFrame = base * CFrame.new(0, 45, 0) * CFrame.Angles(math.rad(-20), 0, 0), Color = Color3.fromRGB(60, 60, 70) }, "Stands")
		for lx = -1, 1 do
			for ly = 0, 1 do
				local lamp = part({ Name = "Lamp", Size = Vector3.new(2.4, 2, 0.4), CFrame = base * CFrame.new(0, 45, 0) * CFrame.Angles(math.rad(-20), 0, 0) * CFrame.new(lx * 3, ly * 2.4 - 1.2, -0.9),
					Color = Color3.fromRGB(255, 250, 230), Material = Enum.Material.Neon, CanCollide = false, Studs = false }, "Stands")
				if lx == 0 and ly == 0 then
					local spot = Instance.new("SpotLight")
					spot.Face = Enum.NormalId.Front
					spot.Range = 60
					spot.Angle = 70
					spot.Brightness = 2
					spot.Color = Color3.fromRGB(255, 244, 220)
					spot.Parent = lamp
				end
			end
		end
	end
end

-- The towers: a grey stone castle tower in the north-west and the crooked witch's tower in the north-east.
packAt("Ice Castle Tower", facingCentre(polar(226, RING + 62, 0)), { scale = 1.7, recolor = "castle" }, "Decor")
packAt("Crooked Witch Tower", facingCentre(polar(312, RING + 62, 0)), { scale = 1.8 }, "Decor")

-- Stalls and tents round the walk, facing the ring.
for _, s in ipairs({
	{ "Potion Stand", 196, 30 }, { "Witch Brew Stand", 160, 30 }, { "Fortune Teller Tent", 122, 36 },
	{ "Market Stall", 22, 30 }, { "Bazaar Stall", 340, 32 }, { "Camp Tent", 58, 36 },
}) do
	packAt(s[1], facingCentre(polar(s[2], RING + s[3], 0)), { scale = 1.4 }, "Decor")
end

-- Lantern posts along the walk and torches by the stalls.
for i = 0, 15 do
	local a = i * 22.5 + 11.25
	packAt("Lantern Post", facingCentre(polar(a, RING + 20, 0)), { scale = 1.6 }, "Decor")
end
for _, a in ipairs({ 178, 6, 100, 80 }) do
	packAt("Tiki Torches", facingCentre(polar(a, RING + 22, 0)), { scale = 1.3 }, "Decor")
end

-- Banners on tall poles: red and gold in the east, blue and gold in the west, as in the concept.
local function banner(a, r, cloth)
	local p = polar(a, r, 0)
	local cf = facingCentre(p)
	part({ Name = "BannerPole", Size = Vector3.new(0.8, 22, 0.8), CFrame = cf * CFrame.new(0, 11, 0), Color = Color3.fromRGB(110, 76, 44) }, "Decor")
	part({ Name = "BannerTop", Class = "Part", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.6, CFrame = cf * CFrame.new(0, 22.6, 0),
		Color = Color3.fromRGB(230, 180, 70), Studs = false }, "Decor")
	part({ Name = "BannerCloth", Size = Vector3.new(5.5, 11, 0.3), CFrame = cf * CFrame.new(0, 15.5, -0.6), Color = cloth }, "Decor")
	part({ Name = "BannerTrim", Size = Vector3.new(5.5, 0.8, 0.35), CFrame = cf * CFrame.new(0, 10.4, -0.6), Color = Color3.fromRGB(230, 180, 70) }, "Decor")
	part({ Name = "BannerEmblem", Size = Vector3.new(2.4, 2.4, 0.4), CFrame = cf * CFrame.new(0, 16, -0.6) * CFrame.Angles(0, 0, math.rad(45)),
		Color = Color3.fromRGB(240, 196, 90) }, "Decor")
end
for _, a in ipairs({ 330, 350, 10, 32, 66 }) do
	banner(a, RING + 46, Color3.fromRGB(176, 36, 48))
end
for _, a in ipairs({ 150, 170, 210, 112 }) do
	banner(a, RING + 46, Color3.fromRGB(46, 70, 170))
end

-- Blocky trees round the outer edge: purple, teal and gold.
local tones = { "purple", "teal", "gold" }
for i = 0, 27 do
	local a = i * (360 / 28) + rng:NextNumber(-4, 4)
	if not (a > 234 and a < 306) then -- the stands and the towers
		local r = RING + rng:NextNumber(62, 76)
		local name = ({ "Oak Tree", "Birch Tree", "Oak Tree", "Autumn Maple" })[i % 4 + 1]
		packAt(name, CFrame.new(polar(a, r, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0),
			{ scale = rng:NextNumber(1.9, 2.4), recolor = "leaves", tone = tones[i % 3 + 1] }, "Trees")
	end
end

-- The cliffs: a wall of rock round the edge, the pack's cliff faces scaled up and turned to face in.
local CLIFFS = 28
for i = 0, CLIFFS - 1 do
	local a = i * 360 / CLIFFS
	packAt("Cliff Wall 16", facingCentre(polar(a, EDGE + 16, 0)) * CFrame.Angles(0, math.rad(180), 0), { scale = 3.4 }, "Cliffs")
	if i % 3 == 1 then -- taller crags here and there, behind
		packAt("Cliff Wall 16", facingCentre(polar(a + 6, EDGE + 30, 26)) * CFrame.Angles(0, math.rad(180), 0), { scale = 2.8 }, "Cliffs")
	end
end

-- An invisible wall at the playable edge, so nobody walks up the cliffs and out.
for i = 0, 47 do
	local a = (i + 0.5) * 360 / 48
	local width = 2 * math.pi * EDGE / 48 + 2
	part({ Name = "Bound", Size = Vector3.new(width, 80, 2), CFrame = facingCentre(polar(a, EDGE, 40)), Transparency = 1,
		CanQuery = false, CanTouch = false, CastShadow = false, Studs = false }, "Bounds")
end

-- Floating rune cubes over the arena: the client bobs and turns them (ArenaController, the Bob attribute).
for i = 1, 8 do
	local a = i * 45 + rng:NextNumber(-10, 10)
	local p = polar(a, rng:NextNumber(150, 200), rng:NextNumber(34, 52))
	local cube = part({ Name = "RuneCube", Size = Vector3.one * 4, CFrame = CFrame.new(p) * CFrame.Angles(rng:NextNumber(0, 1), rng:NextNumber(0, 6), rng:NextNumber(0, 1)),
		Color = i % 2 == 0 and Color3.fromRGB(150, 90, 230) or Color3.fromRGB(70, 200, 220), Material = Enum.Material.Neon, Transparency = 0.25,
		CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Studs = false }, "Sky")
	cube:SetAttribute("Bob", true)
	for _, face in ipairs(Enum.NormalId:GetEnumItems()) do
		local tex = Instance.new("Texture")
		tex.Face = face
		tex.Texture = RUNE_BAND
		tex.StudsPerTileU = 16
		tex.StudsPerTileV = 4
		tex.Color3 = Color3.new(1, 1, 1)
		tex.Parent = cube
	end
end

---------------------------------------------------------------- marks for the game

-- faces that would flicker (two in one plane, overlapping) are parted, as in the missions (MapBuilder.unflicker)
local unflickered = require(ServerStorage.Spellsmith.MapBuilder:Clone()).unflicker({ root, floors })

root:SetAttribute("ArenaCentre", CENTRE)
root:SetAttribute("RingRadius", RING)
root:SetAttribute("ArenaRadius", EDGE + 10)
root:SetAttribute("StageTop", STAGE_TOP)
floors.Parent = map:WaitForChild("Ground")
root.Parent = map

local count = 0
for _, d in ipairs(root:GetDescendants()) do
	if d:IsA("BasePart") then
		count += 1
	end
end
for _, d in ipairs(floors:GetDescendants()) do
	if d:IsA("BasePart") then
		count += 1
	end
end
return string.format("ok: arena built, %d parts; %d flickering faces drawn back", count, unflickered)
