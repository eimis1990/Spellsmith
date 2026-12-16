-- Spell-casting gestures, made in code (wiki/concepts/combat-and-controls.md). The behavior moves the wand arm:
-- Projectile thrusts the wand at the target and lets it sweep up in a flourish, with the wand hand alone; Burst
-- raises both arms and slams them down at the spot; Vortex stirs circles with the wand. For Burst and Vortex the
-- element moves the off hand: Fire a fist punching forward, Frost an open palm held out, Lightning an arm raised to
-- the sky.
-- Poses are blended over Roblox's own animations through each joint's Transform every PreSimulation, after the Animator
-- has posed the rig, so walking and jumping play on underneath and casting never locks movement. The joints are
-- AnimationConstraints on current avatars and Motor6Ds on older rigs; both have a Transform the Animator writes.
-- Each client poses visible staff carriers on R15 and R6 and plays remote casts from the server's "cast" event.
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local CastZones = require(game:GetService("ReplicatedStorage").Spellsmith.CastZones)

local Gestures = {}

Gestures.RELEASE = 0.06 -- seconds into a Projectile's gesture at which the wand points at the target

local rad = math.rad
local JOINTS = { "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist", "Waist",
	"RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle" } -- the legs only for held poses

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

-- Not a cast: the teleport's lift (Teleport.luau), arms hanging down and held a little out from the sides, palms out,
-- leaning back slightly, while the wizard rises and vanishes; it eases off after landing.
local FLOAT = { RightShoulder = point(0.42, -1, 0.08), RightElbow = bend(6), RightWrist = bend(0, 0, -15),
	LeftShoulder = point(-0.42, -1, 0.08), LeftElbow = bend(6), LeftWrist = bend(0, 0, 15), Waist = bend(5) }

local BEHAVIOR = {
	Teleport = {
		length = 0.75,
		pose = function(t)
			return FLOAT, smooth(0, 0.12, t) * (1 - smooth(0.45, 0.75, t))
		end,
	},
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

-- Held poses (Gestures.hold): one that lasts while something does, under any cast's gesture. Levitate (a wizard cape's
-- levitation, Levitation.luau): floating upright, arms held out low to the sides with the palms down, one knee drawn up
-- and the toes pointed, all breathing slowly with the float's bob. Legs: +x swings a hip or bends a knee forward, an
-- ankle's -x points the toes down.
local HOLDS = {
	Levitate = function(t)
		local s = math.sin(t * 2 * math.pi * 0.55)
		local lift = 0.06 * s
		return {
			RightShoulder = point(0.75, -0.62 + lift, -0.28), RightElbow = bend(22), RightWrist = bend(0, 0, -12),
			LeftShoulder = point(-0.75, -0.62 + lift, -0.28), LeftElbow = bend(22), LeftWrist = bend(0, 0, 12),
			Waist = bend(3 + 2 * s),
			RightHip = bend(18 + 3 * s), RightKnee = bend(-38 - 4 * s), RightAnkle = bend(-30),
			LeftHip = bend(-4 - 2 * s), LeftKnee = bend(-16), LeftAnkle = bend(-26),
		}
	end,
}
local HOLD_IN, HOLD_OUT = 0.25, 0.35 -- seconds to blend a held pose in, and out after it ends

local active = {} -- one joint writer per character for the equipped stance and any cast over it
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
	local torso = char:FindFirstChild("Torso")
	if torso and not motors.RightShoulder then
		motors.RightShoulder = torso:FindFirstChild("Right Shoulder")
	end
	return motors
end

local function rigFor(char)
	local rig = active[char]
	if not rig then
		rig = { motors = motorsOf(char) }
		active[char] = rig
	end
	return rig
end

local function staffEquipped(model)
	local char = model.Parent
	if char and char:IsA("Model") then
		local rig = rigFor(char)
		rig.staff = model
		rig.grip = nil
	end
end

local STAFF_TAG = "SpellsmithHeldStaff"
CollectionService:GetInstanceAddedSignal(STAFF_TAG):Connect(staffEquipped)
for _, model in CollectionService:GetTagged(STAFF_TAG) do
	staffEquipped(model)
end

-- Arm and shaft directions in torso space. Keep the idle crown above the ground even on the longest staff.
local IDLE_ARM = point(.48, -.95, -.12)
local READY_ARM = point(.65, -.65, -.59)
local READY_R6_ARM = point(.48, -.24, -.86)
local IDLE_SHAFT = Vector3.new(.36, -.31, -.88).Unit
local READY_SHAFT = Vector3.new(.12, .95, -.25).Unit
local CAST_SHAFT = Vector3.new(.02, .18, -1).Unit
local IDLE_ELBOW, READY_ELBOW = bend(14), bend(78)

-- Express a desired child-part rotation in the actual shoulder, elbow or wrist joint basis.
local function jointRotation(joint, relative)
	local a, b
	if joint:IsA("AnimationConstraint") then
		a, b = joint.Attachment0, joint.Attachment1
		if not a or not b then return CFrame.identity end
		a, b = a.CFrame, b.CFrame
	else
		a, b = joint.C0, joint.C1
	end
	return a.Rotation:Inverse() * relative * b.Rotation
end

local function staffArm(rig, root, dt, pose, weight)
	local model = rig.staff
	if not rig.grip then
		local handle = if model:IsA("Model") then model.PrimaryPart else model
		rig.grip = handle and handle:FindFirstChild("Grip")
	end
	local grip = rig.grip
	if not grip or not grip.Part0 then return end
	local segmented = grip.Part0.Name == "RightHand"
	local motors = rig.motors
	if not motors.RightShoulder or (segmented and not (motors.RightElbow and motors.RightWrist)) then
		rig.motors = motorsOf(root.Parent)
		return
	end

	local target = CastZones.canCast(root.Position) and 1 or 0
	local phase = rig.phase or target
	phase += math.clamp(target - phase, -dt / .32, dt / .32)
	rig.phase = phase
	local blend = phase * phase * (3 - 2*phase)
	local arm = IDLE_ARM:Lerp(segmented and READY_ARM or READY_R6_ARM, blend)
	local elbow = IDLE_ELBOW:Lerp(READY_ELBOW, blend)
	local shaft = IDLE_SHAFT:Lerp(READY_SHAFT, blend).Unit
	if weight > 0 then
		-- Carry the wand gesture outboard: a staff has a long pommel behind the fist during a thrust or slam.
		local gestureDir = pose.RightShoulder:VectorToWorldSpace(DOWN)
		local reach = point(.55 + .45 * gestureDir.X, .84 * gestureDir.Y, math.min(-.32, gestureDir.Z))
		arm = arm:Lerp(reach, .8 * weight)
		elbow = elbow:Lerp(pose.RightElbow, .72 * weight)
		shaft = shaft:Lerp(CAST_SHAFT, weight).Unit
	end
	pose.RightShoulder = jointRotation(motors.RightShoulder, arm)
	if segmented then
		pose.RightElbow = jointRotation(motors.RightElbow, elbow)
		local inForearm = (arm * elbow):VectorToObjectSpace(shaft)
		local wrist = CFrame.fromRotationBetweenVectors(grip.C0.UpVector, inForearm)
		pose.RightWrist = jointRotation(motors.RightWrist, wrist)
	else
		-- R6 has no wrist. Turn the gripped prop at the palm while its single arm lifts.
		local inGrip = (arm * grip.C0.Rotation):VectorToObjectSpace(shaft)
		grip.Transform = CFrame.fromRotationBetweenVectors(Vector3.yAxis, inGrip)
	end
end

-- A still copy of a wizard holding a staff, posed as where casting does not work (the lobby's carry: the arm down, the
-- staff pointing ahead and down, as staffArm poses it there): the right arm's Transforms by joint, and on R6 the grip's.
-- For the wizard's picture in the Wizard Gear window (ItemView, since 2026-12-16). nil when the rig lacks the joints.
function Gestures.restingArm(char, grip)
	if not (grip and grip.Part0) then return nil end
	local motors = motorsOf(char)
	local segmented = grip.Part0.Name == "RightHand"
	if not motors.RightShoulder or (segmented and not (motors.RightElbow and motors.RightWrist)) then return nil end
	local out = { [motors.RightShoulder] = jointRotation(motors.RightShoulder, IDLE_ARM) }
	if segmented then
		out[motors.RightElbow] = jointRotation(motors.RightElbow, IDLE_ELBOW)
		local inForearm = (IDLE_ARM * IDLE_ELBOW):VectorToObjectSpace(IDLE_SHAFT)
		out[motors.RightWrist] = jointRotation(motors.RightWrist, CFrame.fromRotationBetweenVectors(grip.C0.UpVector, inForearm))
	else
		local inGrip = (IDLE_ARM * grip.C0.Rotation):VectorToObjectSpace(IDLE_SHAFT)
		out[grip] = CFrame.fromRotationBetweenVectors(Vector3.yAxis, inGrip)
	end
	return out
end

-- Holds a pose (a name in HOLDS) on a character until untilClock (os.clock()); a cast's gesture plays over it. Called
-- again, it moves the end; Gestures.hold(char, nil) lets it go now.
function Gestures.hold(char, name, untilClock)
	if not char or not (active[char] or char:FindFirstChild("RightShoulder", true)) then return end
	local rig = rigFor(char)
	if not name then
		if rig.hold then rig.hold.stop = math.min(rig.hold.stop, os.clock()) end
		return
	end
	if rig.hold and rig.hold.name == name and os.clock() < rig.hold.stop + HOLD_OUT then
		rig.hold.stop = untilClock
	else
		rig.hold = { name = name, pose = HOLDS[name], start = os.clock(), stop = untilClock }
	end
end

function Gestures.play(char, behaviorId, elementId)
	if not char or not (active[char] or char:FindFirstChild("RightShoulder", true)) then return end
	local rig = rigFor(char)
	rig.start = os.clock()
	rig.gesture = BEHAVIOR[behaviorId] or BEHAVIOR.Projectile
	rig.hand = OFFHAND[elementId] or OFFHAND.Fire
end

RunService.PreSimulation:Connect(function(dt)
	local now = os.clock()
	for char, rig in pairs(active) do
		local root = char:FindFirstChild("HumanoidRootPart")
		if rig.staff and rig.staff.Parent ~= char then
			rig.staff, rig.grip, rig.phase, rig.gesture = nil, nil, nil, nil
		end
		if rig.gesture and now - rig.start >= rig.gesture.length then rig.gesture = nil end
		if rig.hold and now >= rig.hold.stop + HOLD_OUT then rig.hold = nil end
		local pose, weight, castWeight = {}, 0, 0
		if rig.gesture and root then
			pose, weight = rig.gesture.pose(now - rig.start, rig.hand)
			castWeight = weight
		end
		if rig.hold and root and rig.hold.pose then
			local h = rig.hold
			local held = smooth(h.start, h.start + HOLD_IN, now) * (1 - smooth(h.stop, h.stop + HOLD_OUT, now))
			local hpose = h.pose(now - h.start)
			if castWeight > 0 then -- the cast plays over the held pose
				pose, weight = mix(hpose, pose, castWeight), math.max(held, castWeight)
			else
				pose, weight = hpose, held
			end
		end
		if rig.staff and root then
			staffArm(rig, root, dt, pose, castWeight)
		end
		for joint, motor in pairs(rig.motors) do
			local cf = pose[joint]
			if cf and motor.Parent then
				local heldArm = rig.grip and (joint == "RightShoulder" or joint == "RightElbow" or joint == "RightWrist")
				local locomotion = animated(motor)
				local out = heldArm and cf or locomotion:Lerp(cf, weight)
				motor.Transform = out
				written[motor] = out
			elseif written[motor] then
				if motor.Parent and motor.Transform == written[motor] then
					motor.Transform = base[motor] or CFrame.identity
				end
				written[motor] = nil
			end
		end
		if not char.Parent or (not rig.staff and not rig.gesture and not rig.hold) then active[char] = nil end
	end
end)

return Gestures
