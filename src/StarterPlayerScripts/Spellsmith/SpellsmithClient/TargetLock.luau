-- The target lock (wiki/concepts/combat-and-controls.md, since 2026-12-12): a click or a tap on an enemy (in the Battle
-- Arena also another wizard) locks onto it, and casts aim at it wherever it moves (F or a click on it on desktop, the
-- Cast button on touch), until it falls, goes farther than Config.TargetLockRange, or another one is picked. Picking it
-- casts the first spell at it (since 2026-12-13). On desktop a click on anything else lets it go (and casts at the
-- cursor, as before). A red reticle turns round the locked one's body, seen through walls but never over the player.
-- Only this player sees it; the server still decides where spells land, from the aim point the client sends, as it
-- always has.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))

local Lock = {}

local player = Players.LocalPlayer
local RETICLE = "rbxassetid://128487731868407" -- the aim crosshair's ring (AimIndicator.luau)
local RED = Color3.fromRGB(255, 70, 70)
local SPIN = 70 -- degrees a second
-- The reticle is a small ring of RETICLE_PX pixels at the body's middle, the same size near or far and on any enemy
-- (since 2026-12-13, at the owner's word: "it should always be small"). Until then it was the body's size in studs
-- (1.3 times, plus 20 pixels), which on a Mire Brute or the Overlord covered the whole creature; and before that it was
-- sized from the whole model, whose aura disc blew it up to 48 studs.
local RETICLE_PX, WIZARD = 58, 5

local ctx -- { enemies = Folder, rivals() -> { character models }, root() -> BasePart? }
local target, reticle, anchor = nil, nil, nil
local pickParams = RaycastParams.new()
pickParams.FilterType = Enum.RaycastFilterType.Include

function Lock.init(context)
	ctx = context
end

local function alive(model)
	if not model or not model.Parent or not model:IsA("Model") or not model.PrimaryPart then
		return false
	end
	local hp = model:GetAttribute("HP") -- an enemy's, set to 0 as it falls (EnemyService)
	if hp ~= nil and hp <= 0 then
		return false
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	return hum == nil or hum.Health > 0
end

local function inRange(model)
	local root = ctx.root()
	return root ~= nil and (model.PrimaryPart.Position - root.Position).Magnitude <= Config.TargetLockRange
end

-- How big a body is, in studs: an enemy's root part, which EnemyService sizes to the body (not the whole model, whose
-- aura disc can be 24 studs across), or a wizard's WIZARD.
local function bodySize(model)
	if Players:GetPlayerFromCharacter(model) then
		return WIZARD
	end
	return math.max(model.PrimaryPart.Size.X, model.PrimaryPart.Size.Y)
end

-- The enemy or rival wizard that `part` belongs to, among `candidates`.
local function owner(part, candidates)
	local node = part
	while node and not table.find(candidates, node) do
		node = node.Parent
	end
	return node
end

-- The enemy or rival under a point on the screen (viewport pixels, as GetMouseLocation gives them), or else the one
-- whose outline on screen is nearest the point within `slack` pixels (a finger is wider than a cursor); nil if none.
-- Only living ones within Config.TargetLockRange count. A ray finds them through walls: a lock can be picked behind
-- cover, and the reticle shows through it.
function Lock.pick(point, slack)
	local camera = workspace.CurrentCamera
	local candidates = {}
	for _, model in ctx.enemies:GetChildren() do
		if alive(model) and inRange(model) then
			table.insert(candidates, model)
		end
	end
	for _, model in ctx.rivals() do
		if alive(model) and inRange(model) then
			table.insert(candidates, model)
		end
	end
	if #candidates == 0 then
		return nil
	end
	local ray = camera:ViewportPointToRay(point.X, point.Y)
	pickParams.FilterDescendantsInstances = candidates
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, pickParams)
	local model = hit and owner(hit.Instance, candidates)
	if model then
		return model
	end
	local focal = (camera.ViewportSize.Y / 2) / math.tan(math.rad(camera.FieldOfView / 2))
	local best, bestGap = nil, slack
	for _, candidate in candidates do
		local at = camera:WorldToViewportPoint(candidate.PrimaryPart.Position)
		if at.Z > 0 then
			local radius = bodySize(candidate) / 2 * focal / at.Z -- its body's outline, roughly, as a circle on screen
			local gap = (Vector2.new(at.X, at.Y) - point).Magnitude - radius
			if gap < bestGap then
				best, bestGap = candidate, gap
			end
		end
	end
	return best
end

-- Locks onto `model`, or lets go with nil.
function Lock.set(model)
	if model == target then
		return
	end
	if reticle then
		reticle:Destroy()
		anchor:Destroy()
	end
	reticle, anchor, target = nil, nil, nil
	if not alive(model) then
		return
	end
	target = model
	-- the reticle hangs on an invisible part of its own, moved every frame (placeReticle): an offset from the enemy's
	-- own part went astray on a turned enemy and the reticle never showed
	anchor = Instance.new("Part") -- made here, so only this player has it
	anchor.Name = "SpellsmithLockAnchor"
	anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.CanTouch = true, false, false, false
	anchor.Transparency, anchor.Size, anchor.CastShadow = 1, Vector3.one * 0.1, false
	anchor.CFrame = CFrame.new(model.PrimaryPart.Position)
	anchor.Parent = workspace.CurrentCamera
	reticle = Instance.new("BillboardGui")
	reticle.Name = "SpellsmithLockReticle"
	reticle.Adornee = anchor
	reticle.Size = UDim2.fromOffset(RETICLE_PX, RETICLE_PX)
	reticle.AlwaysOnTop = true
	reticle.LightInfluence = 0
	local ring = Instance.new("ImageLabel")
	ring.Name = "Ring"
	ring.BackgroundTransparency = 1
	ring.Size = UDim2.fromScale(1, 1)
	ring.Image = RETICLE
	ring.ImageColor3 = RED
	ring.ImageTransparency = 0.1
	ring.Parent = reticle
	reticle.Parent = player:WaitForChild("PlayerGui")
end

-- The locked model, or nil.
function Lock.get()
	return target
end

-- Where a cast at the locked target aims (its middle part), or nil.
function Lock.point()
	return target and target.PrimaryPart and target.PrimaryPart.Position
end

-- The reticle is never drawn over the player, as the guide's hovering arrow is not (GuideArrows.luau): while the target
-- is farther from the camera than the player, it is drawn in the world, depth-tested, slid along the camera's line of
-- sight to just behind the player, its studs scaled down to match, so it looks the same on screen and shows through
-- whatever stands behind the player. Nearer than the player, it is drawn on top of everything.
local function placeReticle()
	local camera = workspace.CurrentCamera
	local char = player.Character
	local eye, look = camera.CFrame.Position, camera.CFrame.LookVector
	-- the body's middle: a flyer's model hangs AimLift studs over its root (EnemyService)
	local point = target.PrimaryPart.Position + Vector3.new(0, target:GetAttribute("AimLift") or 0, 0)
	local depth = (point - eye):Dot(look)
	local k = 1
	if char then
		local frame, size = char:GetBoundingBox()
		local far = (frame.Position - eye):Dot(look) + math.abs(frame.RightVector:Dot(look)) * size.X / 2
			+ math.abs(frame.UpVector:Dot(look)) * size.Y / 2 + math.abs(frame.LookVector:Dot(look)) * size.Z / 2
		if depth > far + 1 then
			k = (far + 1) / depth
		end
	end
	reticle.AlwaysOnTop = k == 1
	anchor.CFrame = CFrame.new(eye + (point - eye) * k) -- on the body's middle, or along the line of sight to it
end

-- Every frame: the reticle turns and keeps behind the player, and the lock lets go once its target has fallen, gone, or
-- got too far.
function Lock.update(dt)
	if not target then
		return
	end
	if not alive(target) or not inRange(target) then
		Lock.set(nil)
		return
	end
	placeReticle()
	local ring = reticle:FindFirstChild("Ring")
	if ring then
		ring.Rotation = (ring.Rotation + SPIN * dt) % 360
	end
end

return Lock
