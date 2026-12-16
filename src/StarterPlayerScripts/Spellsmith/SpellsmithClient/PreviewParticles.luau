-- A wand's or staff's particle effects, drawn over its ViewportFrame copy (WandPreview: the Wands & Staffs shop and
-- the item reveal; since 2026-12-12). Roblox draws no particles in a ViewportFrame, so without this the shop showed
-- every item bare and its effects appeared only once it was bought and in hand.
--
-- It plays the emitters of the source model (the shop rack's copy, which carries the item's effects: the server's
-- adorn in Main.server.luau and the wand rig's own sparkles) again as images: each particle is born at its emitter's
-- attachment and moves in the item's space as Roblox moves it (Rate, Lifetime, Speed and SpreadAngle about the
-- EmissionDirection, Acceleration, Drag, LockedToPart, Rotation and RotSpeed, Size, Transparency and Color over its
-- life, their envelopes, TimeScale), then is drawn through the view's camera, sized by its distance.
-- Simplified: every particle faces the camera (the VelocityPerpendicular arcs too), a UI image blends normally where
-- LightEmission adds light, Brightness, Squash and ZOffset are not drawn, and the layer sits over the model rather than
-- behind parts of it. See wiki/entities/vfx-library.md. Since 2026-12-16 it also plays emitters on a part, born anywhere
-- in its box (the enchant aura's, EnchantAura.luau, along the whole item), and flipbooks (the aura's flames: a Grid4x4,
-- Grid2x2 or Grid8x8 sheet, its frames shown in turn over each particle's life, OneShot).
local Particles = {}
Particles.__index = Particles

local MAX_ALIVE = 260 -- particles drawn in one view at once
local rng = Random.new()

-- The effect sprites are drawn on black for additive blending, which a UI image cannot do: these are copies with the
-- black turned into transparency (made by tools/vfx/shop_particle_sprites.py from the rack's sprites), by the id or
-- name at the end of the emitter's Texture. A sprite not listed is drawn as it is.
local UI_SPRITE = {
	["187823474"] = "rbxassetid://119216276928902", -- soft bloom (V2 "Core" shadow sprite)
	["246689799"] = "rbxassetid://90807808159865", -- smoky glow (V2-82)
	["242996301"] = "rbxassetid://120409516280389", -- glitter dust (V2 "Mage Throwing Pink effect")
	["1053548563"] = "rbxassetid://121448922978148", -- a single ray (V1 "Singular Rays")
	["271370648"] = "rbxassetid://95926687304704", -- twinkle (V2 "BeautifulSparkles")
	["8084911316"] = "rbxassetid://119990484673262", -- arc (V2 "C - Arcs v2")
	["242986608"] = "rbxassetid://98452169823647", -- flame (V2 "Fire")
	["1084975295"] = "rbxassetid://135297139932629", -- sun halo burst (V2-136)
	["1084991215"] = "rbxassetid://138049027661383", -- shining circle (V1-31)
	["127881081684496"] = "rbxassetid://93952530322583", -- soft mote (wand rig comets and wisps)
	sparkles_main = "rbxassetid://82020276077673", -- Roblox's built-in sparkle (wand rig twinkles)
}

local function sprite(texture)
	local key = texture:match("(%d+)$") or texture:match("([%w_]+)%.dds$")
	return key and UI_SPRITE[key] or texture
end

-- A NumberSequence's value at t (0..1), moved by `r` (-1..1) times its envelope.
local function number(seq, t, r)
	local points = seq.Keypoints
	for i = 2, #points do
		local b = points[i]
		if t <= b.Time then
			local a = points[i - 1]
			local f = if b.Time > a.Time then (t - a.Time) / (b.Time - a.Time) else 1
			return a.Value + (b.Value - a.Value) * f + r * (a.Envelope + (b.Envelope - a.Envelope) * f)
		end
	end
	local last = points[#points]
	return last.Value + r * last.Envelope
end

local function color(seq, t)
	local points = seq.Keypoints
	for i = 2, #points do
		local b = points[i]
		if t <= b.Time then
			local a = points[i - 1]
			return a.Value:Lerp(b.Value, if b.Time > a.Time then (t - a.Time) / (b.Time - a.Time) else 1)
		end
	end
	return points[#points].Value
end

-- A direction within `spread` (degrees, x and y) of `dir`.
local function spread(dir, angles)
	if angles.X == 0 and angles.Y == 0 then
		return dir
	end
	local side = if math.abs(dir.Y) < 0.9 then dir:Cross(Vector3.yAxis).Unit else dir:Cross(Vector3.xAxis).Unit
	local other = dir:Cross(side)
	local a = math.rad(rng:NextNumber(-angles.X, angles.X))
	local b = math.rad(rng:NextNumber(-angles.Y, angles.Y))
	return (CFrame.fromAxisAngle(side, a) * CFrame.fromAxisAngle(other, b)):VectorToWorldSpace(dir)
end

-- host: the frame the ViewportFrame fills; camera: the view's camera; source: the model whose emitters to play.
-- Nil when the source has none (Wand I).
function Particles.new(host, viewport, camera, source)
	local emitters = {}
	for _, e in source:GetDescendants() do
		if e:IsA("ParticleEmitter") and e.Parent:IsA("Attachment") then
			table.insert(emitters, { emitter = e, attachment = e.Parent, carry = rng:NextNumber() })
		elseif e:IsA("ParticleEmitter") and e.Parent:IsA("BasePart") then -- born anywhere in the part's box
			table.insert(emitters, { emitter = e, part = e.Parent, carry = rng:NextNumber() })
		end
	end
	if #emitters == 0 or not source.PrimaryPart then
		return nil
	end
	local layer = Instance.new("Frame")
	layer.Name = "Particles"
	layer.AnchorPoint, layer.Position, layer.Size = viewport.AnchorPoint, viewport.Position, viewport.Size
	layer.BackgroundTransparency = 1
	layer.ClipsDescendants = true
	layer.ZIndex = viewport.ZIndex + 1
	layer.Active = false
	layer.Parent = host
	return setmetatable({
		layer = layer, viewport = viewport, camera = camera, grip = source.PrimaryPart,
		emitters = emitters, alive = {}, pool = {},
	}, Particles)
end

-- Where an emitter's particle is born, in the world: its attachment, or a random point in its part's box (kept, so a
-- particle locked to the part follows that point).
local function birth(info)
	if info.attachment then
		return info.attachment.WorldCFrame, nil
	end
	local size = info.part.Size
	local offset = CFrame.new(rng:NextNumber(-0.5, 0.5) * size.X, rng:NextNumber(-0.5, 0.5) * size.Y, rng:NextNumber(-0.5, 0.5) * size.Z)
	return info.part.CFrame * offset, offset
end

local GRID = { [Enum.ParticleFlipbookLayout.Grid2x2] = 2, [Enum.ParticleFlipbookLayout.Grid4x4] = 4, [Enum.ParticleFlipbookLayout.Grid8x8] = 8 }

function Particles:spawn(info, gripCF)
	local e = info.emitter
	local world, offset = birth(info)
	local frame = gripCF:ToObjectSpace(world) -- where it is born, in the item's space
	local dir = spread(Vector3.FromNormalId(e.EmissionDirection), e.SpreadAngle)
	local speed = rng:NextNumber(e.Speed.Min, e.Speed.Max)
	local label = table.remove(self.pool)
	if not label then
		label = Instance.new("ImageLabel")
		label.BackgroundTransparency = 1
		label.AnchorPoint = Vector2.new(0.5, 0.5)
		label.ScaleType = Enum.ScaleType.Stretch
		label.Parent = self.layer
	end
	label.Image = sprite(e.Texture)
	label.Visible = false
	local grid = GRID[e.FlipbookLayout]
	if grid then
		label.ImageRectSize = Vector2.new(1024 / grid, 1024 / grid)
	else
		label.ImageRectSize, label.ImageRectOffset = Vector2.zero, Vector2.zero
	end
	local locked = e.LockedToPart
	table.insert(self.alive, {
		emitter = e, info = info, label = label, locked = locked, age = 0, offset = offset, grid = grid,
		life = math.max(0.05, rng:NextNumber(e.Lifetime.Min, e.Lifetime.Max)),
		-- locked particles live in the attachment's frame and follow it; the others are left behind in the item's
		position = if locked then Vector3.zero else frame.Position,
		velocity = if locked then dir * speed else frame:VectorToWorldSpace(dir) * speed,
		rotation = rng:NextNumber(e.Rotation.Min, e.Rotation.Max),
		spin = rng:NextNumber(e.RotSpeed.Min, e.RotSpeed.Max),
		sizeR = rng:NextNumber(-1, 1), fadeR = rng:NextNumber(-1, 1),
	})
end

function Particles:step(dt)
	dt = math.min(dt, 0.1)
	local grip = self.grip
	if not grip.Parent then
		return
	end
	local gripCF = grip.CFrame
	for _, info in self.emitters do
		local e = info.emitter
		if e.Enabled and e.Rate > 0 and e.Parent then
			info.carry += e.Rate * e.TimeScale * dt
			while info.carry >= 1 do
				info.carry -= 1
				if #self.alive < MAX_ALIVE then
					self:spawn(info, gripCF)
				end
			end
		end
	end

	local pixels = self.viewport.AbsoluteSize
	if pixels.X < 1 or pixels.Y < 1 then
		return
	end
	local aspect = pixels.X / pixels.Y
	local lens = 1 / (2 * math.tan(math.rad(self.camera.FieldOfView) / 2)) -- view heights per stud at 1 stud away
	local camera = self.camera.CFrame
	local alive = self.alive
	for i = #alive, 1, -1 do
		local p = alive[i]
		local e = p.emitter
		local step = dt * e.TimeScale
		p.age += step
		if p.age >= p.life or not e.Parent then
			p.label.Visible = false
			table.insert(self.pool, p.label)
			alive[i] = alive[#alive]
			alive[#alive] = nil
		else
			local source = if p.offset then p.info.part.CFrame * p.offset elseif p.locked then p.info.attachment.WorldCFrame else nil
			local frame = if p.locked and source then gripCF:ToObjectSpace(source) else nil
			local accel = gripCF:VectorToObjectSpace(e.Acceleration)
			if frame then
				accel = frame:VectorToObjectSpace(accel)
			end
			p.velocity += accel * step
			if e.Drag ~= 0 then
				p.velocity *= 2 ^ (-e.Drag * step)
			end
			p.position += p.velocity * step
			p.rotation += p.spin * step
			local at = if frame then frame:PointToWorldSpace(p.position) else p.position
			local seen = camera:PointToObjectSpace(at)
			local depth = -seen.Z
			local t = p.age / p.life
			-- Size is half the drawn width: a particle of Size 1 is 2 studs across (measured 2026-12-12)
			local size = 2 * number(e.Size, t, p.sizeR) * lens / math.max(depth, 0.05) -- in view heights
			local label = p.label
			if depth < 0.05 or size <= 0 then
				label.Visible = false
			else
				label.Position = UDim2.fromScale(0.5 + seen.X / depth * lens / aspect, 0.5 - seen.Y / depth * lens)
				label.Size = UDim2.fromScale(size / aspect, size)
				label.Rotation = p.rotation
				label.ImageColor3 = color(e.Color, t)
				label.ImageTransparency = math.clamp(number(e.Transparency, t, p.fadeR), 0, 1)
				if p.grid then -- a flipbook: its frames in turn over the life
					local cells = p.grid * p.grid
					local k = math.min(cells - 1, math.floor(t * cells))
					local cell = 1024 / p.grid
					label.ImageRectOffset = Vector2.new((k % p.grid) * cell, math.floor(k / p.grid) * cell)
				end
				label.Visible = true
			end
		end
	end
end

function Particles:destroy()
	self.layer:Destroy()
	table.clear(self.alive)
end

return Particles
