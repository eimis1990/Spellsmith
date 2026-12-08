-- Spell-casting gestures, made in code (wiki/concepts/combat-and-controls.md). The behavior moves the wand arm:
-- Projectile thrusts the wand at the target and lets it sweep up in a flourish, with the wand hand alone; Burst
-- raises both arms and slams them down at the spot; Vortex stirs circles with the wand. For Burst and Vortex the
-- element moves the off hand: Fire a fist punching forward, Frost an open palm held out, Lightning an arm raised to
-- the sky.
-- Poses are blended over Roblox's own animations through each joint's Transform every PreSimulation, after the Animator
-- has posed the rig, so walking and jumping play on underneath and casting never locks movement. The joints are
-- AnimationConstraints on current avatars and Motor6Ds on older rigs; both have a Transform the Animator writes.
-- Transform does not replicate: every client animates every caster, from the server's "cast" event (R15 rigs only).
local RunService = game:GetService("RunService")

local Gestures = {}

Gestures.RELEASE = 0.06 -- seconds into a Projectile's gesture at which the wand points at the target

local rad = math.rad
local JOINTS = { "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist", "Waist" }

local function smooth(a, b, t) -- 0 before a, 1 after b, eased between
	if b <= a then
		return t >= b and 1 or 0
	end
	local x = math.clamp((t - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end

-- The rotation that turns an arm hanging down to point along (x, y, z) in the torso's frame (+X right, +Y up,
-- -Z forward), then twists it about its own length by twist degrees.
local DOWN = Vector3.new(0, -1, 0)
local function point(x, y, z, twist)
	local dir = Vector3.new(x, y, z).Unit
	local axis = DOWN:Cross(dir)
	local cf
	if axis.Magnitude < 1e-4 then
		cf = dir.Y < 0 and CFrame.identity or CFrame.Angles(math.pi, 0, 0)
	else
		cf = CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(DOWN:Dot(dir), -1, 1)))
	end
	return twist and cf * CFrame.Angles(0, rad(twist), 0) or cf
end
local function bend(x, y, z) -- elbows bend forward with +x; the waist leans back with +x and turns left with +y
	return CFrame.Angles(rad(x), rad(y or 0), rad(z or 0))
end

local function mix(a, b, s) -- blend two poses joint by joint
	local out = {}
	for joint, cf in pairs(a) do
		out[joint] = b[joint] and cf:Lerp(b[joint], s) or cf
	end
	for joint, cf in pairs(b) do
		if not out[joint] then
			out[joint] = cf
		end
	end
	return out
end
local function merge(a, b)
	local out = table.clone(a)
	for joint, cf in pairs(b) do
		out[joint] = cf
	end
	return out
end

-- The off hand, by element: a pose while the wand arm winds up, one for the strike, one for a Burst's slam.
local OFFHAND = {
	Fire = { -- a fist drawn back at the hip, punched forward with the strike
		ready = { LeftShoulder = point(-0.25, -0.7, 0.45), LeftElbow = bend(105) },
		strike = { LeftShoulder = point(-0.12, -0.05, -1), LeftElbow = bend(10) },
		slam = { LeftShoulder = point(-0.02, -0.5, -0.86), LeftElbow = bend(5), LeftWrist = bend(-20) },
	},
	Frost = { -- an open palm held out in front, warding
		ready = { LeftShoulder = point(-0.55, -0.45, -0.7), LeftElbow = bend(45), LeftWrist = bend(50) },
		strike = { LeftShoulder = point(-0.4, 0.05, -1), LeftElbow = bend(12), LeftWrist = bend(75) },
		slam = { LeftShoulder = point(-0.85, -0.45, -0.3), LeftElbow = bend(8), LeftWrist = bend(60) },
	},
	Lightning = { -- raised to the sky, calling the storm down
		ready = { LeftShoulder = point(-0.4, 1, 0.15), LeftElbow = bend(30) },
		strike = { LeftShoulder = point(-0.28, 1, -0.05), LeftElbow = bend(4), LeftWrist = bend(10) },
		slam = { LeftShoulder = point(-0.3, 1, 0), LeftElbow = bend(4) },
	},
}

-- The wand arm, by behavior. Each returns the pose and its weight at time t (seconds since the cast).
-- A Projectile leaves at once, so its thrust comes first: the arm straight out to the right of the body (it shows
-- past the torso from the camera behind) with the wrist turned so the wand points at the target. The spell's
-- effect leaves the wand's tip at Gestures.RELEASE. Then the flourish: the wand sweeps up and out before it drops.
local THRUST = { RightShoulder = point(0.42, 0.12, -1), RightElbow = bend(4), RightWrist = bend(-88), Waist = bend(0, 8, 0) }
local FLOURISH = { RightShoulder = point(0.62, 0.62, -0.7), RightElbow = bend(28), RightWrist = bend(-48), Waist = bend(0, -6, 0) }
local RAISE = { RightShoulder = point(0.28, 1, 0.15), RightElbow = bend(35), RightWrist = bend(-35), LeftShoulder = point(-0.28, 1, 0.15), LeftElbow = bend(35), Waist = bend(9) }
local SLAM = { RightShoulder = point(0.06, -0.5, -0.86), RightElbow = bend(2), RightWrist = bend(-92), Waist = bend(-15) }

local BEHAVIOR = {
	Projectile = { -- one hand: the off hand keeps whatever it was doing
		length = 0.6,
		pose = function(t)
			local w = smooth(0, 0.07, t) * (1 - smooth(0.36, 0.6, t))
			return mix(THRUST, FLOURISH, smooth(0.1, 0.26, t)), w
		end,
	},
	Burst = {
		length = 0.8,
		pose = function(t, hand)
			local w = smooth(0, 0.14, t) * (1 - smooth(0.5, 0.8, t))
			local down = smooth(0.17, 0.29, t)
			return mix(RAISE, merge(SLAM, hand.slam), down), w
		end,
	},
	Vortex = {
		length = 1.15,
		pose = function(t, hand)
			local w = smooth(0, 0.12, t) * (1 - smooth(0.85, 1.15, t))
			local spin = math.clamp((t - 0.1) / 0.7, 0, 1) * 4 * math.pi -- two circles, drawn with the wand tip
			local r = 0.38 * smooth(0.05, 0.2, t) * (1 - smooth(0.75, 0.9, t))
			local arm = {
				RightShoulder = point(0.12 + r * math.cos(spin), -0.25 + r * math.sin(spin), -1),
				RightElbow = bend(10),
				RightWrist = bend(-85),
				Waist = bend(-4, 5 * math.sin(spin), 0),
			}
			return merge(arm, mix(hand.ready, hand.strike, smooth(0.1, 0.4, t))), w
		end,
	},
}

local active = {} -- [character] = { start, gesture, hand, motors }
-- What each joint's own animation set it to, and what we last wrote, so a joint no animation track drives is blended
-- from its own pose instead of from our last frame, and put back when the gesture ends.
local base, written = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })

local function animated(motor)
	local cur = motor.Transform
	if written[motor] == cur then
		return base[motor] or CFrame.identity -- nothing re-posed it since our last frame
	end
	base[motor] = cur
	return cur
end

local function motorsOf(char)
	local motors = {}
	for _, name in ipairs(JOINTS) do
		local motor = char:FindFirstChild(name, true)
		if motor and (motor:IsA("AnimationConstraint") or motor:IsA("Motor6D")) then
			motors[name] = motor
		end
	end
	return motors
end

-- Starts the gesture for a cast; a new cast replaces the one still playing.
function Gestures.play(char, behaviorId, elementId)
	local gesture = BEHAVIOR[behaviorId] or BEHAVIOR.Projectile
	if not char or not char:FindFirstChild("RightShoulder", true) then
		return -- not an R15 rig
	end
	local g = active[char]
	active[char] = {
		start = os.clock(),
		gesture = gesture,
		hand = OFFHAND[elementId] or OFFHAND.Fire,
		motors = g and g.motors or motorsOf(char),
	}
end

RunService.PreSimulation:Connect(function()
	local now = os.clock()
	for char, g in pairs(active) do
		local t = now - g.start
		if t >= g.gesture.length or not char.Parent then
			active[char] = nil
			for _, motor in pairs(g.motors) do
				if written[motor] and motor.Transform == written[motor] then
					motor.Transform = base[motor] or CFrame.identity -- hand the joint back as its animation left it
				end
				written[motor] = nil
			end
		else
			local pose, w = g.gesture.pose(t, g.hand)
			for joint, cf in pairs(pose) do
				local motor = g.motors[joint]
				if motor and motor.Parent then
					local out = animated(motor):Lerp(cf, w)
					motor.Transform = out
					written[motor] = out
				end
			end
		end
	end
end)

return Gestures
