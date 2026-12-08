-- Spellsmith client entry point: input, local prediction, and wiring between the controllers.
-- The client never decides damage, unlocks, mana or cooldowns; it predicts them for feel and the server corrects.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Remotes = Shared:WaitForChild("Remotes")
local Config = require(Shared:WaitForChild("Config"))
local Defs = require(Shared:WaitForChild("SpellDefinitions"))
local Factory = require(Shared:WaitForChild("SpellFactory"))
local CastZones = require(Shared:WaitForChild("CastZones"))
local UI = require(script:WaitForChild("UIKit"))
local Effects = require(script:WaitForChild("SpellEffectsController"))
local HUD = require(script:WaitForChild("HUDController"))
local Book = require(script:WaitForChild("SpellbookController"))
local Market = require(script:WaitForChild("MarketController"))
local Aim = require(script:WaitForChild("AimIndicator"))
local Music = require(script:WaitForChild("MusicController"))
local Portal = require(script:WaitForChild("PortalEffects"))

local player = Players.LocalPlayer
local enemies = workspace:WaitForChild("Enemies")

local state = {
	unlocked = {},
	defeats = 0,
	level = 1,
	xp = 0,
	xpNeed = Config.xpNeeded(1),
	spells = { false, false, false }, -- saved configs, false = empty slot
	built = {}, -- SpellFactory results per slot
	slot = 1,
	cooldownEnd = { 0, 0, 0 },
	cooldownLen = { 1, 1, 1 },
	manaBase = Config.MaxMana,
	manaT = os.clock(),
}

local holding, assist = false, false
local lastWarn, dashReady = 0, 0

local function mana()
	return math.min(Config.MaxMana, state.manaBase + Config.ManaRegen * (os.clock() - state.manaT))
end

local function rebuild()
	for i = 1, 3 do
		local config = state.spells[i]
		state.built[i] = (config and Factory.isValid(config)) and Factory.build(config) or nil
	end
end

local function parts()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return char, hum, root
	end
	return nil, nil, nil
end

local function setWandColor()
	local spell = state.built[state.slot]
	local wand = player.Character and player.Character:FindFirstChild("Wand")
	local tip = wand and wand:FindFirstChild("Tip")
	if spell and tip then
		tip.Color = spell.element.color
	end
end

---------------------------------------------------------------- aiming

-- The cursor only ever hits enemies or the ground, so tree trunks and canopies never pull the aim point
-- up into the trees (spells still stop on trunks on the server).
local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Include
aimParams.FilterDescendantsInstances = { enemies, workspace:WaitForChild("Map"):WaitForChild("Ground") }

local function enemyOf(instance) -- the enemy model a part belongs to, or nil
	while instance and instance.Parent ~= enemies do
		instance = instance.Parent
	end
	return instance
end

-- Desktop: aim at the enemy or ground spot under the cursor. Also returns the enemy model under it, if any.
local function mouseAim()
	local camera = workspace.CurrentCamera
	local mouse = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, aimParams)
	if hit then
		return hit.Position, enemyOf(hit.Instance)
	end
	if ray.Direction.Y < -0.01 then
		return ray.Origin + ray.Direction * (-ray.Origin.Y / ray.Direction.Y) -- ground plane
	end
	return ray.Origin + ray.Direction * 200
end

-- Touch: aim along the camera, snapping to the enemy closest to that line. Also returns that enemy's model.
local function assistAim(root)
	local look = workspace.CurrentCamera.CFrame.LookVector
	local forward = Vector3.new(look.X, 0, look.Z)
	forward = forward.Magnitude > 0.01 and forward.Unit or root.CFrame.LookVector
	local best, bestModel, bestScore = nil, nil, 0.8 -- cos of roughly 37 degrees
	for _, model in ipairs(enemies:GetChildren()) do
		local part = model:IsA("Model") and model.PrimaryPart
		if part then
			local offset = Vector3.new(part.Position.X - root.Position.X, 0, part.Position.Z - root.Position.Z)
			local dist = offset.Magnitude
			if dist > 0.5 and dist < 75 then
				local score = offset.Unit:Dot(forward) - dist / 400
				if score > bestScore then
					best, bestModel, bestScore = part.Position, model, score
				end
			end
		end
	end
	return best or (root.Position + forward * 40), bestModel
end

---------------------------------------------------------------- actions

local function tryCast()
	local slot = state.slot
	local spell = state.built[slot]
	local now = os.clock()
	if not spell or now < state.cooldownEnd[slot] then
		return
	end
	local char, _, root = parts()
	if not char then
		return
	end
	if not CastZones.canCast(root.Position) then
		if now - lastWarn > 1.5 then
			lastWarn = now
			HUD.toast("Spells work only in the training ground", UI.Theme.Muted)
			Effects.ui("deny")
		end
		return
	end
	local current = mana()
	if current < spell.mana then
		if now - lastWarn > 1 then
			lastWarn = now
			HUD.toast("Not enough mana", UI.Theme.Mana)
			Effects.ui("deny")
		end
		return
	end

	local aim = if assist then assistAim(root) else mouseAim()
	state.manaBase = current - spell.mana
	state.manaT = now
	state.cooldownEnd[slot] = now + spell.cooldown
	state.cooldownLen[slot] = spell.cooldown
	Remotes.Cast:FireServer(slot, aim)

	-- instant local feedback; the spell itself appears when the server confirms
	local dir = Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z)
	if dir.Magnitude > 0.5 then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
	end
	Effects.castFeedback(char, spell.ElementId, spell.BehaviorId)
	Aim.cast(spell, root, aim)
	HUD.clearHint()
end

local function selectSlot(index)
	if not state.built[index] then
		Book.open(index) -- empty slot: go forge something for it
		return
	end
	state.slot = index
	HUD.refresh()
	setWandColor()
	Effects.ui("click")
end

local function dash()
	local now = os.clock()
	local _, hum, root = parts()
	if not root or now < dashReady then
		return
	end
	dashReady = now + Config.DashCooldown
	local dir = hum.MoveDirection
	if dir.Magnitude < 0.1 then
		dir = root.CFrame.LookVector
	end
	dir = Vector3.new(dir.X, 0, dir.Z).Unit

	local attachment = root:FindFirstChild("RootAttachment") or Instance.new("Attachment", root)
	local push = Instance.new("LinearVelocity")
	push.Attachment0 = attachment
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	push.PrimaryTangentAxis = Vector3.xAxis
	push.SecondaryTangentAxis = Vector3.zAxis
	push.PlaneVelocity = Vector2.new(dir.X, dir.Z) * Config.DashSpeed
	push.MaxForce = 1e6
	push.Parent = root
	Debris:AddItem(push, Config.DashTime)
	Effects.dash(root)
	HUD.dashUsed(Config.DashCooldown)
end

local function nearDummy()
	local dummy = enemies:FindFirstChild("Training Dummy")
	local _, _, root = parts()
	local part = dummy and dummy.PrimaryPart
	return part ~= nil and root ~= nil and (part.Position - root.Position).Magnitude <= Config.TestRange
end

---------------------------------------------------------------- controllers

local ctx = {
	state = state,
	enemies = enemies,
	mana = mana,
	slotPressed = selectSlot,
	dash = dash,
	nearDummy = nearDummy,
	canCast = function() -- false in the lobby outside the training ground (CastZones)
		local _, _, root = parts()
		return root == nil or CastZones.canCast(root.Position)
	end,
	toast = function(text, color)
		HUD.toast(text, color)
	end,
	click = function()
		Effects.ui("click")
	end,
	toggleSpellbook = function()
		Book.toggle()
	end,
	openSpellbook = function(runeId)
		Book.open(nil, runeId)
	end,
	forgeChanged = function(open)
		HUD.setForgeMode(open)
	end,
	setHolding = function(on, useAssist)
		holding = on
		assist = useAssist == true
		if on then
			tryCast()
		end
	end,
	saveSpell = function(slot, config)
		state.spells[slot] = config
		rebuild()
		state.slot = slot
		HUD.refresh()
		setWandColor()
		Remotes.SaveSpell:FireServer(slot, config)
		HUD.toast(state.built[slot].name .. " equipped in slot " .. slot, UI.Theme.Gold)
		HUD.clearHint()
		Effects.ui("equip")
	end,
	testSpell = function(config)
		Remotes.TestSpell:FireServer(config)
		local char = parts()
		if char then
			Effects.castFeedback(char, config.ElementId, config.BehaviorId)
		end
	end,
	devUnlockAll = function()
		Remotes.DevUnlockAll:FireServer()
	end,
}

HUD.init(ctx)
Book.init(ctx)
Market.init(function()
	holding, assist = false, false
	if Book.isOpen() then Book.close() end
end)
Music.init(function()
	local _, _, root = parts()
	return root
end)
Aim.init({
	state = state,
	root = function()
		local _, _, root = parts()
		return root
	end,
	aim = function(root) -- what the indicator shows: the assist on touch screens, the cursor elsewhere
		if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
			return assistAim(root)
		end
		return mouseAim()
	end,
	forgeOpen = function()
		return Book.isOpen() or Market.isOpen()
	end,
})

---------------------------------------------------------------- server events

Remotes.State.OnClientEvent:Connect(function(snapshot)
	state.unlocked = snapshot.unlocked
	state.defeats = snapshot.defeats
	state.level = snapshot.level
	state.xp = snapshot.xp
	state.xpNeed = snapshot.xpNeed
	state.spells = snapshot.spells
	rebuild()
	if not state.built[state.slot] then
		state.slot = 1
	end
	HUD.refresh()
	Book.refresh()
	setWandColor()
end)

Remotes.Unlock.OnClientEvent:Connect(function(runeId)
	HUD.notifyUnlock(runeId)
	Effects.ui("unlock")
end)

Remotes.Fx.OnClientEvent:Connect(Effects.handle)

local function syncMana()
	local value, stamp = player:GetAttribute("Mana"), player:GetAttribute("ManaT")
	if value and stamp then
		state.manaBase = value
		state.manaT = os.clock() - math.max(0, workspace:GetServerTimeNow() - stamp)
	end
end
player:GetAttributeChangedSignal("ManaT"):Connect(syncMana)
syncMana()

local function onCharacter(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then
		return
	end
	local last = hum.Health
	hum.HealthChanged:Connect(function(health)
		if health < last - 0.5 then
			HUD.hurt()
			Effects.shake(0.35)
			Effects.ui("hurt")
		end
		last = health
	end)
	task.delay(0.5, setWandColor)
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

---------------------------------------------------------------- input

local slotKeys = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3 }

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or Market.isOpen() then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		holding, assist = true, false
		tryCast()
	elseif slotKeys[input.KeyCode] then
		if Book.isOpen() then
			Book.setTarget(slotKeys[input.KeyCode]) -- in the forge the number keys pick where Create & Equip saves
		else
			selectSlot(slotKeys[input.KeyCode])
		end
	elseif input.KeyCode == Enum.KeyCode.Q then
		dash()
	elseif input.KeyCode == Enum.KeyCode.B then
		Book.toggle()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		holding = false
	end
end)

Portal.start() -- the lobby portal turns, glows and sparkles (its own frame loop, only near the gate)

-- One frame loop for everything visual; holding the cast input re-casts as soon as the cooldown ends.
RunService.RenderStepped:Connect(function(dt)
	if holding then
		tryCast()
	end
	Effects.update(dt)
	HUD.update(dt)
	Aim.update(dt)
	Music.update(dt)
end)

task.spawn(function()
	local prompt = workspace:WaitForChild("Map"):WaitForChild("Lobby"):WaitForChild("SpellForge"):WaitForChild("Anvil"):WaitForChild("ForgePrompt")
	prompt.Triggered:Connect(function()
		if not Market.isOpen() then Book.open() end
	end)
end)

-- Our own hotbar and health bar replace the defaults (the backpack would also steal the 1-3 keys).
task.spawn(function()
	for _ = 1, 10 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)

Remotes.Ready:FireServer()
