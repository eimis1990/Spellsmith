-- The client's side of a mission run (wiki/concepts/missions.md): the loading screen and cinematic of the trip,
-- the mission's bar while the player is on a run, and the completion view. The server owns the run
-- (MissionService); this draws what it reports and asks only to leave.
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Spellsmith"):WaitForChild("Config"))
local HUDArt = require(game:GetService("ReplicatedStorage").Spellsmith.HUDArt)
local UI = require(script.Parent.UIKit)
local Loading = require(script.Parent.LoadingScreen)
local Cutscene = require(script.Parent.Cutscene)
local PlaceBar = require(script.Parent.PlaceBar)
local ShopArt = require(script.Parent.ShopArt)
local T = UI.Theme

local Mission = {}
local player = Players.LocalPlayer
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right
local CENTER = Vector2.new(0.5, 0.5)
-- A loading screen stays up at least Config.LoadingMinSeconds (5 s since 2026-12-12; 2.6 on a trip and 1.5 on joining
-- before), and on until the ground under the player has streamed in. The server moves the character 0.8 s into a trip.
local MOVED = 60 -- studs: on a trip, the character counts as moved once this far from where the screen came up
local RETURN_SECONDS = 20 -- the completion view goes back to the lobby by itself after this long
local BOSS_GATE_POS = {
	[1] = Vector3.new(3000, 7, -3212), -- Mission 1 Option B Crystal Zone Gate center
	[2] = Vector3.new(6000, 23, -3210), -- Mission 2 Tier 3 Iron-Vine Boss Gate center
	[3] = Vector3.new(9000, 16, -3072), -- Mission 3's Ancient Runic Gate (studio/build_mission3.luau)
	[4] = Vector3.new(12000, 16, -3072), -- Mission 4's Soulreaver's Gate (studio/build_mission4.luau)
}
-- What each mission's gate and boss are called in its toasts.
local GATE_TOASTS = {
	[1] = { open = "The Boss Gate is open! Step inside to face the Crystal Guardian!", sealed = "The Boss Gate seals behind you! Defeat the Crystal Guardian!" },
	[2] = { open = "The Iron-Vine Boss Gate is open! Step onto the Sanctum!", sealed = "The Sanctum Gate seals behind you! Defeat the Mycelium Overlord!" },
	[3] = { open = "The Ancient Runic Gate is open! Climb to the Behemoth's arena!", sealed = "The Runic Gate seals behind you! Shatter the Behemoth's crystal heart!" },
	[4] = { open = "The Soulreaver's Gate is open! Climb to the Lich's sanctum!", sealed = "The Sanctum Gate seals behind you! Destroy the Soulreaver Lich!" },
}
-- A mission's own lines for its puzzle and its vault (Config: a mission's texts), else Mission 3's.
local function said(key, default)
	local mission = Config.Missions[player:GetAttribute("Mission")]
	return mission and mission.texts and mission.texts[key] or default
end

local ctx
local panel, missionName, keySlots -- the mission's bar (PlaceBar), its name label and the key slots under it
local essenceChip -- the bar's essence counter (since 2026-12-17): { frame, text, bump }
local shownKeys = 0
local pendingKeyAnim = {} -- [slotIndex] = true while a collected Golden Key is flying into its slot
local complete -- the completion view's ScreenGui while it is up
local selector -- the Mission Select ScreenGui while it is up
local traveling = false
local controls

local function setControls(on)
	if not controls then
		local module = player.PlayerScripts:FindFirstChild("PlayerModule")
		controls = module and require(module):GetControls()
	end
	if controls then
		if on then controls:Enable() else controls:Disable() end
	end
end

-- Where a mission's Boss Gate stands, for the tutorial's hovering arrow on a first Mission 1 run (Tutorial.luau).
function Mission.bossGate(missionId)
	return BOSS_GATE_POS[missionId]
end

-- True while a loading screen, cinematic, mission selector or completion view has the screen: the game takes no input then.
function Mission.busy()
	return traveling or Loading.active() or Cutscene.active() or complete ~= nil or selector ~= nil
end

-- Whether the world under the player has streamed in (workspace.StreamingEnabled): the character stands on, or just
-- above, something solid. A trip's screen also waits for the server to have moved the character (from: where it was).
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
local function groundReady(from)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or (from and (root.Position - from).Magnitude < MOVED) then
		return false
	end
	groundParams.FilterDescendantsInstances = { char }
	return workspace:Raycast(root.Position, Vector3.new(0, -40, 0), groundParams) ~= nil
end

local function rootPosition()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root and root.Position
end

---------------------------------------------------------------- the mission's bar

local INK = Color3.fromRGB(66, 39, 20)

-- The bar under the minimap (PlaceBar.luau, since 2026-12-14): the mission's name and Leave, and under it, while the
-- mission has keys to find, a slot for each Golden Key, which fills as one is found (animateKeyToSlot). The objective
-- panel before it also said the mission's number, the key and boss objectives and "Enemies defeated N / M".
local SLOT, KEY = 40, 30 -- a key slot and the key in it, at the bar's scale (56 and 42 before 2026-12-14)

local function refreshPanel()
	local mission = Config.Missions[player:GetAttribute("Mission")]
	panel.Parent.Enabled = mission ~= nil and not Cutscene.active()
	if mission then
		missionName.Text = mission.name
		local keysHave = workspace:GetAttribute("MissionKeys") or 0
		local keysNeed = workspace:GetAttribute("MissionKeysTotal") or (mission.keys or 0)
		if keySlots then
			keySlots.Holder.Visible = keysNeed > 0
			for i, slot in ipairs(keySlots.Slots) do
				slot.Box.Visible = i <= keysNeed
				local hasKey = i <= keysHave
				if hasKey and not slot.Key.Visible and not pendingKeyAnim[i] then
					slot.Key.Visible = true
					slot.Key.Size = UDim2.fromOffset(KEY / 4, KEY / 4)
					TweenService:Create(slot.Key, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
						Size = UDim2.fromOffset(KEY, KEY),
					}):Play()
				elseif not hasKey then
					pendingKeyAnim[i] = nil
					slot.Key.Visible = false
				end
			end
		end
		shownKeys = keysHave
	else
		table.clear(pendingKeyAnim)
		shownKeys = 0
	end
end

local function buildPanel()
	local gui = UI.new("ScreenGui", { Name = "SpellsmithMission", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
	panel, missionName = PlaceBar.new(gui, "", function()
		ctx.leaveMission()
	end)
	-- the essence counter between the name and Leave, as on the tower's bar (since 2026-12-17: missions pay essence)
	local strip = panel:FindFirstChild("Bar")
	local leave = strip and strip:FindFirstChild("Leave")
	if strip and leave then
		leave.LayoutOrder = 3
		local chip = UI.new("Frame", { Name = "Essence", LayoutOrder = 2, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, 30) }, strip)
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, chip)
		local icon = UI.new("ImageLabel", { Name = "Crystal", LayoutOrder = 1, BackgroundTransparency = 1, Image = ShopArt.essence,
			Size = UDim2.fromOffset(28, 28) }, chip)
		local text = UI.label({ Name = "Amount", LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26),
			Text = UI.number(ctx.state.essence or 0), FontFace = T.Heavy, TextSize = 18, TextColor3 = Color3.fromRGB(104, 36, 160) }, chip, false)
		local pop = UI.new("UIScale", {}, icon)
		essenceChip = { frame = icon, text = text, bump = function()
			pop.Scale = 1.3
			TweenService:Create(pop, TweenInfo.new(0.2, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		end }
	end

	-- the key slots, right-aligned under the bar (2 in Mission 1, 3 in Missions 2 and 3)
	local holder = UI.new("Frame", {
		Name = "KeySlots",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -4, 0, PlaceBar.HEIGHT + 5),
		Size = UDim2.fromOffset(4 * SLOT + 3 * 8, SLOT),
	}, panel)
	local slotLayout = Instance.new("UIListLayout")
	slotLayout.FillDirection = Enum.FillDirection.Horizontal
	slotLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	slotLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	slotLayout.SortOrder = Enum.SortOrder.LayoutOrder
	slotLayout.Padding = UDim.new(0, 8)
	slotLayout.Parent = holder
	local slots = {}
	for i = 1, 4 do
		local box = UI.new("ImageLabel", {
			Name = "KeySlot" .. i,
			BackgroundTransparency = 1,
			LayoutOrder = i,
			Size = UDim2.fromOffset(SLOT, SLOT),
		}, holder)
		HUDArt.set(box, "menu")
		UI.new("ImageLabel", {
			Name = "Engraved",
			BackgroundTransparency = 1,
			AnchorPoint = CENTER,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(KEY, KEY),
			Image = HUDArt.keyEngraved,
			ZIndex = 2,
		}, box)
		local keyImg = UI.new("ImageLabel", {
			Name = "GoldenKey",
			BackgroundTransparency = 1,
			AnchorPoint = CENTER,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(KEY, KEY),
			Image = HUDArt.keyGolden,
			Visible = false,
			ZIndex = 3,
		}, box)
		local glow = UI.new("Frame", {
			Name = "SlotGlow",
			AnchorPoint = CENTER,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(SLOT - 6, SLOT - 6),
			BackgroundColor3 = Color3.fromRGB(255, 224, 96),
			BackgroundTransparency = 1,
			ZIndex = 4,
		}, box)
		UI.corner(glow, 6)
		local glowStroke = UI.stroke(glow, Color3.fromRGB(255, 232, 128), 2.2, 1)
		slots[i] = { Box = box, Key = keyImg, Glow = glow, GlowStroke = glowStroke }
	end
	keySlots = { Holder = holder, Slots = slots }

	player:GetAttributeChangedSignal("Mission"):Connect(refreshPanel)
	workspace:GetAttributeChangedSignal("MissionKeys"):Connect(refreshPanel)
	workspace:GetAttributeChangedSignal("MissionKeysTotal"):Connect(refreshPanel)
	refreshPanel()
end

---------------------------------------------------------------- completion view

local function closeComplete()
	if complete then
		complete:Destroy()
		complete = nil
		if not traveling then
			setControls(true)
		end
	end
end

local function clock(seconds)
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function showComplete(d)
	closeComplete()
	local mission = Config.Missions[d.mission]
	if not mission then
		return
	end
	ctx.interrupt()
	setControls(false)
	local gui = UI.new("ScreenGui", { Name = "SpellsmithMissionComplete", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
	complete = gui
	UI.new("Frame", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(16, 10, 26), BackgroundTransparency = 0.42, Active = true }, gui)

	-- Hand-painted storybook parchment & walnut/bronze frame with winged amethyst crest (828x739 -> 560x500)
	local window = UI.new("ImageLabel", {
		Name = "Window",
		BackgroundTransparency = 1,
		AnchorPoint = CENTER,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(560, 500),
		Image = HUDArt.missionCompletePanel,
		ScaleType = Enum.ScaleType.Stretch,
		Active = true,
	}, gui)
	local scale = UI.new("UIScale", { Scale = 0.82 }, window)
	local fit = math.min((workspace.CurrentCamera.ViewportSize.Y - 36) / 520, (workspace.CurrentCamera.ViewportSize.X - 24) / 580, 1.45)
	TweenService:Create(scale, TweenInfo.new(0.36, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit }):Play()

	local INK_TITLE = Color3.fromRGB(68, 36, 14)
	local INK_SUB = Color3.fromRGB(118, 60, 134)
	local INK_ROW = Color3.fromRGB(84, 52, 26)
	local INK_VAL = Color3.fromRGB(52, 28, 12)
	local INK_GOLD = Color3.fromRGB(142, 78, 10)
	local RULE_COL = Color3.fromRGB(168, 128, 72)

	UI.label({ Position = UDim2.fromOffset(64, 102), Size = UDim2.fromOffset(432, 42), Text = "Mission Complete!", FontFace = T.Title, TextSize = 34, TextColor3 = INK_TITLE }, window, false)
	UI.label({ Position = UDim2.fromOffset(64, 144), Size = UDim2.fromOffset(432, 20), Text = string.format("MISSION %d  ·  %s", mission.id, string.upper(mission.name)), FontFace = T.Heavy, TextSize = 13, TextColor3 = INK_SUB }, window, false)

	-- Ornamental bronze-gold divider under header
	local headRule = UI.new("Frame", { Position = UDim2.fromOffset(82, 171), Size = UDim2.fromOffset(396, 2), BackgroundColor3 = RULE_COL, BackgroundTransparency = 0.35 }, window)
	UI.corner(headRule, 1)

	-- a value is text, or a list of { icon, text } (coins, essence: since 2026-12-17 a mission pays essence too, from its
	-- enemies and its completion bonus)
	local rows = {
		{ "Time", clock(math.floor(d.seconds or 0)) },
		{ "Enemies defeated", tostring(d.defeats or 0) },
		{ "Coins from enemies", { { "coin", "+" .. UI.number(d.coins or 0) } } },
		{ "Experience", "+" .. UI.number(d.xp or 0) .. " XP" },
		{ "Essence from enemies", { { "essence", "+" .. UI.number(d.essence or 0) } } },
		{ d.first and "First completion bonus" or "Completion bonus",
			{ { "coin", "+" .. UI.number(d.bonus or 0) }, { "essence", "+" .. UI.number(d.essenceBonus or 0) } } },
	}
	for i, row in ipairs(rows) do
		local last = i == #rows
		local y = last and 324 or (180 + (i - 1) * 28)
		local rowH = last and 36 or 26
		if last then
			-- Warm golden parchment highlight band for the completion bonus
			local band = UI.new("Frame", {
				Name = "BonusBand",
				Position = UDim2.fromOffset(66, y),
				Size = UDim2.fromOffset(428, rowH),
				BackgroundColor3 = Color3.fromRGB(236, 204, 134),
				BackgroundTransparency = 0.35,
			}, window)
			UI.corner(band, 7)
			UI.stroke(band, Color3.fromRGB(186, 134, 52), 1.4, 0.25)
		elseif i < #rows - 1 then
			UI.new("Frame", { Position = UDim2.fromOffset(74, y + rowH), Size = UDim2.fromOffset(412, 1), BackgroundColor3 = RULE_COL, BackgroundTransparency = 0.65 }, window)
		end

		UI.label({
			Position = UDim2.fromOffset(78, y),
			Size = UDim2.fromOffset(244, rowH),
			Text = row[1],
			FontFace = last and T.Heavy or T.Bold,
			TextSize = last and 16 or 15,
			TextColor3 = last and INK_GOLD or INK_ROW,
			TextXAlignment = LEFT,
		}, window, false)

		if type(row[2]) == "table" then
			-- an icon + number for each (never redundant "coins" text): the coin, the violet essence crystal
			local valBox = UI.new("Frame", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(252, y),
				Size = UDim2.fromOffset(230, rowH),
			}, window)
			local layout = Instance.new("UIListLayout")
			layout.FillDirection = Enum.FillDirection.Horizontal
			layout.HorizontalAlignment = Enum.HorizontalAlignment.Right
			layout.VerticalAlignment = Enum.VerticalAlignment.Center
			layout.Padding = UDim.new(0, 6)
			layout.SortOrder = Enum.SortOrder.LayoutOrder
			layout.Parent = valBox
			for k, pair in ipairs(row[2]) do
				local icon
				if pair[1] == "coin" then
					icon = UI.image("icon_coin", { Size = UDim2.fromOffset(20, 20), LayoutOrder = k * 2 - 1 }, valBox)
				else
					icon = UI.new("ImageLabel", { BackgroundTransparency = 1, Image = ShopArt.essence, Size = UDim2.fromOffset(22, 22),
						LayoutOrder = k * 2 - 1 }, valBox)
				end
				icon.ScaleType = Enum.ScaleType.Fit
				UI.label({
					AutomaticSize = Enum.AutomaticSize.X,
					Size = UDim2.fromOffset(0, rowH),
					Text = pair[2] .. (k < #row[2] and "  " or ""),
					FontFace = T.Heavy,
					TextSize = last and 18 or 16,
					TextColor3 = if pair[1] == "coin" then INK_GOLD else Color3.fromRGB(110, 40, 160),
					TextXAlignment = RIGHT,
					LayoutOrder = k * 2,
				}, valBox, false)
			end
		else
			UI.label({
				Position = UDim2.fromOffset(312, y),
				Size = UDim2.fromOffset(170, rowH),
				Text = row[2],
				FontFace = T.Heavy,
				TextSize = 16,
				TextColor3 = INK_VAL,
				TextXAlignment = RIGHT,
			}, window, false)
		end
	end

	-- Hand-painted storybook gold & bronze return button (640x195 -> 264x80)
	local button = UI.new("ImageButton", {
		Name = "Return",
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(280, 364),
		Size = UDim2.fromOffset(264, 80),
		Image = HUDArt.missionCompleteButton,
		ScaleType = Enum.ScaleType.Stretch,
		ZIndex = 3,
	}, window)
	local btnScale = UI.new("UIScale", { Scale = 1 }, button)
	local caption = UI.label({
		AnchorPoint = CENTER,
		Position = UDim2.fromScale(0.5, 0.48),
		Size = UDim2.fromOffset(212, 34),
		FontFace = T.Title,
		TextSize = 15,
		TextColor3 = Color3.fromRGB(58, 30, 10),
		ZIndex = 4,
	}, button, false)
	button.MouseEnter:Connect(function()
		TweenService:Create(btnScale, TweenInfo.new(0.12), { Scale = 1.035 }):Play()
		button.ImageColor3 = Color3.fromRGB(255, 248, 224)
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(btnScale, TweenInfo.new(0.12), { Scale = 1 }):Play()
		button.ImageColor3 = Color3.new(1, 1, 1)
	end)
	button.Activated:Connect(function()
		ctx.leaveMission()
	end)
	ctx.sound("levelup")

	-- goes back by itself, so a player who walked away is not left in an empty mission
	task.spawn(function()
		for left = RETURN_SECONDS, 1, -1 do
			if complete ~= gui then
				return
			end
			caption.Text = string.format("Return to Lobby  (%d)", left)
			task.wait(1)
		end
		if complete == gui then
			ctx.leaveMission()
		end
	end)
end

---------------------------------------------------------------- the trip

local function setMissionHud(visible) -- the mission's bar steps out with the HUD during cinematics
	ctx.setHud(visible)
	panel.Parent.Enabled = visible and Config.Missions[player:GetAttribute("Mission")] ~= nil
end

-- Short 3D shockwave + rising sparkle burst at a world point (ward shatter, chest key pickup, gate seal/open).
local function burst3D(pos, color, sizeStart, sizeEnd, duration)
	if typeof(pos) ~= "Vector3" then
		return
	end
	local container = workspace:FindFirstChild("Effects") or workspace
	local ring = Instance.new("Part")
	ring.Name = "MissionBurst"
	ring.Shape = Enum.PartType.Ball
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Color = color
	ring.Transparency = 0.28
	ring.Size = Vector3.new(sizeStart, sizeStart, sizeStart)
	ring.CFrame = CFrame.new(pos)
	ring.Parent = container
	TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(sizeEnd, sizeEnd, sizeEnd),
		Transparency = 1,
	}):Play()

	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.35, color),
		ColorSequenceKeypoint.new(1, color),
	})
	pe.LightEmission = 1
	pe.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.4),
		NumberSequenceKeypoint.new(1, 0),
	})
	pe.Lifetime = NumberRange.new(0.45, 0.85)
	pe.Speed = NumberRange.new(8, 18)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Acceleration = Vector3.new(0, 10, 0)
	pe.Rate = 0
	pe.Parent = ring
	pe:Emit(24)
	Debris:AddItem(ring, math.max(duration, 1.1))
end

-- Non-fullscreen Golden Key pickup celebration: pops the golden key right out of the chest in screen space,
-- arcs smoothly straight into its engraved square slot below the mission's bar, and locks in with a glow + chime!
local function animateKeyToSlot(slotIdx, worldPos)
	local slot = keySlots and keySlots.Slots[slotIdx]
	local gui = panel and panel.Parent
	if not slot or not gui then
		refreshPanel()
		return
	end
	pendingKeyAnim[slotIdx] = true
	slot.Key.Visible = false

	local cam = workspace.CurrentCamera
	local vp = cam.ViewportSize
	local startPos = Vector2.new(vp.X * 0.5, vp.Y * 0.44)
	if typeof(worldPos) == "Vector3" then
		local sp, onScreen = cam:WorldToViewportPoint(worldPos + Vector3.new(0, 4.0, 0))
		if onScreen and sp.Z > 0 then
			startPos = Vector2.new(math.clamp(sp.X, 90, vp.X - 90), math.clamp(sp.Y, 90, vp.Y - 90))
		end
	end

	local fly = UI.new("Frame", {
		Name = "FlyingGoldenKey",
		BackgroundTransparency = 1,
		AnchorPoint = CENTER,
		Position = UDim2.fromOffset(startPos.X, startPos.Y),
		Size = UDim2.fromOffset(20, 20),
		ZIndex = 30,
	}, gui)
	local halo = UI.new("Frame", {
		Name = "Halo",
		AnchorPoint = CENTER,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.12, 1.12),
		BackgroundColor3 = Color3.fromRGB(255, 224, 96),
		BackgroundTransparency = 0.58,
		ZIndex = 30,
	}, fly)
	UI.corner(halo, 999)
	local haloStroke = UI.stroke(halo, Color3.fromRGB(255, 240, 150), 2.5, 0.15)
	local icon = UI.new("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		AnchorPoint = CENTER,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.84, 0.84),
		Image = HUDArt.keyGolden,
		Rotation = -18,
		ZIndex = 31,
	}, fly)

	-- Phase 1: pop cleanly upward from the chest so the pickup is immediately noticeable (never fullscreen!)
	local liftPos = Vector2.new(startPos.X, math.max(90, startPos.Y - 54))
	TweenService:Create(fly, TweenInfo.new(0.30, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.fromOffset(liftPos.X, liftPos.Y),
		Size = UDim2.fromOffset(92, 92),
	}):Play()
	TweenService:Create(icon, TweenInfo.new(0.30, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Rotation = 8,
	}):Play()
	task.wait(0.32)

	-- Phase 2: brief golden glint hover while straightening upright
	TweenService:Create(icon, TweenInfo.new(0.20, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
		Rotation = 0,
	}):Play()
	TweenService:Create(halo, TweenInfo.new(0.20, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), {
		BackgroundTransparency = 0.42,
		Size = UDim2.fromScale(1.28, 1.28),
	}):Play()
	task.wait(0.22)

	-- Phase 3: fly straight into the exact center of the engraved square slot below the mission's bar
	local targetPos = slot.Box.AbsolutePosition + slot.Box.AbsoluteSize * 0.5 - gui.AbsolutePosition
	local endSize = math.max(30, math.floor(slot.Box.AbsoluteSize.X * 0.76 + 0.5))
	TweenService:Create(fly, TweenInfo.new(0.52, Enum.EasingStyle.Cubic, Enum.EasingDirection.InOut), {
		Position = UDim2.fromOffset(targetPos.X, targetPos.Y),
		Size = UDim2.fromOffset(endSize, endSize),
	}):Play()
	TweenService:Create(halo, TweenInfo.new(0.48, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		BackgroundTransparency = 0.85,
		Size = UDim2.fromScale(0.9, 0.9),
	}):Play()
	TweenService:Create(haloStroke, TweenInfo.new(0.48, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Transparency = 1,
	}):Play()
	task.wait(0.53)
	fly:Destroy()

	-- Phase 4: snap the Golden Key cleanly into its engraved place with bounce, golden flash ring, and metallic chime!
	pendingKeyAnim[slotIdx] = nil
	if (workspace:GetAttribute("MissionKeys") or 0) >= slotIdx then
		ctx.sound("coin")
		slot.Key.Visible = true
		slot.Key.Size = UDim2.fromOffset(KEY * 1.4, KEY * 1.4)
		TweenService:Create(slot.Key, TweenInfo.new(0.34, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(KEY, KEY),
		}):Play()
		if slot.Glow and slot.GlowStroke then
			slot.Glow.BackgroundTransparency = 0.25
			slot.GlowStroke.Transparency = 0
			TweenService:Create(slot.Glow, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				BackgroundTransparency = 1,
			}):Play()
			TweenService:Create(slot.GlowStroke, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Transparency = 1,
			}):Play()
		end
		-- Expanding golden UI ring centered on the engraved slot so the player's eye locks straight onto it
		local ring = UI.new("Frame", {
			Name = "KeySlotRing",
			AnchorPoint = CENTER,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(SLOT - 2, SLOT - 2),
			BackgroundTransparency = 1,
			ZIndex = 10,
		}, slot.Box)
		UI.corner(ring, 12)
		local rStroke = UI.stroke(ring, Color3.fromRGB(255, 224, 96), 3.2, 0.05)
		TweenService:Create(ring, TweenInfo.new(0.48, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromOffset(SLOT * 1.7, SLOT * 1.7),
		}):Play()
		TweenService:Create(rStroke, TweenInfo.new(0.48, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Transparency = 1,
		}):Play()
		Debris:AddItem(ring, 0.52)
	end
	refreshPanel()
end

-- A mission's arrival: the loading screen gives way to the cinematic, which gives the view back to the player.
local function arrive(missionId)
	task.spawn(Cutscene.play, missionId, setMissionHud) -- its black veil is up before the loading screen lifts
	Loading.hide()
	while Cutscene.active() do
		task.wait()
	end
end

local function closeSelector()
	if selector then
		selector:Destroy()
		selector = nil
	end
end

-- Mission Select (since 2026-12-13, at the owner's word: "should be nicer ... make it larger and do proper scroll for
-- mission and battle arena put at the top of the list"): the scroll card, 760 wide, as tall as the screen allows
-- (SEL_H); its frame is 9-sliced, so only its plain middle stretches. Under the title a scrolling list: the Battle
-- Arena first, in lilac, then each mission, each row with its place's loading picture. On a short screen (a phone) the
-- card is shorter and the list scrolls further, so the text keeps its size.
local SEL_W, SEL_H = 760, { 560, 720 } -- the card's width, and its least and most height, before its UIScale
local SEL_ART, SEL_SLICE = Vector2.new(828, 739), Rect.new(100, 222, 728, 532) -- the frame image and its plain middle
local ROW_H, ROW_GAP = 104, 10
local LIST_TOP = 206 -- under the title, which sits under the frame's crest

local function selectRow(list, entry, order)
	local row = UI.button({
		Name = entry.name,
		LayoutOrder = order,
		Size = UDim2.new(1, -6, 0, ROW_H),
		BackgroundColor3 = entry.arena and Color3.fromRGB(234, 216, 252) or Color3.fromRGB(246, 232, 198),
		BackgroundTransparency = 0.02,
		ZIndex = 3,
	}, list)
	UI.corner(row, 14)
	UI.gradient(row, Color3.new(1, 1, 1), Color3.fromRGB(226, 214, 196))
	local edge = UI.stroke(row, entry.arena and Color3.fromRGB(140, 92, 200) or Color3.fromRGB(162, 120, 62), 2.2, 0.1)

	local picture = UI.image(entry.picture, {
		Name = "Picture",
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.fromOffset(160, ROW_H - 16),
		ZIndex = 4,
	}, row)
	picture.ScaleType = Enum.ScaleType.Crop
	UI.corner(picture, 10)
	UI.stroke(picture, entry.arena and Color3.fromRGB(120, 70, 180) or Color3.fromRGB(120, 84, 44), 2, 0.05)

	UI.label({
		Name = "Badge",
		Position = UDim2.fromOffset(184, 12),
		Size = UDim2.new(1, -330, 0, 18),
		Text = entry.badge,
		FontFace = T.Heavy,
		TextSize = 13,
		TextColor3 = entry.arena and Color3.fromRGB(110, 52, 160) or Color3.fromRGB(122, 62, 138),
		TextXAlignment = LEFT,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
	}, row, false)
	UI.label({
		Name = "Name",
		Position = UDim2.fromOffset(184, 31),
		Size = UDim2.new(1, -330, 0, 32),
		Text = entry.title,
		FontFace = T.Title,
		TextSize = 27,
		TextColor3 = INK,
		TextXAlignment = LEFT,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
	}, row, false)
	UI.label({
		Name = "Goal",
		Position = UDim2.fromOffset(184, 66),
		Size = UDim2.new(1, -330, 0, 20),
		Text = entry.line,
		FontFace = T.Bold,
		TextSize = 15,
		TextColor3 = Color3.fromRGB(106, 74, 48),
		TextXAlignment = LEFT,
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
	}, row, false)

	local pill = UI.new("ImageLabel", {
		Name = "EnterBtn",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(132, 58),
		Image = HUDArt.missionCompleteButton,
		ScaleType = Enum.ScaleType.Fit,
		ZIndex = 4,
	}, row)
	UI.label({
		Name = "EnterText",
		Size = UDim2.fromScale(1, 1),
		Text = entry.button,
		FontFace = T.Title,
		TextSize = 21,
		TextColor3 = T.ButtonInk,
		ZIndex = 5,
	}, pill, false)

	-- a row under the pointer lights up and its button grows a little
	local function hover(on)
		TweenService:Create(edge, TweenInfo.new(0.12), { Thickness = on and 3.4 or 2.2, Transparency = on and 0 or 0.1 }):Play()
		TweenService:Create(row, TweenInfo.new(0.12), { BackgroundTransparency = on and 0 or 0.02 }):Play()
		TweenService:Create(pill, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(on and 140 or 132, on and 62 or 58) }):Play()
	end
	row.MouseEnter:Connect(function()
		hover(true)
	end)
	row.MouseLeave:Connect(function()
		hover(false)
	end)
	row.Activated:Connect(function()
		closeSelector()
		entry.go()
	end)
end

local function showMissionSelect()
	if selector or traveling then
		return
	end
	ctx.interrupt()
	local gui = UI.new("ScreenGui", {
		Name = "SpellsmithMissionSelect",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 45,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, player.PlayerGui)
	selector = gui

	local shade = UI.button({
		Name = "Shade",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.fromRGB(10, 6, 18),
		BackgroundTransparency = 0.42,
	}, gui)
	shade.Activated:Connect(closeSelector)

	local card = UI.new("ImageLabel", {
		Name = "Card",
		BackgroundTransparency = 1,
		AnchorPoint = CENTER,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(SEL_W, SEL_H[2]),
		Image = HUDArt.missionCompletePanel,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = SEL_SLICE,
		SliceScale = SEL_W / SEL_ART.X,
		Active = true,
		ZIndex = 2,
	}, gui)
	local sc = UI.new("UIScale", {}, card)

	UI.label({
		Name = "Heading",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 128),
		Size = UDim2.fromOffset(560, 48),
		Text = "Choose Your Path",
		FontFace = T.Title,
		TextSize = 40,
		TextColor3 = INK,
		ZIndex = 3,
	}, card, false)
	UI.label({
		Name = "Sub",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 174),
		Size = UDim2.fromOffset(560, 24),
		Text = "Set out on a mission, or test your spells on other wizards",
		FontFace = T.Bold,
		TextSize = 17,
		TextColor3 = Color3.fromRGB(112, 78, 52),
		ZIndex = 3,
	}, card, false)

	local list = UI.new("ScrollingFrame", {
		Name = "List",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(66, LIST_TOP),
		Size = UDim2.fromOffset(SEL_W - 120, 400),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = Color3.fromRGB(150, 104, 56),
		ScrollBarImageTransparency = 0.05,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
		ZIndex = 3,
	}, card)
	UI.new("UIListLayout", { Padding = UDim.new(0, ROW_GAP), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	UI.new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 3) }, list)

	-- the Battle Arena first (since 2026-12-13), then each mission
	local fighting = 0
	for _, p in ipairs(Players:GetPlayers()) do
		if p:GetAttribute("Arena") then
			fighting += 1
		end
	end
	selectRow(list, {
		name = "Arena", arena = true, title = Config.Arena.name, button = "Fight", picture = "wallpaper_arena",
		badge = string.format("PLAYER VS PLAYER  ·  %d / %d IN THE ARENA", fighting, Config.Arena.maxPlayers),
		line = "Defeat other wizards inside the glowing ring", go = function()
			ctx.enterArena()
		end,
	}, 0)
	for _, m in ipairs(Config.Missions) do
		local picture = "wallpaper_mission" .. m.id
		selectRow(list, {
			name = "Mission" .. m.id, badge = string.format("MISSION %d  ·  %d KEYS", m.id, m.keys or 0), title = m.name,
			line = m.objective, button = "Enter", picture = if UI.Images[picture] then picture else "wallpaper_lobby",
			go = function()
				ctx.enterMission(m.id)
			end,
		}, m.id)
	end

	-- a soft fade at the list's foot while there is more below, so it reads as a list that goes on
	local fade = UI.new("Frame", {
		Name = "MoreBelow",
		BackgroundColor3 = Color3.fromRGB(243, 228, 193),
		BorderSizePixel = 0,
		ZIndex = 6,
		Active = false,
	}, card)
	UI.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0.05) }, fade)
	local function moreBelow()
		local room = list.AbsoluteCanvasSize.Y - list.AbsoluteWindowSize.Y
		fade.Visible = room > 2 and list.CanvasPosition.Y < room - 2
	end
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(moreBelow)
	list:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(moreBelow)

	local cancel = UI.button({
		Name = "Cancel",
		AnchorPoint = CENTER,
		Size = UDim2.fromOffset(150, 38),
		BackgroundColor3 = Color3.fromRGB(142, 106, 66),
		BackgroundTransparency = 0.1,
		Text = "Close",
		FontFace = T.Heavy,
		TextSize = 18,
		TextColor3 = Color3.fromRGB(255, 244, 218),
		ZIndex = 7,
	}, card)
	UI.corner(cancel, 9)
	UI.stroke(cancel, Color3.fromRGB(218, 178, 102), 1.5, 0.15)
	cancel.Activated:Connect(closeSelector)

	-- sized to the screen: the scale from the width and a least height, then as tall as the screen leaves room for
	local function fit()
		local vp = workspace.CurrentCamera.ViewportSize
		local scale = math.clamp(math.min((vp.X - 24) / SEL_W, (vp.Y - 16) / SEL_H[1]), 0.5, 1.05)
		local h = math.clamp(math.floor((vp.Y - 16) / scale), SEL_H[1], SEL_H[2])
		sc.Scale = scale
		card.Size = UDim2.fromOffset(SEL_W, h)
		local bottom = h - 118 -- the list ends above the frame's foot and Close
		list.Size = UDim2.fromOffset(SEL_W - 120, bottom - LIST_TOP)
		fade.Position = UDim2.fromOffset(66, bottom - 34)
		fade.Size = UDim2.fromOffset(SEL_W - 140, 34)
		cancel.Position = UDim2.new(0.5, 0, 0, h - 76)
		moreBelow()
	end
	local resized = workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	gui.Destroying:Connect(function()
		resized:Disconnect()
	end)
	fit()
	task.defer(moreBelow)
end

local handlers = {}

function handlers.chooseMission()
	showMissionSelect()
end

-- The server is taking the player somewhere: into a mission, or back to the lobby. A newer trip takes the screen over
-- from one still loading (since 2026-12-15): the older one gives up, so a trip back to the lobby sent while a mission's
-- arrival still loads is not dropped, and the mission's screen is not left waiting for ground the player has left.
-- Until then a trip that came during another was ignored (the checks left a mission's screen up that way).
local travelToken = 0
function handlers.travel(d)
	travelToken += 1
	local token = travelToken
	traveling = true
	ctx.interrupt()
	closeSelector()
	closeComplete()
	setControls(false)
	local from = rootPosition()
	Loading.cover(d.to, d.mission)
	if d.teleport then -- another place: the engine keeps this screen up until that place's own takes over
		TeleportService:SetTeleportGui(Loading.gui())
		Loading.creep()
		return
	end
	local function superseded()
		return token ~= travelToken
	end
	Loading.fill(if d.quick then 0 else nil, function() -- quick: a move inside the tower (TowerService), no least time
		return from == nil or groundReady(from)
	end, superseded)
	if superseded() then
		return -- a newer trip has the screen
	end
	if d.to == "mission" then
		arrive(d.mission)
	else -- the lobby, or the Battle Arena: no cinematic
		Loading.hide()
	end
	if not superseded() then
		setControls(true)
		traveling = false
	end
end

function handlers.travelFailed(d)
	travelToken += 1 -- any trip still loading gives up
	Loading.hide()
	setControls(true)
	traveling = false
	ctx.toast(d and d.text or "The portal fizzled. Try again in a moment.", T.Gold)
end

function handlers.missionComplete(d)
	showComplete(d)
end

function handlers.chestUnlocked(d)
	ctx.sound("shatter")
	local color = d.keyIndex == 2 and Color3.fromRGB(196, 98, 255) or Color3.fromRGB(96, 210, 255)
	if typeof(d.pos) == "Vector3" then
		burst3D(d.pos + Vector3.new(0, 3, 0), color, 5, 18, 0.65)
	end
	local mission = Config.Missions[player:GetAttribute("Mission")]
	local named = mission and mission.chests and mission.chests[d.keyIndex]
	local where = if named then named .. " chest's" elseif d.keyIndex == 2 then "Reliquary chest's" else "Ice Cavern chest's"
	ctx.toast("The " .. where .. " protective ward shattered! Open it with E!", T.Gold)
end

-- Mission 3's places (MissionService.watchPlaces, PrismPuzzle.luau, the Reward Vault).
function handlers.checkpoint(d)
	ctx.sound("equip")
	if typeof(d.pos) == "Vector3" then
		burst3D(d.pos + Vector3.new(0, 2, 0), Color3.fromRGB(110, 210, 255), 3, 16, 0.6)
	end
	ctx.toast("Checkpoint reached" .. (d.name and (": " .. d.name) or "") .. "! You will return here if you fall.", T.Gold)
end

function handlers.prismIntro()
	ctx.toast(said("puzzleIntro", "The Prism Seal! Turn the three prisms (E) to carry the light to the sealed cavern door."), T.Lilac)
end

function handlers.prismSolved(d)
	ctx.interrupt()
	setControls(false)
	Cutscene.playPrism(d.mission or player:GetAttribute("Mission"), setMissionHud, function()
		ctx.sound("unlock")
		ctx.sound("shatter")
		if typeof(d.pos) == "Vector3" then
			-- the light's lilac, or the steam off Mission 4's melting ice
			burst3D(d.pos, d.mission == 4 and Color3.fromRGB(220, 240, 255) or Color3.fromRGB(190, 130, 255), 5, 28, 0.9)
		end
	end)
	setControls(true)
	ctx.toast(said("puzzleSolved", "The Prism Seal is broken! The Crystal Caverns lie open to the east."), T.Gold)
end

function handlers.vaultOpen()
	ctx.toast(said("vaultOpen", "The Behemoth falls! The Reward Vault opens: claim the hoard, then step through the portal."), T.Gold)
end

function handlers.vaultLooted(d)
	ctx.sound("unlock")
	if typeof(d.pos) == "Vector3" then
		burst3D(d.pos + Vector3.new(0, 3, 0), Color3.fromRGB(255, 214, 72), 4, 26, 0.8)
	end
	local hoard = said("hoard", "The Behemoth's hoard")
	local essence = (d.essence or 0) > 0 and string.format(" and +%d essence", d.essence) or ""
	ctx.toast(string.format("%s: +%d coins%s! Step through the portal to finish.", hoard, d.coins or 0, essence), T.Gold)
end

-- The bar's essence counter (since 2026-12-17): its number follows the player's essence; earned essence flies to it
-- while the bar shows.
function Mission.refreshEssence()
	if essenceChip then
		essenceChip.text.Text = UI.number(ctx.state.essence or 0)
	end
end
function Mission.essenceTarget()
	if panel and panel.Parent and panel.Parent.Enabled and essenceChip then
		return { frame = essenceChip.frame, bump = essenceChip.bump }
	end
	return nil
end

function handlers.keyCollected(d)
	local idx = d.index or 1
	local total = d.total or 2
	ctx.sound("unlock")
	if typeof(d.pos) == "Vector3" then
		burst3D(d.pos + Vector3.new(0, 3.2, 0), Color3.fromRGB(255, 216, 76), 2.5, 14, 0.7)
	end
	if idx >= total then
		ctx.toast("All Golden Keys collected! Go to the Boss Gate and press E to unlock!", T.Gold)
	else
		ctx.toast(string.format("Golden Key collected! (%d / %d)", idx, total), T.Gold)
	end
	task.spawn(animateKeyToSlot, idx, d.pos)
end

function handlers.bossGate(d)
	local mId = d.mission or player:GetAttribute("Mission") or 1
	local gatePos = BOSS_GATE_POS[mId] or BOSS_GATE_POS[1]
	if d.state == "opening" then
		ctx.interrupt()
		setControls(false)
		Cutscene.playGateOpen(mId, setMissionHud, function()
			ctx.sound("unlock")
			burst3D(gatePos, Color3.fromRGB(255, 214, 72), 4, 24, 0.9)
		end)
		setControls(true)
		ctx.toast((GATE_TOASTS[mId] or GATE_TOASTS[1]).open, T.Gold)
	elseif d.state == "sealed" then
		ctx.interrupt()
		setControls(false)
		Cutscene.playGateSeal(mId, setMissionHud, function()
			ctx.sound("slam")
			burst3D(gatePos, Color3.fromRGB(214, 52, 128), 3, 22, 0.7)
		end, (mId == 2 or mId == 4) and function()
			-- the boss roars for the camera: its pose is the client's own (EnemyAnimation reads these attributes), so
			-- only this player's view of it changes; the server's next action takes over again
			local enemies = workspace:FindFirstChild("Enemies")
			for _, model in enemies and enemies:GetChildren() or {} do
				if model:GetAttribute("Boss") then
					model:SetAttribute("Action", "Roar")
					model:SetAttribute("Windup", 1.6)
					model:SetAttribute("ActionStart", workspace:GetServerTimeNow())
					local root = model.PrimaryPart
					if root then -- the Overlord's spores violet, the Lich's soulfire green
						burst3D(root.Position + Vector3.new(0, 6, 0), mId == 4 and Color3.fromRGB(110, 255, 170) or Color3.fromRGB(220, 120, 255), 5, 30, 0.9)
					end
				end
			end
			ctx.sound("sub_drop")
			ctx.sound("shock_wave")
		end)
		setControls(true)
		ctx.toast((GATE_TOASTS[mId] or GATE_TOASTS[1]).sealed, T.Lilac)
	end
end

-- Handles the server's mission events. Returns whether the event was one of them.
function Mission.handle(kind, data)
	local handler = handlers[kind]
	if handler then
		task.spawn(handler, data)
	end
	return handler ~= nil
end

-- The game was joined: this place's loading screen stays up until the game's images and the player's progress
-- have loaded. In a mission's own place the cinematic follows.
function Mission.arrive()
	local mission = Config.missionHere()
	traveling = true
	Loading.cover(mission and "mission" or "lobby", mission and mission.id, true)
	-- on a mission's own server the character first appears on the lobby's spawn, until the server moves it to the
	-- trail head: the screen waits for that too
	local folder = mission and workspace:WaitForChild("Map"):FindFirstChild(mission.folder)
	local function atTrailHead()
		local at = folder and folder:GetAttribute("Arrival")
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		return typeof(at) ~= "CFrame" or (root ~= nil and (root.Position - at.Position).Magnitude < 300)
	end
	-- joining a lobby server has no least time (since 2026-12-15: the first seconds are the ones that count), a mission's
	-- server keeps Config.LoadingMinSeconds
	Loading.fill(if mission then nil else 0, function()
		return ctx.synced() and groundReady(nil) and atTrailHead()
	end)
	if mission then
		setControls(false)
		arrive(mission.id)
		setControls(true)
	else
		Loading.hide()
	end
	traveling = false
end

function Mission.init(context)
	ctx = context
	buildPanel()
	task.spawn(function()
		pcall(ContentProvider.PreloadAsync, ContentProvider, {
			HUDArt.keyEngraved,
			HUDArt.keyGolden,
			HUDArt.missionCompletePanel,
			HUDArt.missionCompleteButton,
		})
	end)
end

return Mission
