-- The big effects of the mythic spells (wiki/entities/mythic-effects.md, since 2026-12-14): sigils in the sky, pillars
-- of light, domes, walls of water and fire, eruptions of spires, a black hole. SpellEffectsController still draws every
-- spell's shape from its runes and the place's effect library; for a spell with a recipe in Spectacles.luau this module
-- adds its own show on top, at the moments the server's spell events mark (a cast, a bolt in flight, a beam firing, a
-- meteor's warning, a burst, a wave rolling, a storm turning).
--
-- A show is a timeline of pieces, each made of plain Roblox instances and moved here every frame:
--   image   a picture lying on the ground or standing (a SurfaceGui on a thin part)
--   sign    a picture facing the camera (a BillboardGui)
--   ball    a sphere: a dome when half sunk, a blast, a core
--   column  an upright cylinder
--   mesh    one of the pieces of ReplicatedStorage.SpellsmithMythic.Meshes (studio/build_mythic.luau): Spike, Lance,
--           Thorn, Spire, Star, Torus, Blade, Funnel; a plain block where the place has no such library
--   beam    a Roblox Beam between two points: a ray, a pillar, a wall's panel, a crack along the ground, a cone
--   hoop    four curved Beams joined into a circle: a band of wind round a tornado, a black hole's disc, a ring of fire
--   light   a PointLight
-- A piece grows, fades, turns, rises out of the ground and sinks back over its life; one with `hold` stays until its
-- show is stopped (a storm, a beam, a bolt in flight), then fades. A piece with `follow` rides its show's moving place.
-- Positions are in studs in the show's own frame: x to its right, y up, z ahead of it.
--
-- Nothing here collides, is hit by rays, or changes the game: the server has already decided every hit. Everything is
-- removed at the end of its life; Spectacle.count() is 0 again a few seconds after the last spell.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assets = require(script.Parent:WaitForChild("MythicAssets"))
local ImpactAssets = require(script.Parent:WaitForChild("ImpactAssets"))
local MagicCircles = require(script.Parent:WaitForChild("MagicCircles"))

local Spectacle = {}

local UP = Vector3.yAxis
local MAX_PIECES = 520 -- on this client at once: past it, pieces marked `extra` are left out
local MAX_DISTANCE = 420 -- studs from the camera: a show farther than this is not drawn at all

local ctx -- from SpellEffectsController: { folder, elementOf, stage(elementId, name, cframe, k), chips(pos, radius, count) }
local recipes -- Spectacles.luau, required on first use (it requires this module's kit through its argument)
local shows = {}
local pieces = 0

---------------------------------------------------------------- helpers

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function ease(kind, t)
	t = math.clamp(t, 0, 1)
	if kind == "linear" then
		return t
	elseif kind == "in" then
		return t * t * t
	elseif kind == "inout" then
		return t * t * (3 - 2 * t)
	elseif kind == "back" then -- overshoots a little, then settles
		local c = 1.70158
		local u = t - 1
		return 1 + (c + 1) * u * u * u + c * u * u
	end
	local u = 1 - t -- "out", the default: fast at first
	return 1 - u * u * u
end

-- A number, or { from, to }.
local function span(value, default)
	if type(value) == "table" then
		return value[1], value[2]
	end
	value = value or default
	return value, value
end

-- An image by its name: one of MythicAssets' or ImpactAssets', or "circle:<design>:outer|inner" for a magic circle's.
local function imageOf(name)
	if string.sub(name, 1, 7) == "circle:" then
		local design, layer = string.match(name, "^circle:(%a+):(%a+)$")
		local d = MagicCircles.DESIGNS[design or ""] or MagicCircles.DESIGNS.astral
		return d[layer or "outer"] or d.outer
	end
	return Assets[name] or ImpactAssets[name] or name
end

local MATERIALS = {
	neon = Enum.Material.Neon, force = Enum.Material.ForceField, glass = Enum.Material.Glass, ice = Enum.Material.Ice,
	rock = Enum.Material.Slate, plain = Enum.Material.SmoothPlastic, grass = Enum.Material.Grass,
}

local function ghost(part) -- never in the way of anything
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
	return part
end

local function newPart(name)
	local p = Instance.new("Part")
	p.Name = name
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = Vector3.one
	return ghost(p)
end

local meshFolder
local function template(name)
	if not meshFolder or not meshFolder.Parent then
		local lib = ReplicatedStorage:FindFirstChild("SpellsmithMythic")
		meshFolder = lib and lib:FindFirstChild("Meshes")
	end
	return meshFolder and meshFolder:FindFirstChild(name)
end

---------------------------------------------------------------- a show

local Show = {}
Show.__index = Show

-- The show's place now: where it was started, or where its moving host is.
function Show:base(age)
	if self.place then
		local ok, cf = pcall(self.place, age)
		if ok and typeof(cf) == "CFrame" then
			self.last = cf
		end
	end
	return self.last
end

-- Runs fn(show) `seconds` into the show.
function Show:after(seconds, fn)
	local at, q = seconds, self.queue
	local i = #q + 1
	while i > 1 and q[i - 1].t > at do
		i -= 1
	end
	table.insert(q, i, { t = at, fn = fn })
end

-- Runs fn(show, n) every `interval` seconds from `first` (default 0) until the show stops or `last` seconds in.
function Show:every(interval, fn, first, last)
	local n = 0
	local function tick(show)
		if show.stopped then
			return
		end
		n += 1
		fn(show, n)
		local nextAt = (first or 0) + n * interval
		if not last or nextAt <= last then
			show:after(nextAt, tick)
		end
	end
	self:after(first or 0, tick)
end

-- A point of the show's frame in the world (x right, y up, z ahead).
function Show:point(x, y, z)
	return self.last * Vector3.new(x, y, -z)
end

local function add(show, o, piece)
	if pieces >= MAX_PIECES and o.extra then
		piece.destroy(piece)
		return nil
	end
	pieces += 1
	piece.show = show
	piece.born = os.clock() + (o.delay or 0)
	piece.life = o.life or 0.6
	piece.hold = o.hold == true
	piece.grow = o.grow or 0.3 -- a held piece's way in
	piece.out = o.out or 0.35 -- and out, once its show stops
	piece.ease = o.ease
	piece.growBy = o.growBy -- the share of its life by which it has reached its full size (nil: all of it)
	-- alpha: its transparency. A number: from that to gone (a held piece stays at it); { from, to }: as given.
	if type(o.alpha) == "table" then
		piece.alpha0, piece.alpha1 = o.alpha[1], o.alpha[2]
	else
		piece.alpha0 = o.alpha or 0
		piece.alpha1 = if piece.hold then piece.alpha0 else 1
	end
	piece.fadeIn = o.fadeIn
	piece.fadeAt = o.fadeAt or 0 -- the share of its life before it starts to fade
	piece.follow = o.follow == true
	piece.root = show.last
	piece.pulse, piece.pulseRate = o.pulse, o.pulseRate or 9
	table.insert(show.items, piece)
	return piece
end

local function colorAt(piece, p)
	return if piece.color2 then piece.color:Lerp(piece.color2, p) else piece.color
end

-- Where a piece stands: its own offset in the show's frame, turned. With move = { from, to } it travels over its life.
local function offsetOf(o, k)
	local pos = o.pos or Vector3.zero
	if o.move then
		pos = o.move[1]:Lerp(o.move[2], k or 0)
	end
	return CFrame.new(pos.X, pos.Y, -pos.Z) * CFrame.Angles(0, math.rad(o.yaw or 0), 0) * CFrame.Angles(math.rad(o.tilt or 0), 0, math.rad(o.roll or 0))
end

-- A SurfaceGui with one picture on a face of a plate.
local function face(plate, normal, image, brightness)
	local gui = Instance.new("SurfaceGui")
	gui.Face = normal
	gui.LightInfluence = 0
	gui.Brightness = brightness
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(512, 512)
	gui.ResetOnSpawn = false
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.Image = image
	img.ImageTransparency = 1
	img.Parent = gui
	gui.Parent = plate
	return img
end

-- o: image, size (studs across, or { from, to }), pos, yaw, tilt (90 stands it up, facing back towards where the show
-- looks from; a standing picture is drawn on both sides), spin (degrees a second), rot, color, color2, alpha,
-- brightness, life | hold, follow, ease, move
function Show:image(o)
	local plate = newPart("SpectacleImage")
	plate.Transparency = 1
	local id, brightness = imageOf(o.image), o.brightness or 1.6
	local img = face(plate, Enum.NormalId.Top, id, brightness)
	local back = (o.tilt or 0) ~= 0 and face(plate, Enum.NormalId.Bottom, id, brightness) or nil
	plate.Parent = ctx.folder
	local s0, s1 = span(o.size, 10)
	local piece = { color = o.color or Color3.new(1, 1, 1), color2 = o.color2 }
	function piece.apply(self, age, p, k, alpha, base)
		local size = lerp(s0, s1, k)
		plate.Size = Vector3.new(size, 0.05, size)
		plate.CFrame = base * offsetOf(o, k)
		local color, rot = colorAt(self, p), (o.rot or 0) + (o.spin or 0) * age
		img.ImageTransparency, img.ImageColor3, img.Rotation = alpha, color, rot
		if back then
			back.ImageTransparency, back.ImageColor3, back.Rotation = alpha, color, -rot
		end
	end
	function piece.destroy()
		plate:Destroy()
	end
	return add(self, o, piece)
end

-- A picture facing the camera. o: as image's, without yaw and tilt.
function Show:sign(o)
	local anchor = newPart("SpectacleSign")
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	local gui = Instance.new("BillboardGui")
	gui.LightInfluence = 0
	gui.Brightness = o.brightness or 2
	gui.Size = UDim2.fromScale(1, 1)
	gui.ClipsDescendants = false
	gui.ResetOnSpawn = false
	gui.MaxDistance = MAX_DISTANCE + 200
	gui.Adornee = anchor
	local img = Instance.new("ImageLabel")
	img.BackgroundTransparency = 1
	img.AnchorPoint = Vector2.new(0.5, 0.5)
	img.Position = UDim2.fromScale(0.5, 0.5)
	img.Size = UDim2.fromScale(1, 1)
	img.Image = imageOf(o.image)
	img.ImageTransparency = 1
	img.Parent = gui
	gui.Parent = anchor
	anchor.Parent = ctx.folder
	local s0, s1 = span(o.size, 10)
	local piece = { color = o.color or Color3.new(1, 1, 1), color2 = o.color2 }
	function piece.apply(self, age, p, k, alpha, base)
		local size = lerp(s0, s1, k)
		if self.pulse then
			size *= 1 + self.pulse * math.sin(age * self.pulseRate)
		end
		gui.Size = UDim2.fromScale(size, size)
		anchor.CFrame = base * offsetOf(o, k)
		img.ImageTransparency = alpha
		img.ImageColor3 = colorAt(self, p)
		img.Rotation = (o.rot or 0) + (o.spin or 0) * age
	end
	function piece.destroy()
		anchor:Destroy()
	end
	return add(self, o, piece)
end

-- o: size (studs across, or { from, to }), pos (its middle), material ("neon", "force", "glass", "plain"), color, alpha
function Show:ball(o)
	local ball = newPart("SpectacleBall")
	ball.Shape = Enum.PartType.Ball
	ball.Material = MATERIALS[o.material or "neon"] or Enum.Material.Neon
	ball.Transparency = 1
	ball.Parent = ctx.folder
	local s0, s1 = span(o.size, 10)
	local piece = { color = o.color or Color3.new(1, 1, 1), color2 = o.color2 }
	function piece.apply(self, age, p, k, alpha, base)
		local size = lerp(s0, s1, k)
		if self.pulse then
			size *= 1 + self.pulse * math.sin(age * self.pulseRate)
		end
		ball.Size = Vector3.one * math.max(size, 0.05)
		ball.CFrame = base * offsetOf(o, k)
		ball.Transparency = alpha
		ball.Color = colorAt(self, p)
	end
	function piece.destroy()
		ball:Destroy()
	end
	return add(self, o, piece)
end

-- An upright cylinder standing on pos. o: radius, height (each a number or { from, to }), material, color, alpha
function Show:column(o)
	local rod = newPart("SpectacleColumn")
	rod.Shape = Enum.PartType.Cylinder
	rod.Material = MATERIALS[o.material or "neon"] or Enum.Material.Neon
	rod.Transparency = 1
	rod.Parent = ctx.folder
	local r0, r1 = span(o.radius, 1)
	local h0, h1 = span(o.height, 10)
	local offset = offsetOf(o)
	local piece = { color = o.color or Color3.new(1, 1, 1), color2 = o.color2 }
	function piece.apply(self, age, p, k, alpha, base)
		local radius, height = math.max(lerp(r0, r1, k), 0.02), math.max(lerp(h0, h1, k), 0.05)
		rod.Size = Vector3.new(height, radius * 2, radius * 2)
		rod.CFrame = base * offset * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
		rod.Transparency = alpha
		rod.Color = colorAt(self, p)
	end
	function piece.destroy()
		rod:Destroy()
	end
	return add(self, o, piece)
end

-- One of the mesh pieces. o: mesh (its name), height (its length along its own axis, or { from, to }), wide (a factor
-- on its girth), pos (its foot, or its middle with centred = true), move = { from, to } (it travels over its life),
-- yaw, lean (degrees from upright towards its own ahead), roll (towards its own right), spin (degrees a second about
-- its own axis), orbit = { radius, degrees a second, phase } (it circles the show's middle), rise (seconds it takes to
-- come up out of the ground at the start) and sink (to go back down at the end), material, color, alpha
function Show:mesh(o)
	local source = template(o.mesh)
	local part
	if source then
		part = ghost(source:Clone())
	else -- a place without the library (a fresh rebuild): a plain block of the same height
		part = newPart("SpectacleBlock")
		part.Size = Vector3.new(0.3, 1, 0.3)
	end
	local shape = part.Size
	part.Name = "Spectacle" .. o.mesh
	part.Material = MATERIALS[o.material or "neon"] or Enum.Material.Neon
	part.Transparency = 1
	part.Parent = ctx.folder
	local h0, h1 = span(o.height, 6)
	local wide = o.wide or 1
	-- lean tips it towards its own ahead and roll to its own right (after yaw turns it)
	local turn = CFrame.Angles(0, math.rad(o.yaw or 0), 0) * CFrame.Angles(-math.rad((o.lean or 0) + (o.tilt or 0)), 0, -math.rad(o.roll or 0))
	local orbit = o.orbit
	local piece = { color = o.color or Color3.new(1, 1, 1), color2 = o.color2 }
	function piece.apply(self, age, p, k, alpha, base)
		local height = math.max(lerp(h0, h1, k), 0.05)
		part.Size = Vector3.new(shape.X * wide, shape.Y, shape.Z * wide) * height
		local pos = o.pos or Vector3.zero
		if o.move then
			pos = o.move[1]:Lerp(o.move[2], k)
		end
		local place = CFrame.new(pos.X, pos.Y, -pos.Z)
		if orbit then
			place = CFrame.Angles(0, math.rad((orbit[3] or 0) + orbit[2] * age), 0) * CFrame.new(0, pos.Y, -orbit[1])
		end
		local up = 0
		if not o.centred then -- its foot on pos: out of the ground as it rises, back into it as it sinks
			local out = 1
			if o.rise and age < o.rise then
				out = ease("back", age / o.rise)
			end
			if o.sink and not self.hold and self.life - age < o.sink then
				out = math.min(out, math.max(0, (self.life - age) / o.sink))
			end
			up = part.Size.Y * (out - 0.5)
		end
		part.CFrame = base * place * turn * CFrame.Angles(0, math.rad((o.spin or 0) * age), 0) * CFrame.new(0, up, 0)
		part.Transparency = alpha
		part.Color = colorAt(self, p)
	end
	function piece.destroy()
		part:Destroy()
	end
	return add(self, o, piece)
end

-- A Roblox Beam from `from` to `to` (each a Vector3 in the show's frame, or { start, end } to move it over its life).
-- o: width ({ at its start, at its end }, each a number or { from, to } over its life), texture, speed (how fast the
-- texture runs along it, studs a second), tile (studs a repeat; nil stretches it once), color, colorEnd (along it),
-- shape (transparency along it: { at its start, in its middle, at its end }), emission, brightness,
-- axis (a Vector3 in the show's frame: the way its width lies, for a wall's upright panel or a crack flat on the
-- ground; nil faces the camera), curve (studs it bows out, sideways to its axis), alpha, life | hold, follow
function Show:beam(o)
	local anchor = newPart("SpectacleBeam")
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	anchor.CFrame = CFrame.new()
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = anchor, anchor
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Texture = o.texture and imageOf(o.texture) or ""
	if o.tile then
		beam.TextureMode = Enum.TextureMode.Wrap
		beam.TextureLength = o.tile
	else
		beam.TextureMode = Enum.TextureMode.Stretch
		beam.TextureLength = 1
	end
	beam.TextureSpeed = o.speed or 0
	beam.LightEmission = o.emission or 1
	beam.LightInfluence = 0
	beam.Brightness = o.brightness or 1.5
	beam.FaceCamera = o.axis == nil
	beam.Segments = o.curve and 14 or (o.segments or 1)
	beam.ZOffset = o.zoffset or 0
	beam.Color = ColorSequence.new(o.color or Color3.new(1, 1, 1), o.colorEnd or o.color or Color3.new(1, 1, 1))
	beam.Enabled = false
	beam.Parent = anchor
	anchor.Parent = ctx.folder

	local function ends(v)
		if type(v) == "table" then
			return v[1], v[2]
		end
		return v, v
	end
	local f0, f1 = ends(type(o.from) ~= "function" and o.from or Vector3.zero)
	local t0, t1 = ends(type(o.to) ~= "function" and o.to or Vector3.new(0, 10, 0))
	local width = o.width or { 2, 2 }
	local wa0, wa1 = span(width[1], 2)
	local wb0, wb1 = span(width[2], 2)
	local shape = o.shape or { 0, 0, 0 }
	local piece = { color = o.color or Color3.new(1, 1, 1) }
	function piece.apply(self, _, _, k, alpha, base)
		-- an end may be a function of the show: a beam's reach changes as it swings past walls
		local from = if type(o.from) == "function" then o.from(self.show) else f0:Lerp(f1, k)
		local to = if type(o.to) == "function" then o.to(self.show) else t0:Lerp(t1, k)
		local p0, p1 = base * Vector3.new(from.X, from.Y, -from.Z), base * Vector3.new(to.X, to.Y, -to.Z)
		if o.axis then
			local y = base:VectorToWorldSpace(Vector3.new(o.axis.X, o.axis.Y, -o.axis.Z))
			local along = p1 - p0
			local x = along.Magnitude > 0.01 and along.Unit:Cross(y) or Vector3.xAxis
			if x.Magnitude < 0.01 then
				x = Vector3.xAxis
			end
			x, y = x.Unit, y.Unit
			a0.WorldCFrame = CFrame.fromMatrix(p0, x, y)
			a1.WorldCFrame = CFrame.fromMatrix(p1, x, y)
			if o.curve then
				beam.CurveSize0, beam.CurveSize1 = o.curve, -o.curve
			end
		else
			a0.WorldPosition, a1.WorldPosition = p0, p1
		end
		beam.Width0, beam.Width1 = math.max(lerp(wa0, wa1, k), 0), math.max(lerp(wb0, wb1, k), 0)
		local seen = 1 - alpha
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1 - (1 - shape[1]) * seen),
			NumberSequenceKeypoint.new(0.5, 1 - (1 - shape[2]) * seen),
			NumberSequenceKeypoint.new(1, 1 - (1 - shape[3]) * seen),
		})
		beam.Enabled = true
	end
	function piece.destroy()
		anchor:Destroy()
	end
	return add(self, o, piece)
end

-- A hoop: four curved Beams joined into a circle round the show's upright axis. Its picture runs round it, so a flow
-- image races round a tornado or a black hole. o: pos (its middle) or move = { from, to }, radius, width (its band's
-- breadth; each a number or { from, to }), flare (degrees the band leans outward: 0 stands upright like a wall, 90
-- lies flat like a disc), tilt and roll (degrees the whole circle leans: tilt 90 stands it across the show's way
-- ahead), orbit = { radius, degrees a second, phase } (its middle circles the show's), texture, tile (about how many
-- studs a repeat: fitted so the picture joins up round the circle), speed (studs a second the picture runs round it),
-- color, colorEnd (along each quarter), emission, brightness, alpha, life | hold, follow
function Show:hoop(o)
	local anchor = newPart("SpectacleHoop")
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	anchor.CFrame = CFrame.new()
	local points, beams = {}, {}
	for i = 1, 4 do
		points[i] = Instance.new("Attachment")
		points[i].Parent = anchor
	end
	for i = 1, 4 do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = points[i], points[i % 4 + 1]
		beam.Texture = o.texture and imageOf(o.texture) or ""
		beam.TextureMode = Enum.TextureMode.Wrap
		beam.TextureSpeed = o.speed or 0
		beam.LightEmission = o.emission or 1
		beam.LightInfluence = 0
		beam.Brightness = o.brightness or 1.5
		beam.FaceCamera = false
		beam.Segments = 12
		beam.Color = ColorSequence.new(o.color or Color3.new(1, 1, 1), o.colorEnd or o.color or Color3.new(1, 1, 1))
		beam.Enabled = false
		beam.Parent = anchor
		beams[i] = beam
	end
	anchor.Parent = ctx.folder
	local r0, r1 = span(o.radius, 8)
	local w0, w1 = span(o.width, 2)
	local flare = math.rad(o.flare or 0)
	local orbit = o.orbit
	local lean = CFrame.Angles(math.rad(o.tilt or 0), 0, math.rad(o.roll or 0))
	local piece = { color = o.color or Color3.new(1, 1, 1) }
	function piece.apply(_, age, _, k, alpha, base)
		local radius, width = math.max(lerp(r0, r1, k), 0.05), math.max(lerp(w0, w1, k), 0)
		local pos = o.pos or Vector3.zero
		if o.move then
			pos = o.move[1]:Lerp(o.move[2], k)
		end
		local middle = base * CFrame.new(pos.X, pos.Y, -pos.Z)
		if orbit then
			middle = base * CFrame.Angles(0, math.rad((orbit[3] or 0) + orbit[2] * age), 0) * CFrame.new(0, pos.Y, -orbit[1])
		end
		middle *= lean
		local up = middle.UpVector
		for i = 1, 4 do
			-- a quarter of the circle a beam: each end's X axis lies along the circle, where a Beam puts its curve's
			-- control points, and its Y axis across the band, where a Beam puts its width
			local a = (i - 1) * math.pi / 2
			local out = middle:VectorToWorldSpace(Vector3.new(math.cos(a), 0, math.sin(a)))
			local along = middle:VectorToWorldSpace(Vector3.new(-math.sin(a), 0, math.cos(a)))
			points[i].WorldCFrame = CFrame.fromMatrix(middle.Position + out * radius, along, up * math.cos(flare) + out * math.sin(flare))
		end
		local quarter = radius * math.pi / 2
		local length = quarter / math.max(1, math.round(quarter / (o.tile or quarter)))
		local seen = NumberSequence.new(alpha)
		for _, beam in beams do
			beam.CurveSize0, beam.CurveSize1 = radius * 0.5523, radius * 0.5523 -- a quarter circle as a Bezier curve
			beam.Width0, beam.Width1 = width, width
			beam.TextureLength = length
			beam.Transparency = seen
			beam.Enabled = true
		end
	end
	function piece.destroy()
		anchor:Destroy()
	end
	return add(self, o, piece)
end

-- o: pos, range, brightness (each a number or { from, to }), color
function Show:light(o)
	local anchor = newPart("SpectacleLight")
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	local light = Instance.new("PointLight")
	light.Shadows = false
	light.Color = o.color or Color3.new(1, 1, 1)
	light.Brightness = 0
	light.Parent = anchor
	anchor.Parent = ctx.folder
	local r0, r1 = span(o.range, 30)
	local b0, b1 = span(o.brightness, { 3, 0 })
	local offset = offsetOf(o)
	local piece = { color = light.Color }
	function piece.apply(_, _, _, k, alpha, base)
		anchor.CFrame = base * offset
		light.Range = math.clamp(lerp(r0, r1, k), 0, 60)
		light.Brightness = math.max(lerp(b0, b1, k), 0) * (1 - alpha)
	end
	function piece.destroy()
		anchor:Destroy()
	end
	return add(self, o, piece)
end

-- A longer, wider trail on a moving part (a comet's tail). o: host, width, seconds, color, colorEnd
function Show:trail(o)
	local host = o.host
	if not host or not host.Parent then
		return nil
	end
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, o.width / 2, 0), Vector3.new(0, -o.width / 2, 0)
	a0.Parent, a1.Parent = host, host
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Lifetime = o.seconds or 0.6
	trail.Color = ColorSequence.new(o.color or Color3.new(1, 1, 1), o.colorEnd or o.color or Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) })
	trail.LightEmission = 1
	trail.LightInfluence = 0
	trail.FaceCamera = true
	trail.Texture = o.texture and imageOf(o.texture) or ""
	trail.TextureMode = Enum.TextureMode.Stretch
	trail.Parent = host
	return trail -- it goes with its host
end

-- One of the effect library's stages for this show's element (its particles), at a point of the show's frame.
function Show:stage(name, pos, k, elementId)
	pos = pos or Vector3.zero
	ctx.stage(elementId or self.element, name, CFrame.new(self.last * Vector3.new(pos.X, pos.Y, -pos.Z)), k or 1)
end

-- Chips of the ground thrown up round a point.
function Show:chips(pos, radius, count)
	ctx.chips(self.last * Vector3.new(pos.X, pos.Y, -pos.Z), radius, count)
end

---------------------------------------------------------------- playing

-- Whether a spell has a show for a moment.
function Spectacle.has(spellId, moment)
	if not spellId then
		return false
	end
	recipes = recipes or require(script.Parent:WaitForChild("Spectacles"))
	local set = recipes[spellId]
	return set ~= nil and set[moment] ~= nil
end

-- Whether a spell's show for a moment rides something that moves (Spectacles' `rides`): a wave's front.
function Spectacle.rides(spellId, moment)
	if not Spectacle.has(spellId, moment) then
		return false
	end
	local rides = recipes[spellId].rides
	return rides ~= nil and rides[moment] == true
end

-- Starts a spell's show for a moment, or returns nil when it has none (or is too far to be seen). o:
--   cf        where: a CFrame on the ground, looking the way the spell goes
--   place     instead of cf: a function returning that CFrame every frame, for a show that rides something
--   unit      the moment's size in studs (a radius, a width), which the recipe sizes itself by
--   length, speed, duration, radius, width   whatever else the moment knows, passed on to the recipe as it is
--   element   the spell's element id (for the library's stages)
--   holding   the show goes on until Spectacle.stop
function Spectacle.play(spellId, moment, o)
	if not ctx or not Spectacle.has(spellId, moment) then
		return nil
	end
	local start = o.cf or (o.place and o.place(0))
	if typeof(start) ~= "CFrame" then
		return nil
	end
	local camera = workspace.CurrentCamera
	if camera and (camera.CFrame.Position - start.Position).Magnitude > MAX_DISTANCE then
		return nil
	end
	local set = recipes[spellId]
	local show = setmetatable({
		spell = spellId, moment = moment, born = os.clock(), last = start, place = o.place, element = o.element,
		unit = o.unit or 1, items = {}, queue = {}, holding = o.holding == true, palette = set.palette or {},
		own = o.player == Players.LocalPlayer,
	}, Show)
	for key, value in o do
		if show[key] == nil then
			show[key] = value
		end
	end
	table.insert(shows, show)
	local ok, err = xpcall(set[moment], debug.traceback, show, show.palette)
	if not ok then
		warn("[Spellsmith] spectacle " .. spellId .. "." .. moment .. " failed: " .. tostring(err))
	end
	return show
end

-- Ends a show that was holding: what it holds fades out, and nothing more of it starts.
function Spectacle.stop(show)
	if not show or show.stopped then
		return
	end
	show.stopped = true
	show.holding = false
	table.clear(show.queue)
	local now = os.clock()
	for _, piece in show.items do
		if piece.hold and not piece.ending then
			piece.ending = now
		end
	end
	if show.onStop then
		local fn = show.onStop
		show.onStop = nil
		local ok, err = xpcall(fn, debug.traceback, show)
		if not ok then
			warn("[Spellsmith] spectacle " .. show.spell .. " stop failed: " .. tostring(err))
		end
	end
end

function Spectacle.count()
	return pieces
end

-- Every frame, after the spells' own parts have moved.
function Spectacle.update()
	local now = os.clock()
	for s = #shows, 1, -1 do
		local show = shows[s]
		local age = now - show.born
		local base = show:base(age)
		local queue = show.queue
		while queue[1] and queue[1].t <= age do
			local entry = table.remove(queue, 1)
			local ok, err = xpcall(entry.fn, debug.traceback, show)
			if not ok then
				warn("[Spellsmith] spectacle " .. show.spell .. " step failed: " .. tostring(err))
			end
		end
		local items = show.items
		for i = #items, 1, -1 do
			local piece = items[i]
			local lived = now - piece.born
			local done
			if piece.hold then
				done = piece.ending ~= nil and now - piece.ending >= piece.out
			else
				done = lived >= piece.life
			end
			if done then
				table.remove(items, i)
				pieces -= 1
				piece.destroy(piece)
			elseif lived >= 0 then
				local p = if piece.hold then math.clamp(lived / piece.grow, 0, 1) else lived / piece.life
				local alpha
				if piece.hold then
					alpha = piece.alpha0
					if piece.ending then
						alpha = lerp(alpha, 1, math.clamp((now - piece.ending) / piece.out, 0, 1))
					end
				else
					local fade = piece.fadeAt < 1 and math.clamp((p - piece.fadeAt) / (1 - piece.fadeAt), 0, 1) or 0
					alpha = lerp(piece.alpha0, piece.alpha1, fade)
				end
				if piece.fadeIn and lived < piece.fadeIn then
					alpha = lerp(1, alpha, lived / piece.fadeIn)
				end
				local grown = if piece.growBy and not piece.hold then math.min(p / piece.growBy, 1) else p
				local ok, err = pcall(piece.apply, piece, lived, p, ease(piece.ease, grown), math.clamp(alpha, 0, 1), if piece.follow then base else piece.root)
				if not ok then
					warn("[Spellsmith] spectacle piece failed: " .. tostring(err))
					table.remove(items, i)
					pieces -= 1
					piece.destroy(piece)
				end
			end
		end
		if #items == 0 and #queue == 0 and not show.holding then
			table.remove(shows, s)
		end
	end
end

-- context: { folder = the Effects folder, stage = fn(elementId, name, cframe, k), chips = fn(pos, radius, count) }
function Spectacle.init(context)
	ctx = context
end

Spectacle.ease = ease
Spectacle.lerp = lerp

return Spectacle
