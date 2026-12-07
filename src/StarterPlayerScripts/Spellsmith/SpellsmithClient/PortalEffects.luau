-- The lobby portal's animation and particles (wiki/entities/mission-gate.md). The gate (Map.Lobby.MissionPortal,
-- built by studio/build_map.luau) already glows: its portal surface, swirl and gold trim are Neon. This adds, on this
-- client only: the swirl turning so its arms flow inward, the surface breathing, a violet light, a turning spiral haze,
-- motes pulled in from the rim, a soft aura, sparkles spilling out and rising from the threshold, and a flash when
-- someone steps through (PortalEffects.flash, from the server's "portalFlash" event). Nothing here touches gameplay.
-- Far from the gate (in Mission 1) it all stops.
local RunService = game:GetService("RunService")

local PortalEffects = {}

-- Uploaded 2026-12-08 from tools/vfx/portal_textures.py (white on transparent, tinted here).
local TEX = {
	glow = "rbxassetid://127881081684496",
	spiral = "rbxassetid://116785977367969",
	ring = "rbxassetid://96059010348519",
}
local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds" -- the spell effects' sparkle

-- the gate's own colours (kit.py: portal_violet, swirl_outer, swirl, swirl_light)
local VIOLET = Color3.fromRGB(140, 44, 214)
local VIOLET_LIGHT = Color3.fromRGB(178, 56, 236)
local PINK = Color3.fromRGB(240, 124, 252)
local LIGHT = Color3.fromRGB(255, 214, 255)

local SPIN = math.rad(40) -- the swirl's turn per second, counter-clockwise seen from the front: its arms flow inward
local NEAR = 220 -- the effect runs while the camera is this close to the portal
local RIM_EMITTERS = 12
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

	local r = { gate = gate, centre = centre, normal = normal, radius = radius, folder = folder, on = true, t = 0, angle = 0, flareUntil = 0 }
	r.parts, r.base, r.cfs = swirl, {}, {}
	for i, p in swirl do
		r.base[i] = p.CFrame
	end
	r.surfaces = surfaces
	r.ambient = {}

	r.light = Instance.new("PointLight")
	r.light.Color = Color3.fromRGB(200, 110, 255)
	r.light.Range = radius * 3
	r.light.Brightness = 2
	r.light.Shadows = false
	r.light.Parent = anchor

	-- a soft spiral turning slowly over the swirl, in the portal plane (two overlap, at different angles)
	table.insert(r.ambient, emitter(at, {
		Texture = TEX.spiral, Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Front, Speed = NumberRange.new(0.01), LockedToPart = true,
		Lifetime = NumberRange.new(6), Rate = 0.5, Size = NumberSequence.new(radius * 0.95),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-34, -22),
		Transparency = seq(0, 1, 0.25, 0.55, 0.75, 0.55, 1, 1), Color = colors(LIGHT, PINK), ZOffset = 0.4,
	}))
	-- a soft violet aura in front of the opening
	table.insert(r.ambient, emitter(at, {
		Texture = TEX.glow, EmissionDirection = Enum.NormalId.Front, Speed = NumberRange.new(0), LockedToPart = true,
		Lifetime = NumberRange.new(2.5), Rate = 1.2, Size = seq(0, radius * 2.3, 1, radius * 2.6),
		Transparency = seq(0, 1, 0.35, 0.78, 0.65, 0.78, 1, 1), Color = colors(VIOLET_LIGHT, PINK), Brightness = 1, ZOffset = -0.5,
	}))
	-- motes pulled in from the rim to the centre
	for k = 1, RIM_EMITTERS do
		local a = (k - 0.5) / RIM_EMITTERS * 2 * math.pi
		local offset = Vector3.new(math.cos(a), math.sin(a), 0) * radius * 0.95
		local rim = Instance.new("Attachment")
		rim.CFrame = CFrame.lookAt(offset + Vector3.new(0, 0, -0.1), Vector3.new(0, 0, -0.1)) -- facing the centre
		rim.Parent = anchor
		table.insert(r.ambient, emitter(rim, {
			Texture = SPARKLES, EmissionDirection = Enum.NormalId.Front, Speed = NumberRange.new(radius / 1.55, radius / 1.3),
			SpreadAngle = Vector2.new(6, 6), Lifetime = NumberRange.new(1.3, 1.5), Rate = 2,
			Size = seq(0, 1.1, 1, 0.3), Transparency = seq(0, 1, 0.15, 0.1, 0.8, 0.2, 1, 1),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120), Color = colors(LIGHT, PINK), ZOffset = 0.6,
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
	rig.angle = (rig.angle + SPIN * dt) % (2 * math.pi)
	local turn = CFrame.new(rig.centre) * CFrame.fromAxisAngle(rig.normal, rig.angle) * CFrame.new(-rig.centre)
	for i, cf in rig.base do
		rig.cfs[i] = turn * cf
	end
	workspace:BulkMoveTo(rig.parts, rig.cfs, Enum.BulkMoveMode.FireCFrameChanged)
	local breath = 0.5 + 0.5 * math.sin(rig.t * 2.2) -- the surface and the light breathe, about every 2.9 s
	for _, s in rig.surfaces do
		s.part.Color = s.color:Lerp(VIOLET_LIGHT, 0.55 * breath)
	end
	local flare = math.max(0, rig.flareUntil - os.clock()) / FLARE -- 1 right after a flash, down to 0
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
		rig = build(gate)
		if rig then
			RunService.RenderStepped:Connect(step)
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
