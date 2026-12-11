-- The shield's look (wiki/concepts/combat-and-controls.md), after the owner's reference of 2026-12-11: a bubble of
-- blue hexagons round the wizard over a soft blue glow, a disc of hexagons on the ground, two shield plates floating
-- at its left and right as the camera sees it, and sparkles on its skin. Every client draws it for every player whose
-- ShieldUntil attribute (server time, set by the server when it raises a shield) is still to come, so all players see
-- each other's shields. It pops in, and pops away when the time runs out. Nothing here changes damage: the server does.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local ShieldEffects = {}

-- Uploaded 2026-12-11 from tools/vfx/shield_textures.py (white on transparent, tinted here).
local TEX = {
	hex = "rbxassetid://133923745057686",
	emblem = "rbxassetid://107977870758216",
	floor = "rbxassetid://140438844239217",
}
local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"

local BLUE = Color3.fromRGB(70, 165, 255)
local PALE = Color3.fromRGB(170, 225, 255)
local SIZE = 9.5 -- the bubble's diameter: round a 5.5-stud wizard with room for a staff
local PLATES = 2 -- one each side, as the camera sees it
local HEX_TILE = 11 -- studs per repeat of hex_shell.png (8 hexagons across): about 6 hexagons across the bubble
local POP = 0.22 -- seconds to grow in, and to pop away

local rigs = {} -- [player] = rig
local sound = nil -- (name, position, pitch, volume) -> plays a sound sheet's region in the world, from Effects

local function ghost(name, shape, size, parent)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function build(player)
	local folder = Instance.new("Folder")
	folder.Name = "Shield_" .. player.Name
	folder.Parent = workspace:FindFirstChild("Effects") or workspace

	-- the hexagon shell: an invisible ball with the hexagon texture on all six faces, which Roblox wraps round the
	-- sphere and draws although the part itself is invisible (the ForceField material, tried first, washed out to
	-- nothing in daylight)
	local shell = ghost("Shell", Enum.PartType.Ball, Vector3.one * SIZE, folder)
	shell.Transparency = 1
	for _, face in Enum.NormalId:GetEnumItems() do
		local tx = Instance.new("Texture")
		tx.Texture = TEX.hex
		tx.Face = face
		tx.StudsPerTileU = HEX_TILE
		tx.StudsPerTileV = HEX_TILE
		tx.Color3 = Color3.fromRGB(80, 175, 255)
		tx.Transparency = 0.3
		tx.Parent = shell
	end
	-- a soft blue glow filling it, so the bubble reads as a body of light and not only lines
	local core = ghost("Core", Enum.PartType.Ball, Vector3.one * (SIZE - 0.3), folder)
	core.Material = Enum.Material.Neon
	core.Color = BLUE
	core.Transparency = 0.84

	-- the disc of hexagons on the ground
	local floor = ghost("Floor", Enum.PartType.Block, Vector3.new(SIZE * 1.1, 0.05, SIZE * 1.1), folder)
	floor.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.LightInfluence = 0
	gui.Brightness = 1.8
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(512, 512)
	gui.Parent = floor
	local floorImage = Instance.new("ImageLabel")
	floorImage.BackgroundTransparency = 1
	floorImage.Size = UDim2.fromScale(1, 1)
	floorImage.Image = TEX.floor
	floorImage.ImageColor3 = BLUE
	floorImage.ImageTransparency = 0.15
	floorImage.Parent = gui

	-- shield plates circling at the bubble's edge, always facing the camera
	local plates = {}
	for i = 1, PLATES do
		local bb = Instance.new("BillboardGui")
		bb.Name = "Plate" .. i
		bb.Size = UDim2.fromScale(2.1, 2.5)
		bb.LightInfluence = 0
		bb.Brightness = 2
		bb.Adornee = shell
		bb.Parent = folder
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.Size = UDim2.fromScale(1, 1)
		img.Image = TEX.emblem
		img.ImageColor3 = BLUE
		img.ImageTransparency = 0.1
		img.Parent = bb
		plates[i] = { gui = bb, img = img, side = i == 1 and -1 or 1 }
	end

	-- sparkles on the bubble's skin, drifting a little outward
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = SPARKLES
	sparkle.Shape = Enum.ParticleEmitterShape.Sphere
	sparkle.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	sparkle.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	sparkle.Rate = 12
	sparkle.Speed = NumberRange.new(0.4, 1.2)
	sparkle.Lifetime = NumberRange.new(0.7, 1.2)
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	sparkle.Color = ColorSequence.new(Color3.new(1, 1, 1), PALE)
	sparkle.LightEmission = 1
	sparkle.LightInfluence = 0
	sparkle.Parent = shell

	return {
		player = player, folder = folder, shell = shell, core = core, floor = floor, floorImage = floorImage,
		plates = plates, sparkle = sparkle, born = os.clock(), ending = nil,
	}
end

local function burst(rig, count)
	rig.sparkle.Speed = NumberRange.new(6, 12)
	rig.sparkle:Emit(count)
	rig.sparkle.Speed = NumberRange.new(0.4, 1.2)
end

-- Pops the bubble: it swells a little and fades, throwing sparkles out.
local function finish(player)
	local rig = rigs[player]
	if not rig or rig.ending then
		return
	end
	rig.ending = os.clock()
	rig.sparkle.Rate = 0
	burst(rig, 24)
	if sound then
		sound("pop", rig.shell.Position, 1.3, 0.5)
	end
	local info = TweenInfo.new(POP, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(rig.core, info, { Transparency = 1 }):Play()
	for _, tx in rig.shell:GetChildren() do
		if tx:IsA("Texture") then
			TweenService:Create(tx, info, { Transparency = 1 }):Play()
		end
	end
	TweenService:Create(rig.floorImage, info, { ImageTransparency = 1 }):Play()
	for _, plate in rig.plates do
		TweenService:Create(plate.img, info, { ImageTransparency = 1 }):Play()
	end
	Debris:AddItem(rig.folder, 1.5) -- the sparkles outlive the bubble
	task.delay(POP, function()
		if rigs[player] == rig then
			rigs[player] = nil
		end
	end)
end

local function step()
	local now = workspace:GetServerTimeNow()
	local clock = os.clock()
	-- start a bubble for anyone whose shield is up, end the ones that ran out
	for _, player in Players:GetPlayers() do
		local untilTime = player:GetAttribute("ShieldUntil")
		local up = type(untilTime) == "number" and now < untilTime
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if up and root and hum and hum.Health > 0 then
			if not rigs[player] or rigs[player].ending then
				rigs[player] = build(player)
				if sound then
					sound("unlock", root.Position, 1.4, 0.45)
				end
			end
		elseif rigs[player] and not rigs[player].ending then
			finish(player)
		end
	end
	for player, rig in rigs do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not root or not hum or not rig.folder.Parent then
			rigs[player] = nil
			rig.folder:Destroy()
			continue
		end
		local age = clock - rig.born
		local grow = math.clamp(age / POP, 0, 1)
		grow = 1 + 2.7 * (grow - 1) ^ 3 + 1.7 * (grow - 1) ^ 2 -- ease out with a little overshoot
		if rig.ending then
			grow = 1 + 0.15 * math.clamp((clock - rig.ending) / POP, 0, 1)
		end
		local d = SIZE * math.max(grow, 0.05)
		local centre = root.Position + Vector3.new(0, 0.25, 0)
		rig.shell.Size = Vector3.one * d
		rig.core.Size = Vector3.one * math.max(d - 0.3, 0.05)
		rig.shell.CFrame = CFrame.new(centre) * CFrame.Angles(0, age * 0.6, 0) -- the hexagons drift round slowly
		rig.core.CFrame = CFrame.new(centre)
		local feet = root.Position.Y - hum.HipHeight - root.Size.Y / 2
		rig.floor.Size = Vector3.new(d * 1.1, 0.05, d * 1.1)
		rig.floor.CFrame = CFrame.new(root.Position.X, feet + 0.08, root.Position.Z) * CFrame.Angles(0, -age * 0.4, 0)
		for i, plate in rig.plates do
			-- StudsOffset is in the camera's frame (x right, y up, z towards the camera): the plates stay at the bubble's
			-- left and right edges from any side, a little in front of it
			local r = d / 2 * 0.95
			local sway = 0.08 * math.sin(age * 1.7 + i * 2) -- a slow drift in and out
			plate.gui.StudsOffset = Vector3.new(plate.side * r * (1 + sway), 0.2 + 0.35 * math.sin(age * 2.4 + i * 1.3), 0.6)
			plate.gui.Size = UDim2.fromScale(2.1 * math.max(grow, 0.05), 2.5 * math.max(grow, 0.05))
		end
	end
end

-- Starts drawing shields. playSound(name, position, pitch, volume) plays one of the game's sound sheets' sounds.
function ShieldEffects.start(playSound)
	sound = playSound
	RunService.RenderStepped:Connect(step)
end

-- Seconds left on the local player's shield (0 when it is down), for the HUD.
function ShieldEffects.left()
	local untilTime = Players.LocalPlayer:GetAttribute("ShieldUntil")
	if type(untilTime) ~= "number" then
		return 0
	end
	return math.max(0, untilTime - workspace:GetServerTimeNow())
end

return ShieldEffects
