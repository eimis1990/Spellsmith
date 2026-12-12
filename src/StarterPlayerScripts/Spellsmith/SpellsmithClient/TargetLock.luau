-- The target lock (wiki/concepts/combat-and-controls.md, since 2026-12-12): a click or a tap on an enemy (in the Battle
-- Arena also another wizard) locks onto it, and casts aim at it wherever it moves (F or a click on it on desktop, the
-- Cast button on touch), until it falls, goes farther than Config.TargetLockRange, or another one is picked. On desktop
-- a click on anything else lets it go (and casts at the cursor, as before). The locked one has a gold outline and a red
-- reticle turning round it, both seen through walls. Only this player sees them; the server still decides where spells
-- land, from the aim point the client sends, as it always has.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))

local Lock = {}

local player = Players.LocalPlayer
local RETICLE = "rbxassetid://128487731868407" -- the aim crosshair's ring (AimIndicator.luau)
local GOLD = Color3.fromRGB(255, 214, 110)
local RED = Color3.fromRGB(255, 70, 70)
local SPIN = 70 -- degrees a second

local ctx -- { enemies = Folder, rivals() -> { character models }, root() -> BasePart? }
local target, outline, reticle = nil, nil, nil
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
			local _, size = candidate:GetBoundingBox()
			local radius = math.max(size.X, size.Y) / 2 * focal / at.Z -- its outline, roughly, as a circle on screen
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
	if outline then
		outline:Destroy()
	end
	if reticle then
		reticle:Destroy()
	end
	outline, reticle, target = nil, nil, nil
	if not alive(model) then
		return
	end
	target = model
	outline = Instance.new("Highlight") -- made here, so only this player has it
	outline.Name = "SpellsmithLock"
	outline.FillColor, outline.FillTransparency = RED, 0.82
	outline.OutlineColor, outline.OutlineTransparency = GOLD, 0
	outline.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	outline.Adornee = model
	outline.Parent = model
	local frame, size = model:GetBoundingBox()
	local span = math.clamp(math.max(size.X, size.Y) * 1.35, 4, 48) -- studs: round the whole body
	reticle = Instance.new("BillboardGui")
	reticle.Name = "SpellsmithLockReticle"
	reticle.Adornee = model.PrimaryPart
	reticle.StudsOffsetWorldSpace = frame.Position - model.PrimaryPart.Position -- on the body's middle
	reticle.Size = UDim2.fromScale(span, span)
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

-- Every frame: the reticle turns, and the lock lets go once its target has fallen, gone, or got too far.
function Lock.update(dt)
	if not target then
		return
	end
	if not alive(target) or not inRange(target) then
		Lock.set(nil)
		return
	end
	local ring = reticle and reticle:FindFirstChild("Ring")
	if ring then
		ring.Rotation = (ring.Rotation + SPIN * dt) % 360
	end
end

return Lock
