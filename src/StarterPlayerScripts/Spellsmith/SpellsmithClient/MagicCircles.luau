-- The ten magic circles (wiki/entities/magic-circles.md): ground sigils any effect can lay down at any size and in any
-- colour. Each design is two white layers drawn by tools/vfx/magic_circles.py, the outer rings with their rune band and
-- the inner sigil, on one disc lying on the ground; the layers turn against each other. Small sparkles and rune motes
-- rise from the rim. Used by the aim circle (AimIndicator.luau); client-side only, nothing here touches gameplay.
--
--   local rig = MagicCircles.new("astral")          -- or MagicCircles.forElement("Arcane")
--   rig:place(position, diameter)                    -- every frame while it shows (it keeps its own spin)
--   rig:paint(mainColor, accentColor, transparency)
--   rig:step(dt); rig:show(parent or nil); rig:destroy()
--   MagicCircles.flash(design, position, diameter, color)   -- a one-shot burst, e.g. on a cast
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ContentProvider = game:GetService("ContentProvider")

local MagicCircles = {}

-- Uploaded 2026-12-11 from tools/vfx/magic_circles.py (white on transparent, 1024 px).
MagicCircles.DESIGNS = {
	solar = { outer = "rbxassetid://120656868738154", inner = "rbxassetid://92554677935862" }, -- a sun in a hexagram
	frost = { outer = "rbxassetid://72811441904323", inner = "rbxassetid://138021376499004" }, -- a snowflake in hexagons
	storm = { outer = "rbxassetid://115256117237787", inner = "rbxassetid://102563432309598" }, -- a compass of bolts
	terra = { outer = "rbxassetid://107199973520532", inner = "rbxassetid://101826863380635" }, -- squares and stones
	gale = { outer = "rbxassetid://124119546188343", inner = "rbxassetid://103250360732787" }, -- a triskele of spirals
	tide = { outer = "rbxassetid://76448513488869", inner = "rbxassetid://105590956677834" }, -- waves and a crescent
	grove = { outer = "rbxassetid://125257812603099", inner = "rbxassetid://137001634528471" }, -- a heptagram with leaves
	dawn = { outer = "rbxassetid://134082941809357", inner = "rbxassetid://138879873133828" }, -- a clock gear, a radiant star
	umbra = { outer = "rbxassetid://104487321139602", inner = "rbxassetid://98351542911532" }, -- an eye in a broken ring
	astral = { outer = "rbxassetid://97916477338005", inner = "rbxassetid://131979697181115" }, -- an enneagram under runes
}
MagicCircles.FOR_ELEMENT = {
	Fire = "solar", Frost = "frost", Lightning = "storm", Earth = "terra", Wind = "gale",
	Water = "tide", Nature = "grove", Light = "dawn", Shadow = "umbra", Arcane = "astral",
}
local RUNES = "rbxassetid://128155342995176" -- a 2 x 2 sheet of single runes in rings
local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"

local OUTER_SPIN = 14 -- degrees a second, clockwise seen from above
local INNER_SPIN = -24 -- the sigil turns the other way, a little faster
local RIM = 0.84 -- motes rise from the outer 16% of the radius (the rune band)

local function disc(name)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(2, 0.04, 2)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sigil"
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 0
	gui.Brightness = 2.4 -- self-lit (LightInfluence 0), bright enough to read on sunlit grass
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(512, 512)
	gui.Parent = p
	local layers = {}
	for i, name in ipairs({ "Outer", "Inner" }) do
		local img = Instance.new("ImageLabel")
		img.Name = name
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.ZIndex = i
		img.Parent = gui
		layers[name] = img
	end
	return p, layers
end

local function emitter(p, props)
	local pe = Instance.new("ParticleEmitter")
	pe.Shape = Enum.ParticleEmitterShape.Disc
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.ShapePartial = RIM -- a disc's inner radius, as a share of its radius: only the rim emits
	pe.EmissionDirection = Enum.NormalId.Top
	pe.LightInfluence = 0
	pe.LightEmission = 1
	for k, v in props do
		pe[k] = v
	end
	pe.Parent = p
	return pe
end

local function motes(p)
	local sparkle = emitter(p, {
		Name = "Sparkles", Texture = SPARKLES, Rate = 0, Speed = NumberRange.new(1.2, 2.8), Drag = 1.2,
		Acceleration = Vector3.new(0, 0.8, 0), Lifetime = NumberRange.new(0.8, 1.4),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.7, 0.3), NumberSequenceKeypoint.new(1, 1) }),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120),
	})
	local rune = emitter(p, {
		Name = "Runes", Texture = RUNES, Rate = 0, Speed = NumberRange.new(0.8, 1.6), Drag = 0.8,
		Acceleration = Vector3.new(0, 0.5, 0), Lifetime = NumberRange.new(1.1, 1.7),
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random,
		FlipbookFramerate = NumberRange.new(2, 4), FlipbookStartRandom = true,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.55), NumberSequenceKeypoint.new(1, 0.35) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.25), NumberSequenceKeypoint.new(1, 1) }),
		Orientation = Enum.ParticleOrientation.FacingCamera,
	})
	return sparkle, rune
end

local Rig = {}
Rig.__index = Rig

function MagicCircles.forElement(elementId)
	return MagicCircles.FOR_ELEMENT[elementId] or "astral"
end

function MagicCircles.new(design)
	local p, layers = disc("MagicCircle")
	local self = setmetatable({ part = p, layers = layers, angle = 0, diameter = 2, rate = 1 }, Rig)
	self.sparkles, self.runes = motes(p)
	self:design(design)
	return self
end

function Rig:design(name)
	local d = MagicCircles.DESIGNS[name] or MagicCircles.DESIGNS.astral
	if self.layers.Outer.Image ~= d.outer then
		self.layers.Outer.Image = d.outer
		self.layers.Inner.Image = d.inner
	end
end

-- Lays the circle flat at position, `diameter` studs across. Its motes scale with its rim: about 0.5 sparkles and
-- 0.13 runes a second per stud across, fewer while it is faint.
function Rig:place(position, diameter)
	self.part.CFrame = CFrame.new(position)
	if diameter ~= self.diameter then
		self.diameter = diameter
		self.part.Size = Vector3.new(diameter, 0.04, diameter)
	end
	self.sparkles.Rate = diameter * 0.5 * self.rate
	self.runes.Rate = diameter * 0.13 * self.rate
end

-- main tints the rings and sigil, accent the motes; transparency 0 is full strength (the motes fade with it).
function Rig:paint(main, accent, transparency)
	self.layers.Outer.ImageColor3 = main
	self.layers.Inner.ImageColor3 = accent:Lerp(main, 0.35)
	self.layers.Outer.ImageTransparency = transparency
	self.layers.Inner.ImageTransparency = math.min(1, transparency + 0.08)
	local colors = ColorSequence.new(accent:Lerp(Color3.new(1, 1, 1), 0.45), main)
	self.sparkles.Color = colors
	self.runes.Color = ColorSequence.new(main:Lerp(Color3.new(1, 1, 1), 0.25))
	self.rate = 1 - transparency
end

function Rig:step(dt)
	self.angle += dt
	self.layers.Outer.Rotation = (self.angle * OUTER_SPIN) % 360
	self.layers.Inner.Rotation = (self.angle * INNER_SPIN) % 360
end

function Rig:show(parent)
	self.part.Parent = parent
end

function Rig:destroy()
	self.part:Destroy()
end

-- A one-shot: the design flashes up at full strength, swells by a quarter and fades in 0.45 s, throwing a ring of
-- sparkles and a few runes up from its rim.
function MagicCircles.flash(design, position, diameter, color, parent)
	local d = MagicCircles.DESIGNS[design] or MagicCircles.DESIGNS.astral
	local p, layers = disc("MagicCircleFlash")
	p.Size = Vector3.new(diameter, 0.04, diameter)
	p.CFrame = CFrame.new(position)
	layers.Outer.Image, layers.Inner.Image = d.outer, d.inner
	layers.Outer.ImageColor3, layers.Inner.ImageColor3 = color, color:Lerp(Color3.new(1, 1, 1), 0.3)
	local sparkle, rune = motes(p)
	sparkle.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.5), color)
	sparkle.Speed = NumberRange.new(3, 6)
	rune.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.25))
	p.Parent = parent or workspace
	sparkle:Emit(math.clamp(math.floor(diameter * 1.2), 8, 40))
	rune:Emit(math.clamp(math.floor(diameter * 0.3), 3, 10))
	local info = TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(p, info, { Size = Vector3.new(diameter * 1.25, 0.04, diameter * 1.25) }):Play()
	for _, img in layers do
		TweenService:Create(img, info, { ImageTransparency = 1, Rotation = img.Name == "Outer" and 20 or -30 }):Play()
	end
	Debris:AddItem(p, 1.8) -- the motes outlive the flash
end

-- Loads every design's layers and the rune sheet in the background, so the first circle of each shows at once.
function MagicCircles.preload()
	task.spawn(function()
		local ids = { RUNES }
		for _, d in MagicCircles.DESIGNS do
			table.insert(ids, d.outer)
			table.insert(ids, d.inner)
		end
		pcall(ContentProvider.PreloadAsync, ContentProvider, ids)
	end)
end

return MagicCircles
