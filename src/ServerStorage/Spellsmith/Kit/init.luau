-- Builds stud-style kit assets as Roblox Parts. The asset data (KitData) is generated from
-- assets/kit/kit.py in Blender; see wiki/concepts/asset-kit.md. Used by studio/build_map.luau.
local data = require(script.KitData)

local Kit = {}
Kit.assets = table.clone(data.assets)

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

local SHAPES = { B = Enum.PartType.Block, C = Enum.PartType.Cylinder, S = Enum.PartType.Ball }

-- Returns a new, unparented Model of `name` placed at `cframe` (the ground point under the asset).
-- opts.scale: uniform size multiplier (studs stay one per stud).
-- opts.colors: recolour by palette name, e.g. { crystal = "ice" } or { leaf = Color3.new(1, 0, 0) }.
function Kit.build(name, cframe, opts)
	local template = templates[name]
	if template then
		local model = template:Clone()
		model.Name = name
		if opts and opts.scale then
			model:ScaleTo(opts.scale)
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
		-- Roblox draws studs only on Plastic, so every non-glowing part is Plastic
		p.Material = d.g and Enum.Material.Neon or Enum.Material.Plastic
		p.TopSurface = d.st and Enum.SurfaceType.Studs or Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Transparency = d.a or 0
		p.CanCollide = not d.nc
		p.CanQuery = not d.nq
		p.CanTouch = false
		p.CastShadow = not d.g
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
		p.Parent = model
	end
	model.WorldPivot = cframe
	return model
end

return Kit
