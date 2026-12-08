-- Builds world assets for studio/build_map.luau. Two sources (see wiki/concepts/asset-kit.md):
--  * Lantern Court: the chunky, bevelled library in ServerStorage.Spellsmith.LanternCourt (lives only in the
--    place). Kit.build clones its parts by KitId; Kit.tree composes forest trees from its tree parts.
--  * The original box kit: KitData, generated from assets/kit/kit.py in Blender.
local data = require(script.KitData)

local Kit = {}
Kit.assets = table.clone(data.assets)
-- The stud look (2026-12-07, wiki/concepts/art-style.md): solid parts get the "Studs" MaterialVariant, which draws
-- one stud per stud of surface on every face. studio/build_map.luau creates it in MaterialService. Lantern Court
-- pieces get it on every part except NO_STUDS; box assets on the parts kit.py marks st. Set false for smooth surfaces.
Kit.studs = true
Kit.STUDS = "Studs"
-- banners and flags stay smooth cloth (owner, 2026-12-08)
local NO_STUDS = { lc_bloom_fallen_petals = true, lc_grass_meadow_tuft = true, lc_ivy_coping_spill = true, lc_banner_north_star = true }
local function studify(parts)
	for _, p in parts do
		if p:IsA("BasePart") and p.Material ~= Enum.Material.Neon then
			p.Material = Enum.Material.SmoothPlastic
			p.MaterialVariant = Kit.STUDS
		end
	end
end

-- The map builder requires an unparented clone of this module in Studio.
-- Resolve the native templates from their stable service path.
local library = game:GetService("ServerStorage"):WaitForChild("Spellsmith"):FindFirstChild("LanternCourt")
local templates = {}
if library then
	local function register(model)
		local id = model:GetAttribute("KitId")
		if id then
			templates[id] = model
			local size = model:GetExtentsSize()
			Kit.assets[id] = { category = model:GetAttribute("Family"), size = {size.X, size.Y, size.Z} }
		end
	end
	for _, family in library.Parts:GetChildren() do
		for _, model in family:GetChildren() do
			register(model)
		end
	end
	for _, model in library.Assemblies:GetChildren() do
		register(model)
	end
end

local palette = {}
for name, rgb in pairs(data.palette) do
	palette[name] = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end
Kit.palette = palette

-- Wedge: the slope rises towards +Z. CornerWedge: the apex is over the +X -Z corner (both measured in Studio).
local SHAPES = {
	B = Enum.PartType.Block,
	C = Enum.PartType.Cylinder,
	S = Enum.PartType.Ball,
	W = Enum.PartType.Wedge,
	K = Enum.PartType.CornerWedge,
}

-- Text on a part's front (-Z) face, e.g. the mission gate's sign. t = { v = text, c = colour, s = outline colour,
-- w, h = the label's share of the face }.
local function addText(part, t, value)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Text"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(t.w or 0.9, t.h or 0.8)
	label.BackgroundTransparency = 1
	label.Text = value
	label.TextScaled = true
	label.FontFace = Font.fromName("Merriweather", Enum.FontWeight.Bold)
	label.TextColor3 = palette[t.c] or Color3.new(1, 1, 1)
	if t.s then
		local stroke = Instance.new("UIStroke")
		stroke.Color = palette[t.s]
		stroke.Thickness = math.max(1, part.Size.Y * (t.h or 0.8) * gui.PixelsPerStud * 0.05)
		stroke.Parent = label
	end
	label.Parent = gui
	gui.Parent = part
end

-- Flat-colours every part (Lantern Court parts carry their colours baked in; UsePartColor overrides them).
local function tint(parts, color)
	for _, p in parts do
		if p:IsA("UnionOperation") then
			p.UsePartColor = true
		end
		p.Color = color
	end
end

-- Returns a new, unparented Model of `name` placed at `cframe` (the ground point under the asset).
-- opts.scale: uniform size multiplier.
-- opts.colors (box kit): recolour by palette name, e.g. { crystal = "ice" } or { leaf = Color3.new(1, 0, 0) }.
-- opts.tint (Lantern Court): one flat colour for the whole asset, e.g. snow on a meadow tile.
-- opts.text (box kit): replaces the text of every part that carries one, e.g. "Mission 2" on a mission gate.
function Kit.build(name, cframe, opts)
	local template = templates[name]
	if template then
		local model = template:Clone()
		model.Name = name
		if opts and opts.scale then
			model:ScaleTo(opts.scale)
		end
		if opts and opts.tint then
			local parts = {}
			for _, p in model:GetDescendants() do
				if p:IsA("BasePart") then
					table.insert(parts, p)
				end
			end
			tint(parts, opts.tint)
		end
		if Kit.studs and not NO_STUDS[name] then
			studify(model:GetDescendants())
		end
		model:PivotTo(cframe)
		return model
	end

	local asset = data.assets[name]
	if not asset then
		error("unknown kit asset: " .. tostring(name), 2)
	end
	opts = opts or {}
	local scale = opts.scale or 1
	local recolor = opts.colors

	local model = Instance.new("Model")
	model.Name = name
	for _, d in ipairs(asset.parts) do
		local p = Instance.new("Part")
		p.Anchored = true
		p.Shape = SHAPES[d.sh or "B"]
		p.Size = Vector3.new(d.s[1], d.s[2], d.s[3]) * scale
		local x, y, z = d.p[1] * scale, d.p[2] * scale, d.p[3] * scale
		local r = d.r
		p.CFrame = cframe * (r and CFrame.new(x, y, z, r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9]) or CFrame.new(x, y, z))
		local color = recolor and recolor[d.c] or d.c
		p.Color = typeof(color) == "Color3" and color or palette[color]
		p.Material = d.g and Enum.Material.Neon or d.m and Enum.Material[d.m] or Enum.Material.SmoothPlastic
		if Kit.studs and d.st and not d.g then
			p.MaterialVariant = Kit.STUDS
		end
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Transparency = d.a or 0
		p.CanCollide = not d.nc
		p.CanQuery = not d.nq
		p.CanTouch = false
		p.CastShadow = not (d.g or d.m) -- glowing and glass parts cast no shadow
		if d.n then
			p.Name = d.n
		end
		if d.l then
			local light = Instance.new("PointLight")
			light.Range = d.l[1] * scale
			light.Brightness = d.l[2]
			light.Color = p.Color
			light.Parent = p
		end
		if d.t then
			addText(p, d.t, opts.text or d.t.v)
		end
		p.Parent = model
	end
	model.WorldPivot = cframe
	return model
end

---------------------------------------------------------------- trees
-- Forest trees composed from Lantern Court tree parts. The library's own assembled trees (lc_round_oak and
-- the rest) are broken in the place: every piece sits at the origin. The sockets used here come from the
-- parts' SnapGuide attributes.
local TRUNK_EXTENSIONS = { oak = 2, tall_oak = 3, blossom = 1, spruce = 4, young = 0 }
local TRUNK_TOP = 9.44 -- lc_trunk_rooted_base: the next piece sits here
local EXTENSION = 4.8 -- lc_trunk_extension: height added
local FORK_CENTRE = Vector3.new(0, 5.12, 0)
local FORK_SOCKETS = { -- leaf sockets of the two forks
	lc_branch_fork = { Vector3.new(5.20, 5.44, 0.096), Vector3.new(-4.48, 5.04, -0.096) },
	lc_branch_broad_fork = { Vector3.new(7.04, 5.44, 0.096), Vector3.new(-6, 5.04, -0.096) },
}
local ARM_SOCKET = Vector3.new(6.8, 6, 0.096) -- lc_branch_long_arm: outer leaf socket
local QUARTER = math.pi / 2

-- Returns a new, unparented tree Model standing at `cframe` (the ground point under the trunk).
-- kind: "oak", "tall_oak" (a longer trunk and a second low bough), "blossom", "spruce" or "young".
-- opts.scale: uniform size (1 = the parts' own size; an oak is then about 40 studs tall).
-- opts.seed: picks the turns of the leaf masses, so the same seed gives the same tree.
-- opts.leafColor: one flat colour for every leaf mass, e.g. frost.
-- Trunks and branches stay solid; leaf masses never collide and are ignored by raycasts.
function Kit.tree(kind, cframe, opts)
	opts = opts or {}
	local extensions = TRUNK_EXTENSIONS[kind]
	if not extensions then
		error("unknown tree kind: " .. tostring(kind), 2)
	end
	local rng = Random.new(opts.seed or 1)
	local model = Instance.new("Model")
	model.Name = "tree_" .. kind
	local leaves = {}

	local function piece(id, cf, s)
		local template = templates[id]
		if not template then
			error("Lantern Court part missing from the place: " .. id, 3)
		end
		local m = template:Clone()
		if s and s ~= 1 then
			m:ScaleTo(s)
		end
		m:PivotTo(cf)
		if Kit.studs then
			studify(m:GetDescendants())
		end
		local parts = {}
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Parent = model
				table.insert(parts, p)
			end
		end
		m:Destroy()
		return parts
	end
	local function lobe(id, position, s)
		-- quarter-turns keep the canopy grain aligned
		for _, p in piece(id, CFrame.new(position) * CFrame.Angles(0, rng:NextInteger(0, 3) * QUARTER, 0), s) do
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			table.insert(leaves, p)
		end
	end

	local turn = CFrame.Angles(0, rng:NextInteger(0, 3) * QUARTER, 0)
	piece("lc_trunk_rooted_base", turn, 1)
	local top = TRUNK_TOP
	for _ = 1, extensions do
		piece("lc_trunk_extension", CFrame.new(0, top, 0) * turn, 1)
		top += EXTENSION
	end

	if kind == "spruce" then
		-- stacked skirts, widest at the bottom, starting high enough to walk (and keep the camera) under
		local y, s = 9, 2.1
		while s > 0.55 do
			lobe("lc_leaf_skirt", Vector3.new(0, y, 0), s)
			y += 3.0 * s * 0.75 + 0.6
			s -= 0.24
		end
		lobe("lc_leaf_bud", Vector3.new(0, y, 0), 0.7)
	else
		local fork = kind == "young" and "lc_branch_fork" or "lc_branch_broad_fork"
		local forkCf = CFrame.new(0, top, 0) * turn
		piece(fork, forkCf, 1)
		local c = forkCf:PointToWorldSpace(FORK_CENTRE)
		local a = forkCf:PointToWorldSpace(FORK_SOCKETS[fork][1])
		local b = forkCf:PointToWorldSpace(FORK_SOCKETS[fork][2])
		if kind == "young" then
			lobe("lc_leaf_crown", c, 1.15)
			lobe("lc_leaf_offset", a, 0.95)
			lobe("lc_leaf_offset", b, 0.95)
			lobe("lc_leaf_bud", c + Vector3.new(0, 5.5, 0), 0.9)
		else
			local main = kind == "blossom" and "lc_bloom_crown" or "lc_leaf_oak_lobe"
			local bough = kind == "blossom" and "lc_bloom_bough" or "lc_leaf_bough"
			local k = kind == "blossom" and 1.35 or 1 -- bloom crowns are smaller than oak lobes
			lobe(main, c, 1.45 * k)
			lobe(main, a, 1.15 * k)
			lobe(main, b, 1.1 * k)
			lobe(main, c + Vector3.new(0, 7.5 * k, 0), 1.0 * k)
			for i = 1, 4 do -- a ring of smaller lobes round the crown
				local angle = i * QUARTER + math.pi / 4 + rng:NextNumber(-0.25, 0.25)
				local r = rng:NextNumber(5.4, 6.6) * k
				lobe(main, c + Vector3.new(math.cos(angle) * r, rng:NextNumber(2.4, 3.6) * k, math.sin(angle) * r), 0.85 * k)
			end
			-- low boughs on long arms: one for an oak, two (on opposite sides) for a tall oak
			local arms = kind == "tall_oak" and { { 4.5, QUARTER }, { 9.5, -QUARTER } } or { { 4.5, QUARTER } }
			for _, arm in arms do
				local armCf = turn * CFrame.Angles(0, arm[2], 0) * CFrame.new(1.2, top - arm[1], 0)
				piece("lc_branch_long_arm", armCf, 1)
				lobe(bough, armCf:PointToWorldSpace(ARM_SOCKET), 1.1)
			end
		end
	end

	if opts.leafColor then
		tint(leaves, opts.leafColor)
	end
	model.WorldPivot = CFrame.new()
	if opts.scale and opts.scale ~= 1 then
		model:ScaleTo(opts.scale)
	end
	model:PivotTo(cframe)
	return model
end

return Kit
