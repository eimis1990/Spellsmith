-- Spellsmith server entry point: wires remotes to services, spawns enemies, puts the wand or staff in hand.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Remotes = Shared:WaitForChild("Remotes")
local Factory = require(Shared.SpellFactory)
local Config = require(Shared.Config)
local Enemy = require(script.Parent.EnemyService)
local Progression = require(script.Parent.ProgressionService)
local Portal = require(script.Parent.PortalService)
local Mission = require(script.Parent.MissionService)
local Arena = require(script.Parent.ArenaService)
local Spell = require(script.Parent.SpellService)
local Store = require(script.Parent.StoreService)
local Capes = require(script.Parent.CapeService)
local Rewards = require(script.Parent.RewardsService)
local Boards = require(script.Parent.LeaderboardService)
local Tower = require(script.Parent.TowerService)
local EnchantGlow = require(script.Parent.EnchantGlow)
Store.start() -- the Robux purchases: first, so a purchase waiting since a last visit is paid on joining
Rewards.start() -- daily rewards, gifts, quests, codes, friends and invites: before any progress loads (it restores quests)

if RunService:IsStudio() then
	print(string.format("[Spellsmith] spell self-check passed: %d spells", Factory.selfCheck()))
end

local library = game:GetService("ServerStorage"):WaitForChild("Spellsmith")


-- workspace.StreamingEnabled (on since 2026-12-12): a client has only the world near its character. What it needs
-- whole and wherever the player is, is kept Persistent: the lobby's portal (PortalEffects animates it as one) and every
-- mission's Golden Key chests (Tutorial.luau points at them from the trail head). The wands on Wands & Staffs' rack
-- come whole or not at all (Atomic), so the shop never shows half a wand; the staffs are Atomic already
-- (studio/build_staffs.luau), and so are enemies (EnemyService).
local function streamAs(model, mode)
	if model and model:IsA("Model") then
		model.ModelStreamingMode = mode
	end
end
do
	local map = workspace:WaitForChild("Map")
	local lobby = map:FindFirstChild("Lobby")
	streamAs(lobby and lobby:FindFirstChild("MissionPortal"), Enum.ModelStreamingMode.Persistent)
	for _, mission in ipairs(Config.Missions) do
		local folder = map:FindFirstChild(mission.folder)
		local boxes = folder and folder:FindFirstChild("KeyBoxes")
		for _, box in ipairs(boxes and boxes:GetChildren() or {}) do
			streamAs(box, Enum.ModelStreamingMode.Persistent)
		end
	end
	local stall = lobby and lobby:FindFirstChild("WandsMarket")
	local rack = stall and stall:FindFirstChild("WandDisplay", true)
	for _, wand in ipairs(rack and rack:GetChildren() or {}) do
		streamAs(wand, Enum.ModelStreamingMode.Atomic)
	end
end

-- A wand's or staff's own particle effects (wiki/entities/vfx-library.md): attachments from the place's effect library
-- put on its Grip. Wand I has none; a place without the library (a fresh rebuild) shows none.
local function adorn(model, id)
	local vfx = ReplicatedStorage:FindFirstChild("SpellsmithVFX")
	local set = vfx and vfx.Items:FindFirstChild(id)
	if set and model.PrimaryPart then
		for _, a in set:GetChildren() do
			a:Clone().Parent = model.PrimaryPart
		end
	end
end

-- The wands' and staffs' models for the clients' pictures of them anywhere (the Wizard Gear window, since 2026-12-16):
-- copies in ReplicatedStorage.SpellsmithItems, anchored, with their particle effects (adorn) for the pictures to play.
do
	local items = Instance.new("Folder")
	items.Name = "SpellsmithItems"
	for _, kind in { "Wands", "Staffs" } do
		local folder = library:FindFirstChild(kind)
		for _, model in folder and folder:GetChildren() or {} do
			if model:IsA("Model") and Config.item(model.Name) then
				local copy = model:Clone()
				for _, d in copy:GetDescendants() do
					if d:IsA("BasePart") then
						d.Anchored = true
						d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
					elseif d:IsA("Script") or d:IsA("LocalScript") then
						d:Destroy()
					end
				end
				adorn(copy, copy.Name)
				copy.Parent = items
			end
		end
	end
	items.Parent = ReplicatedStorage
end

local function loose(part)
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
end

-- The plain wooden wand of the first build: the stand-in where the place has no wand models (a fresh rebuild).
local function stick()
	local wand = Instance.new("Part")
	wand.Size = Vector3.new(0.22, 2.2, 0.22)
	wand.Color = Color3.fromRGB(110, 75, 45)
	wand.Material = Enum.Material.Wood
	loose(wand)
	return wand, 1.2, 0.9
end

-- Attaches a copy of the equipped model to the right hand (wiki/concepts/equipment.md).
-- Using a grip joint leaves the 1-4 hotkeys and character animations available.
-- It is named Wand either way, and its invisible Tip marks the crown, where casts flare.
local function hold(player, char)
	local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
	if not hand then
		return
	end
	local old = char:FindFirstChild("Wand")
	if old then
		old:Destroy()
	end
	local data = Progression.get(player)
	local item = data and Progression.item(data)
	if not item then
		return -- a new player has no wand until they buy one
	end

	local folder = library:FindFirstChild(item.kind == "Staff" and "Staffs" or "Wands")
	local template = folder and folder:FindFirstChild(item.id)
	local held, handle, top, back -- top: the crown above the grip point; back: how far the grip sits from the hand
	if template then
		held = template:Clone()
		handle = held.PrimaryPart
		for _, part in held:GetDescendants() do
			if part:IsA("BasePart") then
				loose(part)
			end
		end
		top, back = held:GetExtentsSize().Y - held:GetAttribute("GripAboveBase"), 0
		adorn(held, item.id)
	else
		held, top, back = stick()
		handle = held
	end
	held.Name = "Wand"

	-- The models stand along +Y from their grip. Seat a staff in the avatar’s actual palm socket.
	-- The whole item is moved to the hand before it is welded on: its pieces hang on WeldConstraints, which keep
	-- whatever offset they find when they wake up, so a grip that snapped to the hand alone would leave them behind.
	local c0 = CFrame.new(0, hand.Name == "RightHand" and -0.15 or -1, -back)
		* CFrame.Angles(-math.pi / 2, 0, 0)
	local isStaff = item.kind == "Staff"
	if isStaff then
		local socket = hand:FindFirstChild("RightGripAttachment")
		if socket then c0 = socket.CFrame end
	end
	if held:IsA("Model") then
		held:PivotTo(hand.CFrame * c0)
	else
		held.CFrame = hand.CFrame * c0
	end

	local tip = Instance.new("Part")
	tip.Name = "Tip"
	tip.Size = Vector3.one * 0.2
	tip.Transparency = 1
	loose(tip)
	tip.CFrame = handle.CFrame * CFrame.new(0, top, 0)
	local tipWeld = Instance.new("WeldConstraint")
	tipWeld.Part0 = handle
	tipWeld.Part1 = tip
	tipWeld.Parent = tip
	tip.Parent = held
	-- the in-hand weapon slot's enchantment shows round the crown (EnchantGlow, since 2026-12-16)
	EnchantGlow.apply(tip, data.enchant.w[data.active] or 0)

	local grip = Instance.new(isStaff and "Motor6D" or "Weld")
	grip.Name = "Grip"
	grip.Part0 = hand
	grip.Part1 = handle
	grip.C0 = c0
	grip.Parent = handle
	held.Parent = char
	if isStaff then held:AddTag("SpellsmithHeldStaff") end
end

-- A new character walks at Config.WalkSpeed (24 since 2026-12-14; Roblox's default 16 before).
local function setWalk(char)
	local hum = char and char:WaitForChild("Humanoid", 5)
	if hum then
		hum.WalkSpeed = Config.WalkSpeed
	end
end

-- Every part of a wizard is in the Wizards collision group (since 2026-12-15): owned tower enemies never touch it
-- (EnemyService's groups), and on a lobby server wizards pass through each other, so nobody blocks a gate or a counter.
local PhysicsService = game:GetService("PhysicsService")
PhysicsService:CollisionGroupSetCollidable("Wizards", "Wizards", Mission.isMissionServer())
local function wizard(char)
	local function put(part)
		if part:IsA("BasePart") then
			part.CollisionGroup = "Wizards"
		end
	end
	for _, part in char:GetDescendants() do
		put(part)
	end
	char.DescendantAdded:Connect(put)
end

local function onPlayer(player)
	player.CharacterAdded:Connect(function(char)
		wizard(char)
		task.spawn(Capes.characterAdded, player, char) -- the cape worn, once the avatar has loaded
		setWalk(char)
		Progression.applyHealth(player, true) -- health from level, rebirths and cape (wiki/concepts/player-stats.md)
		char:WaitForChild("RightHand", 5)
		hold(player, char)
	end)
	if player.Character then
		wizard(player.Character)
	end
	Progression.add(player) -- yields while the saved progress loads
	setWalk(player.Character) -- the character may have come before the hook above
	hold(player, player.Character)
	Capes.dress(player) -- the character may have come before the saved cape did
	Progression.applyHealth(player, true)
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
Remotes.Cast.OnServerEvent:Connect(function(player, slot, aim, model)
	Spell.cast(player, slot, aim, model) -- model: the enemy or wizard the aim rested on, if any
end)
-- Where a caster aims while a beam of theirs fires (since 2026-12-14): the beam swings after it. The remote is waited
-- for, so a copy of the place that has not been given it yet still starts (its beams then keep to their target).
task.spawn(function()
	local aim = Remotes:WaitForChild("Aim", 30)
	if not aim then
		warn("[Spellsmith] no Remotes.Aim: beams will not follow their caster's aim (add the RemoteEvent, default.project.json)")
		return
	end
	aim.OnServerEvent:Connect(function(player, point, model)
		Spell.aim(player, point, model)
	end)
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
-- Buying and equipping at the merchant, swapping the item in hand; in Studio also the shop's DEV buttons, and
-- "devPack", the Coin Shop's test purchase of a pack whose developer product is not made yet (StoreService), with an
-- optional purchase id (the checks send one twice: it must pay once).
Remotes.Gear.OnServerEvent:Connect(function(player, action, id, purchaseId)
	if action == "devReset" or action == "devCoins" then
		if RunService:IsStudio() then
			Progression[action](player)
		end
	elseif action == "devPack" then
		if RunService:IsStudio() then
			Store.studioTest(player, "pack", id, purchaseId)
		end
	-- the Wizard Gear window (since 2026-12-16, wiki/concepts/gear-and-enchanting.md): "enchant" a slot ("w1".."w3",
	-- "cape"), "carry" an owned wand or staff into a weapon slot, "hold" a weapon slot's item, "wear" or "unwear" an
	-- owned cape, from anywhere; in Studio "devEssence" (an amount) and "devEnchant" (a slot, a level) for the checks
	elseif action == "enchant" then
		Progression.enchant(player, id)
	elseif action == "carry" then
		Progression.carry(player, id, purchaseId)
	elseif action == "hold" then
		Progression.hold(player, id)
	elseif action == "wear" or action == "unwear" then
		Capes.wear(player, id, action == "wear")
	elseif action == "devEssence" or action == "devEnchant" then
		if RunService:IsStudio() then
			Progression[action](player, id, purchaseId)
		end
	else
		Progression.gear(player, action, id)
	end
end)
-- The Spells Market: buying a rune or a ready spell, putting an owned ready spell in a slot; in Studio also its DEV
-- buttons, "devRestore", which restores a saved table as a join would (the migration checks in check_casts) and
-- stops the session's saving, and "devWhere", which answers where the server sees the character (check_casts waits for
-- it after moving the character: the server sees a client's move late).
Remotes.Market.OnServerEvent:Connect(function(player, action, a, b)
	if action == "buy" then
		Progression.buy(player, a, b) -- kind, id
	elseif action == "equip" then
		Progression.equipSpell(player, a, b) -- ready spell id, slot
	elseif not RunService:IsStudio() then
		return -- the DEV actions are ignored on live servers
	elseif action == "devReset" or action == "devCoins" then
		Progression[action](player)
	elseif action == "devRestore" and type(a) == "table" then -- without a table it would be a plain reset, which saves
		Progression.devReset(player, a)
	elseif action == "devWhere" then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		Remotes.Fx:FireClient(player, "where", { pos = root and root.Position })
	-- the owner checks (studio/check_casts.luau, since 2026-12-15): an enemy with an owner (another's: a made-up id such
	-- as -1), the server's list of owned enemies, and an owner's enemies removed
	elseif action == "devSpawn" and type(a) == "table" and typeof(a.pos) == "Vector3" and type(a.type) == "string" then
		Enemy.spawn(a.type, a.pos, { ownerId = tonumber(a.owner), aggro = 30 })
	elseif action == "devOwned" then
		local list = {}
		for owner, enemies in Enemy.owned do
			for _, e in enemies do
				table.insert(list, { type = e.typeId, owner = owner, pos = e.root.Position, home = e.home, hp = e.hp, dormant = e.dormant == true })
			end
		end
		Remotes.Fx:FireClient(player, "devOwned", { list = list })
	elseif action == "devUnown" and type(a) == "number" then
		Enemy.removeOwned(a)
	elseif action == "devHurt" and type(a) == "number" then -- the health bar's colours: my enemies at that share of health
		for _, e in Enemy.owned[player.UserId] or {} do
			Enemy.setHealth(e, e.maxHp * math.clamp(a, 0.01, 1))
		end
	end
end)

-- The admin menu (wiki/concepts/admin-menu.md): coins, level and unlocks for any player in this server. Every request
-- is checked here against the sender's UserId, whatever their client shows: on a live server only the accounts in
-- Config.Admins are obeyed, and their edits save like any progress; in Studio anyone playtesting is, and the edits last
-- for that play session only (Studio shares the live saves). A refused sender is logged once.
local function isAdmin(player)
	return RunService:IsStudio() or Config.isAdmin(player.UserId)
end
local refusedAdmin = {}
Remotes.Admin.OnServerEvent:Connect(function(player, action, target, value)
	if not isAdmin(player) then
		if not refusedAdmin[player] then
			refusedAdmin[player] = true
			warn(string.format("[Spellsmith] admin request refused: %s (%d) is not an admin", player.Name, player.UserId))
		end
		return
	end
	local reply
	if typeof(target) ~= "Instance" or not target:IsA("Player") or target.Parent ~= Players then
		reply = { text = "That player is no longer in this server." }
	else
		reply = Progression.admin(player, target, action, value, RunService:IsStudio())
		if reply.reset then
			-- since 2026-12-16: a reset player starts again as on a first join, at the lobby's spawn with a new character
			-- (the tutorial's Stage 1 slimes waiting): out of a mission run (on a mission's own server that is the trip
			-- back to the lobby) or the Battle Arena first, and out of the tower
			task.spawn(function()
				if target:GetAttribute("Mission") then
					Mission.leave(target)
				elseif target:GetAttribute("Arena") then
					Arena.leave(target)
				end
				if target.Parent == Players and not Mission.isMissionServer() then
					Tower.endRun(target)
					target:LoadCharacter()
				end
			end)
		end
	end
	Remotes.Fx:FireClient(player, "adminResult", reply)
end)

-- A player's teleport (Teleport.luau moves the character on its own client; its position replicates by itself). The
-- server only passes the news on, so every other client plays the rise, the puffs and the afterimage. A claim is
-- dropped when it comes faster than the cooldown allows, starts far from where the server sees the character, or
-- reaches further than a teleport can. Nothing here moves anyone or changes any game state.
local lastTeleport = {}
Remotes.Teleport.OnServerEvent:Connect(function(player, from, to)
	if typeof(from) ~= "CFrame" or typeof(to) ~= "Vector3" then
		return
	end
	local now = os.clock()
	-- the Battle Arena's longer cooldown for a wizard there (Config.teleportCooldown)
	if now - (lastTeleport[player] or 0) < Config.teleportCooldown(player:GetAttribute("Arena") == true) * 0.75 then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or (from.Position - root.Position).Magnitude > 30
		or (Vector3.new(to.X, 0, to.Z) - Vector3.new(from.X, 0, from.Z)).Magnitude > Config.TeleportDistance + 4 then
		return
	end
	lastTeleport[player] = now
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			Remotes.Fx:FireClient(other, "teleport", { player = player, from = from, to = to })
		end
	end
end)
-- The shield: the client asks, the server decides. Raised only when the cooldown has run out and the character is
-- alive; then the player's ShieldUntil attribute (server time) says until when, which ProgressionService.defense reads
-- for every enemy hit and every client reads to draw the bubble. The cooldown counts from raising it.
local lastShield = {}
Remotes.Shield.OnServerEvent:Connect(function(player)
	local now = workspace:GetServerTimeNow()
	if now - (lastShield[player] or -math.huge) < Config.ShieldCooldown - 0.25 then
		return
	end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	lastShield[player] = now
	player:SetAttribute("ShieldUntil", now + Config.ShieldDuration)
end)
Players.PlayerRemoving:Connect(function(player)
	lastTeleport[player] = nil
	lastShield[player] = nil
	refusedAdmin[player] = nil
end)

-- A line every player in this server reads in their chat and as a toast (Announce, ui): a rebirth, a top cape bought.
local function announce(text)
	Remotes.Fx:FireAllClients("announce", { text = text })
end

-- The rest of the game's meta (since 2026-12-14): rebirths (wiki/concepts/rebirths.md); the daily reward, playtime gifts,
-- daily quests and codes (RewardsService); the cape viewer's buttons (CapeService.request); and in Studio the test
-- purchase of a pass, potion or bundle whose Roblox id is still 0 (StoreService.studioTest).
Remotes.Meta.OnServerEvent:Connect(function(player, action, a, b)
	if action == "rebirth" then
		local count, why = Progression.rebirth(player)
		if count then
			Remotes.Fx:FireClient(player, "reborn", { rebirths = count })
		elseif why then
			Remotes.Fx:FireClient(player, "notice", { text = why })
		end
	elseif action == "daily" or action == "gift" or action == "quest" or action == "code" then
		Rewards.request(player, action, a)
	elseif action == "cape" then
		Capes.request(player, a, b) -- "buy" | "wear" | "off", cape id
	elseif action == "devBuy" then
		if RunService:IsStudio() then
			Store.studioTest(player, a, b) -- "pass" | "boost" | "bundle" | "pack", id
		end
	end
end)
Progression.onRebirth = function(player, count)
	announce(string.format("%s has been reborn! Rebirth %d", player.DisplayName, count))
end
Capes.onBought = function(player, cape)
	if cape.n >= 11 then
		announce(string.format("%s unlocked the %s!", player.DisplayName, cape.name))
	end
end

-- Mission entry (from the Mission Select prompt at the lobby portal) and early leaving; the Battle Arena's entry (the same
-- Mission Select) and leaving (Leave at the top of the screen; its portal is wired in ArenaService). Nobody is in a run
-- and the arena at once, and a mission's server has no arena.
Remotes.Mission.OnServerEvent:Connect(function(player, action, missionId)
	if action == "leave" then
		Mission.leave(player)
	elseif action == "enter" or action == "arena" then
		-- the portal refuses nobody (since 2026-12-15); going on ends the tutorial (Progression.portalUsed)
		if action == "arena" then
			if not (Mission.engaged(player) or Mission.isMissionServer()) then
				Arena.enter(player)
			end
		elseif not Arena.has(player) then
			Mission.enter(player, tonumber(missionId) or 1)
		end
	elseif action == "leaveArena" then
		Arena.leave(player)
	elseif action == "hint" then -- a contextual introduction the player has had (Tutorial.luau): saved, shown once
		Progression.hintSeen(player, missionId)
	end
end)

-- Enemies spawn at the marker parts placed in the world; each marker names its enemy type. The training dummy
-- stands from the start; a mission's enemies spawn when a run of it begins (MissionService).
Enemy.onDefeat = function(player, enemy)
	Progression.onDefeat(player, enemy)
	Mission.onDefeat(player, enemy)
end
Enemy.onDeath = Mission.onDeath
Enemy.defense = Progression.defense
Progression.onGear = function(player)
	hold(player, player.Character)
end
Progression.onCape = function(player)
	Capes.dress(player)
end
-- an enchantment's look follows at once: on the held item when its slot is in hand, on the worn cape
Progression.onEnchant = function(player, slot)
	local data = Progression.get(player)
	if slot == "cape" then
		Capes.glow(player)
	elseif data and slot == "w" .. data.active then
		hold(player, player.Character)
	end
end
Capes.start(Progression) -- the podium's capes and levitation's check (CapeService)
Portal.onUse = Mission.portalUsed
for _, marker in ipairs(workspace:WaitForChild("EnemySpawns"):GetChildren()) do
	if marker:GetAttribute("EnemyType") == "Dummy" then
		Enemy.spawn("Dummy", marker.Position, { yaw = math.rad(marker.Orientation.Y) })
	end
end
Enemy.start()
Portal.start()
Mission.start()
Arena.start()
Tower.start() -- the endless tower, on lobby servers (TowerService)
Boards.start() -- the lobby's leaderboards

-- The shop's rack and wall show each wand and staff with its effects too.
local goods = workspace:FindFirstChild("Map")
for _, name in { "Lobby", "WandsMarket", "stall_goods_wands" } do
	goods = goods and goods:FindFirstChild(name)
end
if goods then
	local Config = require(Shared.Config)
	for _, model in goods:GetDescendants() do
		if model:IsA("Model") and Config.item(model.Name) then
			adorn(model, model.Name)
		end
	end
end
