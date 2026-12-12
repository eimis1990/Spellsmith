-- The lobby portal's animation and particles (wiki/entities/mission-gate.md). The gate (Map.Lobby.MissionPortal,
-- built by studio/build_map.luau) glows: its portal surface and gold trim are Neon. Since 2026-12-11 the portal is a
-- black hole in a spinning galaxy, on this client only: the gate's own swirl parts are hidden, and a disc in front of
-- the opening carries five turning layers (two galaxy layers, an accretion ring, the dark core, a pulsing photon ring).
-- The surface darkens to a deep breathing violet; stars streak in from the rim and vanish at the hole; a soft aura;
-- sparkles spill out and rise from the threshold; a flash when someone steps through (PortalEffects.flash, from the
-- server's "portalFlash" event). Nothing here touches gameplay. Far from the gate (in Mission 1) it all stops.
local RunService = game:GetService("RunService")

local PortalEffects = {}

-- Uploaded from tools/vfx/portal_textures.py (white on transparent, tinted here): glow and ring 2026-12-08, the black
-- hole's layers 2026-12-11.
local TEX = {
	glow = "rbxassetid://127881081684496",
	ring = "rbxassetid://96059010348519",
	galaxy = "rbxassetid://135184628002357",
	accretion = "rbxassetid://109567589042624",
	photon = "rbxassetid://73691432725021",
	core = "rbxassetid://72983548485738",
}
local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds" -- the spell effects' sparkle

-- the gate's own colours (kit.py: portal_violet, swirl_outer, swirl, swirl_light)
local VIOLET = Color3.fromRGB(140, 44, 214)
local VIOLET_LIGHT = Color3.fromRGB(178, 56, 236)
local PINK = Color3.fromRGB(240, 124, 252)
local LIGHT = Color3.fromRGB(255, 214, 255)

local DEEP = Color3.fromRGB(34, 8, 62) -- the portal surface behind the galaxy, a night violet
local HOLE = Color3.fromRGB(6, 2, 12)
local SPREAD = 1.35 -- the disc is this much wider than the swirl it replaces, so the galaxy fills the opening; its edges
-- lie behind the arch's stone
local HOLE_SIZE = 0.96 / SPREAD -- the hole, accretion and photon ring keep the swirl's size
-- each layer's size (share of the disc) and turn in degrees a second (negative: counter-clockwise seen from the
-- stairs, the arms trailing inward)
local LAYERS = {
	{ name = "GalaxyFar", tex = "galaxy", size = 1.0, spin = -9, color = VIOLET_LIGHT, alpha = 0.35, offset = 90 },
	{ name = "Galaxy", tex = "galaxy", size = 0.9, spin = -16, color = PINK, alpha = 0.05 },
	{ name = "Accretion", tex = "accretion", size = HOLE_SIZE, spin = -55, color = LIGHT, alpha = 0.1 },
	{ name = "Core", tex = "core", size = HOLE_SIZE, spin = 0, color = HOLE, alpha = 0 },
	{ name = "Photon", tex = "photon", size = HOLE_SIZE, spin = 0, color = LIGHT, alpha = 0 },
}
local NEAR = 220 -- the effect runs while the camera is this close to the portal
local RIM_EMITTERS = 14
local HOLE_R = 0.3 -- the dark core's radius as a share of the portal's (portal_core.png: solid to 0.29)
local FLARE = 0.6 -- seconds the light flares after a flash

local rig = nil

local function seq(...)
	local points, args = {}, { ... }
	for i = 1, #args, 2 do
		table.insert(points, NumberSequenceKeypoint.new(args[i], args[i + 1]))
	end
	return NumberSequence.new(points)
end

local function colors(a, b)
	return ColorSequence.new(a, b)
end

local function emitter(parent, props)
	local pe = Instance.new("ParticleEmitter")
	pe.LightInfluence = 0
	pe.LightEmission = 1
	pe.Brightness = 1.5
	for k, v in props do
		pe[k] = v
	end
	pe.Parent = parent
	return pe
end

local function ghost(name, size, cframe, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cframe
	p.Parent = parent
	return p
end

local function build(gate)
	local trigger = gate:FindFirstChild("PortalTrigger")
	local swirl, surfaces, disc = {}, {}, nil
	for _, p in gate:GetDescendants() do
		if p:IsA("BasePart") then
			if p.Name == "Swirl" then
				table.insert(swirl, p)
				if p.Shape == Enum.PartType.Cylinder and (not disc or p.Size.Y > disc.Size.Y) then
					disc = p -- the swirl's widest disc: its centre is the portal's
				end
			elseif p.Name == "Portal" then
				table.insert(surfaces, { part = p, color = p.Color })
			end
		end
	end
	if not trigger or not disc then
		return nil
	end
	local centre = disc.Position
	local normal = trigger.CFrame.LookVector -- out of the portal, towards the stairs
	local radius = disc.Size.Y / 2
	local floorY = trigger.Position.Y - trigger.Size.Y / 2

	local folder = Instance.new("Folder")
	folder.Name = "PortalEffects"
	folder.Parent = workspace:FindFirstChild("Effects") or workspace
	-- the anchor lies in the portal plane, just in front of the swirl, its front (LookVector) out of the portal
	local face = CFrame.lookAt(centre + normal * 0.6, centre + normal * 2)
	local anchor = ghost("Anchor", Vector3.new(radius * 2, radius * 2, 0.1), face, folder)
	local at = Instance.new("Attachment")
	at.Parent = anchor

	local r = { gate = gate, centre = centre, normal = normal, radius = radius, folder = folder, on = true, t = 0, flareUntil = 0 }
	for _, p in swirl do
		p.LocalTransparencyModifier = 1 -- the gate's Neon swirl makes way for the galaxy (this client only)
	end
	r.surfaces = surfaces
	r.ambient = {}

	-- the black hole: one disc just in front of the swirl, its layers turned every frame (ImageLabel.Rotation)
	local hole = ghost("BlackHole", Vector3.new(radius * 2 * SPREAD, radius * 2 * SPREAD, 0.05), face * CFrame.new(0, 0, -0.05), folder)
	local sgui = Instance.new("SurfaceGui")
	sgui.Face = Enum.NormalId.Front
	sgui.LightInfluence = 0
	sgui.Brightness = 2.2
	sgui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	sgui.CanvasSize = Vector2.new(1024, 1024)
	sgui.Parent = hole
	r.layers = {}
	for i, spec in LAYERS do
		local img = Instance.new("ImageLabel")
		img.Name = spec.name
		img.BackgroundTransparency = 1
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.Size = UDim2.fromScale(spec.size, spec.size)
		img.Image = TEX[spec.tex]
		img.ImageColor3 = spec.color
		img.ImageTransparency = spec.alpha
		img.Rotation = spec.offset or 0
		img.ZIndex = i
		img.Parent = sgui
		r.layers[i] = { img = img, spec = spec }
	end

	r.light = Instance.new("PointLight")
	r.light.Color = Color3.fromRGB(200, 110, 255)
	r.light.Range = radius * 3
	r.light.Brightness = 2
	r.light.Shadows = false
	r.light.Parent = anchor

	-- a soft violet aura in front of the opening
	table.insert(r.ambient, emitter(at, {
		Texture = TEX.glow, EmissionDirection = Enum.NormalId.Front, Speed = NumberRange.new(0), LockedToPart = true,
		Lifetime = NumberRange.new(2.5), Rate = 1.2, Size = seq(0, radius * 2.3, 1, radius * 2.6),
		Transparency = seq(0, 1, 0.35, 0.78, 0.65, 0.78, 1, 1), Color = colors(VIOLET_LIGHT, PINK), Brightness = 1, ZOffset = -0.5,
	}))
	-- stars falling in: from the rim, aimed past the centre so they sweep round with the galaxy, streaked along their
	-- path, gone as they cross the hole's edge
	local fall = radius * (0.95 - HOLE_R) * 1.05
	for k = 1, RIM_EMITTERS do
		local a = (k - 0.5) / RIM_EMITTERS * 2 * math.pi
		local offset = Vector3.new(math.cos(a), math.sin(a), 0) * radius * 0.95
		local aimAt = Vector3.new(math.cos(a - 0.55), math.sin(a - 0.55), 0) * radius * HOLE_R -- the hole's edge, ahead
		local rim = Instance.new("Attachment")
		rim.CFrame = CFrame.lookAt(offset + Vector3.new(0, 0, -0.1), aimAt + Vector3.new(0, 0, -0.1))
		rim.Parent = anchor
		table.insert(r.ambient, emitter(rim, {
			Texture = SPARKLES, EmissionDirection = Enum.NormalId.Front, Speed = NumberRange.new(fall / 1.4, fall / 1.1),
			SpreadAngle = Vector2.new(4, 4), Lifetime = NumberRange.new(1.1, 1.25), Rate = 2.5,
			Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = seq(0, -0.6, 1, -1.4),
			Size = seq(0, 0.5, 0.7, 0.75, 1, 0.2), Transparency = seq(0, 1, 0.15, 0.1, 0.75, 0.15, 1, 1),
			Color = colors(LIGHT, PINK), ZOffset = 0.6,
		}))
	end
	-- sparkles drifting out of the portal towards the stairs
	local spill = ghost("Spill", Vector3.new(radius * 1.4, radius * 1.6, 0.1), face * CFrame.new(0, -radius * 0.15, 0), folder)
	table.insert(r.ambient, emitter(spill, {
		Texture = SPARKLES, EmissionDirection = Enum.NormalId.Front, Speed = NumberRange.new(1, 2.6), Drag = 0.4,
		Acceleration = Vector3.new(0, 0.6, 0), Lifetime = NumberRange.new(2, 3), Rate = 9,
		Size = seq(0, 0.8, 1, 0), Transparency = seq(0, 1, 0.2, 0.15, 1, 1),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), Color = colors(LIGHT, PINK),
	}))
	-- sparkles rising from the threshold
	local sill = ghost("Threshold", Vector3.new(radius * 1.8, 0.2, 1.2), CFrame.lookAt(Vector3.new(centre.X, floorY + 0.15, centre.Z) + normal * 0.9, Vector3.new(centre.X, floorY + 0.15, centre.Z) + normal * 2), folder)
	table.insert(r.ambient, emitter(sill, {
		Texture = SPARKLES, EmissionDirection = Enum.NormalId.Top, Speed = NumberRange.new(1.2, 2.6), Drag = 0.3,
		Acceleration = Vector3.new(0, 1.2, 0), Lifetime = NumberRange.new(1.4, 2.2), Rate = 10,
		Size = seq(0, 0.7, 1, 0), Transparency = seq(0, 1, 0.15, 0.2, 1, 1),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), Color = colors(LIGHT, PINK),
	}))

	-- the flash when someone steps through: burst-only emitters (Rate 0)
	-- the photon ring's flash when someone goes through
	r.flash = {
		glow = emitter(at, {
			Texture = TEX.glow, EmissionDirection = Enum.NormalId.Front, Speed = NumberRange.new(0), LockedToPart = true,
			Lifetime = NumberRange.new(0.4), Rate = 0, Size = seq(0, radius * 2.4, 1, radius * 3.2),
			Transparency = seq(0, 0.05, 0.3, 0.2, 1, 1), Color = colors(LIGHT, PINK), Brightness = 2.5, ZOffset = 1,
		}),
		ring = emitter(at, {
			Texture = TEX.ring, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
			EmissionDirection = Enum.NormalId.Front, Speed = NumberRange.new(0.01), LockedToPart = true,
			Lifetime = NumberRange.new(0.55), Rate = 0, Size = seq(0, radius * 0.4, 1, radius * 2.2),
			Transparency = seq(0, 0, 0.6, 0.25, 1, 1), Color = colors(LIGHT, PINK), Brightness = 3, ZOffset = 1,
		}),
		burst = emitter(at, {
			Texture = SPARKLES, EmissionDirection = Enum.NormalId.Front, Speed = NumberRange.new(12, 24),
			SpreadAngle = Vector2.new(75, 75), Drag = 3, Lifetime = NumberRange.new(0.6, 1.1), Rate = 0,
			Size = seq(0, 1.1, 1, 0), Transparency = seq(0, 0, 0.7, 0.2, 1, 1),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-200, 200), Color = colors(LIGHT, PINK), ZOffset = 1,
		}),
	}
	return r
end

local function setOn(on)
	rig.on = on
	for _, pe in rig.ambient do
		pe.Enabled = on
	end
	rig.light.Enabled = on
	rig.folder.BlackHole.SurfaceGui.Enabled = on
end

local function step(dt)
	local camera = workspace.CurrentCamera
	local near = camera ~= nil and (camera.CFrame.Position - rig.centre).Magnitude < NEAR
	if near ~= rig.on then
		setOn(near)
	end
	if not near then
		return
	end
	rig.t += dt
	for _, layer in rig.layers do
		if layer.spec.spin ~= 0 then
			layer.img.Rotation = ((layer.spec.offset or 0) + rig.t * layer.spec.spin) % 360
		end
	end
	local breath = 0.5 + 0.5 * math.sin(rig.t * 2.2) -- the surface, the photon ring and the light breathe, every 2.9 s
	for _, s in rig.surfaces do
		s.part.Color = DEEP:Lerp(VIOLET, 0.35 * breath)
	end
	local flare = math.max(0, rig.flareUntil - os.clock()) / FLARE -- 1 right after a flash, down to 0
	local photon = rig.layers[#rig.layers].img
	photon.ImageTransparency = 0.25 * (1 - breath) * (1 - flare)
	local k = HOLE_SIZE * (1 + 0.04 * breath + 0.12 * flare)
	photon.Size = UDim2.fromScale(k, k)
	rig.light.Brightness = 1.1 + 0.6 * breath + 5 * flare * flare
end

-- Finds the lobby's gate and starts the effect. Safe to call once; it waits for the map.
function PortalEffects.start()
	task.spawn(function()
		local map = workspace:WaitForChild("Map", 30)
		local lobby = map and map:WaitForChild("Lobby", 30)
		local gate = lobby and lobby:WaitForChild("MissionPortal", 30)
		if not gate then
			return
		end
		-- the gate is Persistent (Main.server.luau), so it comes whole; if it is not complete yet, try again
		for _ = 1, 60 do
			rig = build(gate)
			if rig then
				RunService.RenderStepped:Connect(step)
				return
			end
			task.wait(1)
		end
	end)
end

-- The portal flares: someone has just stepped through.
function PortalEffects.flash()
	if not rig or not rig.on then
		return
	end
	rig.flash.glow:Emit(1)
	rig.flash.ring:Emit(1)
	rig.flash.burst:Emit(36)
	rig.flareUntil = os.clock() + FLARE
end

-- Where the portal is (for its sound), or nil before the effect has started.
function PortalEffects.position()
	return rig and rig.centre
end

return PortalEffects
