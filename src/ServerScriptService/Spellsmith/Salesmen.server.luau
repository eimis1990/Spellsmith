-- Brings the market salesmen to life. Each NPC tagged "Salesman" (a generated R15 avatar standing behind a
-- market counter, kept in workspace.Salesmen; see wiki/entities/lobby.md) loops Roblox's standard R15 idle
-- animation, so it breathes and drops its arms instead of standing in the generator's A-pose. The two merchants
-- also get the prompt (E) that opens their shop on the client.
local CollectionService = game:GetService("CollectionService")

local IDLE = "rbxassetid://507766666" -- the idle ("Animation1") of Roblox's default R15 Animate script

local SHOPS = {
	["Wand Merchant"] = { prompt = "WandMarketPrompt", object = "Wands & Staffs", action = "Browse shop" },
	["Spell Merchant"] = { prompt = "SpellMarketPrompt", object = "Spells Market", action = "Browse spells" },
}

local function prepare(npc)
	local shop = SHOPS[npc.Name]
	local root = npc:FindFirstChild("HumanoidRootPart")
	if shop and root and not root:FindFirstChild(shop.prompt) then
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = shop.prompt
		prompt.ObjectText = shop.object
		prompt.ActionText = shop.action
		prompt.MaxActivationDistance = 13
		prompt.RequiresLineOfSight = false
		prompt.Parent = root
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
