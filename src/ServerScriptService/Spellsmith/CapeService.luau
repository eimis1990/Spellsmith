-- The wizard capes (wiki/entities/wizard-capes.md): the Cape Hall east of the lobby's spawn (since 2026-12-14; a podium of
-- ten before) shows the twenty, floating over their stands in two rows of ten. E at a stand, or a click or tap on its
-- cape, opens the cape viewer on that player's screen (CapeViewer.luau), whose buttons buy a cape (tier I is free) and
-- put it on, put on one owned, or take off the one worn (CapeService.request, checked here). A worn cape is a copy
-- of its model in ServerStorage.Spellsmith.Capes (studio/build_capes.luau), scaled to the avatar's torso and welded to
-- its upper torso (or an R6 Torso) at the top-back edge, so every client sees it; each client bends its bones to swing
-- and ripple it (Capes.luau). Accessories worn on the back (wings, swords, backpacks) are hidden while a cape is on, so
-- nothing pokes through it. Wearing a cape gives levitation: the server only checks a claim (the cape, the cooldown,
-- alive) and sets the player's LevitateUntil attribute, which every client reads to draw it; the wearer's own client
-- moves the character (Levitation.luau), as Roblox gives each client its character's physics.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Remotes = Shared:WaitForChild("Remotes")
local Config = require(Shared.Config)
local EnchantGlow = require(script.Parent.EnchantGlow)

local CapeService = {}
CapeService.progression = nil -- ProgressionService, set by Main

local templates = game:GetService("ServerStorage"):WaitForChild("Spellsmith"):FindFirstChild("Capes")
local CAPE_TAG = "SpellsmithCape" -- on a worn cape's model: Capes.luau animates every one
local DISPLAY_TAG = "SpellsmithCapeDisplay" -- on a cape floating over its stand
local BACK_ATTACHMENTS = { BodyBackAttachment = true, WaistBackAttachment = true }
-- The avatar the capes were made for (assets/models/capes): R15's blocky one, its upper torso 2 wide and 1 deep, the top
-- of it 4 over the floor. A cape is stretched to the wearer by each of those on its own: as wide as their torso (its
-- shoulders' 1.9 to the torso's width), as long as they are tall to the shoulders, as deep as their torso.
local DESIGN_WIDTH, DESIGN_SHOULDER, DESIGN_DEPTH = 1.9, 4.0, 1.0
local GAP = 0.03 -- between the torso's back and the cape

local stands = {} -- [cape id] = the stand part on the podium

local function torsoOf(char)
	return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
end

-- Whether an accessory hangs on the back, where it would show through a cape.
local function onBack(accessory)
	local handle = accessory:FindFirstChild("Handle")
	if not handle then
		return false
	end
	for _, a in handle:GetChildren() do
		if a:IsA("Attachment") and BACK_ATTACHMENTS[a.Name] then
			return true
		end
	end
	return false
end

-- Hides (or shows again) the back accessories: each part's own transparency is kept in an attribute to put back.
local function hideBack(char, hide)
	for _, accessory in char:GetChildren() do
		if accessory:IsA("Accessory") and onBack(accessory) then
			for _, p in accessory:GetDescendants() do
				if p:IsA("BasePart") then
					if hide and p:GetAttribute("CapeHid") == nil then
						p:SetAttribute("CapeHid", p.Transparency)
						p.Transparency = 1
					elseif not hide and p:GetAttribute("CapeHid") ~= nil then
						p.Transparency = p:GetAttribute("CapeHid")
						p:SetAttribute("CapeHid", nil)
					end
				end
			end
		end
	end
end

-- How high the top of the torso stands over the floor the character stands on (R15: the root's hip height; R6: legs).
local function shoulderHeight(char, torso)
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then
		return DESIGN_SHOULDER
	end
	local legs = hum.HipHeight
	if hum.RigType == Enum.HumanoidRigType.R6 then
		local leg = char:FindFirstChild("Left Leg")
		legs = leg and leg.Size.Y or 2
	end
	local floor = root.Position.Y - root.Size.Y / 2 - legs
	return torso.Position.Y + torso.Size.Y / 2 - floor
end

-- Stretches a cape by k (x across, y down, z out) about its middle: the mesh's size, every bone's place in the mesh
-- (parents first, since moving a bone carries its children) and the pivot. A bone keeps its turn, so the client's
-- swing still bends it about the cape's own axes.
local function stretch(mesh, k)
	local bones = {}
	for _, b in mesh:GetDescendants() do
		if b:IsA("Bone") then
			local depth, p = 0, b.Parent
			while p and p ~= mesh do
				depth += 1
				p = p.Parent
			end
			table.insert(bones, { bone = b, at = mesh.CFrame:PointToObjectSpace(b.WorldPosition), depth = depth })
		end
	end
	table.sort(bones, function(a, b)
		return a.depth < b.depth
	end)
	local pivot = mesh.PivotOffset
	mesh.Size *= k
	for _, e in bones do
		e.bone.WorldPosition = mesh.CFrame:PointToWorldSpace(e.at * k)
	end
	mesh.PivotOffset = CFrame.new(pivot.Position * k) * pivot.Rotation
end

-- A copy of cape `id` fitted to a character and welded on (named WizardCape), or nil without the model or a torso.
-- Stretched to the avatar's torso and height, its origin on the torso's top-back edge in the middle; the avatar's own
-- neck and back attachments say where those are when it has them.
function CapeService.fit(char, id)
	local template = templates and templates:FindFirstChild(id)
	local torso = torsoOf(char)
	if not (template and torso) then
		return nil
	end
	local cape = template:Clone()
	cape.Name = "WizardCape"
	cape:SetAttribute("Cape", id)
	local mesh = cape.PrimaryPart
	local k = Vector3.new(
		math.clamp(torso.Size.X / DESIGN_WIDTH, 0.6, 1.8),
		math.clamp(shoulderHeight(char, torso) / DESIGN_SHOULDER, 0.6, 1.8),
		math.clamp(torso.Size.Z / DESIGN_DEPTH, 0.6, 1.6))
	if (k - Vector3.one).Magnitude > 0.01 then
		stretch(mesh, k)
	end
	local neck = torso:FindFirstChild("NeckAttachment")
	local back = torso:FindFirstChild("BodyBackAttachment")
	local top = neck and neck.Position.Y or torso.Size.Y / 2
	local behind = back and back.Position.Z or torso.Size.Z / 2
	local seat = CFrame.new(0, top, behind + GAP)
	cape:PivotTo(torso.CFrame * seat)
	mesh.Anchored = false
	mesh.CanCollide, mesh.CanQuery, mesh.CanTouch, mesh.Massless = false, false, false, true
	local weld = Instance.new("Weld")
	weld.Name = "CapeWeld"
	weld.Part0 = torso
	weld.Part1 = mesh
	weld.C0 = seat
	weld.C1 = mesh.PivotOffset
	weld.Parent = mesh
	cape:SetAttribute("Fit", k)
	cape.Parent = char
	CollectionService:AddTag(cape, CAPE_TAG)
	hideBack(char, true)
	return cape
end

-- Puts the player's worn cape on their character, or takes any cape off when none is worn.
local function dress(player, char)
	char = char or player.Character
	if not char then
		return
	end
	local old = char:FindFirstChild("WizardCape")
	if old then
		old:Destroy()
	end
	local data = CapeService.progression and CapeService.progression.get(player)
	local cape = data and data.cape and CapeService.fit(char, data.cape)
	player:SetAttribute("Cape", if cape then data.cape else nil)
	if not cape then
		hideBack(char, false)
	else
		EnchantGlow.apply(cape.PrimaryPart, data.enchant.cape, "cape") -- the Cape slot's enchantment (since 2026-12-16)
	end
end
CapeService.dress = dress

-- The Cape slot's enchantment on the worn cape, at once after an enchantment (EnchantGlow).
function CapeService.glow(player)
	local char = player.Character
	local cape = char and char:FindFirstChild("WizardCape")
	local data = CapeService.progression and CapeService.progression.get(player)
	if cape and cape.PrimaryPart and data then
		EnchantGlow.apply(cape.PrimaryPart, data.enchant.cape, "cape")
	end
end

-- The Wizard Gear window's Cape slot (since 2026-12-16): an owned cape put on (on true) or the worn one taken off, from
-- anywhere; buying stays in the hall (CapeService.request).
function CapeService.wear(player, id, on)
	local result = type(id) == "string" and CapeService.progression.capeAction(player, if on then "wear" else "off", id)
	if not result then
		CapeService.progression.push(player)
		return
	end
	dress(player)
	Remotes.Fx:FireClient(player, "cape", { id = id, on = result == "on", first = false })
end

-- The cape viewer's buttons: "buy", "wear" or "off" a cape, from a player standing in the hall (within Config.CapeRange of
-- its stand; the viewer opens from the stand). Answers with the "cape" event, or a notice saying why not.
function CapeService.request(player, action, id)
	local stand = type(id) == "string" and stands[id]
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not stand or not root or (root.Position - stand.Position).Magnitude > Config.CapeRange then
		Remotes.Fx:FireClient(player, "notice", { text = "Walk back to the Cape Hall to change capes" })
		return
	end
	local result, first = CapeService.progression.capeAction(player, action, id)
	if not result then
		if first then -- why not: the level or the price
			Remotes.Fx:FireClient(player, "notice", { text = first })
		end
		return
	end
	dress(player)
	Remotes.Fx:FireClient(player, "cape", { id = id, on = result == "on", first = first == true })
	if first == true and CapeService.onBought then
		CapeService.onBought(player, Config.cape(id))
	end
end

-- The hall's twenty capes, floating over their stands, each with its prompt. A display is the cape's model, anchored;
-- clients bob it and flutter it, without turning it (Capes.luau). A place still on the old podium uses that.
local function setUpPodium()
	local lobby = workspace:WaitForChild("Map"):FindFirstChild("Lobby")
	local podium = lobby and (lobby:FindFirstChild("CapeHall") or lobby:FindFirstChild("CapePodium"))
	if not podium then
		warn("[Spellsmith] no Cape Hall in the lobby (studio/build_map.luau)")
		return
	end
	podium.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	for _, cape in ipairs(Config.Capes) do
		local stand = podium:FindFirstChild("Stand_" .. cape.id, true)
		local template = templates and templates:FindFirstChild(cape.id)
		if stand and template then
			stands[cape.id] = stand
			local display = template:Clone()
			display.Name = "Display_" .. cape.id
			display:SetAttribute("Cape", cape.id)
			display:SetAttribute("GripAboveBase", 0) -- the item reveal's viewport (WandPreview) reads it
			display.PrimaryPart.Anchored = true
			-- the cape's origin (its collar) 4.4 over the stand: its hem floats about half a stud over the plate
			-- (turned round, so its outside faces the podium's front: visitors see the cape as it would be worn)
			display:PivotTo(CFrame.new(stand.Position + Vector3.new(0, 4.4, 0)) * stand.CFrame.Rotation * CFrame.Angles(0, math.pi, 0))
			display:SetAttribute("Home", display:GetPivot())
			display.Parent = podium
			CollectionService:AddTag(display, DISPLAY_TAG)

			-- E opens the cape viewer, on the client (Capes.luau listens for this tag); the server only answers its buttons
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "ViewPrompt"
			prompt.ActionText = "View"
			prompt.ObjectText = cape.tier .. "  ·  " .. cape.name
			prompt.KeyboardKeyCode = Enum.KeyCode.E
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 10
			prompt.RequiresLineOfSight = false
			prompt.Style = Enum.ProximityPromptStyle.Default
			prompt:SetAttribute("Cape", cape.id)
			prompt.Parent = stand
			CollectionService:AddTag(prompt, "SpellsmithCapePrompt")
		elseif not template then
			warn("[Spellsmith] no cape model " .. cape.id .. " in ServerStorage.Spellsmith.Capes (studio/build_capes.luau)")
		end
	end
end

-- Levitation: the client asks as it lifts off; the server says yes by setting LevitateUntil (server time), or ignores
-- a claim without a cape, too soon after the last one, or from a fallen character.
local lastLift = {}
local function onLevitate(player, action)
	local now = workspace:GetServerTimeNow()
	if action == "stop" then -- cut short on the wearer's client (a teleport, a loading screen)
		local untilTime = player:GetAttribute("LevitateUntil")
		if type(untilTime) == "number" and untilTime > now then
			player:SetAttribute("LevitateUntil", now)
		end
		return
	end
	local cape = Config.cape(player:GetAttribute("Cape"))
	local float, cooldown = Config.levitation(cape, player:GetAttribute("SkyWalker"))
	if not cape or now - (lastLift[player] or -math.huge) < cooldown - 0.3 then
		return
	end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end
	lastLift[player] = now
	player:SetAttribute("LevitateUntil", now + float)
	if CapeService.progression.onEvent then
		CapeService.progression.onEvent(player, "levitate", 1) -- the daily quests
	end
end

function CapeService.start(progression)
	CapeService.progression = progression
	if not templates then
		warn("[Spellsmith] no ServerStorage.Spellsmith.Capes: run studio/build_capes.luau")
	end
	task.spawn(setUpPodium)
	Remotes.Levitate.OnServerEvent:Connect(onLevitate)
	Players.PlayerRemoving:Connect(function(player)
		lastLift[player] = nil
	end)
end

-- A new character: its cape once the avatar's look (and its accessories) has loaded, and back accessories that come
-- later are hidden too.
function CapeService.characterAdded(player, char)
	local function later(child)
		if child:IsA("Accessory") and char:FindFirstChild("WizardCape") then
			task.defer(hideBack, char, true)
		end
	end
	char.ChildAdded:Connect(later)
	for _ = 1, 60 do -- at most 6 s: a Studio test character may never say its appearance loaded
		if player:HasAppearanceLoaded() then
			break
		end
		task.wait(0.1)
	end
	if player.Character == char and char.Parent then
		dress(player, char)
	end
end

return CapeService
