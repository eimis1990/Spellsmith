-- All visual and audio feedback. Effects are composed the same way spells are:
-- behavior handlers (projectile / burst / vortex) draw the shape, the element supplies color,
-- particles and a flair, and modifier handlers (chain / echo) add their own layer.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Defs = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("SpellDefinitions"))
local Gestures = require(script.Parent:WaitForChild("CastGestures"))
local player = Players.LocalPlayer

local Effects = {}

local TIP_JOIN = 14 -- studs over which a projectile that left the wand's tip eases onto the server's line

local folder = Instance.new("Folder")
folder.Name = "Effects"
folder.Parent = workspace
Effects.folder = folder

local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local UP = Vector3.new(0, 1, 0)
local FLAT = CFrame.Angles(0, 0, math.pi / 2) -- lays a cylinder flat on the ground

-- Sound effects: stretches of one generated sound sheet (AudioAssets, wiki/concepts/audio.md). Spell sounds come
-- in one version per element (cast_Frost); an element without its own borrows Fire's, re-pitched by its STYLE.
local Audio = require(script.Parent:WaitForChild("AudioAssets"))
local Images = require(script.Parent:WaitForChild("UIAssets")).Images
local Portal = require(script.Parent:WaitForChild("PortalEffects"))

-- The place's effect library, built from the owner's VFX packs by studio/build_vfx.luau (wiki/entities/vfx-library.md).
-- Spells.<element>.<stage> holds what each moment of a spell shows. A place without it (a fresh rebuild) falls back
-- to the plain parts and particles below.
local VFX = ReplicatedStorage:FindFirstChild("SpellsmithVFX")

-- Per-element particle look. An element without an entry still works using DEFAULT_STYLE and its colors. pitch is
-- used only for an element with no sounds of its own.
local STYLE = {
	Fire = { texture = "rbxasset://textures/particles/fire_main.dds", accel = Vector3.new(0, 14, 0), speed = NumberRange.new(3, 9), life = NumberRange.new(0.35, 0.8), size = 2.4, pitch = 0.9, spin = 5.5 },
	Frost = { texture = SPARKLES, accel = Vector3.new(0, -12, 0), speed = NumberRange.new(4, 10), life = NumberRange.new(0.5, 1), size = 1.3, pitch = 1.3, spin = 3.5 },
	Lightning = { texture = SPARKLES, accel = Vector3.zero, speed = NumberRange.new(14, 26), life = NumberRange.new(0.12, 0.3), size = 1, pitch = 1.7, spin = 9 },
	-- the Spells Market elements: built-in textures only, until the library has stages for them
	Earth = { texture = SMOKE, accel = Vector3.new(0, -14, 0), speed = NumberRange.new(3, 8), life = NumberRange.new(0.4, 0.9), size = 2, pitch = 0.75, spin = 4 },
	Wind = { texture = SPARKLES, accel = Vector3.zero, speed = NumberRange.new(8, 18), life = NumberRange.new(0.3, 0.6), size = 1.2, pitch = 1.5, spin = 8 },
	Water = { texture = SPARKLES, accel = Vector3.new(0, -12, 0), speed = NumberRange.new(4, 10), life = NumberRange.new(0.5, 1), size = 1.4, pitch = 1.1, spin = 4 },
	Nature = { texture = SPARKLES, accel = Vector3.new(0, 3, 0), speed = NumberRange.new(3, 8), life = NumberRange.new(0.5, 1), size = 1.4, pitch = 1, spin = 4.5 },
	Light = { texture = SPARKLES, accel = Vector3.new(0, 6, 0), speed = NumberRange.new(4, 11), life = NumberRange.new(0.4, 0.8), size = 1.1, pitch = 1.5, spin = 6 },
	Shadow = { texture = SMOKE, accel = Vector3.new(0, 4, 0), speed = NumberRange.new(2, 7), life = NumberRange.new(0.5, 1), size = 2.2, pitch = 0.7, spin = 3.5 },
	Arcane = { texture = SPARKLES, accel = Vector3.zero, speed = NumberRange.new(5, 12), life = NumberRange.new(0.35, 0.8), size = 1.3, pitch = 1.2, spin = 7 },
}
local DEFAULT_STYLE = { texture = SPARKLES, accel = Vector3.zero, speed = NumberRange.new(4, 10), life = NumberRange.new(0.3, 0.7), size = 1.3, pitch = 1, spin = 5 }

local projectiles = {} -- [id] = { part, dir, speed, left }
local vortexes = {} -- [id] = { hub, disc, base, angle, speed, alive }
local beams = {} -- [id] = { char, dir, length, ball, a, b }
local rains = {} -- [id] = ground circle
local pools = {} -- [id] = { disc, pe }
local stamps = setmetatable({}, { __mode = "k" })
local shake = 0

---------------------------------------------------------------- helpers

local function elementOf(id)
	return Defs.Elements[id] or Defs.Elements.Fire
end

local function styleOf(id)
	return STYLE[id] or DEFAULT_STYLE
end

local function newPart(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in pairs(props) do
		p[key] = value
	end
	p.Parent = folder
	return p
end

local anchor = newPart({ Name = "Anchor", Transparency = 1, Size = Vector3.one, Position = Vector3.zero })

-- A short-lived point in the world to hang sounds, particles and billboards on.
local function at(pos, life)
	local a = Instance.new("Attachment")
	a.Parent = anchor
	a.WorldPosition = pos
	Debris:AddItem(a, life or 2)
	return a
end

local function tween(inst, time, props, style, direction)
	local t = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function vary() -- a slight random pitch, so repeated casts do not sound identical
	return 0.94 + math.random() * 0.12
end

-- Plays a sound from the sheet: at a position (3D), on an instance, or flat (nil). elementId picks name_<element>.
local function sfx(name, where, pitch, volume, elementId)
	local span = elementId and Audio.regions[name .. "_" .. elementId] or Audio.regions[name]
	local sheet = Audio.sheet
	if not span and Audio.regions2 and Audio.regions2[name] then -- the second sheet: coins, the shop, swaps, levels
		span, sheet = Audio.regions2[name], Audio.sheet2
	end
	pitch = pitch or 1
	if not span and elementId then
		span = Audio.regions[name .. "_Fire"]
		pitch *= styleOf(elementId).pitch / styleOf("Fire").pitch
	end
	if not span then
		return nil
	end
	local sound = Instance.new("Sound")
	sound.SoundId = sheet
	sound.PlaybackRegionsEnabled = true
	sound.PlaybackRegion = NumberRange.new(span[1], span[2])
	sound.Volume = volume or 0.5
	sound.PlaybackSpeed = pitch
	sound.RollOffMinDistance = 14
	sound.RollOffMaxDistance = 140
	local life = (span[2] - span[1]) / pitch + 0.3
	if typeof(where) == "Vector3" then
		sound.Parent = at(where, math.max(life, 1))
	else
		sound.Parent = where or SoundService
		Debris:AddItem(sound, life)
	end
	sound:Play()
	return sound
end

do -- load the sheets once at start, so the first sound of each kind plays on time
	local sheets = {}
	for _, id in ipairs({ Audio.sheet, Audio.sheet2 }) do
		local sheet = Instance.new("Sound")
		sheet.Name = "SpellsmithSoundSheet"
		sheet.SoundId = id
		sheet.Parent = SoundService
		table.insert(sheets, sheet)
	end
	task.spawn(function()
		game:GetService("ContentProvider"):PreloadAsync(sheets)
	end)
end

local function emitter(parent, elementId, rate)
	local element, style = elementOf(elementId), styleOf(elementId)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = style.texture
	pe.Color = ColorSequence.new(element.color, element.color2)
	pe.LightEmission = 0.9
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, style.size), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0.1, 1)
	pe.Lifetime = style.life
	pe.Speed = style.speed
	pe.Acceleration = style.accel
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-90, 90)
	pe.Rate = rate
	pe.Parent = parent
	return pe
end

-- One-shot burst of element particles at a point.
local function puff(elementId, pos, count)
	local pe = emitter(at(pos, 1.6), elementId, count / 0.1)
	task.delay(0.1, function()
		pe.Enabled = false
	end)
end

local function colorPuff(pos, color, count, speed)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = SPARKLES
	pe.Color = ColorSequence.new(color)
	pe.LightEmission = 0.6
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.6), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0, 1)
	pe.Lifetime = NumberRange.new(0.4, 0.9)
	pe.Speed = NumberRange.new(speed * 0.5, speed)
	pe.Acceleration = Vector3.new(0, -20, 0)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Rate = count / 0.1
	pe.Parent = at(pos, 1.6)
	task.delay(0.1, function()
		pe.Enabled = false
	end)
end

---------------------------------------------------------------- library stages

local function stageOf(elementId, name)
	VFX = VFX or ReplicatedStorage:FindFirstChild("SpellsmithVFX") -- in case it had not replicated when this loaded
	local spells = VFX and VFX:FindFirstChild("Spells")
	local set = spells and spells:FindFirstChild(elementId)
	return set and set:FindFirstChild(name)
end

local function scaleEmitter(e, k)
	local points = {}
	for _, p in e.Size.Keypoints do
		table.insert(points, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k))
	end
	e.Size = NumberSequence.new(points)
	e.Speed = NumberRange.new(e.Speed.Min * k, e.Speed.Max * k)
	e.Acceleration *= k
end

-- Copies a stage's emitters and attachments into `part`, scaled by k, and plays its one-shot emitters (EmitCount,
-- after EmitDelay). Returns how long those take to finish; the others run while the part exists.
local function dress(stage, part, k)
	local longest = 0
	for _, child in stage:GetChildren() do
		local copy = child:Clone()
		local all = copy:GetDescendants()
		table.insert(all, copy)
		for _, d in all do
			if d:IsA("Attachment") then
				d.Position *= k
			elseif d:IsA("ParticleEmitter") and k ~= 1 then
				scaleEmitter(d, k)
			end
		end
		copy.Parent = part
		for _, e in all do
			local count = e:IsA("ParticleEmitter") and e:GetAttribute("EmitCount")
			if count then
				local delay = e:GetAttribute("EmitDelay") or 0
				if delay > 0 then
					task.delay(delay, function()
						if e.Parent then
							e:Emit(count)
						end
					end)
				else
					e:Emit(count)
				end
				longest = math.max(longest, delay + e.Lifetime.Max)
			end
		end
	end
	return longest
end

-- Plays a stage once at a CFrame, in an invisible part the size of its Volume (times k). False if there is none.
local function play(elementId, name, cf, k)
	local stage = stageOf(elementId, name)
	if not stage then
		return false
	end
	k = k or 1
	local host = newPart({ Name = name, Transparency = 1, Size = (stage:GetAttribute("Volume") or Vector3.one) * k, CFrame = cf })
	Debris:AddItem(host, dress(stage, host, k) + 0.3)
	return true
end

-- Jagged bolt between two points.
local function arc(a, b, color, jitter, thickness, life)
	local segments = math.clamp(math.floor((b - a).Magnitude / 4), 2, 9)
	local prev = a
	for i = 1, segments do
		local point = a:Lerp(b, i / segments)
		if i < segments then
			point += Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * jitter
		end
		local length = (point - prev).Magnitude
		if length > 0.05 then
			local seg = newPart({ Size = Vector3.new(thickness, thickness, length), Color = color, CFrame = CFrame.lookAt(prev, point) * CFrame.new(0, 0, -length / 2) })
			tween(seg, life, { Transparency = 1, Size = Vector3.new(0.05, 0.05, length) })
			Debris:AddItem(seg, life + 0.05)
		end
		prev = point
	end
end

local function ring(angleIndex, count, radius, minFrac, maxFrac)
	local angle = angleIndex / count * math.pi * 2 + math.random() * 0.6
	local r = radius * (minFrac + math.random() * (maxFrac - minFrac))
	return Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
end

---------------------------------------------------------------- element flairs
-- What each element adds on top of any area effect (burst, echo, vortex tick).

local FLAIR = {}

FLAIR.Fire = function(pos, radius)
	local count = math.clamp(math.floor(radius * 0.8), 4, 9)
	for i = 1, count do
		puff("Fire", pos + ring(i, count, radius, 0.25, 0.9) + UP * 0.6, 7)
	end
end

FLAIR.Frost = function(pos, radius)
	local count = math.clamp(math.floor(radius * 0.7), 4, 8)
	for i = 1, count do
		local height = 2 + math.random() * 3
		local base = pos + ring(i, count, radius, 0.4, 0.9)
		local tilt = CFrame.Angles(math.rad(math.random(-18, 18)), math.rad(math.random(0, 90)), math.rad(math.random(-18, 18)))
		local shard = newPart({ Size = Vector3.new(0.9, height, 0.9), Material = Enum.Material.Ice, Color = Color3.fromRGB(200, 235, 255), Transparency = 0.15, CFrame = CFrame.new(base - UP * height * 0.5) * tilt })
		tween(shard, 0.12, { CFrame = CFrame.new(base + UP * height * 0.4) * tilt })
		task.delay(0.5, function()
			tween(shard, 0.3, { Transparency = 1, Size = Vector3.new(0.1, height, 0.1) })
		end)
		Debris:AddItem(shard, 0.9)
	end
	puff("Frost", pos + UP * 1.5, 18)
	sfx("shatter", pos, 1.2, 0.18)
end

FLAIR.Lightning = function(pos, radius)
	local color = elementOf("Lightning").color2
	for i = 1, 3 do
		local strike = pos + ring(i, 3, radius, 0, 0.75)
		-- the library's bolt from the sky, a beat apart; the plain jagged bolt where the place has none
		if not stageOf("Lightning", "Strike") then
			arc(strike + Vector3.new(math.random(-5, 5), 36, math.random(-5, 5)), strike, color, 2.4, 0.55, 0.22)
			puff("Lightning", strike + UP, 8)
		else
			task.delay((i - 1) * 0.07, play, "Lightning", "Strike", CFrame.new(strike), 0.8 + math.random() * 0.3)
		end
	end
	sfx("zap", pos, 0.8, 0.4)
end

local function flair(elementId, pos, radius)
	local fn = FLAIR[elementId]
	if fn then
		fn(pos, radius)
	else
		puff(elementId, pos + UP, 24) -- unknown element: generic particles in its colors
	end
end

---------------------------------------------------------------- feedback

function Effects.shake(amount, pos, range)
	if pos then
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local dist = (root.Position - pos).Magnitude
		if dist >= range then
			return
		end
		amount *= 1 - dist / range
	end
	shake = math.max(shake, amount)
end

function Effects.ui(name)
	sfx(name, nil, 1, 0.45)
end

local function damageNumber(pos, dmg, color, small, resisted)
	local a = at(pos + Vector3.new(math.random() * 2 - 1, 3 + math.random(), math.random() * 2 - 1), 1)
	local scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 720, 0.8, 1.8) -- readable on any resolution
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160 * scale, 44 * scale)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextSize = math.floor((small and 15 or math.clamp(17 + dmg * 0.3, 19, 36)) * scale)
	label.Text = resisted and (dmg .. " resist") or tostring(dmg)
	label.TextColor3 = resisted and Color3.fromRGB(190, 190, 200) or color
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0.25
	label.Parent = gui
	gui.Parent = a
	tween(gui, 0.75, { StudsOffset = Vector3.new(0, 3, 0) })
	tween(label, 0.75, { TextTransparency = 1, TextStrokeTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end

-- Enemy hit reaction: a quick white flash.
local function flash(model)
	local highlight = model:FindFirstChild("HitFlash")
	if not highlight then
		highlight = Instance.new("Highlight")
		highlight.Name = "HitFlash"
		highlight.FillColor = Color3.new(1, 1, 1)
		highlight.OutlineTransparency = 1
		highlight.DepthMode = Enum.HighlightDepthMode.Occluded
		highlight.Parent = model
	end
	local stamp = os.clock()
	stamps[highlight] = stamp
	highlight.FillTransparency = 0.2
	highlight.Enabled = true
	tween(highlight, 0.18, { FillTransparency = 1 })
	task.delay(0.2, function()
		if stamps[highlight] == stamp then
			highlight.Enabled = false
		end
	end)
end

-- Played instantly for the local caster, and from the server "cast" event for everyone else.
function Effects.castFeedback(char, elementId, behaviorId)
	local element = elementOf(elementId)
	local wand = char:FindFirstChild("Wand")
	local tip = wand and wand:FindFirstChild("Tip")
	sfx("cast", tip and tip.Position or (char:GetPivot().Position + UP), vary(), 0.5, elementId)

	-- the casting gesture: the behavior moves the wand arm; it never locks movement
	Gestures.play(char, behaviorId, elementId)

	-- a flare and a puff at the wand's tip, where it is when the spell leaves it: a Projectile leaves once the
	-- gesture has brought the wand round to the target
	local function flareAtTip()
		local pos = tip and tip.Parent and tip.Position or (char:GetPivot().Position + UP)
		if play(elementId, "Cast", CFrame.new(pos)) then
			return
		end
		local flare = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.6, Color = element.color2, Position = pos, Transparency = 0.1 })
		tween(flare, 0.2, { Size = Vector3.one * 2.8, Transparency = 1 })
		Debris:AddItem(flare, 0.25)
		puff(elementId, pos, 8)
	end
	if behaviorId == "Projectile" then
		task.delay(Gestures.RELEASE, flareAtTip)
	else
		flareAtTip()
	end
end

function Effects.dash(root)
	colorPuff(root.Position - UP * 2, Color3.fromRGB(220, 210, 255), 14, 10)
	sfx("dash", root.Position, 0.8, 0.5)
	local camera = workspace.CurrentCamera
	tween(camera, 0.09, { FieldOfView = 78 })
	task.delay(0.1, function()
		tween(camera, 0.25, { FieldOfView = 70 })
	end)
end

---------------------------------------------------------------- server-driven effects

local handlers = {}

handlers.cast = function(d)
	if d.player ~= player and d.player and d.player.Character then
		Effects.castFeedback(d.player.Character, d.element, d.behavior)
	end
end

local function retireProjectile(p)
	p.part.Transparency = 1
	local linger = 0.6 -- let the trail fade out
	for _, child in ipairs(p.part:GetDescendants()) do
		if child:IsA("ParticleEmitter") or child:IsA("PointLight") then
			child.Enabled = false
			if child:IsA("ParticleEmitter") then
				linger = math.max(linger, child.Lifetime.Max)
			end
		end
	end
	Debris:AddItem(p.part, linger)
end

handlers.projectile = function(d)
	local element = elementOf(d.element)
	local fast = d.speed > 150
	-- The server flies the projectile along a flat line from in front of the caster's body. What is seen leaves
	-- the tip of the caster's wand and eases onto that line over its first studs (Effects.update).
	local char = d.player and d.player.Character
	local wand = char and char:FindFirstChild("Wand")
	local tip = wand and wand:FindFirstChild("Tip")
	local offset = tip and (tip.Position - d.origin) or Vector3.zero
	if offset.Magnitude > 8 then
		offset = Vector3.zero -- a tip that far from the cast is not where this cast came from
	end
	local bolt = stageOf(d.element, "Bolt")
	local ball = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * (fast and 1.1 or 1.7), Color = element.color, Position = d.origin + offset })
	if bolt then
		-- the library's fire, wisp or crackling orb is the body; the solid ball shrinks to a hot core inside it
		ball.Size *= 0.55
		ball.Color = element.color:Lerp(Color3.new(1, 1, 1), 0.35)
		dress(bolt, ball, fast and 0.8 or 1)
	end
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.6, 0)
	a1.Position = Vector3.new(0, -0.6, 0)
	a0.Parent = ball
	a1.Parent = ball
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Color = ColorSequence.new(element.color2, element.color)
	trail.Transparency = NumberSequence.new(0, 1)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Lifetime = fast and 0.2 or 0.32
	trail.LightEmission = 1
	trail.Parent = ball
	if not bolt then
		emitter(ball, d.element, 45)
	end
	local light = Instance.new("PointLight")
	light.Color = element.color
	light.Range = 14
	light.Brightness = 2.5
	light.Parent = ball
	projectiles[d.id] = { part = ball, pos = d.origin, offset = offset, flown = 0, dir = d.dir, speed = d.speed, left = d.range }
end

handlers.projectileEnd = function(d)
	local p = projectiles[d.id]
	if p then
		projectiles[d.id] = nil
		p.part.Position = d.pos
		retireProjectile(p)
	end
	if d.hit then
		if not play(d.element, "Impact", CFrame.new(d.pos)) then
			local element = elementOf(d.element)
			local pop = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.5, Color = element.color2, Position = d.pos, Transparency = 0.2 })
			tween(pop, 0.22, { Size = Vector3.one * 6.5, Transparency = 1 })
			Debris:AddItem(pop, 0.3)
			puff(d.element, d.pos, 14)
		end
		sfx("impact", d.pos, vary(), 0.55, d.element)
	end
end

-- Also used for Echo impacts (d.echo), drawn slightly smaller and higher pitched.
handlers.burst = function(d)
	local element = elementOf(d.element)
	local scale = d.echo and 0.85 or 1
	-- the library's explosion and a rune flashing on the ground, both drawn for a radius of 10
	local k = d.radius / 10 * scale
	local drawn = play(d.element, "Burst", CFrame.new(d.pos + UP), k)
	play(d.element, "Ground", CFrame.new(d.pos + UP * 0.2), k)
	local sphere = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Color = element.color, Position = d.pos + UP, Transparency = drawn and 1 or 0.25 })
	tween(sphere, 0.32, { Size = Vector3.one * d.radius * 2 * scale, Transparency = 1 })
	Debris:AddItem(sphere, 0.4)
	local light = Instance.new("PointLight")
	light.Color = element.color
	light.Range = d.radius * 2.5
	light.Brightness = drawn and 1.5 or 4 -- the library's sprites glow themselves; a full flash washes the scene out
	light.Parent = sphere
	if not drawn then
		local shock = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2, 2), Color = element.color2, Transparency = 0.3, CFrame = CFrame.new(d.pos + UP * 0.35) * FLAT })
		tween(shock, 0.45, { Size = Vector3.new(0.3, d.radius * 2.3 * scale, d.radius * 2.3 * scale), Transparency = 1 })
		Debris:AddItem(shock, 0.5)
	end
	flair(d.element, d.pos, d.radius * scale)
	sfx("burst", d.pos, vary() * (d.echo and 1.25 or 1), d.echo and 0.45 or 0.7, d.element)
	Effects.shake(d.echo and 0.35 or 0.65, d.pos, 60)
end

local function endVortex(id)
	local v = vortexes[id]
	if not v then
		return
	end
	vortexes[id] = nil
	v.alive = false
	tween(v.disc, 0.4, { Transparency = 1 })
	for _, child in ipairs(v.hub:GetDescendants()) do
		if child:IsA("ParticleEmitter") or child:IsA("Trail") or child:IsA("PointLight") then
			child.Enabled = false
		end
	end
	Debris:AddItem(v.disc, 0.5)
	Debris:AddItem(v.hub, 1)
	if v.host then -- the library's storm: stop emitting, let what is in the air fall and fade
		local linger = 0
		for _, child in ipairs(v.host:GetDescendants()) do
			if child:IsA("ParticleEmitter") then
				child.Enabled = false
				linger = math.max(linger, child.Lifetime.Max)
			end
		end
		Debris:AddItem(v.host, linger + 0.2)
	end
end

handlers.vortexEnd = function(d)
	endVortex(d.id)
end

handlers.vortex = function(d)
	local element, style = elementOf(d.element), styleOf(d.element)
	local r = d.radius
	local disc = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 1, 1), Color = element.color, Transparency = 0.8, CFrame = CFrame.new(d.pos + UP * 0.3) * FLAT })
	tween(disc, 0.3, { Size = Vector3.new(0.2, r * 2, r * 2) })

	-- An invisible hub spins; ribbons hung on it draw the swirl. Ribbon lifetime is tied to the
	-- spin speed so every element sweeps the same arc and the arms stay readable (no solid wall).
	local hub = newPart({ Transparency = 1, Size = Vector3.new(r * 1.4, 1, r * 1.4), CFrame = CFrame.new(d.pos + UP * 1.2) })
	local function ribbon(p0, p1, sweep, alpha)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position = p0
		a1.Position = p1
		a0.Parent = hub
		a1.Parent = hub
		local trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Color = ColorSequence.new(element.color, element.color2)
		trail.Transparency = NumberSequence.new(alpha, 1)
		trail.Lifetime = sweep / style.spin
		trail.LightEmission = 0.3
		trail.Parent = hub
	end
	for i = 1, 4 do -- flat spiral arms sweeping the ground
		local angle = i / 4 * math.pi * 2
		local inner = Vector3.new(math.cos(angle) * r * 0.15, -0.8, math.sin(angle) * r * 0.15)
		local outer = Vector3.new(math.cos(angle + 0.9) * r * 0.95, -0.8, math.sin(angle + 0.9) * r * 0.95)
		ribbon(inner, outer, 0.8, 0.35)
	end
	for i = 1, 3 do -- upright wisps for height
		local angle = i / 3 * math.pi * 2 + 0.5
		local foot = Vector3.new(math.cos(angle) * r * 0.7, -0.8, math.sin(angle) * r * 0.7)
		ribbon(foot, foot + Vector3.new(0, 3.2, 0), 1, 0.5)
	end
	-- the library's storm (drawn for a radius of 12) in a still part over the disc; the ribbons keep showing the spin
	local storm, host = stageOf(d.element, "Vortex"), nil
	if storm then
		local k = r / 12
		host = newPart({ Name = "Storm", Transparency = 1, Size = (storm:GetAttribute("Volume") or Vector3.one) * k, CFrame = CFrame.new(d.pos + UP * 0.2) })
		dress(storm, host, k)
		play(d.element, "Ground", CFrame.new(d.pos + UP * 0.2), r / 10)
	else
		emitter(hub, d.element, 30)
	end
	local light = Instance.new("PointLight")
	light.Color = element.color
	light.Range = r * 1.5
	light.Brightness = 1.2
	light.Parent = hub
	sfx("vortex", hub, 1, 0.5, d.element)

	local v = { hub = hub, disc = disc, host = host, base = hub.CFrame, angle = 0, speed = style.spin, alive = true }
	vortexes[d.id] = v
	task.spawn(function()
		for _ = 1, math.floor(d.duration / d.tick) do
			if not v.alive then
				return
			end
			flair(d.element, d.pos, r * 0.8)
			task.wait(d.tick)
		end
		endVortex(d.id)
	end)
end

handlers.chain = function(d)
	local element = elementOf(d.element)
	for i = 1, #d.points - 1 do
		arc(d.points[i] + UP, d.points[i + 1] + UP, element.color2, 1.3, 0.5, 0.28)
		if not play(d.element, "Impact", CFrame.new(d.points[i + 1] + UP), 0.6) then
			puff(d.element, d.points[i + 1] + UP, 8)
		end
	end
	sfx("zap", d.points[1], vary(), 0.5)
end

handlers.hits = function(d)
	local color = elementOf(d.element).color
	for _, hit in ipairs(d.hits) do
		damageNumber(hit.pos, hit.dmg, color, d.dot, hit.resisted)
		if hit.model and hit.model.Parent then
			flash(hit.model)
		end
	end
end

handlers.death = function(d)
	colorPuff(d.pos, d.color, 26 + d.size * 6, 16)
	sfx("pop", d.pos, d.boss and 0.5 or (1 + math.random() * 0.3), 0.6)
	if d.boss then
		local blast = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 4, Color = d.color, Position = d.pos, Transparency = 0.2 })
		tween(blast, 0.6, { Size = Vector3.one * 50, Transparency = 1 })
		Debris:AddItem(blast, 0.7)
		sfx("burst", d.pos, 0.7, 0.9, "Fire")
		sfx("unlock", nil, 1, 0.6)
		Effects.shake(1.2, d.pos, 120)
	end
end

-- Enemy area attack warning: the inner disc fills the outer ring, then it lands.
handlers.telegraph = function(d)
	local base = CFrame.new(d.pos + UP * 0.32) * FLAT
	local diameter = d.radius * 2
	local outer = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, diameter, diameter), CFrame = base, Color = Color3.fromRGB(255, 60, 60), Transparency = 0.78 })
	local inner = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.16, 0.5, 0.5), CFrame = base, Color = Color3.fromRGB(255, 90, 60), Transparency = 0.45 })
	tween(inner, d.delay, { Size = Vector3.new(0.16, diameter, diameter) }, Enum.EasingStyle.Linear)
	task.delay(d.delay, function()
		outer:Destroy()
		inner.Color = Color3.fromRGB(255, 230, 200)
		tween(inner, 0.25, { Transparency = 1 })
		Debris:AddItem(inner, 0.3)
		colorPuff(d.pos + UP, Color3.fromRGB(255, 140, 80), 30, 22)
		sfx("slam", d.pos, 0.7, 0.8)
		Effects.shake(0.9, d.pos, d.radius * 3)
	end)
end

-- Sent only to the player the lobby portal has just moved (PortalService).
handlers.portal = function()
	sfx("portal", nil, 1, 0.6)
end

-- Sent to everyone when a player steps through the lobby portal: the portal flares, and the others hear it there.
handlers.portalFlash = function(d)
	Portal.flash()
	local where = Portal.position()
	if where and d.player ~= Players.LocalPlayer then
		sfx("portal", where, 1, 0.5)
	end
end

-- Coins for a defeat, sent only to the player who earned them: "+4" and a coin rising where the enemy fell.
handlers.coins = function(d)
	local a = at(d.pos + Vector3.new(0, 2.2, 0), 1.4)
	local scale = math.clamp(workspace.CurrentCamera.ViewportSize.Y / 720, 0.8, 1.8)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(120 * scale, 34 * scale)
	gui.AlwaysOnTop = true
	gui.LightInfluence = 0
	local coin = Instance.new("ImageLabel")
	coin.BackgroundTransparency = 1
	coin.Image = Images.icon_coin.id
	coin.Size = UDim2.fromScale(0.28, 1)
	coin.Position = UDim2.fromScale(0.14, 0)
	coin.Parent = gui
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0.46, 0)
	label.Size = UDim2.fromScale(0.54, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = "+" .. tostring(d.amount)
	label.TextColor3 = Color3.fromRGB(255, 214, 96)
	label.TextStrokeColor3 = Color3.new(0, 0, 0)
	label.TextStrokeTransparency = 0.25
	label.Parent = gui
	gui.Parent = a
	tween(gui, 1.2, { StudsOffset = Vector3.new(0, 3.5, 0) })
	task.delay(0.7, function()
		tween(label, 0.5, { TextTransparency = 1, TextStrokeTransparency = 1 })
		tween(coin, 0.5, { ImageTransparency = 1 })
	end)
	sfx("coin", nil, vary(), 0.4)
end

---------------------------------------------------------------- Spells Market behaviors and modifiers
-- Plain looks: a library stage where the element has one, otherwise parts and emitter(). Each temporary part is
-- removed by Debris or by the event that ends its effect (orbEnd, beamEnd, rainEnd, poolEnd).

-- A flat ring on the ground that grows (or, with to < from, closes in) and fades.
local function ripple(pos, color, from, to, alpha, life, name)
	local disc = newPart({ Name = name or "Ripple", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, from, from), Color = color, Transparency = alpha, CFrame = CFrame.new(pos + UP * 0.3) * FLAT })
	tween(disc, life, { Size = Vector3.new(0.2, to, to), Transparency = 1 })
	Debris:AddItem(disc, life + 0.1)
end

-- A ground circle that stays until released (rain, pool); the backup Debris covers an end event that never arrives.
local function heldCircle(pos, radius, color, life, name)
	local disc = newPart({ Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 1, 1), Color = color, Transparency = 0.7, CFrame = CFrame.new(pos + UP * 0.3) * FLAT })
	tween(disc, 0.3, { Size = Vector3.new(0.2, radius * 2, radius * 2) })
	Debris:AddItem(disc, life + 2)
	return disc
end

local function release(disc)
	tween(disc, 0.3, { Transparency = 1 })
	Debris:AddItem(disc, 0.4)
end

handlers.nova = function(d)
	local element = elementOf(d.element)
	ripple(d.pos, element.color, 2, d.radius * 2, 0.3, 0.45, "Nova")
	ripple(d.pos, element.color2, 1, d.radius * 1.7, 0.5, 0.35)
	if not play(d.element, "Burst", CFrame.new(d.pos + UP), d.radius / 10 * 0.8) then
		for i = 1, 5 do
			puff(d.element, d.pos + ring(i, 5, d.radius, 0.4, 0.9) + UP, 8)
		end
	end
	sfx("burst", d.pos, vary(), 0.6, d.element)
	Effects.shake(0.5, d.pos, 60)
end

handlers.wave = function(d)
	local element = elementOf(d.element)
	local stage = stageOf(d.element, "Wave")
	local wall = newPart({ Name = "Wave", Size = Vector3.new(d.width, 4.5, 0.8), Color = element.color, Transparency = stage and 0.85 or 0.6, CFrame = CFrame.lookAt(d.origin, d.origin + d.dir) })
	if stage then
		dress(stage, wall, 1) -- the library's wave rides the wall
	else
		emitter(wall, d.element, 40)
	end
	local time = d.length / d.speed
	tween(wall, time, { CFrame = CFrame.lookAt(d.origin + d.dir * d.length, d.origin + d.dir * (d.length + 1)) }, Enum.EasingStyle.Linear)
	task.delay(time, function()
		tween(wall, 0.25, { Transparency = 1 })
		for _, e in wall:GetDescendants() do
			if e:IsA("ParticleEmitter") then
				e.Enabled = false
			end
		end
	end)
	Debris:AddItem(wall, time + 1.5)
	sfx("vortex", d.origin, 1.2, 0.4, d.element)
end

-- An orb flies like a projectile (the same update loop, keyed "o"..id), and pulses a ring of its radius.
handlers.orb = function(d)
	local element = elementOf(d.element)
	local ball = newPart({ Name = "Orb", Shape = Enum.PartType.Ball, Size = Vector3.one * 2.4, Color = element.color:Lerp(Color3.new(1, 1, 1), 0.3), Position = d.origin, Transparency = 0.1 })
	local bolt = stageOf(d.element, "Bolt")
	if bolt then
		dress(bolt, ball, 1.4)
	else
		emitter(ball, d.element, 35)
	end
	local light = Instance.new("PointLight")
	light.Color = element.color
	light.Range = 14
	light.Brightness = 2
	light.Parent = ball
	local key = "o" .. d.id
	projectiles[key] = { part = ball, pos = d.origin, offset = Vector3.zero, flown = 0, dir = d.dir, speed = d.speed, left = d.range }
	sfx("vortex", ball, 1.1, 0.35, d.element)
	task.spawn(function()
		while true do
			task.wait(d.pulse)
			local o = projectiles[key]
			if not o then
				return
			end
			local pos = o.part.Position
			local shell = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Color = element.color2, Position = pos, Transparency = 0.6 })
			tween(shell, 0.35, { Size = Vector3.one * d.radius * 2, Transparency = 1 })
			Debris:AddItem(shell, 0.45)
			sfx("impact", pos, 1.3, 0.2, d.element)
		end
	end)
end

handlers.orbEnd = function(d)
	local o = projectiles["o" .. d.id]
	if o then
		projectiles["o" .. d.id] = nil
		o.part.Position = d.pos
		retireProjectile(o)
		puff(d.element, d.pos, 10)
	end
end

-- The beam is drawn from the caster's wand tip along dir, re-anchored every frame (Effects.update): a Roblox Beam
-- between two attachments, and a ball at the tip that grows through the charge. ponytail: it does not stop at walls
-- as the server's ray does; add a raycast in update if a wall shows it passing through.
local function endBeam(id)
	local b = beams[id]
	if not b then
		return
	end
	beams[id] = nil
	b.a:Destroy()
	b.b:Destroy()
	tween(b.ball, 0.2, { Size = Vector3.one * 0.2, Transparency = 1 })
	Debris:AddItem(b.ball, 0.3)
end

handlers.beam = function(d)
	local element = elementOf(d.element)
	local char = d.player and d.player.Character
	if not char then
		return
	end
	local function holder()
		return newPart({ Transparency = 1, Size = Vector3.one * 0.2 })
	end
	local a, b = holder(), holder()
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent = a
	a1.Parent = b
	local line = Instance.new("Beam")
	line.Attachment0 = a0
	line.Attachment1 = a1
	line.Width0 = d.width
	line.Width1 = d.width
	line.Color = ColorSequence.new(element.color2, element.color)
	line.LightEmission = 0.3
	line.Transparency = NumberSequence.new(0.15)
	line.FaceCamera = true
	line.Segments = 1
	line.Enabled = false
	line.Parent = a
	local ball = newPart({ Name = "BeamBall", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.3, Color = element.color:Lerp(Color3.new(1, 1, 1), 0.15), Transparency = 0.25 })
	tween(ball, d.charge, { Size = Vector3.one * math.max(d.width * 1.1, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	local stage = stageOf(d.element, "Beam")
	if stage then
		dress(stage, ball, 1) -- the library's muzzle glow rides the charge ball
	else
		emitter(ball, d.element, 25)
	end
	beams[d.id] = { owner = d.player, char = char, dir = d.dir, length = d.length, ball = ball, a = a, b = b }
	sfx("cast", ball, 0.7, 0.5, d.element)
	task.delay(d.charge, function()
		if not beams[d.id] then
			return -- an early beamEnd (or a dead caster) came first
		end
		line.Enabled = true
		sfx("burst", ball, 1.3, 0.3, d.element)
	end)
	task.delay(d.charge + d.duration + 2, endBeam, d.id) -- backup for a beamEnd that never arrives
end

handlers.beamEnd = function(d)
	endBeam(d.id)
end

-- A circle marks the spot, a meteor falls onto it over `delay`; the server's meteor burst then lands (handlers.burst).
handlers.meteor = function(d)
	local element = elementOf(d.element)
	local base = CFrame.new(d.pos + UP * 0.32) * FLAT
	local diameter = d.radius * 2
	local outer = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, diameter, diameter), CFrame = base, Color = element.color, Transparency = 0.8 })
	local inner = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.16, 0.5, 0.5), CFrame = base, Color = element.color2, Transparency = 0.5 })
	tween(inner, d.delay, { Size = Vector3.new(0.16, diameter, diameter) }, Enum.EasingStyle.Linear)
	play(d.element, "Ground", CFrame.new(d.pos + UP * 0.2), d.radius / 10)
	local rock = newPart({ Name = "Meteor", Shape = Enum.PartType.Ball, Size = Vector3.one * math.clamp(d.radius * 0.5, 3, 7), Color = element.color, Position = d.pos + Vector3.new(0, 70, 0) })
	-- the falling body: the element's Strike stage, else its Bolt stage, else plain particles
	local strike, bolt = stageOf(d.element, "Strike"), stageOf(d.element, "Bolt")
	if strike then
		dress(strike, rock, 1)
	elseif bolt then
		dress(bolt, rock, 1.2)
	else
		emitter(rock, d.element, 50)
	end
	tween(rock, d.delay, { Position = d.pos + UP * 2 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(outer, d.delay + 0.05)
	Debris:AddItem(inner, d.delay + 0.05)
	Debris:AddItem(rock, d.delay + 0.05)
	sfx("cast", d.pos, 0.7, 0.5, d.element)
end

handlers.rain = function(d)
	local element = elementOf(d.element)
	rains[d.id] = heldCircle(d.pos, d.radius, element.color, d.duration, "RainCircle")
	play(d.element, "Ground", CFrame.new(d.pos + UP * 0.2), d.radius / 10)
	sfx("cast", d.pos, 0.9, 0.4, d.element)
end

handlers.rainEnd = function(d)
	local disc = rains[d.id]
	if disc then
		rains[d.id] = nil
		release(disc)
	end
end

handlers.drop = function(d)
	local element = elementOf(d.element)
	if not play(d.element, "Strike", CFrame.new(d.pos), d.radius / 4) then -- the library's bolt from the sky
		local streak = newPart({ Name = "Drop", Size = Vector3.new(0.35, 12, 0.35), Color = element.color2, Position = d.pos + Vector3.new(0, 18, 0), Transparency = 0.2 })
		tween(streak, 0.14, { Position = d.pos + Vector3.new(0, 6, 0), Transparency = 1 }, Enum.EasingStyle.Linear)
		Debris:AddItem(streak, 0.2)
		if not play(d.element, "Impact", CFrame.new(d.pos + UP * 0.5), d.radius / 5) then
			puff(d.element, d.pos + UP * 0.5, 5)
		end
	end
	ripple(d.pos, element.color, 0.5, d.radius * 2, 0.4, 0.25)
	sfx("impact", d.pos, vary() * 1.3, 0.2, d.element)
end

handlers.shards = function(d)
	local element = elementOf(d.element)
	ripple(d.from, element.color2, 1, 5, 0.4, 0.25, "Shard")
	for _, point in d.points do
		ripple(point, element.color2, 0.5, 3, 0.3, 0.3, "Shard")
		arc(d.from + UP, point + UP, element.color2, 0.8, 0.35, 0.25)
		if not play(d.element, "Impact", CFrame.new(point + UP), 0.5) then
			puff(d.element, point + UP, 8)
		end
	end
	sfx("impact", d.from, 1.4, 0.35, d.element)
end

handlers.pool = function(d)
	local element = elementOf(d.element)
	local disc = heldCircle(d.pos, d.radius, element.color, d.duration, "Pool")
	local pe = emitter(at(d.pos + UP * 0.5, d.duration + 2), d.element, 12)
	play(d.element, "Ground", CFrame.new(d.pos + UP * 0.2), d.radius / 10)
	pools[d.id] = { disc = disc, pe = pe }
end

handlers.poolEnd = function(d)
	local pool = pools[d.id]
	if pool then
		pools[d.id] = nil
		pool.pe.Enabled = false
		release(pool.disc)
	end
end

handlers.gravity = function(d)
	local element = elementOf(d.element)
	ripple(d.pos, element.color2, d.radius * 2, 1, 0.4, 0.5, "GravitySwirl") -- closes in on the point
	ripple(d.pos, element.color, d.radius * 1.4, 1, 0.6, 0.4, "GravitySwirl")
	puff(d.element, d.pos + UP, 12)
	sfx("vortex", d.pos, 1.3, 0.4, d.element)
end

-- Mana flies back from the hit to the caster.
handlers.siphon = function(d)
	local char = d.player and d.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local color = elementOf(d.element).color2
	for i = 1, 3 do
		local orb = newPart({ Name = "SiphonWisp", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.7, Color = color, Position = d.from + UP * 1.5 + ring(i, 3, 1.5, 0.5, 1) })
		task.delay((i - 1) * 0.08, tween, orb, 0.4, { Position = root.Position + UP, Size = Vector3.one * 0.2 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(orb, 0.6)
	end
end

function Effects.handle(kind, data)
	local handler = handlers[kind]
	if handler and type(data) == "table" then
		handler(data)
	end
end

-- Called once per frame by the client script.
function Effects.update(dt)
	for id, p in pairs(projectiles) do
		local step = p.speed * dt
		p.left -= step
		if p.left <= 0 then
			projectiles[id] = nil
			retireProjectile(p)
		else
			-- along the server's line, plus what is left of the offset to the wand's tip
			p.pos += p.dir * step
			p.flown += step
			local away = 1 - math.clamp(p.flown / TIP_JOIN, 0, 1)
			p.part.Position = p.pos + p.offset * (away * away)
		end
	end

	for _, v in pairs(vortexes) do
		v.angle += v.speed * dt
		v.hub.CFrame = v.base * CFrame.Angles(0, v.angle, 0)
	end

	for id, b in pairs(beams) do
		local hum = b.char:FindFirstChildOfClass("Humanoid")
		if not b.char.Parent or b.owner.Character ~= b.char or not hum or hum.Health <= 0 then
			endBeam(id) -- the caster died or respawned: the server's beamEnd comes at its next tick, this is sooner
			continue
		end
		local tip = b.char:FindFirstChild("Wand") and b.char.Wand:FindFirstChild("Tip")
		local root = b.char:FindFirstChild("HumanoidRootPart")
		local from = tip and tip.Position or (root and root.Position + UP + b.dir * 2)
		if from then
			b.ball.Position = from
			b.a.Position = from
			b.b.Position = from + b.dir * b.length
		end
	end

	if shake > 0 then
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			if shake > 0.02 then
				hum.CameraOffset = Vector3.new(math.random() - 0.5, math.random() - 0.5, 0) * 2 * shake
				shake *= math.max(0, 1 - dt * 9)
			else
				shake = 0
				hum.CameraOffset = Vector3.zero
			end
		end
	end
end

return Effects
