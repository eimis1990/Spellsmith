-- Brings the market salesmen to life. Each NPC tagged "Salesman" (a generated R15 avatar standing behind a
-- market counter, kept in workspace.Salesmen; see wiki/entities/lobby.md) loops Roblox's standard R15 idle
-- animation, so it breathes and drops its arms instead of standing in the generator's A-pose.
local CollectionService = game:GetService("CollectionService")

local IDLE = "rbxassetid://507766666" -- the idle ("Animation1") of Roblox's default R15 Animate script

local function prepare(npc)
	if npc.Name == "Wand Merchant" then
		local root = npc:FindFirstChild("HumanoidRootPart")
		if root and not root:FindFirstChild("WandMarketPrompt") then
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "WandMarketPrompt"
			prompt.ObjectText = "Wands & Staffs"
			prompt.ActionText = "Browse shop"
			prompt.MaxActivationDistance = 13
			prompt.RequiresLineOfSight = false
			prompt.Parent = root
		end
	end
	local humanoid = npc:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
	local animation = Instance.new("Animation")
	animation.AnimationId = IDLE
	local track = animator:LoadAnimation(animation)
	track.Looped = true
	track:Play(0)
end

for _, npc in CollectionService:GetTagged("Salesman") do
	task.spawn(prepare, npc)
end
CollectionService:GetInstanceAddedSignal("Salesman"):Connect(prepare)
