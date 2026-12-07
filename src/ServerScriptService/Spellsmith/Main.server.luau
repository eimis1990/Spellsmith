-- Spellsmith server entry point: wires remotes to services, spawns enemies, equips wands.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Remotes = Shared:WaitForChild("Remotes")
local Defs = require(Shared.SpellDefinitions)
local Config = require(Shared.Config)
local Factory = require(Shared.SpellFactory)
local Enemy = require(script.Parent.EnemyService)
local Progression = require(script.Parent.ProgressionService)
local Portal = require(script.Parent.PortalService)
local Spell = require(script.Parent.SpellService)

if RunService:IsStudio() then
	print(string.format("[Spellsmith] spell self-check passed: %d combinations", Factory.selfCheck()))
end

-- Cosmetic wand welded to the hand. Not a Tool: tools would steal the 1-3 hotkeys and add an animation lock.
local function giveWand(char)
	local hand = char:WaitForChild("RightHand", 5) or char:FindFirstChild("Right Arm")
	if not hand or char:FindFirstChild("Wand") then
		return
	end
	local function piece(name, size, color, material)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Color = color
		p.Material = material
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		return p
	end
	local wand = piece("Wand", Vector3.new(0.22, 0.22, 2.2), Color3.fromRGB(110, 75, 45), Enum.Material.Wood)
	local tip = piece("Tip", Vector3.one * 0.55, Defs.Elements[Config.Starting[1]].color, Enum.Material.Neon)
	tip.Shape = Enum.PartType.Ball
	tip.CFrame = wand.CFrame * CFrame.new(0, 0, -1.2)
	local tipWeld = Instance.new("WeldConstraint")
	tipWeld.Part0 = wand
	tipWeld.Part1 = tip
	tipWeld.Parent = tip
	local light = Instance.new("PointLight")
	light.Range = 8
	light.Brightness = 1.5
	light.Color = tip.Color
	light.Parent = tip
	tip.Parent = wand

	local grip = Instance.new("Weld")
	grip.Part0 = hand
	grip.Part1 = wand
	grip.C0 = hand.Name == "RightHand" and CFrame.new(0, -0.15, -0.9) or CFrame.new(0, -1, -0.9)
	grip.Parent = wand
	wand.Parent = char
end

local function onPlayer(player)
	Progression.add(player)
	player.CharacterAdded:Connect(giveWand)
	if player.Character then
		giveWand(player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	Spell.removePlayer(player)
	Progression.remove(player)
end)

Remotes.Ready.OnServerEvent:Connect(function(player)
	Progression.push(player)
end)
Remotes.Cast.OnServerEvent:Connect(function(player, slot, aim)
	Spell.cast(player, slot, aim)
end)
Remotes.SaveSpell.OnServerEvent:Connect(function(player, slot, config)
	Progression.saveSpell(player, slot, config)
end)
Remotes.TestSpell.OnServerEvent:Connect(function(player, config)
	Spell.test(player, config)
end)
Remotes.DevUnlockAll.OnServerEvent:Connect(function(player)
	if RunService:IsStudio() then -- development only: ignored on live servers
		Progression.unlockAll(player)
	end
end)

-- Enemies spawn at the marker parts placed in the world; each marker names its enemy type.
-- A marker may carry an "Aggro" attribute for its first spawn only (the greeter slime that walks up to new players).
Enemy.onDefeat = Progression.onDefeat
for _, marker in ipairs(workspace:WaitForChild("EnemySpawns"):GetChildren()) do
	Enemy.spawn(marker:GetAttribute("EnemyType"), marker.Position, { yaw = math.rad(marker.Orientation.Y), aggro = marker:GetAttribute("Aggro") })
end
Enemy.start()
Portal.start()
