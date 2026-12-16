-- Pictures for the Wizard Gear window (wiki/concepts/gear-and-enchanting.md, since 2026-12-16): a wand or staff in a
-- viewport (its copy in ReplicatedStorage.SpellsmithItems, which Main makes at start, so it shows anywhere), the cape
-- worn (a copy of the one on the wizard), and the wizard themself (a copy of their character standing as in the lobby,
-- a staff carried as there, swaying slowly and turned by a drag). Each returns an object with :step(dt) and :destroy().
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent.UIKit)
local Preview = require(script.Parent.WandPreview)
local Particles = require(script.Parent.PreviewParticles)
local Gestures = require(script.Parent.CastGestures)
local EnchantAura = require(script.Parent.EnchantAura)

local ItemView = {}

local player = Players.LocalPlayer

-- A wand's or staff's model for pictures, or nil.
function ItemView.source(id)
	local folder = ReplicatedStorage:FindFirstChild("SpellsmithItems")
	return folder and folder:FindFirstChild(id)
end

-- A wand or staff in `host`: mode true is a card's close-up of its crown, "bare" the whole item with room to turn
-- (and its particle effects played over it). spin: radians a second it turns (0 for still); roll: radians the view is
-- turned about its middle (a card shows the item across its square, crown at the top right). aura (since 2026-12-16):
-- { level, c1, c2 }, the enchant aura's particles at that level drawn over it too (EnchantAura on a copy).
function ItemView.weapon(host, id, mode, spin, roll, aura)
	local source = ItemView.source(id)
	if not source or not source.PrimaryPart then
		return nil
	end
	if aura and (aura.level or 0) >= 1 then
		source = source:Clone()
		local ok, err = pcall(EnchantAura.build, source, aura.level, aura.c1, aura.c2, { preview = true })
		if not ok then
			warn("[Spellsmith] item picture's aura: " .. tostring(err))
		end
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
-- viewport does not draw), its tags (a copy of a held staff would otherwise be posed as one by CastGestures), and lets
-- nothing move by itself.
local function tidy(model)
	for _, d in model:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("ProximityPrompt")
			or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Light") or d:IsA("ForceField")
			or d.Name == "EnchantAura" then -- the enchant aura's boxes (EnchantAura), drawn in the world only
			d:Destroy()
		else
			for _, tag in d:GetTags() do
				d:RemoveTag(tag)
			end
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			end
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
-- aura (since 2026-12-16): { level, c1, c2 }, the enchant aura's particles at that level drawn over it.
function ItemView.cape(host, spin, aura)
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
	local particles = nil
	if aura and (aura.level or 0) >= 1 then
		local ok = pcall(EnchantAura.build, copy, aura.level, aura.c1, aura.c2, { preview = true, cape = true })
		particles = ok and Particles.new(host, frame, camera, copy) or nil
	end
	function view.step(_, dt)
		if spin and spin ~= 0 then
			yaw = math.sin(os.clock() * 0.6) * 0.5 -- sways to show its shape, never its plain inside
			place()
		end
		if particles then
			particles:step(dt)
		end
	end
	function view.destroy()
		if particles then
			particles:destroy()
		end
		frame:Destroy()
	end
	return view
end

-- Sets a copied character in its resting pose: each limb where its joint puts it with no animation, or with the
-- Transform `transforms` gives that joint (a staff carrier's right arm), everything hung on it (accessories, the wand,
-- the cape) kept where it was on that limb. Works from the root outwards. A limb's joint is a Motor6D, or on avatars
-- with Roblox's newer joints an AnimationConstraint (its two attachments in the C0 and C1 places); their
-- BallSocketConstraints are left out. Accessories on a RigidConstraint stay on their limb.
local function restPose(model, transforms)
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
		elseif j:IsA("RigidConstraint") and j.Attachment0 and j.Attachment1 then
			link(j.Attachment0.Parent, j.Attachment1.Parent, nil)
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
				local t = e.joint and transforms and transforms[e.joint]
				local limb = e.joint and (t or (e.joint:IsA("Motor6D") or e.joint:IsA("AnimationConstraint")) and b.Parent == model and a.Parent == model)
				if limb then
					local c0, c1 = c0c1(e.joint)
					t = t or CFrame.identity
					if e.forward then
						b.CFrame = a.CFrame * c0 * t * c1:Inverse()
					else
						b.CFrame = a.CFrame * c1 * t:Inverse() * c0:Inverse()
					end
				else
					b.CFrame = a.CFrame * old[a]:ToObjectSpace(old[b])
				end
				table.insert(queue, b)
			end
		end
	end
end

-- The points a turning picture must keep in view: the corners of each part that shows, in the model's frame.
local SIGNS = {}
for _, x in { -1, 1 } do
	for _, y in { -1, 1 } do
		for _, z in { -1, 1 } do
			table.insert(SIGNS, Vector3.new(x, y, z))
		end
	end
end
local function cornersOf(model)
	local list, lo, hi = {}, math.huge, -math.huge
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.95 then
			local half = p.Size / 2
			for _, s in SIGNS do
				local w = p.CFrame:PointToWorldSpace(half * s)
				table.insert(list, w)
				lo, hi = math.min(lo, w.Y), math.max(hi, w.Y)
			end
		end
	end
	return list, lo, hi
end

-- How far back a level camera at (h, cy), looking along +Z, must stand to keep every corner of a model turned by `yaw`
-- about the axis x = z = 0 inside `fill` of a view of `aspect` (width over height): worked out corner by corner, so a
-- staff held out towards the camera, which looks larger, still fits.
local function distanceFor(corners, yaw, h, cy, tanHalf, aspect, fill)
	local c, s = math.cos(yaw), math.sin(yaw)
	local need = 0
	for _, p in corners do
		local x = p.X * c + p.Z * s
		local z = -p.X * s + p.Z * c
		need = math.max(need, math.abs(x - h) / (tanHalf * aspect * fill) - z, math.abs(p.Y - cy) / (tanHalf * fill) - z)
	end
	return need
end

-- The middle, across the view, of everything a model turned by any of `yaws` covers: the camera centres on it, so a
-- staff carried out to one side is not balanced by as much empty room on the other.
local function middleFor(corners, yaws)
	local lo, hi = math.huge, -math.huge
	for _, yaw in yaws do
		local c, s = math.cos(yaw), math.sin(yaw)
		for _, p in corners do
			local x = p.X * c + p.Z * s
			lo, hi = math.min(lo, x), math.max(hi, x)
		end
	end
	return (lo + hi) / 2
end

-- the wizard turned to the view's left, so the staff, carried ahead and to the right, is seen along its length
-- (seen from the front it would point at the camera)
local FACE = math.rad(-30)
local SWAY, SWAY_RATE = math.rad(26), 2 * math.pi / 16 -- it sways this far either way, once in 16 s
local FILL = 0.88 -- of the view's height or width the wizard fills at most

-- The wizard: a copy of the local character standing as in the lobby (no animation; a staff carried as CastGestures
-- carries it where casting does not work, a wand pointing out of the fist), cape and all, swaying slowly; a drag turns
-- it all the way round and it eases back. The camera stands back far enough for the whole sway, and further while a
-- drag turns the staff across the view, so nothing is ever cut off. nil without a character.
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
	local held = copy:FindFirstChild("Wand")
	local staff = held ~= nil and held:HasTag("SpellsmithHeldStaff")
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
	local pose
	if staff then
		local handle = if held:IsA("Model") then held.PrimaryPart else held
		pose = Gestures.restingArm(copy, handle and handle:FindFirstChild("Grip"))
	end
	restPose(copy, pose)
	copy:PivotTo(CFrame.new()) -- facing -Z, the turning axis through the root
	local corners, lo, hi = cornersOf(copy)
	local cy = (lo + hi) / 2
	local frame, camera, world = viewport(host, "AvatarViewport")
	frame.Active = true
	copy.Parent = world
	local tanHalf = math.tan(math.rad(camera.FieldOfView) / 2)
	local yaws = {}
	for a = -SWAY, SWAY + 1e-3, math.rad(4) do
		table.insert(yaws, FACE + a)
	end
	local h = middleFor(corners, yaws) -- the camera stays across there; a drag past the sway only moves it back
	local aspect, swayNeed = 1, 0
	local function measure() -- the distance the whole sway needs, for this view's shape
		local px = frame.AbsoluteSize
		aspect = math.max(0.2, px.X / math.max(1, px.Y))
		swayNeed = 0
		for _, yaw in yaws do
			swayNeed = math.max(swayNeed, distanceFor(corners, yaw, h, cy, tanHalf, aspect, FILL))
		end
	end
	measure()
	local clock, offset, dragging, lastX = 0, 0, false, nil
	local yaw = FACE
	local distance = math.max(swayNeed, distanceFor(corners, yaw, h, cy, tanHalf, aspect, FILL))
	local function place()
		copy:PivotTo(CFrame.Angles(0, yaw, 0))
		camera.CFrame = CFrame.lookAt(Vector3.new(h, cy, -distance), Vector3.new(h, cy, 0))
	end
	place()
	local conns = {}
	table.insert(conns, frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		measure()
		distance = math.max(swayNeed, distanceFor(corners, yaw, h, cy, tanHalf, aspect, FILL))
		place()
	end))
	table.insert(conns, frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, lastX = true, input.Position.X
		end
	end))
	table.insert(conns, UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			offset += (input.Position.X - lastX) * 0.012
			lastX = input.Position.X
		end
	end))
	table.insert(conns, UserInputService.InputEnded:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			offset = (offset + math.pi) % (2 * math.pi) - math.pi -- eases back the short way round
		end
	end))
	local view = { frame = frame }
	function view.step(_, dt)
		dt = math.min(dt, 0.1)
		if not dragging then
			clock += dt
			offset *= math.exp(-1.6 * dt)
		end
		yaw = FACE + SWAY * math.sin(clock * SWAY_RATE) + offset
		local want = math.max(swayNeed, distanceFor(corners, yaw, h, cy, tanHalf, aspect, FILL))
		distance += (want - distance) * math.min(1, dt * 6)
		place()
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
