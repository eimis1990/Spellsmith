-- Only the artwork is posed locally. Movement, range checks and impact times belong to EnemyService.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local rigs, pending = {}, {}
local TAG = "SpellsmithEnemyRig"
local angle = CFrame.Angles

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function pulse(t, up, hold, down)
	return smooth(t / up) * (1 - smooth((t - hold) / down))
end

local function register(model)
	local art, root = model:FindFirstChild("Art"), model.PrimaryPart
	local kind = model:GetAttribute("EnemyKind")
	if not art or not root or not kind then return end
	local joints, soft, motorCount = {}, {}, 0
	for _, item in art:GetDescendants() do
		if item:IsA("JointInstance") and not (item.Part0 and item.Part1) then return end
		if item:IsA("Motor6D") then
			joints[item.Name] = item
			motorCount += 1
		elseif item:IsA("Weld") and item.Part0.Name == "Squash and stretch" then
			table.insert(soft, {part = item.Part1, size = item.Part1.Size, weld = item, rest = item.C0})
		end
	end
	if motorCount ~= art:GetAttribute("MotorCount") or #soft ~= art:GetAttribute("SoftCount") then return end
	local seed = (root.Position.X * .83 + root.Position.Z * .17) % (2 * math.pi)
	rigs[model] = {kind = kind, root = root, joints = joints,
		soft = soft, phase = seed, seed = seed, pos = root.Position, moving = 0, stretch = 0, vy = 0, land = 0}
	pending[model] = nil
end

local function slime(r, dt, breath, vy, action, t)
	if r.vy < -4 and vy > r.vy + 3 then
		r.land = math.max(r.land, math.clamp(-r.vy / 19, 0, 1))
	end
	r.vy = vy
	r.land *= math.exp(-dt * 10)
	local bump = if action == "Bump" then pulse(t, .055, .065, .24) else 0
	local air = math.clamp(vy / 23, -.45, 1)
	local target = .034 * breath + air * .24 - r.land * .32 - bump * .16
	r.stretch += (target - r.stretch) * (1 - math.exp(-dt * 21))
	local height = 1 + r.stretch
	local width = 1 / math.sqrt(height)
	local scale = Vector3.new(width, height, width)
	for _, shape in r.soft do
		shape.part.Size = shape.size * scale
		shape.weld.C0 = CFrame.new(shape.rest.Position * scale) * shape.rest.Rotation
	end
	r.joints["Squash and stretch"].Transform = CFrame.new(0, 0, -.34 * bump)
		* angle(-.15 * bump - .03 * air, 0, .023 * math.sin(r.phase) * r.moving)
	local top = r.joints.Sprout or r.joints.Crest
	local sway = if r.joints.Sprout then .21 else .075
	top.Transform = CFrame.new(0, top.C0.Y * r.stretch, 0)
		* angle(-air * sway + r.land * sway + bump * .10, 0, sway * (.25 * breath + .3 * math.sin(r.phase) * r.moving))
end

local function golem(r, breath, action, t, windup)
	local lift, strike = 0, 0
	if action == "Slam" then
		lift = pulse(t, windup * .62, windup * .82, windup * .18)
		strike = pulse(t - windup * .82, windup * .18, windup * .18 + .09, .31)
	end
	breath *= 1 - strike
	local stride = math.sin(r.phase) * r.moving * (1 - math.max(lift, strike))
	local bounce = math.abs(stride) * .10
	local joints = r.joints
	joints.Waist.Transform = CFrame.new(stride * .11, .045 * breath + bounce + .16 * lift - .46 * strike, 0)
		* angle(.12 * lift - .42 * strike, -.085 * stride, .045 * stride + .10 * strike)
	joints.Neck.Transform = angle(.08 * strike - .06 * lift, .055 * breath + .10 * stride, -.035 * stride)
	for index, side in {"L", "R"} do
		local sign = if index == 1 then 1 else -1
		joints["Hip " .. side].Transform = CFrame.new(0, math.max(0, sign * math.cos(r.phase)) * .14 * r.moving, 0)
			* angle(sign * stride * .39, 0, .03 * stride)
		joints["Shoulder " .. side].Transform = angle(-sign * stride * .34 + lift * 1.65 + strike * .24 + breath * .028,
			sign * lift * .10, sign * (lift * -.14 + strike * .06))
		joints["Elbow " .. side].Transform = angle(.10 + .09 * sign * stride + lift * .53 - strike * .12, 0, 0)
	end
end

local function guardian(r, breath, action, t, windup)
	local raise, hit, rain, summon = 0, 0, 0, 0
	if action == "Slam" then
		raise = pulse(t, windup * .58, windup * .80, windup * .20)
		hit = pulse(t - windup * .80, windup * .20, windup * .20 + .08, .39)
	elseif action == "Rain" then
		rain = pulse(t, .68, windup, .47)
	elseif action == "Summon" then
		summon = pulse(t, .12, .53, .43)
	end
	local joints = r.joints
	breath *= 1 - hit
	local gait = r.moving * (1 - math.max(raise, hit))
	local rock = math.sin(r.phase) * gait
	joints.Shell.Transform = CFrame.new(.095 * rock, .045 * breath + .06 * math.abs(rock) + .13 * raise - .18 * hit, 0)
		* angle(.065 * rain - .04 * hit, .065 * rock + .10 * raise, .03 * rock + .035 * hit)
	for index, side in {"L", "R"} do
		local sign = if index == 1 then -1 else 1
		local high = index == 1
		joints["Claw shoulder " .. side].Transform = angle(.032 * breath + rain * .16, -.09 * rock - sign * summon * .19,
			sign * (.05 * breath + (if high then .50 * raise - .75 * hit else .18 * raise - .08 * hit)))
		joints["Claw elbow " .. side].Transform = angle(rain * .15, sign * (.11 * summon + .035 * breath),
			sign * (if high then .20 * raise - .225 * hit else .09 * raise))
		joints["Pincer wrist " .. side].Transform = angle(-.10 * rain, .045 * breath,
			sign * (.11 * raise - .165 * hit - .10 * summon))
		joints["Moveable pincer " .. side].Transform = angle(0, 0, -.11 - .06 * breath + .16 * raise - .35 * hit - .23 * summon)
		joints["Gaze " .. side].Transform = angle(.028 * breath - .11 * raise, .08 * math.sin(r.phase * .5 + r.seed) - .08 * rock, 0)
		for leg = 1, 3 do
			local key = side .. leg
			local phase = r.phase + (leg - 1 + index - 1) * math.pi
			local sweep = math.sin(phase) * gait
			local lift = math.max(0, math.cos(phase)) * gait
			joints["Hip " .. key].Transform = angle(.05 * lift, sign * sweep * .24, sign * lift * .17)
			joints["Knee " .. key].Transform = angle(0, 0, sign * (.17 * lift + hit * .14))
			joints["Ankle " .. key].Transform = angle(-.13 * sweep, 0, -sign * lift * .12)
		end
	end
	for i = 1, 3 do
		joints["Dorsal spine " .. i].Transform = angle(.028 * breath - rain * .19 + hit * .12,
			0, (i - 2) * (.034 * breath + rain * .28 + summon * .13))
	end
end

local function queue(model)
	pending[model] = true
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(queue)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(model)
	pending[model], rigs[model] = nil, nil
end)
for _, model in CollectionService:GetTagged(TAG) do queue(model) end

RunService.PreSimulation:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera or dt <= 0 then return end
	for model in pending do register(model) end
	local now = workspace:GetServerTimeNow()
	for model, r in rigs do
		local pos = r.root.Position
		local delta = pos - r.pos
		r.pos = pos
		if (pos - camera.CFrame.Position).Magnitude > 190 then continue end
		local distance = math.min(Vector2.new(delta.X, delta.Z).Magnitude, dt * 16)
		local speed = distance / dt
		r.moving += (math.clamp(speed / 5, 0, 1) - r.moving) * (1 - math.exp(-dt * 9))
		r.phase = (r.phase + distance * (if r.kind == "Golem" then .97 else 1.36)) % (4 * math.pi)
		local breath = math.sin(now * (if r.kind == "Guardian" then 1.65 else 2.45) + r.seed)
		local action = model:GetAttribute("Action")
		local t = now - (model:GetAttribute("ActionStart") or 0)
		local windup = model:GetAttribute("Windup") or 1
		if r.kind == "Golem" then
			golem(r, breath, action, t, windup)
		elseif r.kind == "Guardian" then
			guardian(r, breath, action, t, windup)
		else
			slime(r, dt, breath, math.clamp(delta.Y / dt, -30, 30), action, t)
		end
	end
end)
