-- Levitation, a wizard cape's gift (wiki/concepts/combat-and-controls.md, wiki/entities/wizard-capes.md). A wearer who
-- presses Jump twice within Config.LevitateDoubleTap rises to LevitateHeight over the floor they left (never more than
-- that over where they are), floats there for their cape's `float` seconds, bobbing gently, moving at its `speed`
-- times their walking speed, and then sinks softly down. Once a jump: they must land before the next, and the cape's
-- `cooldown` counts from one lift-off to the next (Config.Capes).
--
-- The wearer's own client moves their character, as Roblox gives each client its character's physics: a
-- LinearVelocity on the root sets its velocity, upwards towards the float's height and level the way the player
-- steers (the Humanoid's MoveDirection) at their walking speed times the cape's, so a slow still slows them. It asks the server (the Levitate remote), which sets the player's LevitateUntil
-- attribute; every client then draws every levitating wizard: the held Levitate pose (CastGestures), a magic circle of
-- the cape's colours under their feet with sparkles falling from it, and the cape billowing (Capes.luau).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Remotes = Shared:WaitForChild("Remotes")
local Config = require(Shared:WaitForChild("Config"))
local MagicCircles = require(script.Parent.MagicCircles)

local Levitation = {}

local player = Players.LocalPlayer
local ctx -- { gestures, sound(name, position, pitch, volume), toast(text, color), busy() }
local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"
local CIRCLE = 5.5 -- studs across, under the feet
local BOB = 0.22 -- studs up and down while afloat
local AIR = Enum.Material.Air

local lastPress = -1
local readyAt = 0 -- os.clock() when the next lift-off is allowed
local landed = true -- touched the ground since the last lift-off
local floorY = nil -- the height of the last floor stood on
local lastWarn = 0
local active = nil -- the local wearer's float: { char, hum, root, lv, start, stop, target, sinking }

local BLOCKED = {
	[Enum.HumanoidStateType.Swimming] = true, [Enum.HumanoidStateType.Climbing] = true,
	[Enum.HumanoidStateType.Seated] = true, [Enum.HumanoidStateType.Dead] = true,
	[Enum.HumanoidStateType.Physics] = true, [Enum.HumanoidStateType.Ragdoll] = true,
	[Enum.HumanoidStateType.FallingDown] = true, [Enum.HumanoidStateType.PlatformStanding] = true,
}

local function feetOf(hum, root)
	return root.Position.Y - hum.HipHeight - root.Size.Y / 2
end

local function parts()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	return char, hum, root
end

-- Ends the local float at once (a teleport, a loading screen, a fall into water, a death).
function Levitation.stop()
	if not active then
		return
	end
	local a = active
	active = nil
	a.lv:Destroy()
	ctx.gestures.hold(a.char, nil)
	if not a.sinking then
		Remotes.Levitate:FireServer("stop") -- cut short: the others stop drawing it too
	end
end

function Levitation.active()
	return active ~= nil
end

-- Lands early (since 2026-12-14: a press of Jump while afloat, or a stun): the float starts sinking now, as it does when
-- its time runs out, and the server is told, so the others stop drawing it.
local hinted = false
local function land()
	local a = active
	if not a or a.sinking then
		return
	end
	a.sinking = os.clock()
	Remotes.Levitate:FireServer("stop")
	ctx.gestures.hold(a.char, nil)
end
Levitation.land = land

local function lift()
	local char, hum, root = parts()
	if not root or not hum or hum.Health <= 0 or active then
		return
	end
	local cape = Config.cape(player:GetAttribute("Cape"))
	if not cape or not char:FindFirstChild("WizardCape") then
		return -- no cape, no levitation: a double jump is only a jump
	end
	if BLOCKED[hum:GetState()] or hum.Sit or ctx.busy() or player:GetAttribute("Stunned") then
		return -- a stun in the Battle Arena holds them on the ground
	end
	local now = os.clock()
	if now < readyAt or not landed then
		if now - lastWarn > 2 then
			lastWarn = now
			ctx.toast(if landed then "Levitation is recharging" else "Land first to levitate again", Color3.fromRGB(200, 196, 214))
		end
		return
	end
	local feet = feetOf(hum, root)
	local target = math.min(floorY or feet, feet) + Config.LevitateHeight
	local attachment = root:FindFirstChild("RootAttachment") or Instance.new("Attachment", root)
	local lv = Instance.new("LinearVelocity")
	lv.Name = "Levitation"
	lv.Attachment0 = attachment
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	lv.VectorVelocity = Vector3.new(0, Config.LevitateRise, 0)
	lv.MaxForce = root.AssemblyMass * workspace.Gravity * 6 -- strong enough to hold, weak enough for a ceiling to stop it
	lv.Parent = root
	-- the cape's float and cooldown, with the Sky Walker pass's more (Config.levitation; the server checks the same)
	local float, cooldown = Config.levitation(cape, player:GetAttribute("SkyWalker"))
	active = { char = char, hum = hum, root = root, lv = lv, start = now, stop = now + float, target = target, cape = cape }
	readyAt = now + cooldown
	landed = false
	Remotes.Levitate:FireServer()
	ctx.gestures.hold(char, "Levitate", active.stop)
	ctx.sound("dash", root.Position, 0.7, 0.5)
	ctx.sound("unlock", root.Position, 1.7, 0.22)
	local cape = Config.cape(player:GetAttribute("Cape"))
	if cape then
		MagicCircles.flash(cape.circle, root.Position - Vector3.new(0, hum.HipHeight + root.Size.Y / 2 - 0.1, 0), 7, cape.color)
	end
	if not hinted then -- once a visit: how to come down
		hinted = true
		ctx.toast("Press Jump again to land", Color3.fromRGB(200, 196, 214))
	end
end

-- One press of Jump: the second within the window lifts off; while afloat, a press lands (not within
-- Config.LevitateLandGuard of the lift-off, so the lifting double press's own bounce does not).
local function press()
	local now = os.clock()
	if active then
		if now - active.start >= Config.LevitateLandGuard then
			land()
		end
		lastPress = -1
		return
	end
	if now - lastPress <= Config.LevitateDoubleTap then
		lastPress = -1
		lift()
	else
		lastPress = now
	end
end

-- The local float's physics, every frame before the simulation.
local function steer()
	local char, hum, root = parts()
	if hum and root and hum:GetState() ~= Enum.HumanoidStateType.Freefall and hum.FloorMaterial ~= AIR and not active then
		floorY = feetOf(hum, root)
		landed = true
	end
	local a = active
	if not a then
		return
	end
	if a.char ~= char or not a.root.Parent or a.hum.Health <= 0 or BLOCKED[a.hum:GetState()] or ctx.busy() then
		Levitation.stop()
		return
	end
	local now = os.clock()
	local feet = feetOf(a.hum, a.root)
	if not a.sinking and player:GetAttribute("Stunned") then
		land() -- a stun in the Battle Arena brings them down
	end
	if not a.sinking and now >= a.stop then
		a.sinking = now
	end
	-- level: the way the player steers, at their walking speed (a slow included) times the cape's speed
	local flat = a.hum.MoveDirection * a.hum.WalkSpeed * a.cape.speed
	if a.sinking then
		a.lv.VectorVelocity = Vector3.new(flat.X, -Config.LevitateSink, flat.Z)
		if a.hum.FloorMaterial ~= AIR or now - a.sinking > 3 then
			Levitation.stop()
			ctx.sound("pop", a.root.Position, 0.8, 0.3)
		end
		return
	end
	local bob = BOB * math.sin((now - a.start) * 2 * math.pi * 0.55)
	a.lv.VectorVelocity = Vector3.new(flat.X, math.clamp((a.target + bob - feet) * 5, -6, Config.LevitateRise), flat.Z)
	if now - a.start > 0.5 and a.hum.FloorMaterial ~= AIR then -- came down on something higher: that is a landing
		Levitation.stop()
	end
end

---------------------------------------------------------------- every levitating wizard, as this client draws them

local looks = {} -- [player] = { circle, emitter, holder, cape, untilClock, ending }

local function until_(p)
	local t = p:GetAttribute("LevitateUntil")
	if type(t) ~= "number" then
		return nil
	end
	local left = t - workspace:GetServerTimeNow()
	return if left > 0 then os.clock() + left else nil
end

local function build(p, cape)
	local circle = MagicCircles.new(cape.circle)
	circle:paint(cape.color, cape.accent, 0.1)
	circle:show(workspace:FindFirstChild("Effects") or workspace)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "LevitateSparkles"
	pe.Texture = SPARKLES
	pe.Color = ColorSequence.new(cape.accent, cape.color)
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Rate = 14
	pe.Lifetime = NumberRange.new(0.7, 1.3)
	pe.Speed = NumberRange.new(0.5, 2)
	pe.SpreadAngle = Vector2.new(25, 25)
	pe.EmissionDirection = Enum.NormalId.Bottom
	pe.Acceleration = Vector3.new(0, -3, 0)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	pe.Shape = Enum.ParticleEmitterShape.Disc
	pe.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	pe.Parent = circle.part
	return { circle = circle, emitter = pe, cape = cape, born = os.clock() }
end

local function drop(p)
	local look = looks[p]
	looks[p] = nil
	if look then
		look.circle:destroy()
	end
end

local function draw(dt)
	local now = os.clock()
	for _, p in Players:GetPlayers() do
		local char = p.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		-- the local wearer's float as this client runs it; anyone else's as the server said
		local untilClock
		if p == player then
			untilClock = active and (if active.sinking then now else active.stop) or nil
		else
			untilClock = until_(p)
		end
		local cape = Config.cape(p:GetAttribute("Cape"))
		local look = looks[p]
		if untilClock and root and hum and cape then
			if not look then
				look = build(p, cape)
				looks[p] = look
			end
			look.ending = nil
			if look.untilClock ~= untilClock and p ~= player then
				ctx.gestures.hold(char, "Levitate", untilClock) -- another wizard's pose, from the server's word
			end
			look.untilClock = untilClock
		elseif look and not look.ending then
			look.ending = now
		end
		if look then
			local fade = if look.ending then math.clamp((now - look.ending) / 0.4, 0, 1) else 0
			local grow = math.clamp((now - look.born) / 0.25, 0, 1)
			if fade >= 1 or not root then
				drop(p)
			else
				local feet = root.Position - Vector3.new(0, (hum and hum.HipHeight or 2) + root.Size.Y / 2 + 0.12, 0)
				look.circle:place(feet, CIRCLE * (0.4 + 0.6 * grow) * (1 + 0.15 * fade))
				look.circle:paint(look.cape.color, look.cape.accent, 0.1 + 0.9 * fade)
				look.circle:step(dt * 2.2) -- turning faster than a ground circle: it is holding someone up
				look.emitter.Enabled = not look.ending
			end
		end
	end
	for p in looks do
		if p.Parent ~= Players then
			drop(p)
		end
	end
end

local function hookTouchJump(button)
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and input.UserInputState == Enum.UserInputState.Begin then
			press()
		end
	end)
end

-- context: { gestures = CastGestures, sound = Effects.sound, toast = HUD.toast, busy = fn }
function Levitation.start(context)
	ctx = context
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return -- typing in a text box
		end
		if input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
			press()
		end
	end)
	-- touch: Roblox's own jump button (the touch controls' JumpButton), wherever and whenever it appears
	local gui = player:WaitForChild("PlayerGui")
	gui.DescendantAdded:Connect(function(d)
		if d.Name == "JumpButton" and d:IsA("GuiButton") and d:FindFirstAncestor("TouchGui") then
			hookTouchJump(d)
		end
	end)
	for _, d in gui:GetDescendants() do
		if d.Name == "JumpButton" and d:IsA("GuiButton") and d:FindFirstAncestor("TouchGui") then
			hookTouchJump(d)
		end
	end
	RunService.PreSimulation:Connect(steer)
	RunService.RenderStepped:Connect(function(dt)
		draw(math.min(dt, 0.05))
	end)
	Players.PlayerRemoving:Connect(drop)
end

return Levitation
