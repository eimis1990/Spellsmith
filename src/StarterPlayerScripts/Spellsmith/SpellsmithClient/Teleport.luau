-- The wizard's teleport (wiki/concepts/combat-and-controls.md), in place of the dash since 2026-12-11. The wizard
-- rises a little with the arms down and out (CastGestures' "Teleport" pose), then vanishes and reappears up to
-- Config.TeleportDistance ahead, the way the character faces, and drops back to the ground. Where it left, a dark
-- silhouette of the character in that pose stays for Config.AfterimageTime seconds.
--
-- The way is checked first, so a teleport never passes a wall: a sphere cast along it stops at anything solid that
-- raycasts see, and the invisible walls (parts in folders named "Bounds", which raycasts cannot see) and a closed
-- boss gate are tested box by box. The spot must have a floor under it no more than a step higher than the start,
-- else the jump is shortened until one does. It moves only this client's own character (whose position Roblox
-- replicates); the server's checks on casting and damage are untouched. The client tells the server as it rises
-- (the Teleport remote), and the server passes it on to every other client (Fx "teleport"), which plays the pose, the
-- puffs and the afterimage for that player (Teleport.remote).
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))
local Remotes = ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Remotes")

local Teleport = {}

local RADIUS = 1.3 -- the character's half-width for the way's checks
local STEP_UP = 4 -- the landing may be at most this much higher than the start
local SILHOUETTE = Color3.fromRGB(28, 16, 44) -- the afterimage: near-black violet

local busy = false

-- The distance along a straight move (origin, unit dir, length) at which a sphere of RADIUS first touches the box
-- part, or nil. The box is grown by RADIUS and the segment tested against it in the part's own frame (slab test).
local function boxHit(part, origin, dir, length)
	local cf = part.CFrame
	local o = cf:PointToObjectSpace(origin)
	local d = cf:VectorToObjectSpace(dir)
	local half = part.Size / 2 + Vector3.one * RADIUS
	local t0, t1 = 0, length
	for _, axis in ipairs({ "X", "Y", "Z" }) do
		local oa, da, h = o[axis], d[axis], half[axis]
		if math.abs(da) < 1e-6 then
			if oa < -h or oa > h then
				return nil
			end
		else
			local a, b = (-h - oa) / da, (h - oa) / da
			if a > b then
				a, b = b, a
			end
			t0, t1 = math.max(t0, a), math.min(t1, b)
			if t0 > t1 then
				return nil
			end
		end
	end
	return t0
end

-- Parts raycasts cannot see that still stop a player: invisible walls, and a boss gate while it is closed.
local function hiddenWalls()
	local list = {}
	local map = workspace:FindFirstChild("Map")
	if not map then
		return list
	end
	for _, folder in ipairs(map:GetDescendants()) do
		if folder.Name == "Bounds" or folder.Name == "BossGate" then
			for _, p in ipairs(folder:GetDescendants()) do
				if p:IsA("BasePart") and p.CanCollide and not p.CanQuery then
					table.insert(list, p)
				end
			end
		end
	end
	return list
end

-- How far the character at root can go along dir (at most `length`), and the root's position there, or nil when the
-- way is blocked within a few studs.
local function destination(char, root, dir, length)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char, workspace:FindFirstChild("Effects") }
	params.RespectCanCollide = true
	local origin = root.Position
	local hit = workspace:Spherecast(origin, RADIUS, dir * length, params)
	local reach = hit and hit.Distance or length
	for _, wall in ipairs(hiddenWalls()) do
		local t = boxHit(wall, origin, dir, reach)
		if t then
			reach = math.min(reach, t)
		end
	end
	local down = workspace:Raycast(origin, Vector3.new(0, -12, 0), params)
	local startFloor = down and down.Position.Y or origin.Y - 3
	local height = origin.Y - startFloor -- the root's height over the floor, kept on landing
	reach -= 0.5
	while reach >= 3 do
		local spot = origin + dir * reach
		local floor = workspace:Raycast(spot + Vector3.new(0, STEP_UP + 1, 0), Vector3.new(0, -(STEP_UP + 30), 0), params)
		if floor and floor.Position.Y <= startFloor + STEP_UP then
			return Vector3.new(spot.X, floor.Position.Y + height, spot.Z)
		end
		reach -= 2
	end
	return nil
end

-- A dark, see-through copy of every visible part of the character in its pose, with its root at rootCF, fading out
-- over its last 0.8 s. Parts are placed relative to the character's root, so another client can lay it where the
-- teleport started even when the character has already moved on its screen. The copies lose their textures, faces and
-- clothes and take one near-black violet, 40% see-through (a Highlight's fill does not draw on see-through parts).
local function afterimage(char, rootCF)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local ghost = Instance.new("Model")
	ghost.Name = "Afterimage"
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 0.95 and p.LocalTransparencyModifier < 0.95 then
			local copy = p:Clone()
			for _, c in ipairs(copy:GetChildren()) do
				if c:IsA("SpecialMesh") then
					c.TextureId = ""
					c.VertexColor = Vector3.one
				else
					c:Destroy()
				end
			end
			if copy:IsA("MeshPart") then
				copy.TextureID = ""
			end
			if copy:IsA("UnionOperation") then
				copy.UsePartColor = true
			end
			copy.Color = SILHOUETTE
			copy.Material = Enum.Material.SmoothPlastic
			copy.MaterialVariant = ""
			copy.Reflectance = 0
			copy.Transparency = 0.4
			copy.Anchored = true
			copy.CanCollide = false
			copy.CanQuery = false
			copy.CanTouch = false
			copy.CastShadow = false
			copy.Massless = true
			copy.CFrame = rootCF * root.CFrame:ToObjectSpace(p.CFrame)
			copy.Parent = ghost
		end
	end
	ghost.Parent = workspace:FindFirstChild("Effects") or workspace
	local fade = 0.8
	task.delay(Config.AfterimageTime - fade, function()
		local info = TweenInfo.new(fade, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		for _, p in ipairs(ghost:GetChildren()) do
			TweenService:Create(p, info, { Transparency = 1 }):Play()
		end
	end)
	Debris:AddItem(ghost, Config.AfterimageTime + 0.1)
end

-- Starts a teleport for the local character. onStart() runs when it leaves (for the HUD's cooldown and effects),
-- with the departure and arrival points; returns false (and does nothing) when the way is blocked.
function Teleport.go(char, hum, root, gestures, effects)
	if busy then
		return false
	end
	local look = root.CFrame.LookVector
	local dir = Vector3.new(look.X, 0, look.Z)
	if dir.Magnitude < 0.1 then
		return false
	end
	dir = dir.Unit
	local target = destination(char, root, dir, Config.TeleportDistance)
	if not target then
		return false
	end
	busy = true
	local attachment = root:FindFirstChild("RootAttachment") or Instance.new("Attachment", root)
	local hold = Instance.new("LinearVelocity") -- lifts the wizard, then holds them still in the air
	hold.Name = "TeleportHold"
	hold.Attachment0 = attachment
	hold.RelativeTo = Enum.ActuatorRelativeTo.World
	hold.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	hold.VectorVelocity = Vector3.new(0, Config.TeleportLift / Config.TeleportRise, 0)
	hold.MaxForce = 1e6
	hold.Parent = root
	gestures.play(char, "Teleport")
	effects.teleportOut(root.Position)
	Remotes.Teleport:FireServer(root.CFrame, target)
	task.delay(Config.TeleportRise, function()
		if not root.Parent or hum.Health <= 0 then
			hold:Destroy()
			busy = false
			return
		end
		hold.VectorVelocity = Vector3.zero
		afterimage(char, root.CFrame)
		local from = root.Position
		local lifted = target + Vector3.new(0, Config.TeleportLift, 0) -- as high over the new floor as they rose
		char:PivotTo(CFrame.lookAt(lifted, lifted + dir))
		effects.teleportIn(lifted, from)
		effects.teleportFeel(hum, root, from)
		task.delay(Config.TeleportHover, function()
			hold:Destroy() -- and down they come
			busy = false
		end)
	end)
	return true
end

-- Another player's teleport, from the server's "teleport" event: their rise pose and puff now, and after the rise
-- the afterimage where they started (from, their root then, lifted as they rose) and the puff where they arrive.
function Teleport.remote(char, from, to, gestures, effects)
	if not char or not char:FindFirstChild("HumanoidRootPart") then
		return
	end
	gestures.play(char, "Teleport")
	effects.teleportOut(from.Position)
	task.delay(Config.TeleportRise, function()
		if char.Parent then
			afterimage(char, from + Vector3.new(0, Config.TeleportLift, 0))
		end
		effects.teleportIn(to + Vector3.new(0, Config.TeleportLift, 0))
	end)
end

return Teleport
