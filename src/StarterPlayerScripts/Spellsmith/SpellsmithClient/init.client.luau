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
local CameraFX = require(script:WaitForChild("CameraFX"))
local HUD = require(script:WaitForChild("HUDController"))
CameraFX.onCinematic = function(on) -- an ultimate's cinematic plays without the HUD over it
	HUD.setVisible(not on)
end
local Book = require(script:WaitForChild("SpellbookController"))
local Market = require(script:WaitForChild("MarketController"))
local SpellMarket = require(script:WaitForChild("SpellMarketController"))
local Aim = require(script:WaitForChild("AimIndicator"))
local Music = require(script:WaitForChild("MusicController"))
local Portal = require(script:WaitForChild("PortalEffects"))
local Guide = require(script:WaitForChild("GuideArrows"))
local Mission = require(script:WaitForChild("MissionController"))
local Reveal = require(script:WaitForChild("ItemReveal"))
local Gestures = require(script:WaitForChild("CastGestures"))
local Teleport = require(script:WaitForChild("Teleport"))
local ShieldEffects = require(script:WaitForChild("ShieldEffects"))
local Tutorial = require(script:WaitForChild("Tutorial"))
local Rewards = require(script:WaitForChild("Rewards"))
local Arena = require(script:WaitForChild("ArenaController"))
local CoinStore = require(script:WaitForChild("CoinStore"))
local Lock = require(script:WaitForChild("TargetLock"))
local Capes = require(script:WaitForChild("Capes"))
local Levitation = require(script:WaitForChild("Levitation"))
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local enemies = workspace:WaitForChild("Enemies")

local state = {
	unlocked = {},
	defeats = 0,
	level = 1,
	xp = 0,
	xpNeed = Config.xpNeeded(1),
	coins = 0,
	owned = {}, -- [item id] = { spells = { config or false, ... } }: every wand and staff bought
	carried = {}, -- ids of the items taken along
	active = 1, -- index in carried of the item in hand
	carry = 1, -- how many items may be carried at this level
	tutorial = "wand", -- "wand", "rune", "forge", "train", "portal" or "done" (GuideArrows)
	trainHits = 0, -- casts that hit the training dummy during the "train" step
	missions = {}, -- [mission id as text] = times cleared
	hints = {}, -- [hint id] = true: the contextual introductions already had (Tutorial.luau)
	item = nil, -- the Config.Equipment entry in hand; nil until the first wand is bought
	spells = {}, -- the spells stored in the item in hand: saved configs, false = empty slot
	readySpells = {}, -- ids of the ready spells owned (the State's "spells")
	forged = {}, -- saved custom forged spell recipes shown in the Spellbook's Spells tab
	newRune = nil, -- the rune bought last in this session: the tutorial's forge step starts from it
	built = {}, -- SpellFactory results per slot
	slot = 1,
	cooldownEnd = {}, -- per slot of the item in hand; each carried item keeps its own
	cooldownLen = {},
	manaBase = Config.MaxMana,
	manaT = os.clock(),
}
local timers = {} -- [item id] = { ends = {}, lens = {} }

-- the cast input held, and where it aims: "cursor" (a click), "lock" (F, or a click on the locked target) or "assist"
-- (touch's Cast button); all but "cursor" aim at the locked target first (TargetLock.luau)
local holding, aimMode = false, "cursor"
local synced = false -- the server's first snapshot of this player's progress has arrived
local lastWarn, dashReady, swapReady = 0, 0, 0
local NO_WAND = "Buy your first wand at Wands & Staffs"

local function shopOpen() -- Wands & Staffs, the Spells Market or the Coin Shop
	return Market.isOpen() or SpellMarket.isOpen() or CoinStore.isOpen()
end

local function maxMana()
	return Config.MaxMana + (state.item and state.item.mana or 0)
end

local function mana()
	return math.min(maxMana(), state.manaBase + Config.ManaRegen * (os.clock() - state.manaT))
end

local function rebuild()
	table.clear(state.built)
	for i, config in ipairs(state.spells) do
		state.built[i] = (config and Factory.isValid(config)) and Factory.build(config) or nil
	end
end

-- Points the state at the item in hand: its spells, its slots' cooldowns.
local function applyGear()
	local id = state.carried[state.active]
	local record = id and state.owned[id]
	state.item = record and Config.item(id) or nil
	state.spells = state.item and record.spells or {}
	local t = timers[id or ""] or { ends = {}, lens = {} }
	timers[id or ""] = t
	state.cooldownEnd, state.cooldownLen = t.ends, t.lens
	rebuild()
	if not state.built[state.slot] then
		state.slot = 1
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

-- In the Battle Arena the other wizards there are targets too (wiki/concepts/battle-arena.md): their characters.
local function opponents()
	local list = {}
	if player:GetAttribute("Arena") then
		for _, p in ipairs(Players:GetPlayers()) do
			local hum = p ~= player and p:GetAttribute("Arena") and p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 and p.Character.PrimaryPart then
				table.insert(list, p.Character)
			end
		end
	end
	return list
end
local ground = workspace.Map.Ground

-- Desktop: aim at the enemy or ground spot under the cursor. Also returns the enemy model under it, if any.
local function mouseAim()
	local camera = workspace.CurrentCamera
	local mouse = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(mouse.X, mouse.Y)
	local rivals = opponents()
	if #rivals > 0 then -- the cursor can rest on another wizard
		table.insert(rivals, enemies)
		table.insert(rivals, ground)
		aimParams.FilterDescendantsInstances = rivals
	elseif #aimParams.FilterDescendantsInstances ~= 2 then
		aimParams.FilterDescendantsInstances = { enemies, ground }
	end
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 600, aimParams)
	if hit then
		local model = enemyOf(hit.Instance)
		if not model then
			model = hit.Instance:FindFirstAncestorOfClass("Model")
			model = model and Players:GetPlayerFromCharacter(model) and model or nil
		end
		return hit.Position, model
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
	local candidates = enemies:GetChildren()
	for _, rival in ipairs(opponents()) do
		table.insert(candidates, rival)
	end
	for _, model in ipairs(candidates) do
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

-- Where a cast goes: the locked target, unless the cast came from a click elsewhere; else touch's aim assist, or the
-- cursor.
local function aimPoint(root)
	local locked = aimMode ~= "cursor" and Lock.point()
	if locked then
		return locked
	end
	if aimMode == "assist" then
		return (assistAim(root))
	end
	return (mouseAim())
end

---------------------------------------------------------------- actions

local function tryCast()
	local slot = state.slot
	local spell = state.built[slot]
	local now = os.clock()
	local char, _, root = parts()
	if not state.item then -- no wand yet: say so where a cast would otherwise work
		if root and CastZones.canCast(root.Position) and now - lastWarn > 1.5 then
			lastWarn = now
			HUD.toast(NO_WAND, UI.Theme.Gold)
			Effects.ui("deny")
		end
		return
	end
	if not char or not spell or now < (state.cooldownEnd[slot] or 0) then
		return
	end
	if not CastZones.canCast(root.Position) then
		if now - lastWarn > 1.5 then
			lastWarn = now
			HUD.toast(CastZones.refusal(root.Position), UI.Theme.Muted) -- the lobby, or the arena's safe zone
			Effects.ui("deny")
		end
		return
	end
	if player:GetAttribute("Dazed") then -- a Light spell's daze in the Battle Arena
		if now - lastWarn > 1 then
			lastWarn = now
			HUD.toast("Dazed! You cannot cast for a moment", UI.Theme.Gold)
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

	local aim = aimPoint(root)
	state.manaBase = current - spell.mana
	state.manaT = now
	local cooldown = Config.cooldown(spell, state.item)
	state.cooldownEnd[slot] = now + cooldown
	state.cooldownLen[slot] = cooldown
	Remotes.Cast:FireServer(slot, aim)
	Tutorial.on("cast")

	-- instant local feedback; the spell itself appears when the server confirms
	local dir = Vector3.new(aim.X - root.Position.X, 0, aim.Z - root.Position.Z)
	if dir.Magnitude > 0.5 then
		root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
	end
	Effects.castFeedback(char, spell.ElementId, spell.BehaviorId, spell.tier)
	Aim.cast(spell, root, aim)
end

local function selectSlot(index)
	if index > #state.spells then
		return -- a wand has no fourth slot
	end
	if not state.built[index] then
		Book.open(index) -- empty slot: go forge something for it
		return
	end
	state.slot = index
	HUD.refresh()
	Effects.ui("click")
end

-- Takes the next carried wand or staff in hand. Predicted here; the server's next snapshot confirms it.
local function swap()
	local now = os.clock()
	if #state.carried < 2 or now < swapReady or Book.isOpen() or shopOpen() then
		return
	end
	swapReady = now + Config.SwapCooldown
	state.active = state.active % #state.carried + 1
	applyGear()
	HUD.refresh()
	Remotes.Gear:FireServer("swap")
	HUD.toast(state.item.name .. " in hand", UI.Theme.Gold)
	Effects.ui("swap")
	Tutorial.on("swap")
end

-- The teleport (Q or the round button; the dash until 2026-12-11): rise, vanish, reappear ahead (Teleport.luau).
local function dash()
	local now = os.clock()
	local char, hum, root = parts()
	if not root or now < dashReady or hum.Health <= 0 then
		return
	end
	Levitation.stop() -- a teleport ends a levitation: it moves the character its own way
	if Teleport.go(char, hum, root, Gestures, Effects) then
		dashReady = now + Config.TeleportCooldown
		HUD.dashUsed(Config.TeleportCooldown)
		Tutorial.on("teleport")
	else
		HUD.toast("No room to teleport", UI.Theme.Muted)
	end
end

-- The shield (G, F until 2026-12-12, or the blue round button): asks the server, which raises it if its cooldown has run out; the bubble
-- shows when the server's ShieldUntil attribute arrives (ShieldEffects.luau).
local shieldReady = 0
local function shield()
	local now = os.clock()
	local _, hum = parts()
	if not hum or now < shieldReady then
		return
	end
	shieldReady = now + Config.ShieldCooldown
	Remotes.Shield:FireServer()
	HUD.shieldUsed(Config.ShieldCooldown)
	Tutorial.on("shield")
end

local function nearDummy() -- within Test Spell's reach of a training dummy (one in each training ground)
	local _, _, root = parts()
	if not root then
		return false
	end
	for _, dummy in enemies:GetChildren() do
		local part = dummy.Name == "Training Dummy" and dummy.PrimaryPart
		if part and (part.Position - root.Position).Magnitude <= Config.TestRange then
			return true
		end
	end
	return false
end

---------------------------------------------------------------- controllers

local ctx = {
	state = state,
	enemies = enemies,
	mana = mana,
	maxMana = maxMana,
	slotPressed = selectSlot,
	swap = swap,
	gear = function(action, id) -- "buy" or "equip" at the merchant; the DEV buttons in Studio
		Remotes.Gear:FireServer(action, id)
	end,
	market = function(action, a, b) -- the Spells Market: "buy" (kind, id), "equip" (ready spell id, slot); DEV buttons
		Remotes.Market:FireServer(action, a, b)
	end,
	dash = dash,
	shield = shield,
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
		aimMode = if useAssist then "assist" else "cursor"
		if on then
			tryCast()
		end
	end,
	saveSpell = function(slot, config) -- Create & Equip; a ready spell goes in through the Spells Market's equip
		state.spells[slot] = config
		if not config.SpellId then
			local exists = false
			for _, f in ipairs(state.forged) do
				if f.ElementId == config.ElementId and f.BehaviorId == config.BehaviorId and f.ModifierId == config.ModifierId then
					exists = true
					break
				end
			end
			if not exists then
				table.insert(state.forged, 1, { ElementId = config.ElementId, BehaviorId = config.BehaviorId, ModifierId = config.ModifierId })
			end
		end
		rebuild()
		state.slot = slot
		HUD.refresh()
		if config.SpellId then
			Remotes.Market:FireServer("equip", config.SpellId, slot)
		else
			Remotes.SaveSpell:FireServer(slot, config)
		end
		HUD.toast(state.built[slot].name .. " equipped in slot " .. slot, UI.Theme.Gold)
		Effects.ui("equip")
	end,
	testSpell = function(config)
		Remotes.TestSpell:FireServer(config)
		local char = parts()
		if char then
			local spell = Factory.build(config) -- a ready spell names no runes itself
			Effects.castFeedback(char, spell.ElementId, spell.BehaviorId, spell.tier)
		end
	end,
	devUnlockAll = function()
		Remotes.DevUnlockAll:FireServer()
	end,
	openCoinStore = function() -- the "+" on a purse, or a shop's "Need N more coins" (CoinStore.luau)
		CoinStore.open()
	end,
	-- the mission trip (MissionController)
	enterMission = function(missionId)
		Remotes.Mission:FireServer("enter", missionId)
	end,
	leaveMission = function()
		Remotes.Mission:FireServer("leave")
	end,
	-- the Battle Arena (ArenaController, and its row in Mission Select)
	enterArena = function()
		Remotes.Mission:FireServer("arena")
	end,
	leaveArena = function()
		Remotes.Mission:FireServer("leaveArena")
	end,
	setArenaBar = function(frame)
		HUD.setArenaBar(frame)
	end,
	setHud = function(visible)
		HUD.setVisible(visible)
	end,
	interrupt = function() -- a loading screen is about to cover the game
		holding = false
		Lock.set(nil)
		if Book.isOpen() then
			Book.close()
		end
	end,
	synced = function()
		return synced
	end,
	sound = function(name)
		Effects.ui(name)
	end,
}

HUD.init(ctx)
-- every button clicks (ButtonSounds.luau); a button marked Silent does not
require(script:WaitForChild("ButtonSounds")).start(function()
	Effects.ui("click")
end)
require(script:WaitForChild("AdminMenu"))(player, Remotes, Config) -- in Studio, and for Config.Admins on live servers
Book.init(ctx)
Market.init(ctx, function()
	holding = false
	if Book.isOpen() then Book.close() end
end)
SpellMarket.init(ctx)
Mission.init(ctx)
Arena.init(ctx)
-- the rewards' celebrations, and the tutorial's pointers, places and contextual introductions
Rewards.init({
	wallet = HUD.wallet,
	bump = HUD.bumpWallet,
	sound = function(name, pitch, volume)
		Effects.sound(name, nil, pitch, volume)
	end,
})
Tutorial.init({
	state = state,
	target = HUD.target,
	bookOpen = Book.isOpen,
	bookTargets = Book.guideTargets,
	marketOpen = Market.isOpen,
	marketBuy = Market.buyTarget,
	spellMarketOpen = SpellMarket.isOpen,
	spellMarketBuy = SpellMarket.buyTarget,
	busy = function() -- a loading screen, cinematic, selector, completion view or item reveal has the screen
		return Mission.busy() or Reveal.active()
	end,
	canCast = ctx.canCast,
	arrows = Guide.show,
	seen = function(id) -- saved, so each contextual introduction comes once
		Remotes.Mission:FireServer("hint", id)
	end,
	notify = HUD.notifyNews,
	bossGate = Mission.bossGate,
	sound = Effects.ui,
	menuRow = HUD.menuRow,
})
Book.setGuideHook(Tutorial.on)
CoinStore.init({
	state = state,
	toast = HUD.toast,
	sound = Effects.ui,
	holdCoins = HUD.holdCoins,
	reveal = Reveal.show,
	fly = Rewards.fly,
	studioPack = function(id) -- Studio only, for a pack with no product yet (Main refuses it elsewhere)
		Remotes.Gear:FireServer("devPack", id)
	end,
})
task.spawn(Mission.arrive) -- the loading screen covers the game while it loads
require(script:WaitForChild("MissionLook")).init()
ShieldEffects.start(Effects.sound)
-- the wizard capes: their bones on every wearer and on the podium (Capes.luau), and levitation (Levitation.luau)
Capes.start({
	state = function()
		return state
	end,
})
Levitation.start({
	gestures = Gestures,
	sound = Effects.sound,
	toast = HUD.toast,
	busy = function() -- a loading screen, cinematic or item reveal has the screen
		return Mission.busy() or Reveal.active()
	end,
})
Music.init(function()
	local _, _, root = parts()
	return root
end)
Lock.init({
	enemies = enemies,
	rivals = opponents, -- the other wizards in the Battle Arena
	root = function()
		local _, _, root = parts()
		return root
	end,
})
Aim.init({
	state = state,
	root = function()
		local _, _, root = parts()
		return root
	end,
	aim = function(root) -- what the indicator shows: the locked target; else the assist on touch screens, the cursor elsewhere
		local locked = Lock.get()
		if locked then
			return locked.PrimaryPart.Position, locked
		end
		if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then
			return assistAim(root)
		end
		return mouseAim()
	end,
	forgeOpen = function()
		return Book.isOpen() or shopOpen() or Mission.busy() or Reveal.active()
	end,
})

---------------------------------------------------------------- server events

Remotes.State.OnClientEvent:Connect(function(snapshot)
	local before = state.carried[state.active]
	for _, field in ipairs({ "unlocked", "defeats", "level", "xp", "xpNeed", "coins", "owned", "carried", "active", "carry", "tutorial", "trainHits", "forged", "guideM1", "hints", "missions", "capes", "cape" }) do
		state[field] = snapshot[field]
	end
	state.forged = state.forged or {}
	state.hints = state.hints or {}
	state.missions = state.missions or {} -- [mission id as text] = times cleared (the goals panel, the tutorial)
	state.readySpells = snapshot.spells -- not state.spells: that is the slots of the item in hand
	applyGear()
	if synced and state.item and state.carried[state.active] ~= before then
		Effects.ui("swap") -- a new item in hand (a swap was already heard when it was predicted)
	end
	synced = true
	HUD.refresh()
	Book.refresh()
	Market.refresh()
	SpellMarket.refresh()
	CoinStore.refresh()
	Capes.refresh() -- the podium's prompts and cards: bought, affordable, in reach of the level
	Guide.set(state.tutorial)
end)

Remotes.Fx.OnClientEvent:Connect(function(kind, data)
	if type(data) ~= "table" then
		return
	end
	if kind == "notice" then -- a short message from the server, such as the portal refusing a player without a wand
		HUD.toast(tostring(data.text), UI.Theme.Gold)
		Effects.ui(if data.sound == "equip" then "equip" else "deny") -- "equip" for good news, such as an admin's gift
	elseif kind == "levelUp" then
		HUD.notifyLevel(data.level, data.carry, data.from)
		Effects.ui("levelup")
		Rewards.levelUp(data.level)
	elseif kind == "coins" then -- an enemy fell: its coins and XP pop there and the coins fly to the purse
		Rewards.earned({ coins = data.amount, xp = data.xp, pos = data.pos })
		Effects.ui("coin")
	elseif kind == "reward" then -- a training hit in the tutorial: { coins, xp, pos }
		Rewards.earned(data)
		Effects.ui("coin")
	elseif kind == "cape" then -- a cape put on or taken off at the podium: { id, on, first } (Capes.luau)
		Capes.onFx(data, { reveal = Reveal.show, toast = HUD.toast, sound = Effects.ui })
	elseif kind == "purchased" then -- a Coin Shop pack bought with Robux and saved: { pack, coins }
		CoinStore.purchased(data)
	elseif kind == "bought" then
		local item = Config.item(data.id)
		if item then
			Reveal.show({
				heading = string.upper(item.kind) .. " ACQUIRED",
				name = item.name,
				detail = string.format("Holds %d spells  ·  Spell damage ×%.2f", item.slots, item.damage),
				model = Market.displayModel(item),
			})
		end
	elseif kind == "learned" then -- a rune or a ready spell bought in the Spells Market: { kind = "Element"|"Behavior"|"Modifier"|"Spell", id }
		if data.kind == "Spell" and Defs.Spells[data.id] then
			local spell = Factory.build({ SpellId = data.id })
			Reveal.showImage({ title = "SPELL LEARNED", name = spell.name, line = spell.description, spell = spell })
		elseif Defs[tostring(data.kind) .. "s"] and Defs[data.kind .. "s"][data.id] then
			local def = Defs[data.kind .. "s"][data.id]
			Reveal.showImage({ title = "RUNE LEARNED", name = def.name, line = def.blurb, rune = def })
			state.newRune = def.id
			task.spawn(function() -- then "NEW RUNE LEARNED" with Open Spellbook, once the reveal is put away
				repeat
					task.wait(0.1)
				until not Reveal.active()
				HUD.notifyUnlock(def.id)
			end)
		end
	elseif Mission.handle(kind, data) then
		return -- the trip into a mission or back, and the completion view
	elseif Arena.handle(kind, data) then
		return -- the Battle Arena's kill feed, and pushes and pulls on this player's character
	else
		Effects.handle(kind, data)
	end
end)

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
end
player.CharacterAdded:Connect(onCharacter)
if player.Character then
	task.spawn(onCharacter, player.Character)
end

---------------------------------------------------------------- input

local slotKeys = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4 }
local touches = {} -- [touch InputObject] = { at, t }: touches in the world, to tell a tap from a drag

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or shopOpen() or Mission.busy() or Reveal.active() then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		-- a click on an enemy locks onto it (TargetLock.luau) and casts at it; anywhere else it lets the lock go and casts at
		-- the cursor. Held, either keeps casting.
		local picked = Lock.pick(UserInputService:GetMouseLocation(), 10)
		Lock.set(picked)
		holding, aimMode = true, if picked then "lock" else "cursor"
		tryCast()
	elseif input.UserInputType == Enum.UserInputType.Touch then
		touches[input] = { at = input.Position, t = os.clock() } -- a tap in the world, if it ends soon and barely moves
	elseif slotKeys[input.KeyCode] then
		if Book.isOpen() then
			Book.setTarget(slotKeys[input.KeyCode]) -- in the forge the number keys pick where Create & Equip saves
		else
			selectSlot(slotKeys[input.KeyCode])
		end
	elseif input.KeyCode == Enum.KeyCode.Q then
		dash()
	elseif input.KeyCode == Enum.KeyCode.F then -- cast the spell in hand at the locked target (at the cursor without one)
		holding, aimMode = true, "lock"
		tryCast()
	elseif input.KeyCode == Enum.KeyCode.G then
		shield()
	elseif input.KeyCode == Enum.KeyCode.R then
		swap()
	elseif input.KeyCode == Enum.KeyCode.B then
		Book.toggle()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.F then
		holding = false
	elseif input.UserInputType == Enum.UserInputType.Touch and touches[input] then
		-- touch: a tap (under 0.4 s, moved under 12 px) on an enemy locks onto it and casts at it; a tap elsewhere changes
		-- nothing, so the thumbstick and the camera never let a lock go by accident
		local touch = touches[input]
		touches[input] = nil
		if os.clock() - touch.t < 0.4 and (input.Position - touch.at).Magnitude < 12 then
			local inset = GuiService:GetGuiInset() -- a touch's Position leaves out the top bar; the pick wants the screen's
			local picked = Lock.pick(Vector2.new(input.Position.X, input.Position.Y) + inset, 36)
			if picked then -- locked onto, or still, and the first spell goes at it (since 2026-12-13)
				Lock.set(picked)
				aimMode = "lock"
				tryCast()
			end
		end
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
	Arena.update(dt)
	HUD.shieldLeft(ShieldEffects.left(), Config.ShieldDuration)
	Lock.update(dt)
	Aim.update(dt)
	Music.update(dt)
	Guide.update()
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
