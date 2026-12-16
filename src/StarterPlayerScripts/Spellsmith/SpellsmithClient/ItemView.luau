-- Pictures for the Wizard Gear window (wiki/concepts/gear-and-enchanting.md, since 2026-12-16): a wand or staff in a
-- viewport (its copy in ReplicatedStorage.SpellsmithItems, which Main makes at start, so it shows anywhere), the cape
-- worn (a copy of the one on the wizard), and the wizard themself (a copy of their character, set in its resting pose,
-- turning slowly and turned by a drag). Each returns an object with :step(dt) and :destroy().
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent.UIKit)
local Preview = require(script.Parent.WandPreview)

local ItemView = {}

local player = Players.LocalPlayer

-- A wand's or staff's model for pictures, or nil.
function ItemView.source(id)
	local folder = ReplicatedStorage:FindFirstChild("SpellsmithItems")
	return folder and folder:FindFirstChild(id)
end

-- A wand or staff in `host`: mode true is a card's close-up of its crown, "bare" the whole item with room to turn
-- (and its particle effects played over it). spin: radians a second it turns (0 for still); roll: radians the view is
-- turned about its middle (a card shows the item across its square, crown at the top right).
function ItemView.weapon(host, id, mode, spin, roll)
	local source = ItemView.source(id)
	if not source or not source.PrimaryPart then
		return nil
	end
	local ok, preview = pcall(Preview.new, host, source, mode)
	if not ok then
		warn("[Spellsmith] item picture: " .. tostring(preview))
		return nil
	end
	local view = { preview = preview }
	local function turn()
		if roll and roll ~= 0 then
			preview.camera.CFrame = preview.camera.CFrame * CFrame.Angles(0, 0, roll)
		end
	end
	if roll and roll ~= 0 then
		preview.height *= 0.78 -- across the square the item has room to be larger
		preview:updateCamera()
		turn()
		preview.viewport:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			task.defer(function()
				preview:updateCamera()
				turn()
			end)
		end)
	end
	function view.step(_, dt)
		if spin and spin ~= 0 then
			preview:rotate(spin * dt, 0)
			turn()
		end
		preview:updatePose()
	end
	function view.destroy()
		preview:destroy()
	end
	return view
end

-- Takes out of a copied model what a picture must not have: scripts, sounds, name plates, prompts, emitters (which a
-- viewport does not draw), and lets nothing move by itself.
local function tidy(model)
	for _, d in model:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("ProximityPrompt")
			or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Light") or d:IsA("ForceField") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
		end
	end
end

local function viewport(host, name)
	local frame = UI.new("ViewportFrame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(190, 180, 210), LightColor = Color3.fromRGB(255, 244, 228), LightDirection = Vector3.new(-0.45, -0.7, -0.55),
		Active = false }, host)
	local camera = UI.new("Camera", { Name = "Camera", FieldOfView = 30 }, frame)
	frame.CurrentCamera = camera
	local world = UI.new("WorldModel", { Name = "World" }, frame)
	return frame, camera, world
end

-- Frames `size` (a box's extents) round `target` from straight ahead along `dir`, filling the view: `fill` of its height
-- or width, whichever is tighter.
local function frameCamera(camera, frame, target, size, dir, fill)
	local px = frame.AbsoluteSize
	local aspect = math.max(0.2, px.X / math.max(1, px.Y))
	local half = math.rad(camera.FieldOfView) / 2
	local distance = math.max(size.Y / 2, size.X / 2 / aspect) / math.tan(half) / (fill or 0.92)
	camera.CFrame = CFrame.lookAt(target + dir.Unit * distance, target)
end

-- The cape worn, from the wizard's own copy (the bones at rest), seen from behind as others see it; nil without one.
function ItemView.cape(host, spin)
	local char = player.Character
	local worn = char and char:FindFirstChild("WizardCape")
	if not worn or not worn.PrimaryPart then
		return nil
	end
	local copy = worn:Clone()
	tidy(copy)
	for _, d in copy:GetDescendants() do
		if d:IsA("Bone") then
			d.Transform = CFrame.identity
		end
	end
	local frame, camera, world = viewport(host, "CapeViewport")
	-- the cape in its wearer's torso's frame (it was pivoted to the torso, turned as the torso is): its collar at the
	-- origin, its cloth hanging along -Y and its outside facing +Z, behind a wizard who faces -Z
	local base = CFrame.new()
	copy:PivotTo(base)
	copy.Parent = world
	local box, size = copy:GetBoundingBox()
	local yaw = 0
	local view = {}
	local function place()
		copy:PivotTo(CFrame.new(box.Position) * CFrame.Angles(0, yaw, 0) * CFrame.new(-box.Position) * base)
		frameCamera(camera, frame, box.Position, size * Vector3.new(1.15, 1.08, 1.15), Vector3.new(0, 0.12, 1), 0.9)
	end
	place()
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	function view.step(_, dt)
		if spin and spin ~= 0 then
			yaw = math.sin(os.clock() * 0.6) * 0.5 -- sways to show its shape, never its plain inside
			place()
		end
	end
	function view.destroy()
		frame:Destroy()
	end
	return view
end

-- Sets a copied character in its resting pose: each limb where its joint puts it with no animation, everything hung
-- on it (accessories, the wand, the cape) kept where it was on that limb. Works from the root outwards. A limb's joint
-- is a Motor6D, or on avatars with Roblox's newer joints an AnimationConstraint (its two attachments in the C0 and C1
-- places); their BallSocketConstraints are left out.
local function restPose(model)
	local root = model:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local old = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			old[p] = p.CFrame
		end
	end
	local edges = {}
	local function link(a, b, joint)
		if a and b then
			edges[a] = edges[a] or {}
			edges[b] = edges[b] or {}
			table.insert(edges[a], { other = b, joint = joint, forward = true })
			table.insert(edges[b], { other = a, joint = joint, forward = false })
		end
	end
	for _, j in model:GetDescendants() do
		if j:IsA("JointInstance") then
			link(j.Part0, j.Part1, j)
		elseif j:IsA("WeldConstraint") then
			link(j.Part0, j.Part1, nil)
		elseif j:IsA("AnimationConstraint") and j.Attachment0 and j.Attachment1 then
			link(j.Attachment0.Parent, j.Attachment1.Parent, j)
		end
	end
	local function c0c1(joint)
		if joint:IsA("AnimationConstraint") then
			return joint.Attachment0.CFrame, joint.Attachment1.CFrame
		end
		return joint.C0, joint.C1
	end
	local placed = { [root] = true }
	local queue = { root }
	while #queue > 0 do
		local a = table.remove(queue, 1)
		for _, e in edges[a] or {} do
			local b = e.other
			if not placed[b] then
				placed[b] = true
				local limb = e.joint and (e.joint:IsA("Motor6D") or e.joint:IsA("AnimationConstraint")) and b.Parent == model and a.Parent == model
				local c0, c1
				if limb then
					c0, c1 = c0c1(e.joint)
				end
				if limb and e.forward then
					b.CFrame = a.CFrame * c0 * c1:Inverse()
				elseif limb then
					b.CFrame = a.CFrame * c1 * c0:Inverse()
				else
					b.CFrame = a.CFrame * old[a]:ToObjectSpace(old[b])
				end
				table.insert(queue, b)
			end
		end
	end
end

-- The wizard: a copy of the local character in its resting pose, cape and wand and all, turning slowly; a drag turns
-- it by hand and it eases back to turning by itself. nil without a character.
function ItemView.avatar(host)
	local char = player.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then
		return nil
	end
	local was = char.Archivable
	char.Archivable = true
	local ok, copy = pcall(function()
		return char:Clone()
	end)
	char.Archivable = was
	if not ok or not copy then
		return nil
	end
	tidy(copy)
	local hum = copy:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
	for _, d in copy:GetDescendants() do
		if d:IsA("Bone") then
			d.Transform = CFrame.identity
		end
	end
	local root = copy.HumanoidRootPart
	copy.PrimaryPart = root
	copy:PivotTo(CFrame.new())
	restPose(copy)
	copy:PivotTo(CFrame.new()) -- facing -Z, its feet below the origin
	-- the wand or staff stands upright in the hand, leaning a little out and forward (in play the casting gestures turn
	-- the wrist; at rest the bare grip would point it straight ahead): the item stands along its pivot's +Y from the grip
	local held = copy:FindFirstChild("Wand")
	if held and held:IsA("Model") then
		local pivot = held:GetPivot()
		local turn = CFrame.fromRotationBetweenVectors(pivot.UpVector, Vector3.new(0.22, 1, -0.18).Unit)
		held:PivotTo(CFrame.new(pivot.Position) * turn * pivot.Rotation)
	end
	local frame, camera, world = viewport(host, "AvatarViewport")
	frame.Active = true
	copy.Parent = world
	local box, size = copy:GetBoundingBox()
	local yaw, spin, dragging, lastX = math.rad(-20), math.rad(12), false, nil
	local function place()
		copy:PivotTo(CFrame.Angles(0, yaw, 0))
		frameCamera(camera, frame, box.Position, Vector3.new(math.max(size.X, size.Z) * 1.05, size.Y * 1.04, size.Z), Vector3.new(0, 0.05, -1), 0.94)
	end
	place()
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	local conns = {}
	table.insert(conns, frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, lastX = true, input.Position.X
		end
	end))
	table.insert(conns, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			yaw += (input.Position.X - lastX) * 0.012
			lastX = input.Position.X
			place()
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
	local view = { frame = frame }
	function view.step(_, dt)
		if not dragging then
			yaw += spin * dt
			place()
		end
	end
	function view.destroy()
		for _, c in conns do
			c:Disconnect()
		end
		frame:Destroy()
	end
	return view
end

return ItemView
