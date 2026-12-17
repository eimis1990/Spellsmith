-- All visual and audio feedback. Effects are composed the same way spells are:
-- behavior handlers (projectile / burst / vortex) draw the shape, the element supplies color,
-- particles and a flair, and modifier handlers (chain / echo) add their own layer. The spell's tier adds its weight
-- on top (SpellImpact: the physical sound layers, the shake, the screen, the broken ground; wiki/concepts/spell-tiers.md).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Defs = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("SpellDefinitions"))
local Gestures = require(script.Parent:WaitForChild("CastGestures"))
local Teleport = require(script.Parent:WaitForChild("Teleport"))
local player = Players.LocalPlayer

local GroundImpact = require(script.Parent:WaitForChild("GroundImpact"))
local GroundSurface = require(script.Parent:WaitForChild("GroundSurface"))
local GroundBreak = require(script.Parent:WaitForChild("GroundBreak"))
local CameraFX = require(script.Parent:WaitForChild("CameraFX"))
local Impact = require(script.Parent:WaitForChild("SpellImpact"))
local Spectacle = require(script.Parent:WaitForChild("Spectacle")) -- the mythic spells' big effects
local Factory = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("SpellFactory"))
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

-- Sound effects: stretches of generated sound sheets (AudioAssets, wiki/concepts/audio.md). Spell sounds come in one
-- version per element (cast_Frost); an element without its own borrows Fire's, re-pitched by its STYLE.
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
	-- the Spells Market elements: built-in textures, for their plain looks where the library has no stage
	Earth = { texture = SMOKE, accel = Vector3.new(0, -14, 0), speed = NumberRange.new(3, 8), life = NumberRange.new(0.4, 0.9), size = 2, pitch = 0.75, spin = 4 },
	Wind = { texture = SPARKLES, accel = Vector3.zero, speed = NumberRange.new(8, 18), life = NumberRange.new(0.3, 0.6), size = 1.2, pitch = 1.5, spin = 8 },
	Water = { texture = SPARKLES, accel = Vector3.new(0, -12, 0), speed = NumberRange.new(4, 10), life = NumberRange.new(0.5, 1), size = 1.4, pitch = 1.1, spin = 4 },
	Nature = { texture = SPARKLES, accel = Vector3.new(0, 3, 0), speed = NumberRange.new(3, 8), life = NumberRange.new(0.5, 1), size = 1.4, pitch = 1, spin = 4.5 },
	Light = { texture = SPARKLES, accel = Vector3.new(0, 6, 0), speed = NumberRange.new(4, 11), life = NumberRange.new(0.4, 0.8), size = 1.1, pitch = 1.5, spin = 6 },
	Shadow = { texture = SMOKE, accel = Vector3.new(0, 4, 0), speed = NumberRange.new(2, 7), life = NumberRange.new(0.5, 1), size = 2.2, pitch = 0.7, spin = 3.5 },
	Arcane = { texture = SPARKLES, accel = Vector3.zero, speed = NumberRange.new(5, 12), life = NumberRange.new(0.35, 0.8), size = 1.3, pitch = 1.2, spin = 7 },
}
local DEFAULT_STYLE = { texture = SPARKLES, accel = Vector3.zero, speed = NumberRange.new(4, 10), life = NumberRange.new(0.3, 0.7), size = 1.3, pitch = 1, spin = 5 }

local projectiles = {} -- [id] = { part, dir, speed, left, loop (an orb's hum) }
local vortexes = {} -- [id] = { hub, disc, base, angle, speed, alive }
local beams = {} -- [id] = { owner, char, dir, length, ball, a, b, line, across, lineLength, rates, charging, loop }
local rains = {} -- [id] = { disc = ground circle, loop = its patter }
local pools = {} -- [id] = { disc, pe, host }
local meshes = {} -- [mesh part] = how it rides its host (ride)
local stamps = setmetatable({}, { __mode = "k" })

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

-- `dir` turned towards `want` (both unit) by at most `most` radians, as SpellService's swing: a seeking bolt's and a
-- swinging beam's turn, followed here as the server makes it.
local function swing(dir, want, most)
	local angle = math.acos(math.clamp(dir:Dot(want), -1, 1))
	if angle < 1e-3 then
		return want
	end
	local turned = dir:Lerp(want, math.min(1, most / angle))
	return turned.Magnitude > 1e-3 and turned.Unit or dir
end

-- The sheets in the order a name is looked for: the fourth first (2026-12-12: the heavier spell sounds, which take the
-- place of the same names on the others, and the tier layers), then the first (spells, the interface), the second
-- (coins, swaps, levels, the item reveal), the third (the Spells Market's elements and behaviors, the learned reveals).
-- The fifth (2026-12-14) holds the ten mythic spells' signature cues and the stun's sound; its names are its own. The
-- sixth (2026-12-15) is looked in before all: its coin takes the place of the second's, and it has the coins' burst and
-- jackpot and the tower gates' pass and bump.
local SHEETS = { { Audio.sheet6, Audio.regions6 }, { Audio.sheet4, Audio.regions4 }, { Audio.sheet, Audio.regions }, { Audio.sheet2, Audio.regions2 },
	{ Audio.sheet3, Audio.regions3 }, { Audio.sheet5, Audio.regions5 } }

local function find(name) -- a sound's stretch and its sheet, or nil
	for _, s in SHEETS do
		local span = s[2] and s[2][name]
		if span then
			return span, s[1]
		end
	end
	return nil, nil
end

-- reach: how far from the listener (the camera) a sound in the world stays at full loudness. A cast at the wand needs
-- little; a landing 30-60 studs ahead of a camera 15 behind the player needs much more, or the payoff plays 10-15 dB
-- under the wind-up (the default Inverse roll-off halves it every doubling). InverseTapered fades it out smoothly by
-- 8 times that distance instead of cutting it.
local function newSound(span, sheet, volume, pitch, reach)
	local sound = Instance.new("Sound")
	sound.SoundId = sheet
	sound.PlaybackRegionsEnabled = true
	sound.PlaybackRegion = NumberRange.new(span[1], span[2])
	sound.Volume = volume or 0.5
	sound.PlaybackSpeed = pitch
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = reach or 14
	sound.RollOffMaxDistance = math.max(160, (reach or 14) * 8)
	sound.SoundGroup = Impact.group
	return sound
end

-- Plays a sound from the sheets: at a position (3D), on an instance, or flat (nil). elementId picks name_<element>,
-- the element's own version, before name; an element with neither borrows Fire's. reach: newSound's.
local function sfx(name, where, pitch, volume, elementId, reach)
	pitch = pitch or 1
	local span, sheet = nil, nil
	if elementId then
		span, sheet = find(name .. "_" .. elementId)
	end
	if not span then
		span, sheet = find(name)
	end
	if not span and elementId then
		span, sheet = find(name .. "_Fire")
		pitch *= styleOf(elementId).pitch / styleOf("Fire").pitch
	end
	if not span then
		return nil
	end
	local sound = newSound(span, sheet, volume, pitch, reach)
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

-- A sound looping over its stretch on `where`, a part it goes with, until the caller hushes it. It fades in over
-- 0.1 s: a loop starts partway through its wave.
local function sfxLoop(name, where, volume)
	local span, sheet = find(name)
	if not span then
		return nil
	end
	local sound = newSound(span, sheet, 0, 1)
	sound.LoopRegion = sound.PlaybackRegion
	sound.Looped = true
	sound.Parent = where
	sound:Play()
	tween(sound, 0.1, { Volume = volume or 0.5 })
	return sound
end

-- Fades a sound out over 0.15 s, for a loop cut off mid-wave clicks, and removes it. A sound that never started (nil)
-- or has already gone is left alone.
local function hush(sound)
	if sound and sound.Parent then
		tween(sound, 0.15, { Volume = 0 })
		Debris:AddItem(sound, 0.2)
	end
end

-- The pitch at which `name` lasts `seconds`, kept within 0.7-1.5 so it still sounds like itself: a beam's charge that
-- peaks as it fires, a meteor's fall that ends as it lands.
local function fit(name, seconds)
	local span = find(name)
	return span and math.clamp((span[2] - span[1]) / seconds, 0.7, 1.5) or 1
end

do -- load the sheets once at start, so the first sound of each kind plays on time
	local sheets = {}
	for _, s in SHEETS do
		local sheet = Instance.new("Sound")
		sheet.Name = "SpellsmithSoundSheet"
		sheet.SoundId = s[1]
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
-- The stage format is on wiki/entities/vfx-library.md. No code here names a pack piece: only sets and stages.

-- SpellsmithVFX.<name>.<name>...: a set or a stage of the library, or nil.
local function library(...)
	VFX = VFX or ReplicatedStorage:FindFirstChild("SpellsmithVFX") -- in case it had not replicated when this loaded
	local node = VFX
	for _, name in { ... } do
		node = node and node:FindFirstChild(name)
	end
	return node
end

local function stageOf(elementId, name, spellId)
	return (spellId and library("Signatures", spellId, name)) or library("Spells", elementId, name)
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

-- Where a stage's mesh is this frame, from its age: on its host, spun about the host's up axis, risen, grown and faded.
local function animate(r, now)
	local age = now - r.born
	local t = r.life > 0 and math.min(age / r.life, 1) or 0
	local size = r.size * (1 + (r.grow - 1) * t)
	if r.mesh then
		r.mesh.Scale = size
	else
		r.part.Size = size
	end
	r.part.CFrame = r.host.CFrame * CFrame.Angles(0, r.spin * age, 0) * CFrame.new(r.offset + UP * r.rise * t) * r.turn
	local alpha = r.alpha + (r.fadeTo - r.alpha) * t
	if age < r.fadeIn then
		alpha = 1 + (alpha - 1) * age / r.fadeIn
	end
	r.part.Transparency = alpha
end

-- Sets a stage's mesh (a MeshPart, or a Part with a SpecialMesh) on its host, k times its size, at the host's CFrame
-- times its Offset and in its own turn. It rides the host as Effects.update animates it, so it follows a moving host
-- (a bolt, a beam's end) as well as a still one. Returns its life: 0 stays while the host exists.
local function ride(m, host, k, color)
	local mesh = m:FindFirstChildOfClass("SpecialMesh")
	local file = mesh and mesh.MeshType == Enum.MeshType.FileMesh and mesh -- a file mesh takes its size from Scale
	local r = {
		part = m, host = host, mesh = file, born = os.clock(), turn = m.CFrame.Rotation, alpha = m.Transparency,
		size = (file and file.Scale or m.Size) * k, offset = (m:GetAttribute("Offset") or Vector3.zero) * k,
		life = m:GetAttribute("Life") or 0.6, grow = m:GetAttribute("Grow") or 1, spin = math.rad(m:GetAttribute("Spin") or 0),
		rise = (m:GetAttribute("Rise") or 0) * k, fadeIn = m:GetAttribute("FadeIn") or 0, fadeTo = m:GetAttribute("FadeTo") or 1,
	}
	m.Anchored = true
	if color then
		m.Color = color
		if mesh then
			mesh.VertexColor = Vector3.new(color.R, color.G, color.B)
		end
	end
	meshes[m] = r
	animate(r, r.born)
	return r.life
end

-- Copies a stage's children into `part`, scaled by k, and plays its one-shot emitters (EmitCount, after EmitDelay);
-- the others run while the part exists. Its meshes ride the part, and its lights keep their colour and reach k times
-- as far. A stage with Tint takes the colours of the element elementId. With `only`, just the children that carry
-- that attribute are copied (a Lingering pool takes a Vortex's Floor). Returns how long the one-shots and the meshes
-- with a life take to finish.
local function dress(stage, part, k, elementId, only)
	if stage:GetAttribute("SignatureId") then
		part:SetAttribute("SignatureId", stage:GetAttribute("SignatureId"))
	end
	local tint = stage:GetAttribute("Tint") and elementId and elementOf(elementId)
	local longest = 0
	for _, child in stage:GetChildren() do
		if only and not child:GetAttribute(only) then
			continue
		end
		local copy = child:Clone()
		local all = copy:GetDescendants()
		table.insert(all, copy)
		for _, d in all do
			if d:IsA("Attachment") then
				d.Position *= k
			elseif d:IsA("ParticleEmitter") then
				if k ~= 1 then
					scaleEmitter(d, k)
				end
				if tint then
					d.Color = ColorSequence.new(tint.color2, tint.color)
				end
			elseif d:IsA("PointLight") then
				d.Range *= k
			end
		end
		if copy:IsA("BasePart") then
			longest = math.max(longest, ride(copy, part, k, tint and tint.color))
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

-- Plays a stage once at a CFrame, in an invisible part the size of its Volume (times k) named `name` (else the
-- stage's). False if there is no stage.
local function playStage(stage, cf, k, elementId, name)
	if not stage then
		return false
	end
	k = k or 1
	local host = newPart({ Name = name or stage.Name, Transparency = 1, Size = (stage:GetAttribute("Volume") or Vector3.one) * k, CFrame = cf })
	Debris:AddItem(host, dress(stage, host, k, elementId) + 0.3)
	return host
end

local function play(elementId, name, cf, k, spellId)
	return playStage(stageOf(elementId, name, spellId), cf, k, elementId)
end

-- Stops what a dressed part shows: its emitters and lights go out and its meshes go. Returns how long the particles
-- already out take to fade.
local function stop(part)
	local linger = 0
	for _, d in part:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			d.Enabled = false
			linger = math.max(linger, d.Lifetime.Max)
		elseif d:IsA("PointLight") then
			d.Enabled = false
		elseif d:IsA("BasePart") then
			d:Destroy()
		end
	end
	return linger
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

-- `drawn`: the element's library stage drew this moment (a burst, a storm tick). An element without a flair of its own
-- then adds nothing: its generic puff was made for elements without stages, and over theirs it is a bright blot.
local function flair(elementId, pos, radius, drawn)
	local fn = FLAIR[elementId]
	if fn then
		fn(pos, radius)
	elseif not drawn then
		puff(elementId, pos + UP, 24) -- unknown element: generic particles in its colors
	end
end

---------------------------------------------------------------- feedback

-- A shake of the old scale (0.35 a hit taken, 1.2 the boss's death) through CameraFX's trauma; without a position it
-- is felt here (a hit on this player), with a flinch of the view.
function Effects.shake(amount, pos, range)
	if pos then
		CameraFX.shakeAt(amount * 0.6, pos, range)
	else
		CameraFX.trauma(amount * 0.6)
		CameraFX.kick(-amount * 3, (math.random() - 0.5) * amount * 4, 0.03, 0.25)
	end
end

-- An interface sound, at 0.45 unless UI_VOLUME names it: the swap of one carried item for the other plays at 1.0
-- since 2026-12-12 (the owner found it hard to hear). The same sound asked for twice within UI_GAP is one press heard
-- twice (ButtonSounds clicks every button, and some buttons' code clicks too), so it plays once.
local UI_VOLUME = { swap = 1.0, enchant = 0.7, enchant_look = 0.8 } -- the forge's two (since 2026-12-16) a little louder
local UI_GAP = 0.06
local lastUi = {}
function Effects.ui(name)
	local now = os.clock()
	if now - (lastUi[name] or -1) < UI_GAP then
		return
	end
	lastUi[name] = now
	sfx(name, nil, 1, UI_VOLUME[name] or 0.45)
end

-- tier 4 and 5 numbers come in bigger and settle to their size (a pop), so a heavy hit reads as one
local function damageNumber(pos, dmg, color, small, resisted, tier)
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
	local heavy = not small and (tier or 1) >= 4
	local textSize = math.floor((small and 15 or math.clamp(17 + dmg * 0.3, 19, 36) * (heavy and 1.25 or 1)) * scale)
	label.TextSize = textSize
	if heavy then -- room for the bigger number, which comes in at 1.7 times its size and settles
		gui.Size = UDim2.fromOffset(gui.Size.X.Offset * 1.6, gui.Size.Y.Offset * 1.6)
		label.TextSize = math.floor(textSize * 1.7)
		tween(label, 0.16, { TextSize = textSize }, Enum.EasingStyle.Back)
	end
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

-- Played instantly for the local caster, and from the server "cast" event for everyone else. tier: the spell's (a
-- heavier spell adds a deep launch under the element's cast, and kicks its caster's view).
function Effects.castFeedback(char, elementId, behaviorId, tier)
	local element = elementOf(elementId)
	local wand = char:FindFirstChild("Wand")
	local tip = wand and wand:FindFirstChild("Tip")
	local at = tip and tip.Position or (char:GetPivot().Position + UP)
	sfx("cast", at, vary(), 0.42 + 0.04 * (tier or 1), elementId)
	Impact.cast(tier or 1, at, char == player.Character)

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

-- One of the sound sheets' sounds at a point in the world, for other modules (the shield's).
function Effects.sound(name, position, pitch, volume)
	sfx(name, position, pitch, volume)
end

-- The teleport (Teleport.luau): a violet puff and the whoosh as the wizard rises, a puff where they appear (for
-- anyone's teleport), and for the one who teleported, the feel of being thrown forward (teleportFeel).
local TELEPORT = Color3.fromRGB(176, 120, 255)
function Effects.teleportOut(position)
	colorPuff(position - UP * 1.5, TELEPORT, 16, 8)
	sfx("dash", position, 0.8, 0.5)
end

function Effects.teleportIn(position)
	colorPuff(position - UP * 1.5, TELEPORT, 18, 10)
end

-- The local player has just teleported: the camera glides from where they were to where they are instead of cutting
-- (for 0.24 s a render step right after the camera script's moves the camera back by the rest of the way, easing to
-- nothing; the camera script's own state is untouched); the view widens and springs back; a blur and a violet wash
-- pulse over the screen and clear; a higher whoosh plays where they land.
local warpBlur, warpGrade
local GLIDE = 0.24
function Effects.teleportFeel(hum, root, from)
	local camera = workspace.CurrentCamera
	local back = from - root.Position -- the way back to where the camera's subject was
	local start = os.clock()
	pcall(RunService.UnbindFromRenderStep, RunService, "TeleportGlide")
	RunService:BindToRenderStep("TeleportGlide", Enum.RenderPriority.Camera.Value + 1, function()
		local k = math.clamp((os.clock() - start) / GLIDE, 0, 1)
		local cam = workspace.CurrentCamera
		if cam and cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CFrame = cam.CFrame + back * (1 - k) ^ 3
		end
		if k >= 1 then
			RunService:UnbindFromRenderStep("TeleportGlide")
		end
	end)
	tween(camera, 0.07, { FieldOfView = 86 })
	task.delay(0.08, function()
		tween(camera, 0.4, { FieldOfView = 70 })
	end)
	if not warpBlur or not warpBlur.Parent then
		warpBlur = Instance.new("BlurEffect")
		warpBlur.Name = "TeleportBlur"
		warpBlur.Size = 0
		warpBlur.Parent = camera
		warpGrade = Instance.new("ColorCorrectionEffect")
		warpGrade.Name = "TeleportWash"
		warpGrade.Parent = camera
	end
	warpBlur.Size = 18
	tween(warpBlur, 0.32, { Size = 0 })
	warpGrade.TintColor = Color3.fromRGB(214, 188, 255)
	warpGrade.Brightness = 0.14
	warpGrade.Saturation = -0.15
	tween(warpGrade, 0.4, { TintColor = Color3.new(1, 1, 1), Brightness = 0, Saturation = 0 })
	sfx("dash", root.Position, 1.25, 0.45)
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

Impact.init({ sfx = sfx, fit = fit, elementOf = elementOf, folder = folder })
-- The mythic spells' own shows (Spectacle.luau, Spectacles.luau) play on top of what the handlers below draw, at the
-- moments those handlers mark. Their particles are the library's stages and their chips the ground's.
Spectacle.init({
	folder = folder,
	stage = function(elementId, name, cf, k)
		play(elementId, name, cf, k)
	end,
	chips = function(pos, radius, count)
		GroundImpact.emit(folder, pos, radius, count)
	end,
})

local handlers = {}

handlers.teleport = function(d) -- another player's teleport, passed on by the server
	if d.player ~= player and typeof(d.from) == "CFrame" and typeof(d.to) == "Vector3" then
		Teleport.remote(d.player and d.player.Character, d.from, d.to, Gestures, Effects)
	end
end

-- The shape numbers of a cast's spell that its cinematic needs (a meteor's delay, a beam's charge), from the factory.
local function shapeOf(d)
	local spell = d.spell and Factory.isValid({ SpellId = d.spell }) and Factory.build({ SpellId = d.spell })
	local b = spell and spell.behavior or {}
	return { behavior = d.behavior, delay = b.delay, radius = b.radius, charge = b.charge }
end

handlers.cast = function(d)
	local char = d.player and d.player.Character
	if d.pose then -- another wizard casting in the endless tower: their spell is theirs alone, only the pose shows here
		if char then
			Gestures.play(char, d.behavior, d.element)
		end
		return
	end
	if d.player ~= player and char then
		Effects.castFeedback(char, d.element, d.behavior, d.tier)
	end
	if d.invoke and char then -- a tier 5 spell: invoked first, cast `invoke` seconds later with its gesture again
		Impact.invoke(d, char, shapeOf(d))
		task.delay(d.invoke, function()
			if char.Parent then
				Gestures.play(char, d.behavior, d.element)
			end
		end)
	end
	-- a Barrage's volley is heard as its bolts appear, when the server sends them: for the caster too
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and d.spell then
		-- a mythic spell's cue (the fifth sheet) is mixed louder than the first ten's, so it plays lower; it is heard as far
		-- as the spell's own landing is
		local mythic = (d.tier or 1) >= 6
		local cue = sfx("sig_" .. d.spell, root, 1, mythic and 0.5 or 0.65, nil, mythic and Impact.TIERS[6].reachSound or nil)
		if cue then cue.Name = "Signature_" .. d.spell end
	end
	if root and d.spell then -- a mythic spell's show round its caster: as it is invoked, and as it is cast
		local function here()
			local feet = GroundSurface.at(root.Position, 3, 0.1)
			local look = typeof(d.aim) == "Vector3" and Vector3.new(d.aim.X - feet.X, 0, d.aim.Z - feet.Z) or Vector3.zero
			if look.Magnitude < 0.1 then
				look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
			end
			return CFrame.lookAt(feet, feet + (look.Magnitude > 0.05 and look.Unit or Vector3.new(0, 0, -1)))
		end
		if d.invoke then
			Spectacle.play(d.spell, "invoke", { cf = here(), duration = d.invoke, element = d.element, player = d.player })
			task.delay(d.invoke, function()
				if root.Parent then
					Spectacle.play(d.spell, "cast", { cf = here(), element = d.element, player = d.player })
				end
			end)
		else
			Spectacle.play(d.spell, "cast", { cf = here(), element = d.element, player = d.player })
		end
	end
	if d.behavior == "Barrage" and root then -- without a root, nil would play it flat for everyone
		sfx("barrage", root, vary(), 0.5)
	end
end

local function retireProjectile(p)
	p.part.Transparency = 1
	Spectacle.stop(p.show) -- a mythic bolt's own look goes with it
	Debris:AddItem(p.part, math.max(stop(p.part), 0.6)) -- let the trail fade out
	hush(p.loop) -- an orb's hum, however it ended: its orbEnd, or its range flown on this client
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
	local bolt = stageOf(d.element, "Bolt", d.spell)
	local ball = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * (fast and 1.1 or 1.7), Color = element.color, Position = d.origin + offset })
	if bolt then
		-- the library's fire, wisp or crackling orb is the body; the solid ball shrinks to a hot core inside it
		ball.Size *= 0.55
		ball.Color = element.color:Lerp(Color3.new(1, 1, 1), 0.35)
		dress(bolt, ball, fast and 0.8 or 1, d.element)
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
	-- a seeking bolt (homing radians a second towards target, an enemy's model or a wizard's character) is steered here
	-- as the server steers it (Effects.update)
	projectiles[d.id] = { part = ball, pos = d.origin, offset = offset, flown = 0, dir = d.dir, speed = d.speed, left = d.range,
		homing = type(d.homing) == "number" and d.homing or nil, target = typeof(d.target) == "Instance" and d.target or nil }
	projectiles[d.id].show = Spectacle.play(d.spell, "bolt", { -- a mythic spell's comet rides the ball
		place = function()
			return CFrame.new(ball.Position)
		end,
		host = ball, holding = true, element = d.element, player = d.player,
	})
end

handlers.projectileEnd = function(d)
	local p = projectiles[d.id]
	if p then
		projectiles[d.id] = nil
		p.part.Position = d.pos
		retireProjectile(p)
	end
	if d.hit then
		local host = play(d.element, "Impact", CFrame.new(d.pos), 1, d.spell)
		Spectacle.play(d.spell, "impact", { cf = CFrame.new(d.pos), element = d.element, player = d.player })
		Impact.land(d, d.pos, 3, 1)
		if (d.tier or 1) >= 4 then
			Impact.hitstop(host, 0.06)
		end
		if not host then
			local element = elementOf(d.element)
			local pop = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 1.5, Color = element.color2, Position = d.pos, Transparency = 0.2 })
			tween(pop, 0.22, { Size = Vector3.one * 6.5, Transparency = 1 })
			Debris:AddItem(pop, 0.3)
			puff(d.element, d.pos, 14)
		end
		sfx("impact", d.pos, vary(), 0.5 + 0.05 * (d.tier or 1), d.element, Impact.TIERS[d.tier or 1].reachSound)
	end
end

-- Also used for Echo impacts (d.echo), drawn slightly smaller and higher pitched.
handlers.burst = function(d)
	local element = elementOf(d.element)
	local scale = d.echo and 0.85 or 1
	-- the library's explosion and a rune flashing on the ground, both drawn for a radius of 10
	local k = d.radius / 10 * scale
	local gPos = GroundSurface.at(d.pos, d.radius * scale, 0.16)
	-- a mythic spell's own blast: the landing itself, a storm's last blast (finale) or an Echo's repeat
	Spectacle.play(d.spell, if d.finale then "finale" elseif d.echo then "echo" elseif d.volatile then "volatile" else "burst",
		{ cf = CFrame.new(gPos), unit = d.radius * scale, element = d.element, player = d.player })
	local drawn = play(d.element, "Burst", CFrame.new(gPos + UP * 0.85), k, d.spell)
	play(d.element, "Ground", CFrame.new(gPos), k, d.spell)
	-- the tier's weight: an echo or a volatile blast carries a little over half of it
	Impact.land(d, gPos, d.radius * scale, (d.echo or d.volatile) and 0.55 or 1)
	if (d.tier or 1) >= 4 and not d.echo then
		Impact.hitstop(drawn, 0.08)
	end
	local sphere = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Color = element.color, Position = gPos + UP * 0.85, Transparency = drawn and 1 or 0.25 })
	tween(sphere, 0.32, { Size = Vector3.one * d.radius * 2 * scale, Transparency = 1 })
	Debris:AddItem(sphere, 0.4)
	local light = Instance.new("PointLight")
	light.Color = element.color
	light.Range = d.radius * 2.5
	light.Brightness = drawn and 1.5 or 4 -- the library's sprites glow themselves; a full flash washes the scene out
	light.Parent = sphere
	if not drawn then
		local shock = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2, 2), Color = element.color2, Transparency = 0.3, CFrame = CFrame.new(gPos + UP * 0.15) * FLAT })
		tween(shock, 0.45, { Size = Vector3.new(0.3, d.radius * 2.3 * scale, d.radius * 2.3 * scale), Transparency = 1 })
		Debris:AddItem(shock, 0.5)
	end
	flair(d.element, d.pos, d.radius * scale, drawn ~= false)
	sfx("burst", d.pos, vary() * (d.echo and 1.25 or 1), (d.echo and 0.45 or 0.62) + 0.04 * (d.tier or 1), d.element, Impact.TIERS[d.tier or 1].reachSound)
end

local function endVortex(id)
	local v = vortexes[id]
	if not v then
		return
	end
	vortexes[id] = nil
	v.alive = false
	Spectacle.stop(v.show)
	tween(v.disc, 0.4, { Transparency = 1 })
	for _, child in ipairs(v.hub:GetDescendants()) do
		if child:IsA("ParticleEmitter") or child:IsA("Trail") or child:IsA("PointLight") then
			child.Enabled = false
		end
	end
	Debris:AddItem(v.disc, 0.5)
	Debris:AddItem(v.hub, 1)
	if v.host then -- the library's storm: stop emitting, let what is in the air fall and fade
		Debris:AddItem(v.host, stop(v.host) + 0.2)
	end
end

handlers.vortexEnd = function(d)
	endVortex(d.id)
end

handlers.vortex = function(d)
	local element, style = elementOf(d.element), styleOf(d.element)
	local r = d.radius
	-- where the library has the element's storm it draws the vortex, and the plain disc and ribbons under it draw
	-- fainter: they still show the storm's edge and its spin, without a bright disc in the element's colour
	local storm, host = stageOf(d.element, "Vortex", d.spell), nil
	local gPos = GroundSurface.at(d.pos, r, 0.18)
	local disc = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 1, 1), Color = element.color, Transparency = storm and 0.95 or 0.8, CFrame = CFrame.new(gPos + UP * 0.06) * FLAT })
	tween(disc, 0.3, { Size = Vector3.new(0.2, r * 2, r * 2) })

	-- An invisible hub spins; ribbons hung on it draw the swirl. Ribbon lifetime is tied to the
	-- spin speed so every element sweeps the same arc and the arms stay readable (no solid wall).
	local hub = newPart({ Transparency = 1, Size = Vector3.new(r * 1.4, 1, r * 1.4), CFrame = CFrame.new(gPos + UP * 1.0) })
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
		ribbon(inner, outer, 0.8, storm and 0.85 or 0.35)
	end
	for i = 1, 3 do -- upright wisps for height
		local angle = i / 3 * math.pi * 2 + 0.5
		local foot = Vector3.new(math.cos(angle) * r * 0.7, -0.8, math.sin(angle) * r * 0.7)
		ribbon(foot, foot + Vector3.new(0, 3.2, 0), 1, storm and 0.9 or 0.5)
	end
	-- the library's storm (drawn for a radius of 12) in a still part over the disc; the ribbons keep showing the spin
	if storm then
		local k = r / 12
		host = newPart({ Name = "Storm", Transparency = 1, Size = (storm:GetAttribute("Volume") or Vector3.one) * k, CFrame = CFrame.new(gPos) })
		dress(storm, host, k, d.element)
		play(d.element, "Ground", CFrame.new(gPos), r / 10, d.spell)
	else
		emitter(hub, d.element, 30)
	end
	local light = Instance.new("PointLight")
	light.Color = element.color
	light.Range = r * 1.5
	light.Brightness = 1.2
	light.Parent = hub
	sfx("vortex", hub, 1, 0.5, d.element, Impact.TIERS[d.tier or 1].reachSound * 0.7)
	Impact.land(d, gPos, r, 0.45) -- the storm opening

	local v = { hub = hub, disc = disc, host = host, base = hub.CFrame, angle = 0, speed = style.spin, alive = true }
	v.show = Spectacle.play(d.spell, "vortex", { cf = CFrame.new(gPos), unit = r, duration = d.duration, holding = true, element = d.element, player = d.player })
	vortexes[d.id] = v
	task.spawn(function()
		for _ = 1, math.floor(d.duration / d.tick) do
			if not v.alive then
				return
			end
			flair(d.element, d.pos, r * 0.8, storm ~= nil)
			task.wait(d.tick)
		end
		endVortex(d.id)
	end)
end

handlers.chain = function(d)
	local element = elementOf(d.element)
	for i = 1, #d.points - 1 do
		arc(d.points[i] + UP, d.points[i + 1] + UP, element.color2, 1.3, 0.5, 0.28)
		if not play(d.element, "Impact", CFrame.new(d.points[i + 1] + UP), 0.6, d.spell) then
			puff(d.element, d.points[i + 1] + UP, 8)
		end
	end
	sfx("zap", d.points[1], vary(), 0.5)
end

-- A wisp flying from `from` to the caster's chest: the library's wisp body (Modifiers.Siphon, Status.DrainWisp) on a
-- small part, else a ball in `color`. Its particles fade out where it arrives.
local function wisp(from, root, body, name, delay, color)
	local orb = newPart({ Name = name, Shape = Enum.PartType.Ball, Size = Vector3.one * 0.7, Color = color or Color3.new(1, 1, 1), Position = from, Transparency = body and 1 or 0 })
	if body then
		dress(body, orb, 1)
	end
	task.delay(delay, function()
		tween(orb, 0.4, { Position = root.Position + UP, Size = Vector3.one * 0.2 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.4)
		Debris:AddItem(orb, stop(orb) + 0.05)
	end)
end

-- Damage numbers and a flash at every hit. A hit whose knockback (Wind) pushed the enemy puffs a gust facing away
-- from the caster, the way the enemy is thrown: the server marks it `knocked`, since the dummy, golems, the Guardian and
-- a pulled enemy are not pushed. A hit of a drain element (Shadow) sends a wisp of life to the caster.
handlers.hits = function(d)
	local element = elementOf(d.element)
	local kind = element.status and element.status.kind
	local knock = kind == "knockback" and library("Status", "Knock")
	local drain = kind == "drain" and library("Status", "DrainWisp")
	local char = d.player and d.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	-- damage numbers are the caster's alone (since 2026-12-12): another player's hits still flash the enemy, but their
	-- numbers would float over walls from anywhere in the server
	local mine = d.player == player
	for _, hit in ipairs(d.hits) do
		if mine then
			damageNumber(hit.pos, hit.dmg, element.color, d.dot, hit.resisted, d.tier)
		end
		if hit.model and hit.model.Parent then
			flash(hit.model)
		end
		if hit.resisted then
			continue -- an enemy that resists an element is untouched by its status
		end
		if knock and hit.knocked then
			local away = root and (hit.pos - root.Position) * Vector3.new(1, 0, 1)
			local facing = away and away.Magnitude > 0.1 and CFrame.lookAt(hit.pos, hit.pos + away) or CFrame.new(hit.pos)
			playStage(knock, facing, 1, nil, "Knock")
		elseif drain and root then -- a killing blow drains too
			wisp(hit.pos, root, drain, "DrainWisp", 0)
		end
	end
end

handlers.death = function(d)
	colorPuff(d.pos, d.color, 26 + d.size * 6, 16)
	sfx("pop", d.pos, d.boss and 0.5 or (1 + math.random() * 0.3), 0.6, nil, 30)
	if d.boss then
		local blast = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 4, Color = d.color, Position = d.pos, Transparency = 0.2 })
		tween(blast, 0.6, { Size = Vector3.one * 50, Transparency = 1 })
		Debris:AddItem(blast, 0.7)
		sfx("burst", d.pos, 0.7, 0.9, "Fire")
		sfx("unlock", nil, 1, 0.6)
		Effects.shake(1.2, d.pos, 120)
	end
end

-- Mission 2's attacks (EnemyBrains.luau) colour their warnings; the ring stays red, the colour of danger.
local KIND_COLOR = {
	shot = Color3.fromRGB(255, 120, 70),
	bloom = Color3.fromRGB(190, 110, 255),
	sporefall = Color3.fromRGB(120, 220, 255),
	nova = Color3.fromRGB(230, 110, 255),
	roots = Color3.fromRGB(150, 210, 90),
	charge = Color3.fromRGB(255, 150, 70),
	-- Mission 3 (EnemyBrains.luau): crystal attacks cyan, spores green, the bats' and the Behemoth's magic lilac
	spines = Color3.fromRGB(110, 225, 255),
	crystalslam = Color3.fromRGB(110, 225, 255),
	shardfall = Color3.fromRGB(150, 230, 255),
	lance = Color3.fromRGB(110, 225, 255),
	shatter = Color3.fromRGB(200, 150, 255),
	cloud = Color3.fromRGB(160, 240, 110),
	snare = Color3.fromRGB(150, 210, 90),
	sonic = Color3.fromRGB(200, 160, 255),
	dive = Color3.fromRGB(200, 160, 255),
	prism = Color3.fromRGB(220, 240, 255),
	-- the endless tower's stages 31 to 60 (EnemyBrains.luau): the Inferno's fire orange, the Glacier's frost pale blue,
	-- the Crypt's soulfire green
	scorch = Color3.fromRGB(255, 140, 60),
	magma = Color3.fromRGB(255, 110, 40),
	meteor = Color3.fromRGB(255, 130, 50),
	inferno = Color3.fromRGB(255, 150, 60),
	flamewave = Color3.fromRGB(255, 120, 45),
	chill = Color3.fromRGB(170, 225, 255),
	frost = Color3.fromRGB(170, 225, 255),
	hail = Color3.fromRGB(190, 235, 255),
	frostnova = Color3.fromRGB(200, 240, 255),
	frostlance = Color3.fromRGB(170, 225, 255),
	soul = Color3.fromRGB(110, 255, 170),
	graves = Color3.fromRGB(150, 255, 190),
	soulnova = Color3.fromRGB(110, 255, 170),
	soulbeam = Color3.fromRGB(150, 255, 200),
}

---------------------------------------------------------------- Mission 3's crystal effects (wiki/entities/mission-3-enemies.md)

local CRYSTAL = Color3.fromRGB(120, 220, 255)
local CRYSTAL_DEEP = Color3.fromRGB(80, 150, 235)

-- A crystal spike bursting up out of the floor at pos, `height` tall, leaning a little, then sinking away.
local function crystalSpike(pos, height, color, hold)
	local width = math.max(0.8, height * 0.28)
	local lean = CFrame.Angles(math.random() * 0.5 - 0.25, math.random() * 6.28, math.random() * 0.5 - 0.25)
	local base = CFrame.new(GroundSurface.at(pos, 1, 0)) * lean
	local spike = newPart({ Name = "CrystalSpike", Material = Enum.Material.Glass, Transparency = 0.15, Color = color or CRYSTAL,
		Size = Vector3.new(width, height, width), CFrame = base * CFrame.new(0, -height / 2, 0) })
	local core = newPart({ Name = "SpikeCore", Color = color or CRYSTAL, Transparency = 0.35,
		Size = Vector3.new(width * 0.45, height * 0.9, width * 0.45), CFrame = spike.CFrame })
	-- a pointed tip: a square turned 45 degrees and stood on its corner
	local tipSize = width * 0.72
	local tipAt = CFrame.new(0, height / 2, 0) * CFrame.Angles(0, math.rad(45), math.rad(45))
	local tip = newPart({ Name = "SpikeTip", Material = Enum.Material.Glass, Transparency = 0.15, Color = color or CRYSTAL,
		Size = Vector3.new(tipSize, tipSize, width), CFrame = spike.CFrame * tipAt })
	local up = base * CFrame.new(0, height * 0.42, 0)
	tween(spike, 0.12, { CFrame = up }, Enum.EasingStyle.Back)
	tween(core, 0.12, { CFrame = up }, Enum.EasingStyle.Back)
	tween(tip, 0.12, { CFrame = up * tipAt }, Enum.EasingStyle.Back)
	task.delay(hold or 0.8, function()
		local down = base * CFrame.new(0, -height * 0.6, 0)
		tween(spike, 0.4, { CFrame = down, Transparency = 1 })
		tween(core, 0.4, { CFrame = down, Transparency = 1 })
		tween(tip, 0.4, { CFrame = down * tipAt, Transparency = 1 })
	end)
	Debris:AddItem(spike, (hold or 0.8) + 0.5)
	Debris:AddItem(core, (hold or 0.8) + 0.5)
	Debris:AddItem(tip, (hold or 0.8) + 0.5)
end

-- Spikes in a ring of `radius` round centre (and, with `fill`, rings inside it), bursting outward a ring at a time.
local function spikeRing(centre, radius, height, color, fill)
	local rings = fill and math.max(1, math.floor(radius / 7)) or 1
	for k = 1, rings do
		local r = radius * k / rings
		local count = math.max(5, math.floor(r * 0.7))
		task.delay((k - 1) * 0.06, function()
			for i = 1, count do
				local a = (i + math.random() * 0.4) / count * math.pi * 2
				crystalSpike(centre + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), height * (0.75 + math.random() * 0.5), color)
			end
		end)
	end
end

-- A flat shockwave ring sweeping out over the floor.
local function shockRing(centre, radius, color, seconds)
	local base = CFrame.new(GroundSurface.at(centre, 4, 0.3)) * FLAT
	local ring = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.35, 3, 3), CFrame = base, Color = color, Transparency = 0.55 })
	tween(ring, seconds or 0.5, { Size = Vector3.new(0.35, radius * 2, radius * 2), Transparency = 1 })
	Debris:AddItem(ring, (seconds or 0.5) + 0.1)
end

-- A crystal shard falling from high above onto `to`.
local function fallCrystal(to, seconds)
	local shard = newPart({ Name = "FallingShard", Material = Enum.Material.Glass, Transparency = 0.1, Color = CRYSTAL,
		Size = Vector3.new(1.3, 4.2, 1.3), CFrame = CFrame.new(to + Vector3.new(0, 70, 0)) * CFrame.Angles(0.3, math.random() * 6, 0.2) })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = SPARKLES
	pe.Color = ColorSequence.new(CRYSTAL)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0.2, 1)
	pe.Lifetime = NumberRange.new(0.25, 0.45)
	pe.Rate = 50
	pe.Speed = NumberRange.new(0.5, 1.5)
	pe.Parent = shard
	tween(shard, seconds, { CFrame = CFrame.new(to + Vector3.new(0, 1.5, 0)) * CFrame.Angles(0.3, 0, 0.2) },
		Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(shard, seconds + 0.05)
end

-- How Mission 3's circles land (handlers.telegraph): at the floor point, with the event's data.
local LANDINGS = {}
function LANDINGS.spines(at, d)
	spikeRing(at, d.radius * 0.55, 3.4, CRYSTAL)
	spikeRing(at, d.radius, 2.6, CRYSTAL)
	colorPuff(at + UP * 2, CRYSTAL, 40, 24)
	sfx("shatter", at, 0.8, 0.9)
	Effects.shake(1, at, d.radius * 3)
end
function LANDINGS.crystalslam(at, d)
	shockRing(at, d.radius * 1.15, CRYSTAL, 0.45)
	spikeRing(at, d.radius, 6, CRYSTAL, true)
	colorPuff(at + UP * 2, CRYSTAL, 60, 30)
	sfx("heavy_boom", at, 0.8, 1)
	sfx("shatter", at, 0.7, 0.8)
	Effects.shake(1.6, at, 90)
end
function LANDINGS.shatter(at, d)
	shockRing(at, d.radius * 1.1, KIND_COLOR.shatter, 0.55)
	shockRing(at, d.radius * 0.6, CRYSTAL, 0.4)
	spikeRing(at, d.radius, 7, Color3.fromRGB(190, 150, 255), true)
	colorPuff(at + UP * 4, KIND_COLOR.shatter, 80, 40)
	sfx("shock_wave", at, 0.75, 1, nil, 160)
	sfx("shatter", at, 0.6, 1)
	Effects.shake(2.2, at, 140)
end
function LANDINGS.shardfall(at, d)
	for _ = 1, 3 do
		crystalSpike(at + Vector3.new(math.random(-15, 15) / 10, 0, math.random(-15, 15) / 10), 2.4 + math.random() * 1.5, CRYSTAL, 0.5)
	end
	colorPuff(at + UP, CRYSTAL, 30, 22)
	sfx("shatter", at, 0.9 + math.random() * 0.3, 0.7)
	Effects.shake(0.7, at, d.radius * 4)
end
function LANDINGS.snare(at, d)
	for i = 1, 9 do
		local a = i / 9 * math.pi * 2
		local spot = at + Vector3.new(math.cos(a), 0, math.sin(a)) * d.radius * (0.3 + math.random() * 0.6)
		local h = 3 + math.random() * 2.5
		local root = newPart({ Material = Enum.Material.Wood, Color = Color3.fromRGB(96, 70, 52), Size = Vector3.new(0.8, h, 0.8),
			CFrame = CFrame.new(spot - Vector3.new(0, h / 2, 0)) * CFrame.Angles(math.random() * 0.6 - 0.3, math.random() * 6, math.random() * 0.6 - 0.3) })
		tween(root, 0.12, { CFrame = root.CFrame + Vector3.new(0, h * 0.85, 0) }, Enum.EasingStyle.Back)
		task.delay(1.6, function()
			tween(root, 0.4, { CFrame = root.CFrame - Vector3.new(0, h, 0), Transparency = 1 })
		end)
		Debris:AddItem(root, 2.1)
	end
	colorPuff(at + UP, KIND_COLOR.snare, 26, 14)
	sfx("rock_rise", at, 1.1, 0.8)
end
function LANDINGS.cloud(at)
	colorPuff(at + UP * 2, KIND_COLOR.cloud, 30, 10)
	sfx("burst_Nature", at, 0.8, 0.7)
end

-- How Mission 3's lines land (handlers.telegraphLine): a, b the floor points at its ends.
local LINE_LANDINGS = {}
function LINE_LANDINGS.lance(a, b, d)
	local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local length = dir.Magnitude
	dir = dir.Unit
	sfx("rock_rise", a:Lerp(b, 0.4), 1.05, 0.9)
	sfx("shatter", a:Lerp(b, 0.3), 0.8, 0.7)
	Effects.shake(1, a:Lerp(b, 0.3), 70)
	for i = 0, math.floor(length / 3.2) do
		local spot = a + dir * (i * 3.2 + 1.5) + Vector3.new((math.random() - 0.5) * d.width * 0.5, 0, 0)
		task.delay(i * 0.022, crystalSpike, spot, 3.5 + math.random() * 3, CRYSTAL, 0.7)
	end
end
function LINE_LANDINGS.sonic(a, b, d)
	local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local length = dir.Magnitude
	sfx("zap", a, 0.55, 0.9)
	for k = 0, 2 do
		task.delay(k * 0.07, function()
			local ring = newPart({ Shape = Enum.PartType.Cylinder, Color = KIND_COLOR.sonic, Transparency = 0.35,
				Size = Vector3.new(0.3, 2, 2), CFrame = CFrame.lookAt(a + UP * 3, a + UP * 3 + dir) * CFrame.Angles(0, math.pi / 2, 0) })
			local finish = CFrame.lookAt(b + UP * 3, b + UP * 3 + dir) * CFrame.Angles(0, math.pi / 2, 0)
			tween(ring, 0.3, { CFrame = finish, Size = Vector3.new(0.3, d.width * 1.3, d.width * 1.3), Transparency = 0.9 }, Enum.EasingStyle.Linear)
			Debris:AddItem(ring, 0.35)
		end)
	end
	colorPuff(b + UP * 2, KIND_COLOR.sonic, 18, 14)
	Effects.shake(0.5, a:Lerp(b, 0.5), length)
end
function LINE_LANDINGS.prism(a, b, d)
	local from = typeof(d.origin) == "Vector3" and d.origin or a + UP * 10
	local to = b + UP * 1.5
	local length = (to - from).Magnitude
	local beam = newPart({ Name = "PrismBeam", Color = KIND_COLOR.prism, Transparency = 0.05,
		Size = Vector3.new(d.width * 0.55, d.width * 0.55, length), CFrame = CFrame.lookAt(from:Lerp(to, 0.5), to) })
	local glowBeam = newPart({ Name = "PrismGlow", Color = Color3.fromRGB(170, 140, 255), Transparency = 0.6,
		Size = Vector3.new(d.width * 1.3, d.width * 1.3, length), CFrame = beam.CFrame })
	tween(beam, 0.45, { Size = Vector3.new(0.1, 0.1, length), Transparency = 1 })
	tween(glowBeam, 0.45, { Size = Vector3.new(0.2, 0.2, length), Transparency = 1 })
	Debris:AddItem(beam, 0.5)
	Debris:AddItem(glowBeam, 0.5)
	shockRing(b, 5, KIND_COLOR.prism, 0.3)
	colorPuff(b + UP, KIND_COLOR.prism, 30, 24)
	sfx("zap", b, 0.7, 1)
	sfx("beam_charge", from, 1.3, 0.6)
	Effects.shake(1, b, 80)
end
function LINE_LANDINGS.dive(a, b)
	colorPuff(b + UP * 2, KIND_COLOR.dive, 20, 16)
	sfx("dash", a:Lerp(b, 0.5), 0.8, 0.7)
end

---------------------------------------------------------------- the endless tower's fire, frost and soulfire (wiki/entities/tower-enemies.md)
-- Fire and soulfire are the enchant auras' calm flame flipbook (EnchantAssets.flame) played hot and quick: white at the
-- heart, the element's colour, then a dark ember; frost is glass spikes, a mist of the soft glow and sparkles.

local EnchantAssets = require(script.Parent:WaitForChild("EnchantAssets"))
local EMBER = Color3.fromRGB(255, 150, 60)
local LAVA = Color3.fromRGB(255, 96, 30)
local ICE = Color3.fromRGB(175, 228, 255)
local SOUL = Color3.fromRGB(110, 255, 170)

local function hotSequence(color)
	local h, s, v = color:ToHSV()
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHSV(h, s * 0.5, 1)), -- pale, not white: soulfire must read green
		ColorSequenceKeypoint.new(0.3, color),
		ColorSequenceKeypoint.new(1, Color3.fromHSV(h, math.min(1, s * 1.1), v * 0.35)),
	})
end

-- A flame emitter on parent: `size` studs tall tongues, `rate` a second (0: bursts only), living `life` seconds.
local function flames(parent, color, size, rate, life, speed, spread)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Flames"
	pe.Texture = EnchantAssets.flame
	pe.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
	pe.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	pe.Color = hotSequence(color)
	pe.LightEmission = 0.7
	pe.LightInfluence = 0
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.55), NumberSequenceKeypoint.new(0.35, size),
		NumberSequenceKeypoint.new(1, size * 0.45) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.65, 0.25),
		NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(life * 0.7, life)
	pe.Speed = NumberRange.new(speed * 0.5, speed)
	pe.SpreadAngle = Vector2.new(spread or 180, spread or 180)
	pe.Rotation = NumberRange.new(-25, 25)
	pe.RotSpeed = NumberRange.new(-30, 30)
	pe.Rate = rate
	pe.Parent = parent
	return pe
end

local function glowLight(parent, color, range, brightness)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = brightness
	light.Shadows = false
	light.Parent = parent
	return light
end

-- Fire (or soulfire) bursting out at pos: tongues flung out and up, a flash, glowing motes. light: with a flash of light.
local function flameBurst(pos, color, size, count, light)
	local holder = at(pos, 2)
	local pe = flames(holder, color, size, 0, 0.55, size * 5, 180)
	pe.Acceleration = Vector3.new(0, size * 4, 0)
	pe.Drag = 5
	if size >= 4 then
		pe.LightEmission = 0.45 -- a big burst's many tongues add up to white
	end
	pe:Emit(count)
	if light ~= false then
		local l = glowLight(holder, color, size * 7, 3)
		tween(l, 0.7, { Brightness = 0 })
	end
	colorPuff(pos, color, math.floor(count * 0.8), size * 6)
end

-- Frost mist rolling out over the floor from pos.
local function frostMist(pos, radius, count)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = EnchantAssets.soft
	pe.Color = ColorSequence.new(Color3.fromRGB(230, 245, 255))
	pe.LightEmission = 0.25
	pe.LightInfluence = 0.4
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, radius * 0.25), NumberSequenceKeypoint.new(1, radius * 0.6) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	pe.Lifetime = NumberRange.new(1.1, 1.9)
	pe.Speed = NumberRange.new(radius * 0.5, radius * 1.1)
	pe.Drag = 3
	pe.SpreadAngle = Vector2.new(80, 80) -- out along the floor more than up
	pe.Acceleration = Vector3.new(0, -3, 0)
	pe.Rate = 0
	pe.Parent = at(pos + UP, 2.5)
	pe:Emit(count)
	colorPuff(pos + UP, ICE, math.floor(count * 1.5), radius * 2)
end

-- A burning rock falling out of the sky onto `to` over `seconds`, trailing flames.
local function fallMeteor(to, seconds, size)
	local start = to + Vector3.new(22, 85, 12)
	local rock = newPart({ Name = "Meteor", Material = Enum.Material.Basalt, Color = Color3.fromRGB(56, 40, 34), Size = Vector3.one * size,
		CFrame = CFrame.new(start) * CFrame.Angles(math.random() * 6, math.random() * 6, 0) })
	local core = newPart({ Name = "MeteorCore", Shape = Enum.PartType.Ball, Color = LAVA, Transparency = 0.15, Size = Vector3.one * size * 1.08,
		CFrame = rock.CFrame })
	flames(core, LAVA, size * 1.7, 70, 0.45, 2, 25)
	glowLight(core, EMBER, size * 6, 3)
	local finish = CFrame.new(to + UP * size * 0.4)
	tween(rock, seconds, { CFrame = finish * CFrame.Angles(4, 3, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(core, seconds, { CFrame = finish }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	if seconds > 0.3 then
		task.delay(seconds - 0.3, sfx, "meteor_fall", to, 1.1 + math.random() * 0.2, 0.55)
	end
	Debris:AddItem(rock, seconds + 0.05)
	Debris:AddItem(core, seconds + 0.05)
end

-- A hailstone the size of a boulder falling onto `to`, glittering.
local function fallHail(to, seconds, size)
	local ice = newPart({ Name = "Hailstone", Material = Enum.Material.Glass, Transparency = 0.12, Color = ICE,
		Size = Vector3.new(size, size * 0.85, size * 1.1), CFrame = CFrame.new(to + Vector3.new(-14, 80, 10)) * CFrame.Angles(0.4, math.random() * 6, 0.3) })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = SPARKLES
	pe.Color = ColorSequence.new(ICE)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.5), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0.2, 1)
	pe.Lifetime = NumberRange.new(0.3, 0.5)
	pe.Rate = 60
	pe.Speed = NumberRange.new(0.5, 1.5)
	pe.Parent = ice
	tween(ice, seconds, { CFrame = CFrame.new(to + UP * size * 0.4) * CFrame.Angles(1.4, 2, 0.6) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(ice, seconds + 0.05)
end

-- Bony hands clawing up out of the floor round pos, then sinking back.
local function graveHands(pos, radius)
	local bone = Color3.fromRGB(214, 204, 168)
	for i = 1, math.max(5, math.floor(radius * 1.3)) do
		local a = (i + math.random() * 0.5) / math.max(5, math.floor(radius * 1.3)) * math.pi * 2
		local spot = pos + Vector3.new(math.cos(a), 0, math.sin(a)) * radius * (0.25 + math.random() * 0.65)
		local h = 3.2 + math.random() * 2
		local lean = CFrame.Angles(math.random() * 0.7 - 0.35, math.random() * 6.28, math.random() * 0.7 - 0.35)
		local arm = newPart({ Name = "GraveHand", Material = Enum.Material.SmoothPlastic, Color = bone, Size = Vector3.new(0.5, h, 0.5),
			CFrame = CFrame.new(spot) * lean * CFrame.new(0, -h / 2 - 0.5, 0) })
		local hand = newPart({ Name = "GravePalm", Material = Enum.Material.SmoothPlastic, Color = bone, Size = Vector3.new(1.2, 0.9, 0.35),
			CFrame = arm.CFrame * CFrame.new(0, h / 2 + 0.3, 0) })
		local up = CFrame.new(spot) * lean * CFrame.new(0, h * 0.35, 0)
		tween(arm, 0.14, { CFrame = up }, Enum.EasingStyle.Back)
		tween(hand, 0.14, { CFrame = up * CFrame.new(0, h / 2 + 0.3, 0) * CFrame.Angles(0.5, 0, 0) }, Enum.EasingStyle.Back)
		task.delay(1.1, function()
			local down = CFrame.new(spot) * lean * CFrame.new(0, -h, 0)
			tween(arm, 0.45, { CFrame = down, Transparency = 1 })
			tween(hand, 0.45, { CFrame = down, Transparency = 1 })
		end)
		Debris:AddItem(arm, 1.7)
		Debris:AddItem(hand, 1.7)
	end
end

-- An arc of claws raking the floor in front of an enemy: a crescent of light that sweeps and fades.
local function rake(at0, radius, color)
	local base = CFrame.new(GroundSurface.at(at0, radius, 0.4)) * FLAT
	local disc = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.25, radius * 0.6, radius * 0.6), CFrame = base, Color = color, Transparency = 0.25 })
	tween(disc, 0.3, { Size = Vector3.new(0.25, radius * 2, radius * 2), Transparency = 1 })
	Debris:AddItem(disc, 0.35)
end

function LANDINGS.scorch(at0, d)
	flameBurst(at0 + UP, LAVA, 1.6, 14, false)
	rake(at0, d.radius, EMBER)
	sfx("impact_Fire", at0, 1.15, 0.7)
end
function LANDINGS.chill(at0, d)
	for _ = 1, 2 do
		crystalSpike(at0 + Vector3.new(math.random(-12, 12) / 10, 0, math.random(-12, 12) / 10), 1.8 + math.random(), ICE, 0.45)
	end
	rake(at0, d.radius, ICE)
	colorPuff(at0 + UP, ICE, 18, 14)
	sfx("impact_Frost", at0, 1.1, 0.7)
end
function LANDINGS.magma(at0, d)
	shockRing(at0, d.radius * 1.15, LAVA, 0.45)
	flameBurst(at0 + UP * 1.5, LAVA, d.radius * 0.32, 36)
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2 + math.random() * 0.5
		task.delay(0.03 * i, flameBurst, at0 + Vector3.new(math.cos(a), 0, math.sin(a)) * d.radius * 0.65 + UP, LAVA, d.radius * 0.2, 10, false)
	end
	sfx("heavy_boom", at0, 0.85, 1)
	sfx("impact_Fire", at0, 0.8, 0.9)
	Effects.shake(1.4, at0, 90)
end
function LANDINGS.meteor(at0, d)
	shockRing(at0, d.radius * 1.2, EMBER, 0.4)
	flameBurst(at0 + UP * 1.5, LAVA, d.radius * 0.45, 30)
	sfx("heavy_boom", at0, 0.95 + math.random() * 0.2, 0.8)
	sfx("impact_Fire", at0, 0.9, 0.7)
	Effects.shake(1, at0, d.radius * 5)
end
function LANDINGS.inferno(at0, d)
	shockRing(at0, d.radius * 1.1, EMBER, 0.6)
	shockRing(at0, d.radius * 0.6, Color3.fromRGB(255, 220, 140), 0.45)
	flameBurst(at0 + UP * 3, LAVA, 7, 50)
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		task.delay(0.02 * i, flameBurst, at0 + Vector3.new(math.cos(a), 0, math.sin(a)) * d.radius * 0.8 + UP, LAVA, 4, 12, i % 3 == 0)
	end
	sfx("nova", at0, 0.8, 1, "Fire", 160)
	sfx("shock_wave", at0, 0.7, 1, nil, 160)
	Effects.shake(2.2, at0, 150)
end
function LANDINGS.frost(at0, d)
	shockRing(at0, d.radius * 1.15, ICE, 0.45)
	spikeRing(at0, d.radius, 5.5, ICE, true)
	frostMist(at0, d.radius, 18)
	sfx("heavy_boom", at0, 0.9, 0.9)
	sfx("shatter", at0, 0.75, 0.9)
	Effects.shake(1.5, at0, 90)
end
function LANDINGS.hail(at0, d)
	for _ = 1, 3 do
		crystalSpike(at0 + Vector3.new(math.random(-18, 18) / 10, 0, math.random(-18, 18) / 10), 2.4 + math.random() * 1.5, ICE, 0.6)
	end
	frostMist(at0, d.radius, 8)
	sfx("shatter", at0, 0.85 + math.random() * 0.25, 0.8)
	Effects.shake(0.8, at0, d.radius * 4)
end
function LANDINGS.frostnova(at0, d)
	shockRing(at0, d.radius * 1.1, ICE, 0.65)
	shockRing(at0, d.radius * 0.55, Color3.fromRGB(255, 255, 255), 0.45)
	spikeRing(at0, d.radius, 7.5, ICE, true)
	frostMist(at0, d.radius, 30)
	sfx("nova", at0, 0.75, 1, "Frost", 160)
	sfx("shatter", at0, 0.6, 1, nil, 160)
	Effects.shake(2.2, at0, 150)
end
function LANDINGS.soul(at0, d)
	rake(at0, d.radius, SOUL)
	flameBurst(at0 + UP, SOUL, d.radius * 0.3, 18, false)
	sfx("impact_Shadow", at0, 0.9, 0.85)
	Effects.shake(0.8, at0, d.radius * 4)
end
function LANDINGS.graves(at0, d)
	graveHands(at0, d.radius)
	flameBurst(at0 + UP * 0.5, SOUL, 2, 14, false)
	sfx("rock_rise", at0, 0.9, 0.85)
	sfx("impact_Shadow", at0, 0.75, 0.6)
end
function LANDINGS.soulnova(at0, d)
	shockRing(at0, d.radius * 1.1, SOUL, 0.65)
	shockRing(at0, d.radius * 0.55, Color3.fromRGB(220, 255, 235), 0.45)
	flameBurst(at0 + UP * 3, SOUL, 7, 50)
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		task.delay(0.02 * i, flameBurst, at0 + Vector3.new(math.cos(a), 0, math.sin(a)) * d.radius * 0.8 + UP, SOUL, 4, 12, i % 3 == 0)
	end
	sfx("nova", at0, 0.7, 1, "Shadow", 160)
	sfx("sub_drop", at0, 0.8, 1, nil, 160)
	Effects.shake(2.4, at0, 160)
end

function LINE_LANDINGS.flamewave(a, b, d)
	local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local length = dir.Magnitude
	dir = dir.Unit
	sfx("cine_whoosh", a, 0.8, 0.8)
	sfx("impact_Fire", a:Lerp(b, 0.3), 0.75, 0.8)
	for i = 0, math.floor(length / 3.5) do
		local spot = a + dir * (i * 3.5 + 1.5) + UP * 0.5
		task.delay(i * 0.035, flameBurst, spot, LAVA, d.width * 0.42, 9, i % 4 == 0)
	end
	Effects.shake(1, a:Lerp(b, 0.3), 70)
end
function LINE_LANDINGS.frostlance(a, b, d)
	local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local length = dir.Magnitude
	dir = dir.Unit
	sfx("rock_rise", a:Lerp(b, 0.4), 1.2, 0.8)
	sfx("shatter", a:Lerp(b, 0.3), 0.85, 0.8)
	for i = 0, math.floor(length / 3.2) do
		local spot = a + dir * (i * 3.2 + 1.5) + Vector3.new((math.random() - 0.5) * d.width * 0.5, 0, 0)
		task.delay(i * 0.022, crystalSpike, spot, 4 + math.random() * 3.5, ICE, 0.8)
		if i % 4 == 0 then
			task.delay(i * 0.022, frostMist, spot, 3, 3)
		end
	end
	Effects.shake(1, a:Lerp(b, 0.3), 70)
end
function LINE_LANDINGS.soulbeam(a, b, d)
	local from = typeof(d.origin) == "Vector3" and d.origin or a + UP * 10
	local to = b + UP * 1.5
	local length = (to - from).Magnitude
	local beam = newPart({ Name = "SoulBeam", Color = Color3.fromRGB(210, 255, 225), Transparency = 0.05,
		Size = Vector3.new(d.width * 0.5, d.width * 0.5, length), CFrame = CFrame.lookAt(from:Lerp(to, 0.5), to) })
	local glowBeam = newPart({ Name = "SoulGlow", Color = SOUL, Transparency = 0.55,
		Size = Vector3.new(d.width * 1.3, d.width * 1.3, length), CFrame = beam.CFrame })
	tween(beam, 0.5, { Size = Vector3.new(0.1, 0.1, length), Transparency = 1 })
	tween(glowBeam, 0.5, { Size = Vector3.new(0.2, 0.2, length), Transparency = 1 })
	Debris:AddItem(beam, 0.55)
	Debris:AddItem(glowBeam, 0.55)
	flameBurst(b + UP, SOUL, 2.6, 18)
	shockRing(b, 5, SOUL, 0.3)
	sfx("zap", b, 0.6, 1)
	sfx("beam_charge", from, 1.1, 0.6)
	Effects.shake(1, b, 80)
end

-- The Behemoth's awakening and roars (EnemyService.wake): the world's part of what its pose shows.
handlers.awaken = function(d)
	local model = d.model
	local root = model and model.PrimaryPart
	local pos = root and root.Position or d.pos
	local floor = GroundSurface.at(pos, 6, 0)
	if d.step == "ignite" then
		local head = pos + Vector3.new(0, 7, -4)
		local flash = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Color = CRYSTAL, Position = head, Transparency = 0.2 })
		tween(flash, 0.6, { Size = Vector3.one * 14, Transparency = 1 })
		Debris:AddItem(flash, 0.7)
		colorPuff(head, CRYSTAL, 40, 12)
		sfx("invoke", head, 0.6, 0.9, nil, 200)
		sfx("ring", head, 0.7, 0.7, nil, 200)
	elseif d.step == "roar" then
		sfx("sub_drop", pos, 0.75, 1, nil, 220)
		sfx("shock_wave", pos, 0.65, 0.9, nil, 220)
		Effects.shake(2.4, pos, 180)
		shockRing(floor, 70, d.color or Color3.fromRGB(190, 150, 255), 1) -- a boss's own colour (EnemyService's roarColor)
		shockRing(floor, 40, d.color or CRYSTAL, 0.7)
	elseif d.step == "spikes" then
		spikeRing(floor, 22, 7, CRYSTAL)
		task.delay(0.12, spikeRing, floor, 32, 9, Color3.fromRGB(190, 150, 255))
		sfx("rock_rise", floor, 0.8, 1, nil, 200)
		sfx("shatter", floor, 0.6, 1, nil, 200)
	elseif d.step == "slam" then
		shockRing(floor, 80, CRYSTAL, 0.9)
		spikeRing(floor, 18, 8, CRYSTAL, true)
		colorPuff(floor + UP * 3, CRYSTAL, 90, 40)
		sfx("quake", floor, 0.8, 1, nil, 220)
		sfx("heavy_boom", floor, 0.7, 1, nil, 220)
		Effects.shake(3, floor, 220)
	end
end

-- A spore pod or anything else falling from high above onto `to` over `seconds`.
local function fallOnto(to, seconds, color, size)
	local pod = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * size, Color = color, Transparency = 0.1, Position = to + Vector3.new(0, 60, 0) })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = SPARKLES
	pe.Color = ColorSequence.new(color)
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.5), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0.2, 1)
	pe.Lifetime = NumberRange.new(0.3, 0.5)
	pe.Rate = 40
	pe.Speed = NumberRange.new(0.5, 1.5)
	pe.Parent = pod
	tween(pod, seconds, { Position = to + Vector3.new(0, size * 0.5, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(pod, seconds + 0.05)
end

-- Enemy area attack warning: the inner disc fills the outer ring, then it lands. d.kind (Mission 2) tints the inner
-- disc and picks the landing: a shot's own impact plays in enemyShot, spores fall onto "sporefall" circles, a bloom
-- bursts with spores, a nova sends out a ring.
handlers.telegraph = function(d)
	local base = CFrame.new(GroundSurface.at(d.pos, d.radius, 0.22)) * FLAT
	local diameter = d.radius * 2
	local tint = KIND_COLOR[d.kind] or Color3.fromRGB(255, 90, 60)
	local outer = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, diameter, diameter), CFrame = base, Color = Color3.fromRGB(255, 60, 60), Transparency = 0.78 })
	local inner = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.16, 0.5, 0.5), CFrame = base, Color = tint, Transparency = 0.45 })
	tween(inner, d.delay, { Size = Vector3.new(0.16, diameter, diameter) }, Enum.EasingStyle.Linear)
	if d.kind == "sporefall" then
		task.delay(math.max(0, d.delay - 0.55), fallOnto, base.Position, math.min(0.55, d.delay), KIND_COLOR.sporefall, 2.2)
	elseif d.kind == "shardfall" then
		task.delay(math.max(0, d.delay - 0.5), fallCrystal, base.Position, math.min(0.5, d.delay))
	elseif d.kind == "meteor" then
		task.delay(math.max(0, d.delay - 0.65), fallMeteor, base.Position, math.min(0.65, d.delay), math.max(2.2, d.radius * 0.5))
	elseif d.kind == "hail" then
		task.delay(math.max(0, d.delay - 0.55), fallHail, base.Position, math.min(0.55, d.delay), math.max(2, d.radius * 0.45))
	end
	task.delay(d.delay, function()
		outer:Destroy()
		inner.Color = Color3.fromRGB(255, 230, 200)
		tween(inner, 0.25, { Transparency = 1 })
		Debris:AddItem(inner, 0.3)
		local land = LANDINGS[d.kind]
		if land then
			land(base.Position, d)
			return
		end
		if d.kind == "shot" then
			return -- enemyShot plays the impact
		end
		local at = base.Position
		if d.kind == "nova" or d.kind == "bloom" then
			local ring = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3, 2, 2), CFrame = base, Color = tint, Transparency = 0.2 })
			tween(ring, 0.45, { Size = Vector3.new(0.3, diameter * 1.1, diameter * 1.1), Transparency = 1 })
			Debris:AddItem(ring, 0.5)
			colorPuff(at + UP * 2, tint, 60, 26)
			sfx(if d.kind == "nova" then "shock_wave" else "burst_Nature", at, 0.8, 0.9)
			Effects.shake(d.kind == "nova" and 1.6 or 0.9, at, d.radius * 3)
			return
		end
		colorPuff(at + UP, d.kind == "sporefall" and tint or Color3.fromRGB(255, 140, 80), 30, 22)
		sfx(if d.kind == "sporefall" then "impact_Nature" else "slam", at, 0.7, 0.8)
		Effects.shake(0.9, at, d.radius * 3)
	end)
end

-- A line warning (a Mire Brute's charge, the Overlord's roots): a band that fills from its start to its end.
handlers.telegraphLine = function(d)
	local a = GroundSurface.at(d.from, 1, 0.2)
	local b = GroundSurface.at(d.to, 1, 0.2)
	local flatDir = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local length = flatDir.Magnitude
	if length < 0.5 then
		return
	end
	local frame = CFrame.lookAt(a, a + flatDir) -- looking down the line, flat
	local tint = KIND_COLOR[d.kind] or Color3.fromRGB(255, 90, 60)
	local band = newPart({ Size = Vector3.new(d.width, 0.1, length), CFrame = frame * CFrame.new(0, 0, -length / 2), Color = Color3.fromRGB(255, 60, 60), Transparency = 0.78 })
	local fill = newPart({ Size = Vector3.new(d.width, 0.16, 0.2), CFrame = frame * CFrame.new(0, 0, -0.1), Color = tint, Transparency = 0.45 })
	tween(fill, d.delay, { Size = Vector3.new(d.width, 0.16, length), CFrame = frame * CFrame.new(0, 0, -length / 2) }, Enum.EasingStyle.Linear)
	task.delay(d.delay, function()
		band:Destroy()
		tween(fill, 0.3, { Transparency = 1 })
		Debris:AddItem(fill, 0.35)
		local land = LINE_LANDINGS[d.kind]
		if land then
			land(a, b, d)
			return
		end
		if d.kind ~= "roots" then
			return
		end
		-- roots burst up along the line, one after another from the near end
		sfx("rock_rise", a:Lerp(b, 0.5), 0.9, 0.9)
		Effects.shake(1, a:Lerp(b, 0.3), 60)
		for i = 0, math.floor(length / 3.5) do
			local spot = a + flatDir.Unit * (i * 3.5 + 1.5) + Vector3.new((math.random() - 0.5) * d.width * 0.6, 0, 0)
			task.delay(i * 0.025, function()
				local h = 3.5 + math.random() * 3
				local root = newPart({
					Shape = Enum.PartType.Block, Material = Enum.Material.Wood, Color = Color3.fromRGB(96, 70, 52),
					Size = Vector3.new(0.9, h, 0.9),
					CFrame = CFrame.new(spot - Vector3.new(0, h / 2, 0)) * CFrame.Angles(math.random() * 0.5 - 0.25, math.random() * 6, math.random() * 0.5 - 0.25),
				})
				tween(root, 0.12, { CFrame = root.CFrame + Vector3.new(0, h * 0.85, 0) }, Enum.EasingStyle.Back)
				task.delay(0.9, function()
					tween(root, 0.4, { CFrame = root.CFrame - Vector3.new(0, h, 0), Transparency = 1 })
				end)
				Debris:AddItem(root, 1.4)
				if i % 3 == 0 then
					colorPuff(spot + UP, KIND_COLOR.roots, 10, 14)
				end
			end)
		end
	end)
end

-- Mission 2's lobbed shots: a venom glob, a spore orb or a boulder flying from the enemy to the circle it warned of.
local SHOTS = {
	venom = { size = 1.3, color = Color3.fromRGB(150, 255, 70), material = Enum.Material.Neon, arc = 7, sound = "impact_Water", puff = 26 },
	venomSmall = { size = 0.8, color = Color3.fromRGB(150, 255, 70), material = Enum.Material.Neon, arc = 3, sound = "pop", puff = 14 },
	spore = { size = 1.1, color = Color3.fromRGB(130, 225, 255), material = Enum.Material.Neon, arc = 6, sound = "impact_Nature", puff = 22 },
	boulder = { size = 2.8, color = Color3.fromRGB(108, 112, 96), material = Enum.Material.Slate, arc = 10, sound = "heavy_boom", puff = 30, shake = 1.2 },
	-- Mission 3: a Crystal Crawler's razor shard (a glass spike, nearly straight), a spore glob (Spore Stalker, Behemoth)
	shard = { size = 1.4, color = Color3.fromRGB(130, 225, 255), material = Enum.Material.Glass, arc = 1.5, sound = "shatter", puff = 18 },
	sporeglob = { size = 1.4, color = Color3.fromRGB(170, 245, 110), material = Enum.Material.Neon, arc = 8, sound = "impact_Nature", puff = 24 },
	-- the endless tower (since 2026-12-16). flame: tongues of fire trailing it, so many studs tall (trail: their colour);
	-- light: its glow's range; burst: flames flung out where it lands, so big; spike: a long point of ice flying point
	-- first; huge: the Soulreaver Lich's soulfire orb, with a heart of light and a second ring where it lands
	firebolt = { size = 1.1, color = Color3.fromRGB(255, 190, 90), material = Enum.Material.Neon, arc = 3, sound = "impact_Fire", puff = 16,
		flame = 1.8, trail = LAVA, light = 9, burst = 1.4 },
	lavaball = { size = 2.4, color = Color3.fromRGB(58, 40, 34), material = Enum.Material.Basalt, arc = 11, sound = "heavy_boom", puff = 26,
		shake = 1.2, flame = 2.8, trail = LAVA, light = 12, burst = 2.4 },
	fireball = { size = 2.8, color = Color3.fromRGB(255, 196, 110), material = Enum.Material.Neon, arc = 4, sound = "impact_Fire", puff = 30,
		shake = 1.1, flame = 4.2, trail = LAVA, light = 18, burst = 3.4 },
	iceshard = { size = 1.3, color = ICE, material = Enum.Material.Glass, arc = 2, sound = "shatter", puff = 16, spike = true },
	icicle = { size = 1.9, color = ICE, material = Enum.Material.Glass, arc = 0.8, sound = "shatter", puff = 22, spike = true, mist = true },
	soulbolt = { size = 1.1, color = Color3.fromRGB(190, 255, 215), material = Enum.Material.Neon, arc = 2, sound = "impact_Shadow", puff = 16,
		flame = 1.7, trail = SOUL, light = 9, burst = 1.3 },
	greenfire = { size = 6, color = Color3.fromRGB(50, 215, 110), material = Enum.Material.Neon, arc = 9, sound = "impact_Shadow", puff = 40,
		shake = 2.2, flame = 9, trail = SOUL, light = 30, burst = 6.5, huge = true },
}

handlers.enemyShot = function(d)
	local look = SHOTS[d.kind] or SHOTS.venom
	local to = GroundSurface.at(d.to, 1, look.size * 0.4)
	local ball = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * look.size,
		Color = look.color, Material = look.material, Position = d.from })
	if d.kind == "shard" or look.spike then
		ball.Shape = Enum.PartType.Block
		ball.Size = Vector3.new(look.size * 0.5, look.size * 0.5, look.size * 2.2)
		ball.Transparency = 0.1
	elseif look.flame then -- a ball of fire or soulfire: a bright heart in its own flames, lighting the floor
		ball.Transparency = if look.huge then 0.4 else 0.15
		if look.material ~= Enum.Material.Neon then -- the Brute's molten boulder: dark rock in a glowing shell
			ball.Shape = Enum.PartType.Block
			ball.Size = Vector3.new(look.size, look.size * 0.85, look.size * 0.95)
			ball.Transparency = 0
			local shell = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * look.size * 1.15, Color = look.trail, Transparency = 0.45,
				CFrame = ball.CFrame })
			local weld = Instance.new("WeldConstraint")
			shell.Anchored = false
			shell.Massless = true
			weld.Part0, weld.Part1, weld.Parent = ball, shell, shell
		end
		local trail = flames(ball, look.trail, look.flame, if look.huge then 90 else 55, if look.huge then 0.7 else 0.4, look.flame * 0.25, 40)
		trail.Acceleration = Vector3.new(0, look.flame, 0)
		glowLight(ball, look.trail, look.light, if look.huge then 4 else 2.5)
		if look.huge then
			local heart = newPart({ Shape = Enum.PartType.Ball, Size = Vector3.one * look.size * 0.45, Color = Color3.fromRGB(170, 255, 200), Transparency = 0.3,
				CFrame = ball.CFrame })
			local weld = Instance.new("WeldConstraint")
			heart.Anchored = false
			heart.Massless = true
			weld.Part0, weld.Part1, weld.Parent = ball, heart, heart
			sfx("sig_VoidLance", d.from, 0.8, 0.7, nil, 120)
		end
	elseif look.material ~= Enum.Material.Neon then
		ball.Shape = Enum.PartType.Block
		ball.Size = Vector3.new(look.size, look.size * 0.8, look.size * 0.9)
	else
		local pe = Instance.new("ParticleEmitter")
		pe.Texture = SPARKLES
		pe.Color = ColorSequence.new(look.color)
		pe.LightEmission = 1
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, look.size * 0.6), NumberSequenceKeypoint.new(1, 0) })
		pe.Transparency = NumberSequence.new(0.1, 1)
		pe.Lifetime = NumberRange.new(0.25, 0.45)
		pe.Rate = 50
		pe.Speed = NumberRange.new(0.3, 1)
		pe.Parent = ball
	end
	sfx(d.kind == "boulder" and "debris" or "pop", d.from, d.kind == "boulder" and 0.8 or 1.2, 0.6)
	local start = os.clock()
	local spin = CFrame.Angles(math.random() * 6, math.random() * 6, 0)
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = math.clamp((os.clock() - start) / d.flight, 0, 1)
		local pos = d.from:Lerp(to, t) + Vector3.new(0, look.arc * 4 * t * (1 - t), 0)
		ball.CFrame = if d.kind == "shard" or look.spike then CFrame.lookAt(pos, to + UP * 0.5)
			else CFrame.new(pos) * (if d.kind == "boulder" or d.kind == "lavaball" then spin * CFrame.Angles(t * 9, t * 5, 0) else CFrame.identity)
		if t >= 1 then
			conn:Disconnect()
			for _, part in ball:GetConnectedParts() do
				if part ~= ball then
					part:Destroy()
				end
			end
			ball:Destroy()
			colorPuff(to + UP, look.trail or look.color, look.puff, 20)
			sfx(look.sound, to, 0.9 + math.random() * 0.2, 0.8)
			if look.burst then
				flameBurst(to + UP * look.burst * 0.4, look.trail, look.burst, if look.huge then 40 else 22)
				shockRing(to, look.burst * 2.6, look.trail, 0.4)
				if look.huge then
					shockRing(to, look.burst * 4.5, Color3.fromRGB(220, 255, 235), 0.7)
					sfx("sub_drop", to, 0.9, 0.9, nil, 160)
				end
			end
			if look.spike then
				crystalSpike(to, look.size * 1.4, ICE, 0.5)
				if look.mist then
					frostMist(to, 3, 4)
				end
			end
			if look.shake then
				Effects.shake(look.shake, to, if look.huge then 120 else 50)
			end
		end
	end)
end

-- A spore cloud (Mission 3's Spore Stalker and Behemoth): billows of green and violet hanging over the floor for
-- d.seconds, spores drifting in them.
local function sporeCloud(d)
	local centre = GroundSurface.at(d.pos, d.radius, 0)
	local puffs = {}
	for i = 1, math.clamp(math.floor(d.radius * 0.9), 4, 10) do
		local a = i / 7 * math.pi * 2 + math.random()
		local r = d.radius * (0.2 + math.random() * 0.55)
		local size = d.radius * (0.55 + math.random() * 0.35)
		local tint = if i % 3 == 0 then Color3.fromRGB(190, 140, 255) else Color3.fromRGB(150, 230, 110)
		local cloud = newPart({ Name = "SporeCloud", Shape = Enum.PartType.Ball, Material = Enum.Material.SmoothPlastic, Color = tint,
			Transparency = 1, Size = Vector3.one * size * 0.4,
			Position = centre + Vector3.new(math.cos(a) * r, size * 0.25, math.sin(a) * r) })
		tween(cloud, 0.5, { Transparency = 0.82, Size = Vector3.one * size })
		table.insert(puffs, cloud)
	end
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = SPARKLES
	pe.Color = ColorSequence.new(Color3.fromRGB(180, 255, 130), Color3.fromRGB(200, 150, 255))
	pe.LightEmission = 0.8
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0.2, 1)
	pe.Lifetime = NumberRange.new(1.2, 2.2)
	pe.Rate = 6 * d.radius
	pe.Speed = NumberRange.new(0.5, 1.5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Acceleration = Vector3.new(0, 0.6, 0)
	pe.Shape = Enum.ParticleEmitterShape.Sphere
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.Parent = puffs[1]
	task.delay(d.seconds, function()
		pe.Enabled = false
		for _, cloud in puffs do
			tween(cloud, 0.8, { Transparency = 1, Size = cloud.Size * 1.3 })
			Debris:AddItem(cloud, 2.4)
		end
	end)
end

-- A Venom Spitter's puddle: a pool of glowing venom with bubbles that lasts d.seconds.
-- A patch of fire (the tower's Cinder Scamps, Brutes and the Djinn) or soulfire (the Soulreaver Lich's orbs): scorched
-- ground glowing under tongues of flame and rising embers, lit, for d.seconds.
local function firePatch(d, color, scorch)
	local base = CFrame.new(GroundSurface.at(d.pos, d.radius, 0.1)) * FLAT
	local diameter = d.radius * 2
	local burnt = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, 1, 1), CFrame = base, Color = scorch,
		Material = Enum.Material.SmoothPlastic, Transparency = 0.2 })
	local glow = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 1, 1), CFrame = base, Color = color, Transparency = 0.6 })
	tween(burnt, 0.25, { Size = Vector3.new(0.1, diameter, diameter) })
	tween(glow, 0.25, { Size = Vector3.new(0.12, diameter * 0.8, diameter * 0.8) })
	local pe = flames(glow, color, math.clamp(d.radius * 0.45, 1.6, 3.6), 7 * d.radius, 0.9, 1.2, 10)
	pe.Shape = Enum.ParticleEmitterShape.Cylinder
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.EmissionDirection = Enum.NormalId.Right -- the cylinder lies flat: its axis (X) points up
	pe.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
	pe.Acceleration = Vector3.new(0, 3, 0)
	local light = glowLight(glow, color, d.radius * 2.6, 1.6)
	local loop = sfxLoop("vortex_Fire", glow, 0.25)
	task.delay(d.seconds, function()
		pe.Enabled = false
		if loop then
			tween(loop, 0.4, { Volume = 0 })
		end
		tween(light, 0.6, { Brightness = 0 })
		tween(glow, 0.6, { Transparency = 1 })
		tween(burnt, 1, { Transparency = 1 })
		Debris:AddItem(glow, 1.4)
		Debris:AddItem(burnt, 1.2)
	end)
end

handlers.hazard = function(d)
	if d.kind == "spores" then
		sporeCloud(d)
		return
	elseif d.kind == "fire" then
		firePatch(d, LAVA, Color3.fromRGB(38, 24, 20))
		return
	elseif d.kind == "soulfire" then
		firePatch(d, SOUL, Color3.fromRGB(18, 34, 28))
		return
	end
	local base = CFrame.new(GroundSurface.at(d.pos, d.radius, 0.12)) * FLAT
	local diameter = d.radius * 2
	local pool = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.12, 1, 1), CFrame = base, Color = Color3.fromRGB(120, 235, 60), Transparency = 0.35 })
	tween(pool, 0.25, { Size = Vector3.new(0.12, diameter, diameter) })
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = SPARKLES
	pe.Color = ColorSequence.new(Color3.fromRGB(190, 255, 120))
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new(0.2, 1)
	pe.Lifetime = NumberRange.new(0.5, 1)
	pe.Rate = 8 * d.radius
	pe.Speed = NumberRange.new(1, 2.5)
	pe.SpreadAngle = Vector2.new(20, 20)
	pe.Shape = Enum.ParticleEmitterShape.Cylinder
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.EmissionDirection = Enum.NormalId.Right -- the cylinder lies flat: its axis (X) points up
	pe.Parent = pool
	task.delay(d.seconds, function()
		pe.Enabled = false
		tween(pool, 0.5, { Transparency = 1, Size = Vector3.new(0.12, diameter * 0.8, diameter * 0.8) })
		Debris:AddItem(pool, 1.2)
	end)
end

-- A Spore Shaman mends an ally: a stream of green motes from it to the ally, then a burst of light on the ally.
handlers.enemyHeal = function(d)
	local model = d.model
	local target = model and model.PrimaryPart
	if not target then
		return
	end
	local color = Color3.fromRGB(140, 255, 150)
	local a0 = at(d.from + UP * 2, d.delay + 0.5)
	local a1 = Instance.new("Attachment")
	a1.Parent = target
	Debris:AddItem(a1, d.delay + 0.5)
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Color = ColorSequence.new(color)
	beam.LightEmission = 1
	beam.Width0, beam.Width1 = 0.5, 0.9
	beam.Texture = SPARKLES
	beam.TextureSpeed = 2
	beam.TextureLength = 3
	beam.FaceCamera = true
	beam.Transparency = NumberSequence.new(0.3)
	beam.Parent = a0
	sfx("cast_Nature", d.from, 1.2, 0.6)
	task.delay(d.delay, function()
		if target.Parent then
			colorPuff(target.Position, color, 40, 12)
			sfx("learned_rune", target.Position, 1.4, 0.4)
		end
	end)
end

-- A Spore Shaman blinks: a puff of spores where it was, another where it appears.
handlers.enemyBlink = function(d)
	colorPuff(d.from, d.color, 40, 14)
	sfx("dash", d.from, 1.3, 0.6)
	task.delay(0.35, function()
		colorPuff(d.to, d.color, 40, 14)
	end)
end

-- Minions called by the Mycelium Overlord rise from a ring of spores.
handlers.enemySummon = function(d)
	local base = CFrame.new(GroundSurface.at(d.pos, 4, 0.2)) * FLAT
	local ring = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 2, 2), CFrame = base, Color = d.color, Transparency = 0.2 })
	tween(ring, 0.6, { Size = Vector3.new(0.2, 12, 12), Transparency = 1 })
	Debris:AddItem(ring, 0.7)
	colorPuff(d.pos, d.color, 40, 16)
	sfx("invoke", d.pos, 1.1, 0.6)
end

-- The Overlord's roar at half health.
handlers.enemyRoar = function(d)
	sfx("sub_drop", d.pos, 0.8, 1, nil, 200)
	sfx("shock_wave", d.pos, 0.7, 0.8, nil, 200)
	Effects.shake(2.2, d.pos, 160)
	local base = CFrame.new(GroundSurface.at(d.pos, 6, 0.3)) * FLAT
	local ring = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 4, 4), CFrame = base, Color = Color3.fromRGB(220, 120, 255), Transparency = 0.2 })
	tween(ring, 0.9, { Size = Vector3.new(0.4, 90, 90), Transparency = 1 })
	Debris:AddItem(ring, 1)
end

-- A tower boss gathering an attack (since 2026-12-16): a ball of fire, frost or soulfire swells at its muzzle (its staff's
-- head, over the Lich's hands) for d.seconds, then the shot leaves from there.
handlers.enemyCharge = function(d)
	local model = d.model
	local root = model and model.PrimaryPart
	if not root or typeof(d.offset) ~= "Vector3" then
		return
	end
	local color = if d.kind == "soul" then SOUL elseif d.kind == "frost" then ICE else LAVA
	local size = d.size or 3
	-- the ball itself a deeper shade than its flames: a bright Neon ball this big blooms to white
	local core = if d.kind == "soul" then Color3.fromRGB(50, 215, 110) elseif d.kind == "frost" then ICE else Color3.fromRGB(255, 120, 40)
	local ball = newPart({ Name = "Charge", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.4, Color = core,
		Transparency = if d.kind == "frost" then 0.2 else 0.4,
		Material = if d.kind == "frost" then Enum.Material.Glass else Enum.Material.Neon, CFrame = root.CFrame * CFrame.new(d.offset) })
	local fx
	if d.kind == "frost" then
		fx = Instance.new("ParticleEmitter")
		fx.Texture = SPARKLES
		fx.Color = ColorSequence.new(ICE)
		fx.LightEmission = 1
		fx.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.3), NumberSequenceKeypoint.new(1, 0) })
		fx.Transparency = NumberSequence.new(0.1, 1)
		fx.Lifetime = NumberRange.new(0.3, 0.6)
		fx.Rate = 50
		fx.Speed = NumberRange.new(-size * 2, -size) -- drawn in towards the ball
		fx.Shape = Enum.ParticleEmitterShape.Sphere
		fx.Parent = ball
	else
		fx = flames(ball, color, size * 0.9, 40, 0.45, size * 0.3, 180)
	end
	local light = glowLight(ball, color, size * 5, 3)
	tween(ball, d.seconds, { Size = Vector3.one * size }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	sfx(if d.kind == "frost" then "suck" else "beam_charge", root.Position, if d.kind == "soul" then 0.7 else 0.9, 0.6, nil, 120)
	local start = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		if not root.Parent or os.clock() - start >= d.seconds then
			conn:Disconnect()
			fx.Enabled = false
			tween(light, 0.15, { Brightness = 0 })
			ball:Destroy()
			return
		end
		ball.CFrame = root.CFrame * CFrame.new(d.offset)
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

---------------------------------------------------------------- Spells Market behaviors and modifiers
-- Plain looks: a library stage where the element has one, otherwise parts and emitter(). Each temporary part is
-- removed by Debris or by the event that ends its effect (orbEnd, beamEnd, rainEnd, poolEnd).

-- A flat ring on the ground that grows (or, with to < from, closes in) and fades.
local function ripple(pos, color, from, to, alpha, life, name)
	local gPos = GroundSurface.at(pos, math.max(from, to) * 0.5, 0.2)
	local disc = newPart({ Name = name or "Ripple", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, from, from), Color = color, Transparency = alpha, CFrame = CFrame.new(gPos) * FLAT })
	tween(disc, life, { Size = Vector3.new(0.2, to, to), Transparency = 1 })
	Debris:AddItem(disc, life + 0.1)
end

-- A ground circle that stays until released (rain, pool); the backup Debris covers an end event that never arrives.
local function heldCircle(pos, radius, color, life, name, alpha)
	local gPos = GroundSurface.at(pos, radius, 0.2)
	local disc = newPart({ Name = name, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 1, 1), Color = color, Transparency = alpha or 0.7, CFrame = CFrame.new(gPos) * FLAT })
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
	local host = play(d.element, "Burst", CFrame.new(d.pos + UP), d.radius / 10 * 0.8, d.spell)
	Spectacle.play(d.spell, "nova", { cf = CFrame.new(GroundSurface.at(d.pos, d.radius, 0.1)), unit = d.radius, element = d.element, player = d.player })
	if not host then
		for i = 1, 5 do
			puff(d.element, d.pos + ring(i, 5, d.radius, 0.4, 0.9) + UP, 8)
		end
	end
	Impact.land(d, d.pos, d.radius, 1, true) -- round the caster's feet: the ground it breaks stays low
	if (d.tier or 1) >= 4 then
		Impact.hitstop(host, 0.08)
	end
	local reach = Impact.TIERS[d.tier or 1].reachSound
	if not sfx("nova", d.pos, vary(), 0.6, nil, reach) then
		sfx("burst", d.pos, vary(), 0.6, d.element, reach) -- the element's, borrowed should the sheets lack the nova's own
	end
end

-- A wall slides forward over the wave's length: the library's Wave rides it (its Volume, scaled to the wave's width,
-- is the wall's size, and its Wall attribute the wall's own transparency), else a translucent wall with particles.
handlers.wave = function(d)
	local element = elementOf(d.element)
	local stage = stageOf(d.element, "Wave", d.spell)
	local volume = stage and stage:GetAttribute("Volume") or Vector3.new(12, 4.5, 0.8)
	local k = d.width / volume.X
	local wall = newPart({ Name = "Wave", Size = stage and volume * k or Vector3.new(d.width, 4.5, 0.8), Color = element.color, Transparency = stage and (stage:GetAttribute("Wall") or 1) or 0.6, CFrame = CFrame.lookAt(d.origin, d.origin + d.dir) })
	if stage then
		dress(stage, wall, k, d.element)
	else
		emitter(wall, d.element, 40)
	end
	local time = d.length / d.speed
	do -- a mythic spell's wave: its show stands where the wave starts, or rides its front (Spectacles' `rides`)
		local level = Vector3.new(d.dir.X, 0, d.dir.Z)
		level = level.Magnitude > 0.05 and level.Unit or Vector3.new(0, 0, -1)
		local foot = GroundSurface.at(d.origin, 3, 0.1)
		local o = { unit = d.width, length = d.length, speed = d.speed, duration = time, element = d.element, player = d.player }
		if Spectacle.rides(d.spell, "wave") then
			o.holding = true
			o.place = function(age)
				local at = foot + level * math.min(age * d.speed, d.length)
				return CFrame.lookAt(at, at + level)
			end
			task.delay(time, Spectacle.stop, Spectacle.play(d.spell, "wave", o))
		else
			o.cf = CFrame.lookAt(foot, foot + level)
			Spectacle.play(d.spell, "wave", o)
		end
	end
	tween(wall, time, { CFrame = CFrame.lookAt(d.origin + d.dir * d.length, d.origin + d.dir * (d.length + 1)) }, Enum.EasingStyle.Linear)
	task.delay(time, function()
		tween(wall, 0.25, { Transparency = 1 })
		Debris:AddItem(wall, math.max(stop(wall), 0.3)) -- what is in the air fades out
	end)
	if not sfx("wave", d.origin, vary(), 0.55, nil, Impact.TIERS[d.tier or 1].reachSound) then
		sfx("vortex", d.origin, 1.2, 0.4, d.element) -- the element's, borrowed should the sheets lack the wave's own
	end
	Impact.land(d, d.origin + d.dir * 4, math.min(d.width * 0.4, 7), 0.4) -- the wall heaving up (a mythic wall is far wider than what it breaks)
end

-- An orb flies like a projectile (the same update loop, keyed "o"..id), and pulses a ring of its radius.
handlers.orb = function(d)
	local element = elementOf(d.element)
	local ball = newPart({ Name = "Orb", Shape = Enum.PartType.Ball, Size = Vector3.one * 2.4, Color = element.color:Lerp(Color3.new(1, 1, 1), 0.3), Position = d.origin, Transparency = 0.1 })
	local bolt = stageOf(d.element, "Bolt", d.spell)
	if bolt then
		dress(bolt, ball, 1.4, d.element)
	else
		emitter(ball, d.element, 35)
	end
	local light = Instance.new("PointLight")
	light.Color = element.color
	light.Range = 14
	light.Brightness = 2
	light.Parent = ball
	local key = "o" .. d.id
	local hum = sfxLoop("orb", ball, 0.35) -- until the orb is retired (retireProjectile)
	if not hum then
		sfx("vortex", ball, 1.1, 0.35, d.element) -- the element's, borrowed should the sheets lack the orb's own
	end
	projectiles[key] = { part = ball, pos = d.origin, offset = Vector3.zero, flown = 0, dir = d.dir, speed = d.speed, left = d.range, loop = hum }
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
		Impact.land(d, d.pos, 4, 0.45)
	end
end

-- The map geometry a ray meets first, as SpellService's wallHit finds it: only the map counts, and parts marked
-- SpellsPass (the training ground's fence) let it through.
local mapRay
local function wallHit(from, delta)
	if not mapRay then
		local map = workspace:FindFirstChild("Map")
		if not map then
			return nil
		end
		mapRay = RaycastParams.new()
		mapRay.FilterType = Enum.RaycastFilterType.Include
		mapRay.FilterDescendantsInstances = { map }
	end
	for _ = 1, 8 do
		local hit = workspace:Raycast(from, delta, mapRay)
		if not (hit and hit.Instance:GetAttribute("SpellsPass")) then
			return hit
		end
		local rest = delta.Magnitude - (hit.Position - from).Magnitude - 0.05
		if rest <= 0 then
			return nil
		end
		from = hit.Position + delta.Unit * 0.05
		delta = delta.Unit * rest
	end
	return nil
end

-- Puts a beam where it is this frame. It is drawn from the wand's tip to where the server's ray ends: Exec.Beam casts
-- from 2 studs in front of the caster's body along the cast's direction, to the first wall or the beam's length.
-- Its line of particles is stretched over the visible beam, their rates following its length.
local function place(b)
	local root = b.char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local wand = b.char:FindFirstChild("Wand")
	local tip = wand and wand:FindFirstChild("Tip")
	local from = tip and tip.Position or root.Position + UP + b.dir * 2
	local start = root.Position + b.dir * 2
	local hit = wallHit(start, b.dir * b.length)
	local far = hit and hit.Position or start + b.dir * b.length
	b.ball.Position = from
	b.a.Position = from
	b.b.CFrame = CFrame.lookAt(far, far + b.dir)
	local visible = (far - from).Magnitude
	if b.show then
		b.show.reach = visible -- how far it gets this frame, for a mythic beam's show
	end
	if b.flare and b.ray then -- a cone: as wide at its end as the server's test is there
		b.ray.Width1 = b.width1 + 2 * b.flare * visible * b.k
	end
	if b.line and visible > 0.1 then
		b.line.Size = Vector3.new(b.across.X, b.across.Y, visible)
		b.line.CFrame = CFrame.lookAt(from, far) * CFrame.new(0, 0, -visible / 2)
		for e, rate in b.rates do
			e.Rate = rate * visible / b.lineLength
		end
	end
end

-- What the muzzle, the line and the end have in the air fades out, for 0.8 s at most: a second after a beam ends,
-- nothing of it is left.
local function endBeam(id)
	local b = beams[id]
	if not b then
		return
	end
	beams[id] = nil
	b.a:Destroy() -- the Beam goes with it
	hush(b.charging) -- cut short in its charge
	hush(b.loop)
	if b.turned then -- the caster's own beam held their body to it: they turn with their walk again
		local hum = b.char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.AutoRotate = true
		end
	end
	Spectacle.stop(b.show)
	tween(b.ball, 0.2, { Size = Vector3.one * 0.2, Transparency = 1 })
	for _, part in { b.ball, b.b, b.line } do
		Debris:AddItem(part, math.clamp(stop(part), 0.3, 0.8))
	end
end

-- A ball at the wand's tip grows through the charge, then a Roblox Beam runs to where the server's ray ends, every
-- frame (Effects.update). The library's Beam set (drawn for a width of 3) gives the Beam's look (Body), the glow on
-- the ball (Muzzle), particles along the beam (Line) and a flare at its end (End); else a beam in the element's colours.
handlers.beam = function(d)
	local element = elementOf(d.element)
	local char = d.player and d.player.Character
	if not char then
		return
	end
	local set = stageOf(d.element, "Beam", d.spell)
	local body = set and set:FindFirstChild("Body")
	local k = d.width / (body and body:GetAttribute("Width") or 3)
	local function holder(name)
		return newPart({ Name = name, Transparency = 1, Size = Vector3.one * 0.2 })
	end
	local a, b = holder("BeamStart"), holder("BeamEnd")
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent = a
	a1.Parent = b
	local line
	if body then
		line = body:Clone()
		line.Width0 *= k
		line.Width1 *= k
	else
		line = Instance.new("Beam")
		line.Width0 = d.width
		line.Width1 = d.width
		line.Color = ColorSequence.new(element.color2, element.color)
		line.LightEmission = 0.3
		line.Transparency = NumberSequence.new(0.15)
		line.FaceCamera = true
		line.Segments = 1
	end
	line.Attachment0 = a0
	line.Attachment1 = a1
	line.Enabled = false
	line.Parent = a
	-- the library's Muzzle is the glow at the wand; the ball inside it shrinks to a small hot core, as a bolt's does
	local muzzle = set and set:FindFirstChild("Muzzle")
	local ball = newPart({ Name = "BeamBall", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.3, Color = element.color:Lerp(Color3.new(1, 1, 1), 0.15), Transparency = muzzle and 0.5 or 0.25 })
	-- since 2026-12-14 a beam swings after its caster's aim: the server sends its direction as it turns (beamDir), and
	-- it is eased onto it here at the beam's own turn rate; flare (studs a stud, each side) makes it a cone
	local beam = { owner = d.player, char = char, dir = d.dir, length = d.length, ball = ball, a = a, b = b,
		turn = math.rad(type(d.turn) == "number" and d.turn or 70), flare = type(d.flare) == "number" and d.flare or nil,
		ray = line, width1 = line.Width1, k = line.Width1 / math.max(d.width, 0.1) } -- k: how much wider it is drawn than it hits
	if d.player == player then -- the caster's body keeps to their own beam while it fires (Effects.update)
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.AutoRotate = false
			beam.turned = true
		end
	end
	place(beam) -- before anything is dressed, so nothing starts out at the world's centre
	local grown = muzzle and math.max(d.width * 0.35, 0.5) or math.max(d.width * 1.1, 1)
	tween(ball, d.charge, { Size = Vector3.one * grown }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	if muzzle then
		dress(muzzle, ball, k, d.element)
	else
		emitter(ball, d.element, 25)
	end
	beams[d.id] = beam
	Spectacle.play(d.spell, "charge", { -- a mythic spell's gathering at the wand
		place = function()
			return CFrame.new(ball.Position)
		end,
		duration = d.charge, element = d.element, player = d.player,
	})
	-- the charge rises through the charge's time, and the beam hums from firing to its end (endBeam hushes both)
	beam.charging = sfx("beam_charge", ball, fit("beam_charge", d.charge), 0.5)
		or sfx("cast", ball, 0.7, 0.5, d.element) -- the element's, borrowed should the sheets lack the beam's own
	task.delay(d.charge, function()
		if beams[d.id] ~= beam then
			return -- an early beamEnd (or a dead caster) came first
		end
		line.Enabled = true
		place(beam)
		do -- a mythic spell's own look along the firing beam: its show looks down the beam and follows it
			local root = char:FindFirstChild("HumanoidRootPart")
			beam.show = Spectacle.play(d.spell, "beam", {
				place = function()
					local from, to = a.Position, b.Position
					return if (to - from).Magnitude > 0.5 then CFrame.lookAt(from, to) else nil
				end,
				unit = d.width, length = d.length, flare = beam.flare, duration = d.duration, holding = true, element = d.element, player = d.player,
				reach = (b.Position - a.Position).Magnitude, level = math.abs(beam.dir.Y) < 0.15,
				drop = root and math.clamp(a.Position.Y - (root.Position.Y - 3), 0.5, 8) or 2.6,
			})
		end
		Impact.land(d, b.Position, d.width * 1.6, 0.8)
		if (d.tier or 1) >= 5 then -- an ultimate's beam tears the ground open down its line
			local root = char:FindFirstChild("HumanoidRootPart")
			GroundBreak.trench(root and root.Position + d.dir * 3 or a.Position, b.Position, d.width, element.color)
		end
		if d.player == player then -- the caster feels it fire for as long as it lasts
			CameraFX.rumble(0.12 + 0.07 * (d.tier or 1), d.duration)
		end
		local stretch, ending = set and set:FindFirstChild("Line"), set and set:FindFirstChild("End")
		if stretch then
			beam.across = (stretch:GetAttribute("Volume") or Vector3.one) * k
			beam.lineLength = stretch:GetAttribute("Length") or 45
			beam.rates = {}
			beam.line = newPart({ Name = "BeamLine", Transparency = 1, Size = beam.across })
			place(beam)
			dress(stretch, beam.line, k, d.element)
			for _, e in beam.line:GetDescendants() do
				if e:IsA("ParticleEmitter") then
					beam.rates[e] = e.Rate
				end
			end
			place(beam) -- the rates for this frame's length
		end
		if ending then
			b.Size = (ending:GetAttribute("Volume") or Vector3.one) * k
			dress(ending, b, k, d.element)
		end
		beam.loop = sfxLoop("beam_loop", ball, 0.4)
		if not beam.loop then
			sfx("burst", ball, 1.3, 0.3, d.element) -- the element's, borrowed should the sheets lack the beam's own
		end
	end)
	task.delay(d.charge + d.duration + 2, endBeam, d.id) -- backup for a beamEnd that never arrives
end

handlers.beamEnd = function(d)
	endBeam(d.id)
end

-- The server's word on where a beam points now, as it swings after its caster's aim.
handlers.beamDir = function(d)
	local b = beams[d.id]
	if b and typeof(d.dir) == "Vector3" and d.dir.Magnitude > 0.5 then
		b.want = d.dir.Unit
	end
end

-- Whether a beam of this player's is charging or firing: their client then sends their aim to the server (the Aim
-- remote), which swings the beam after it.
function Effects.beaming()
	for _, b in pairs(beams) do
		if b.owner == player then
			return true
		end
	end
	return false
end

-- A circle marks the spot and a meteor falls onto it over `delay`: the element's Bolt, sized to the rock, round a hot
-- core (else a plain rock with particles). Where it lands the element's Strike plays, and the server's meteor burst
-- lands with it (handlers.burst).
handlers.meteor = function(d)
	local element = elementOf(d.element)
	local gPos = GroundSurface.at(d.pos, d.radius, 0.2)
	-- a mythic spell's warning: what gathers over the spot for the meteor's delay
	Spectacle.play(d.spell, "omen", { cf = CFrame.new(gPos), unit = d.radius, duration = d.delay, element = d.element, player = d.player })
	local base = CFrame.new(gPos) * FLAT
	local diameter = d.radius * 2
	local outer = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.1, diameter, diameter), CFrame = base, Color = element.color, Transparency = 0.8 })
	local inner = newPart({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.16, 0.5, 0.5), CFrame = base, Color = element.color2, Transparency = 0.5 })
	tween(inner, d.delay, { Size = Vector3.new(0.16, diameter, diameter) }, Enum.EasingStyle.Linear)
	play(d.element, "Ground", CFrame.new(gPos), d.radius / 10, d.spell)
	local size = math.clamp(d.radius * 0.5, 3, 7)
	local rock = newPart({ Name = "Meteor", Shape = Enum.PartType.Ball, Size = Vector3.one * size, Color = element.color, Position = d.pos + Vector3.new(0, 70, 0) })
	local bolt = stageOf(d.element, "Bolt", d.spell)
	if bolt then
		rock.Size *= 0.55
		rock.Color = element.color:Lerp(Color3.new(1, 1, 1), 0.35)
		dress(bolt, rock, size / 2.4, d.element)
	else
		emitter(rock, d.element, 50)
	end
	tween(rock, d.delay, { Position = d.pos + UP * 2 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(outer, d.delay + 0.05)
	Debris:AddItem(inner, d.delay + 0.05)
	task.delay(d.delay, function()
		rock.Transparency = 1
		Debris:AddItem(rock, stop(rock) + 0.05) -- its trail fades in the air
		play(d.element, "Strike", CFrame.new(d.pos), d.radius / 4, d.spell)
	end)
	-- the fall, heard where it will land, lasts the delay; the element's burst is heard as it lands (handlers.burst)
	Impact.before(d, d.pos, d.delay)
	if not sfx("meteor_fall", d.pos, fit("meteor_fall", d.delay), 0.6, nil, Impact.TIERS[d.tier or 1].reachSound) then
		sfx("cast", d.pos, 0.7, 0.5, d.element) -- the element's, borrowed should the sheets lack the meteor's own
	end
end

-- The rain's patter loops on its circle until rainEnd; the circle's backup Debris takes it along if that never comes.
handlers.rain = function(d)
	local element = elementOf(d.element)
	local disc = heldCircle(d.pos, d.radius, element.color, d.duration, "RainCircle")
	local patter = sfxLoop("rain", disc, 0.35)
	if not patter then
		sfx("cast", d.pos, 0.9, 0.4, d.element) -- the element's, borrowed should the sheets lack the rain's own
	end
	rains[d.id] = { disc = disc, loop = patter }
	play(d.element, "Ground", CFrame.new(GroundSurface.at(d.pos, d.radius, 0.18)), d.radius / 10, d.spell)
end

handlers.rainEnd = function(d)
	local rain = rains[d.id]
	if rain then
		rains[d.id] = nil
		release(rain.disc)
		hush(rain.loop)
	end
end

-- Each drop: the element's Strike from the sky (drawn for a radius of 4; else a falling streak) and a small Impact.
handlers.drop = function(d)
	local element = elementOf(d.element)
	Impact.land(d, d.pos, d.radius, 0.35)
	if not play(d.element, "Strike", CFrame.new(d.pos), d.radius / 4, d.spell) then
		local streak = newPart({ Name = "Drop", Size = Vector3.new(0.35, 12, 0.35), Color = element.color2, Position = d.pos + Vector3.new(0, 18, 0), Transparency = 0.2 })
		tween(streak, 0.14, { Position = d.pos + Vector3.new(0, 6, 0), Transparency = 1 }, Enum.EasingStyle.Linear)
		Debris:AddItem(streak, 0.2)
	end
	if not play(d.element, "Impact", CFrame.new(d.pos + UP * 0.5), d.radius / 5, d.spell) then
		puff(d.element, d.pos + UP * 0.5, 5)
	end
	ripple(d.pos, element.color, 0.5, d.radius * 2, 0.4, 0.25)
	sfx("impact", d.pos, vary() * 1.3, 0.2, d.element)
end

-- The library's spray of shards in the element's colours (drawn for 4 studs, scaled to the modifier's reach), else a
-- ripple; an arc and the element's Impact at each enemy a shard strikes.
handlers.shards = function(d)
	local element = elementOf(d.element)
	local spray = library("Modifiers", "Shards")
	if not playStage(spray, CFrame.new(d.from + UP * 0.5), Defs.Modifiers.Shards.range / 4, d.element, "Shard") then
		ripple(d.from, element.color2, 1, 5, 0.4, 0.25, "Shard")
	end
	for _, point in d.points do
		if not spray then
			ripple(point, element.color2, 0.5, 3, 0.3, 0.3, "Shard")
		end
		arc(d.from + UP, point + UP, element.color2, 0.8, 0.35, 0.25)
		if not play(d.element, "Impact", CFrame.new(point + UP), 0.5, d.spell) then
			puff(d.element, point + UP, 8)
		end
	end
	sfx("impact", d.from, 1.4, 0.35, d.element)
end

-- A pool: a disc of its radius and the ground rune, with the element's Vortex floor (its Floor children, drawn for a
-- radius of 12) until the pool ends; else particles in the element's colours. Over the library's floor the disc draws
-- fainter, as a storm's does, still marking where the pool hurts.
handlers.pool = function(d)
	local element = elementOf(d.element)
	local gPos = GroundSurface.at(d.pos, d.radius, 0.18)
	local storm, host, pe = stageOf(d.element, "Vortex", d.spell), nil, nil
	if storm then
		local k = d.radius / 12
		host = newPart({ Name = "PoolFloor", Transparency = 1, Size = (storm:GetAttribute("Volume") or Vector3.one) * k, CFrame = CFrame.new(gPos) })
		dress(storm, host, k, d.element, "Floor")
		Debris:AddItem(host, d.duration + 2) -- backup for a poolEnd that never arrives
	else
		pe = emitter(at(gPos + UP * 0.3, d.duration + 2), d.element, 12)
	end
	local floored = host ~= nil and #host:GetChildren() > 0 -- the Vortex had Floor children to dress
	local disc = heldCircle(d.pos, d.radius, element.color, d.duration, "Pool", floored and 0.93 or nil)
	play(d.element, "Ground", CFrame.new(gPos), d.radius / 10, d.spell)
	pools[d.id] = { disc = disc, pe = pe, host = host }
end

handlers.poolEnd = function(d)
	local pool = pools[d.id]
	if pool then
		pools[d.id] = nil
		if pool.host then
			Debris:AddItem(pool.host, stop(pool.host))
		else
			pool.pe.Enabled = false
		end
		release(pool.disc)
	end
end

-- The library's inward swirl in the element's colours (drawn for a radius of 6), else two rings closing in on the
-- point and a puff.
handlers.gravity = function(d)
	local element = elementOf(d.element)
	if not playStage(library("Modifiers", "Gravity"), CFrame.new(d.pos + UP * 0.5), d.radius / 6, d.element, "GravitySwirl") then
		ripple(d.pos, element.color2, d.radius * 2, 1, 0.4, 0.5, "GravitySwirl")
		ripple(d.pos, element.color, d.radius * 1.4, 1, 0.6, 0.4, "GravitySwirl")
		puff(d.element, d.pos + UP, 12)
	end
	sfx("vortex", d.pos, 1.3, 0.4, d.element)
end

-- Mana flies back from the hit to the caster: three wisps of the library's Siphon, else small balls.
handlers.siphon = function(d)
	local char = d.player and d.player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local body, color = library("Modifiers", "Siphon"), elementOf(d.element).color2
	for i = 1, 3 do
		wisp(d.from + UP * 1.5 + ring(i, 3, 1.5, 0.5, 1), root, body, "SiphonWisp", (i - 1) * 0.08, color)
	end
end

-- A stun landing on a wizard in the Battle Arena (their Stunned attribute, set by ArenaService): everyone near hears it.
local function watchStun(who)
	who:GetAttributeChangedSignal("Stunned"):Connect(function()
		local root = who:GetAttribute("Stunned") and who.Character and who.Character:FindFirstChild("HumanoidRootPart")
		if root then
			sfx("stun", root.Position, vary(), 0.6, nil, 48)
		end
	end)
end
for _, who in Players:GetPlayers() do
	watchStun(who)
end
Players.PlayerAdded:Connect(watchStun)

function Effects.handle(kind, data)
	local handler = handlers[kind]
	if handler and type(data) == "table" then
		handler(data)
	end
end

-- Called once per frame by the client script.
function Effects.update(dt)
	GroundImpact.update(dt)
	GroundBreak.update(dt)
	for id, p in pairs(projectiles) do
		local step = p.speed * dt
		p.left -= step
		if p.left <= 0 then
			projectiles[id] = nil
			retireProjectile(p)
		else
			if p.homing and p.target then -- a seeking bolt turns towards its target's middle, as the server turns it
				local body = p.target.Parent and p.target.PrimaryPart
				if body then
					local want = body.Position + UP * (p.target:GetAttribute("AimLift") or 0) - p.pos
					if want.Magnitude > 0.5 then
						p.dir = swing(p.dir, want.Unit, p.homing * dt)
					end
				else
					p.target = nil
				end
			end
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
		if b.want then -- eased onto the server's direction, a little faster than the server turns it, so it catches up
			b.dir = swing(b.dir, b.want, b.turn * 1.5 * dt)
		end
		if b.turned then -- the caster faces along their own beam, so the wand points down it while they walk
			local root = b.char:FindFirstChild("HumanoidRootPart")
			local level = Vector3.new(b.dir.X, 0, b.dir.Z)
			if root and level.Magnitude > 0.05 then
				root.CFrame = CFrame.lookAt(root.Position, root.Position + level)
			end
		end
		place(b)
	end
	Spectacle.update(dt)

	-- after the hosts have moved: the library's meshes ride them, and go at the end of their life or with the host
	local now = os.clock()
	for m, r in pairs(meshes) do
		if not m.Parent or not r.host.Parent or (r.life > 0 and now - r.born >= r.life) then
			meshes[m] = nil
			m:Destroy()
		else
			animate(r, now)
		end
	end
end

return Effects
