-- Illustrated gameplay HUD. The server supplies progression, equipment and mission state.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local HUDArt = require(Shared.HUDArt)
local Config = require(Shared.Config)
local Defs = require(Shared.SpellDefinitions)
local UI = require(script.Parent.UIKit)
local RuneArt = require(script.Parent.RuneArt)
local Goals = require(script.Parent.Goals)
local ShopArt = require(script.Parent.ShopArt)
local T = UI.Theme

local player = Players.LocalPlayer
local HUD = {}

local ctx, state
local refs = { slots = {} }
local scaled = {}
local touch = UserInputService.TouchEnabled
-- Since 2026-12-12 there is no banner at the top: what to do next is the goals panel's first row (Goals.luau), and the
-- way there is shown by arrows and pointers (Tutorial.luau). The banner's two lines of instructions went with it.
local forgeOpen = false
local shownCoins = nil -- the purse's number as drawn: it counts up to the real one when coins come in
local heldCoins = 0 -- bought coins still on their way (HUD.holdCoins): the purse counts them once they land
local toastStamp = 0
local slowTimer = 0
local arenaBar = nil -- the Battle Arena's player slots at the top (ArenaController), while they show
local touchPortrait = false -- set by the layout, read by placeAbilities
local phoneLayout = false -- set by the layout: UI.phone(), for the shield bar
local placeAbilities, placeGoals -- defined with the ability buttons' layout below
local lastHealth, lastMaxHealth, lastMana = -1, -1, -1
local notifyQueue, notifying, notifyEntry = {}, false, nil

-- the notification toast slides out from the left edge under the menu's buttons, in the menu's frame (since
-- 2026-12-14, when the buttons became MetaHUD's rows; beside the Spellbook button from 2026-12-11, and a big card in
-- the top middle before that, which covered Mission 1's guide), clear of the player in the middle of the screen
local function notifyAt(shown)
	return UDim2.fromOffset(if shown then 0 else -520, 0)
end
-- On a computer the toast is drawn at this scale of its design size (380 x 111), whatever the header's scale, since
-- 2026-12-14 (the owner: "make level up view more compact, maybe twice smaller (on pc)"); it followed the header's
-- scale before, up to 1.7 on a big screen. Phones keep the header's scale.
local NOTIFY_PC = 0.9
local CENTER = Vector2.new(0.5, 0.5)
local LEFT = Enum.TextXAlignment.Left

-- Transparent container that scales with the viewport so the HUD keeps its proportions on every screen.
local function container(props, parent)
	props.BackgroundTransparency = 1
	local frame = UI.new("Frame", props, parent)
	table.insert(scaled, UI.new("UIScale", {}, frame))
	return frame
end

-- A row of centred items laid out left to right (icon + text runs in the banner).
local function row(props, parent, padding)
	local frame = UI.new("Frame", props, parent)
	frame.BackgroundTransparency = 1
	UI.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, padding or 6), SortOrder = Enum.SortOrder.LayoutOrder,
	}, frame)
	return frame
end

local function autoText(props, parent, title)
	props.Size = UDim2.new(0, 0, 1, 0)
	props.AutomaticSize = Enum.AutomaticSize.X
	return title and UI.title(props, parent) or UI.label(props, parent)
end

---------------------------------------------------------------- player panel (top left)

local INK = Color3.fromRGB(66, 39, 20)
local CREAM = Color3.fromRGB(255, 232, 183)
local FULL = UDim2.fromScale(1, 1)

local function sprite(key, props, parent, interactive)
	props.BackgroundTransparency = 1
	local image = UI.new(interactive and "ImageButton" or "ImageLabel", props, parent)
	HUDArt.set(image, key)
	return image
end

local function caption(parent, name, text, x, y, width, height, size, color, font)
	local label = UI.label({
		Name = name, Text = text, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(width, height),
		TextColor3 = color, FontFace = font or T.Title, TextScaled = true, ZIndex = 5,
	}, parent, false)
	local cap = UI.new("UITextSizeConstraint", { MinTextSize = 5, MaxTextSize = size }, label)
	-- Roblox caps scaled text in physical pixels, even inside a scaled HUD.
	local function fit()
		cap.MaxTextSize = math.max(5, math.round(size * label.AbsoluteSize.Y / height))
	end
	label:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return label
end

-- Clip only the jewel channel. The frame and its end caps stay visible at zero.
local function gauge(parent, key, x, y, w, h)
	local empty = sprite(key .. "Empty", {
		Name = key, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
	}, parent)
	local inset = math.round(w * (key == "XP" and .05 or .08))
	local channel = UI.new("Frame", { Name = "Channel", BackgroundTransparency = 1,
		Position = UDim2.fromOffset(inset, 0), Size = UDim2.fromOffset(w-2*inset, h) }, empty)
	local clip = UI.new("Frame", { Name = "Fill", BackgroundTransparency = 1, ClipsDescendants = true,
		Size = UDim2.fromScale(0, 1) }, channel)
	sprite(key .. "Full", { Position = UDim2.fromOffset(-inset, 0), Size = UDim2.fromOffset(w, h) }, clip)
	return empty, clip
end

local function buildPlayer(gui)
	local panel = container({ Name = "Player", Size = UDim2.fromOffset(375, 158) }, gui)
	refs.player = panel
	-- Power, where the player's name plaque was until 2026-12-14 (the owner: the name goes, the Power view takes its
	-- place, small enough to sit over the HP and MP bars; it was a larger pill beside the panel, MetaHUD's). Its left end
	-- tucks under the portrait's ring; the rebirth count stands at its right end once reborn; a tap opens Wizard Stats.
	-- It starts under the portrait (62: the portrait's disc and the ring cover its rounded left end, so it reads as coming
	-- out of the ring) and ends short of the bars' ends.
	local power = UI.new("Frame", { Name = "Power", Position = UDim2.fromOffset(62, 9), Size = UDim2.fromOffset(214, 30), BackgroundColor3 = Color3.fromRGB(34, 20, 58),
		BackgroundTransparency = 0.1, ZIndex = 2 }, panel)
	UI.corner(power, UDim.new(0.5, 0))
	UI.stroke(power, T.Gold, 1.5, 0.15)
	UI.new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Image = ShopArt.power, Position = UDim2.fromOffset(50, -3), Size = UDim2.fromOffset(36, 36), ZIndex = 3 }, power)
	refs.power = UI.label({ Name = "Value", Position = UDim2.fromOffset(88, 0), Size = UDim2.fromOffset(70, 30), Text = "", FontFace = T.Heavy, TextSize = 20,
		TextColor3 = T.GoldLight, TextXAlignment = LEFT, ZIndex = 3 }, power, 1.8)
	refs.rebirths = UI.label({ Name = "Rebirths", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.fromOffset(70, 30), Text = "", FontFace = T.Heavy,
		TextSize = 13, TextColor3 = Color3.fromRGB(255, 170, 120), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3 }, power, 1.5)
	local openStats = UI.button({ Name = "Open", Size = FULL, ZIndex = 4 }, power)
	openStats.Activated:Connect(function()
		ctx.openStats()
	end)

	local function stat(key, icon, y, w)
		local bar, fill = gauge(panel, key, 86, y, w, 33)
		sprite(icon, { Name = key .. "Icon", Position = UDim2.fromOffset(43, 6), Size = UDim2.fromOffset(icon == "heart" and 20 or 13, 21), ZIndex = 4 }, bar)
		caption(bar, "Unit", key, 65, 3, 25, 26, 15, CREAM, T.Heavy)
		return fill, caption(bar, "Value", "", 93, 3, 87, 26, 15, Color3.new(1,1,1), T.Heavy)
	end
	refs.healthFill, refs.healthText = stat("HP", "heart", 42, 281)
	refs.manaFill, refs.manaText = stat("MP", "mana", 72, 254)
	local xp
	xp, refs.xpFill = gauge(panel, "XP", 141, 108, 160, 19)
	local tag = sprite("scroll", { Name = "XPTag", Position = UDim2.fromOffset(-31, -2), Size = UDim2.fromOffset(40, 23), ZIndex = 3 }, xp)
	caption(tag, "Unit", "XP", 4, 1, 32, 20, 13, INK)

	local portrait = UI.new("Frame", { Name = "Portrait", Position = UDim2.fromOffset(20, 20),
		Size = UDim2.fromOffset(85, 85), BackgroundColor3 = Color3.fromRGB(63, 43, 84), ZIndex = 3 }, panel)
	UI.corner(portrait, UDim.new(.5, 0))
	local face = UI.new("ImageLabel", { Name = "Avatar", Size = FULL, BackgroundTransparency = 1 }, portrait)
	UI.corner(face, UDim.new(.5, 0))
	task.spawn(function()
		local ok, url = pcall(Players.GetUserThumbnailAsync, Players, player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size420x420)
		if ok then face.Image = url end
	end)
	local ring = sprite("portrait", { Name = "Ring", Size = UDim2.fromOffset(128, 158), ZIndex = 4 }, panel)
	caption(ring, "LevelLabel", "LV.", 48, 101, 30, 12, 10, CREAM)
	refs.level = caption(ring, "Level", "", 44, 111, 39, 23, 21, CREAM)

	local chilled = row({ Name = "Chilled", Position = UDim2.fromOffset(132, 130), Size = UDim2.fromOffset(100, 19), Visible = false }, panel, 3)
	UI.image("rune_frost", { Size = UDim2.fromOffset(18, 18), LayoutOrder = 1 }, chilled)
	autoText({ Text = "Chilled", TextSize = 13, TextColor3 = Defs.Elements.Frost.color, LayoutOrder = 2 }, chilled)
	refs.chilled = chilled
	-- slowed by a spore cloud or roots (Mission 3, since 2026-12-13): in the same place, when not also chilled
	local spored = row({ Name = "Spored", Position = UDim2.fromOffset(132, 130), Size = UDim2.fromOffset(100, 19), Visible = false }, panel, 3)
	UI.image("rune_nature", { Size = UDim2.fromOffset(18, 18), LayoutOrder = 1 }, spored)
	autoText({ Text = "Spored", TextSize = 13, TextColor3 = Defs.Elements.Nature.color, LayoutOrder = 2 }, spored)
	refs.spored = spored
	-- stunned by another wizard's spell in the Battle Arena (since 2026-12-14): in the same place, before the others
	local stunned = row({ Name = "Stunned", Position = UDim2.fromOffset(132, 130), Size = UDim2.fromOffset(100, 19), Visible = false }, panel, 3)
	UI.image("rune_lightning", { Size = UDim2.fromOffset(18, 18), LayoutOrder = 1 }, stunned)
	autoText({ Text = "Stunned", TextSize = 13, TextColor3 = Defs.Elements.Lightning.color2, LayoutOrder = 2 }, stunned)
	refs.stunned = stunned
end

-- Rotating crisp minimap (wiki/concepts/hud-and-spellbook.md). Each separated map has its own native-resolution
-- baked chart; a CanvasGroup clips the rotated chart to the circular bezel while the player stays centred. It moves
-- every frame (HUD.update), and the chart is placed by its AnchorPoint, a fraction, so it slides by fractions of a
-- pixel instead of jumping a whole one (until 2026-12-11 it moved five times a second, rounded to whole pixels).
local MINIMAP_PX_PER_STUD = 1.6
local MINIMAPS = {
	lobby = { image = HUDArt.minimapLobby, x0 = -256, x1 = 240, z0 = -112, z1 = 224 }, -- the new lobby and the tower's first arena since 2026-12-15
	mission1b = { image = HUDArt.minimapMission1B, x0 = 2776, x1 = 3224, z0 = -3424, z1 = -2864 },
	mission2 = { image = HUDArt.minimapMission2, x0 = 5680, x1 = 6320, z0 = -3440, z1 = -2640 },
	mission3 = { image = HUDArt.minimapMission3, x0 = 8640, x1 = 9360, z0 = -3336, z1 = -2584 },
	mission4 = { image = HUDArt.minimapMission4, x0 = 11576, x1 = 12424, z0 = -3368, z1 = -2576 },
	arena = { image = HUDArt.minimapArena, x0 = -3256, x1 = -2744, z0 = -256, z1 = 256 },
}
local COMPASS_MARKS = {
	{ "N", 0 },
	{ "E", math.pi * 0.5 },
	{ "S", math.pi },
	{ "W", -math.pi * 0.5 },
}
local activeMinimapKey = nil

local function buildCompass(gui)
	local box = container({ Name = "Minimap", AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(192, 269) }, gui)
	refs.compass = box
	local dial = UI.new("CanvasGroup", { Name = "Dial", Position = UDim2.fromOffset(18, 52),
		Size = UDim2.fromOffset(155, 155), BorderSizePixel = 0, BackgroundColor3 = Color3.fromRGB(61, 79, 58) }, box)
	UI.corner(dial, UDim.new(.5, 0))
	local pivot = UI.new("Frame", { Name = "Pivot", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(0, 0), BackgroundTransparency = 1 }, dial)
	local chart = UI.new("ImageLabel", { Name = "Chart", BackgroundTransparency = 1, BorderSizePixel = 0,
		Image = HUDArt.minimapLobby }, pivot)
	refs.mapPivot = pivot
	refs.chart = chart
	local marker = UI.label({ Name = "PlayerArrow", Text = "▲", TextSize = 18, FontFace = T.Heavy, TextColor3 = Color3.fromRGB(255, 246, 202),
		AnchorPoint = CENTER, Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(22, 22), ZIndex = 4 }, dial, 2)
	refs.marker = marker
	local compass = sprite("compass", { Name = "Bezel", Size = UDim2.fromOffset(192, 223), ZIndex = 3 }, box)
	refs.area = caption(compass, "Area", "LOBBY", 30, 4, 132, 26, 17, INK)
	refs.cardinals = {}
	for _, mark in ipairs(COMPASS_MARKS) do
		local lbl = caption(compass, mark[1], mark[1], 88, 34, 16, 18, 12, INK)
		refs.cardinals[mark[1]] = { label = lbl, angle = mark[2] }
	end
	local wallet = sprite("wallet", { Name = "Wallet", Position = UDim2.fromOffset(17, 222), Size = UDim2.fromOffset(158, 46) }, box, true)
	refs.wallet = wallet
	refs.walletBump = UI.new("UIScale", { Name = "Bump" }, wallet) -- it pops as coins land (HUD.bumpWallet)
	refs.coins = caption(wallet, "Coins", "", 40, 10, 78, 24, 17, CREAM)
	wallet.Activated:Connect(function() -- its "+" (and the whole purse) opens the Coin Shop (CoinStore.luau)
		ctx.openCoinStore()
	end)
end

local function updateCompass(root)
	local key = if root.Position.X > 10500 then "mission4" elseif root.Position.X > 7500 then "mission3" elseif root.Position.X > 4500 then "mission2" elseif root.Position.X > 1500 then "mission1b"
		elseif root.Position.X < -1500 then "arena" else "lobby"
	local m = MINIMAPS[key]
	if activeMinimapKey ~= key then
		activeMinimapKey = key
		refs.chart.Image = m.image
		refs.chart.Size = UDim2.fromOffset(
			math.round((m.x1 - m.x0) * MINIMAP_PX_PER_STUD),
			math.round((m.z1 - m.z0) * MINIMAP_PX_PER_STUD)
		)
		refs.chart.Position = UDim2.fromOffset(0, 0) -- the pivot, the dial's centre; the anchor picks the chart's point
	end
	-- the chart point under the player, as a share of the chart, sits on the pivot
	refs.chart.AnchorPoint = Vector2.new((root.Position.X - m.x0) / (m.x1 - m.x0), (root.Position.Z - m.z0) / (m.z1 - m.z0))

	local cam = workspace.CurrentCamera
	local look = cam and cam.CFrame.LookVector or root.CFrame.LookVector
	if look.X * look.X + look.Z * look.Z < 1e-4 then
		look = root.CFrame.LookVector
	end
	local camYaw = math.atan2(look.X, -look.Z)
	refs.mapPivot.Rotation = -math.deg(camYaw)

	local charLook = root.CFrame.LookVector
	local charYaw = math.atan2(charLook.X, -charLook.Z)
	refs.marker.Rotation = math.deg(charYaw - camYaw)

	for _, entry in pairs(refs.cardinals) do
		local a = entry.angle - camYaw
		local cx = math.round(96 + math.sin(a) * 84)
		local cy = math.round(127 - math.cos(a) * 84)
		entry.label.Position = UDim2.fromOffset(cx - 8, cy - 9)
	end

	local mission = player:GetAttribute("Mission")
	local area = if mission then "MISSION " .. mission elseif player:GetAttribute("Arena") then "ARENA" else "LOBBY"
	if refs.area.Text ~= area then
		refs.area.Text = area
	end
end

-- Compact level and XP bar shown instead of the player panel while the Spell Forge is open.
local function buildCompact(gui)
	local compact = container({ Name = "Compact", Size = UDim2.fromOffset(280, 40), Visible = false }, gui)
	local _, fill = gauge(compact, "XP", 62, 9, 200, 22)
	refs.compactFill = fill
	local badge = sprite("scroll", { Name = "Level", Size = UDim2.fromOffset(80, 38), ZIndex = 3 }, compact)
	refs.compactLevel = caption(badge, "Value", "", 8, 4, 64, 30, 17, INK)
	refs.compact = compact
end

---------------------------------------------------------------- menu (left)

-- What hangs under the menu's buttons: the rune progress popover and the notification toast. The buttons themselves
-- (Spellbook, Runes, Quests and the seven of 2026-12-14) are MetaHUD's since 2026-12-14, which also says where this
-- frame goes (HUD.setMenuTop): under its two rows, or on phones under the player panel.
local function buildMenu(gui)
	local menu = container({ Name = "Menu", Size = UDim2.fromOffset(330, 120) }, gui)
	refs.menu = menu
	-- rune progress, opened from the Runes button; a click puts it away
	local runes = sprite("parchment", { Name = "RuneProgress", AutoButtonColor = false, Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(214, 92), Visible = false }, menu, true)
	refs.runeCount = caption(runes, "Count", "", 14, 7, 186, 21, 16, INK)
	local _, fill = gauge(runes, "XP", 12, 30, 190, 18)
	refs.runeFill = fill
	refs.runeNext = UI.label({ Position = UDim2.fromOffset(14, 50), Size = UDim2.fromOffset(190, 34), TextSize = 13, TextColor3 = INK, FontFace = T.Bold, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true }, runes, false)
	runes.Activated:Connect(function()
		runes.Visible = false
	end)
	refs.runes = runes
end

---------------------------------------------------------------- hotbar (bottom centre)

local function buildSlot(parent, index, x)
	local holder = UI.new("Frame", { Name = "Slot" .. index, BackgroundTransparency = 1, Position = UDim2.fromOffset(x, 39), Size = UDim2.fromOffset(75, 75) }, parent)
	local button = UI.button({ Name = "Frame", Size = FULL, ZIndex = 2 }, holder)
	local glow = sprite("selected", { Name = "Selected", Size = FULL }, button)
	local icon = UI.spellIcon(button, 58, function(root)
		return sprite("plus", { Name = "Empty", AnchorPoint = CENTER, Position = UDim2.fromScale(.5,.5), Size = UDim2.fromOffset(24,24) }, root)
	end)
	icon.frame.AnchorPoint = CENTER
	icon.frame.Position = UDim2.fromScale(0.5, 0.5)
	local cooldown = UI.new("Frame", { Name = "Cooldown", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 5, 1, -5), Size = UDim2.new(1, -10, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4, ZIndex = 6 }, button)
	UI.corner(cooldown, 12)
	local cooldownText = UI.label({ Size = UDim2.fromScale(1, 1), FontFace = T.Heavy, TextSize = 24, ZIndex = 7 }, button, 2)
	local badge = caption(holder, "Number", tostring(index), -3, -4, 19, 19, 15, CREAM)
	badge.BackgroundColor3 = Color3.fromRGB(66, 39, 23)
	badge.BackgroundTransparency = 0
	UI.corner(badge, UDim.new(.5, 0))
	badge.ZIndex = 9
	-- a press casts the slot's spell at once (quick cast, since 2026-12-16), held it keeps casting; the cast has its own
	-- sounds, not the menus' click (ButtonSounds)
	button:SetAttribute("Silent", true)
	button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			ctx.slotDown(index, input)
		end
	end)
	return { button = button, glow = glow, icon = icon, cooldown = cooldown, cooldownText = cooldownText }
end

local function buildHotbar(gui)
	local bottom = container({ Name = "Hotbar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(334, 134) }, gui)
	refs.hotbar = bottom
	refs.tray = sprite("wand", { Name = "Panel", Size = FULL, ZIndex = 0 }, bottom)
	for i = 1, 4 do -- a wand shows three slots, a staff four (HUD.refresh)
		refs.slots[i] = buildSlot(bottom, i, 22 + (i - 1) * 87)
	end

	-- swap to the other carried wand or staff: left of the tray, shown once two are carried
	local swap = sprite("menu", { Name = "Swap", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0, -8, 1, -6), Size = UDim2.fromOffset(74, 72), Visible = false, ZIndex = 2 }, bottom, true)
	UI.image("icon_wand", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.fromOffset(40, 40) }, swap)
	UI.label({ Position = UDim2.fromOffset(0, 45), Size = UDim2.new(1, 0, 0, 20), Text = "Swap", FontFace = T.Heavy, TextSize = 15 }, swap)
	if not touch then
		local key = UI.image("frame_badge", { Name = "Key", Position = UDim2.fromOffset(-9, -9), Size = UDim2.fromOffset(30, 30), ZIndex = 8 }, swap)
		UI.label({ Size = UDim2.fromScale(1, 1), Text = "R", FontFace = T.Heavy, TextSize = 17, ZIndex = 9 }, key)
	end
	swap:SetAttribute("Silent", true) -- the swap has its own sound, not the menus' click (ButtonSounds)
	swap.Activated:Connect(function()
		ctx.swap()
	end)
	refs.swap = swap
end

---------------------------------------------------------------- dash (bottom right) and touch buttons

local function roundButton(gui, name, size, position, anchor)
	local box = container({ Name = name, AnchorPoint = anchor, Position = position, Size = UDim2.fromOffset(size, size) }, gui)
	local button = sprite(name == "Cast" and "cast" or "dash", { Name = "Button", Size = FULL }, box, true)
	return box, button
end

-- The two ability buttons (since 2026-12-11), drawn as a pair by tools/vfx/ability_buttons.py: Teleport (violet, a
-- leaping arc) and Shield (blue, a shield). While the player's shield is up a bar at the top of the screen, as in the
-- owner's reference, drains over its five seconds. Their places are worked out in the layout from the HUD's scale, so
-- they sit side by side (desktop) or one above the other (touch) at any size.
-- generated with Nano Banana 3 in the HUD sheet's style on 2026-12-11 (tools/ui_art/gen_ui.py guide); before that drawn
-- in code by tools/vfx/ability_buttons.py
local TELEPORT_BUTTON = "rbxassetid://109880245344231"
local SHIELD_BUTTON = "rbxassetid://78993566939325"
local SHIELD_EMBLEM = "rbxassetid://107977870758216"
local BUTTON_GAP = 14 -- pixels between the two, at scale 1
local function abilityButton(gui, name, image, size, label, onActivate)
	local box = container({ Name = name, AnchorPoint = touch and CENTER or Vector2.new(1, 1), Size = UDim2.fromOffset(size, size) }, gui)
	local button = UI.new("ImageButton", { Name = "Button", Size = FULL, BackgroundTransparency = 1, Image = image }, box)
	button:SetAttribute("Silent", true) -- an ability, not a menu: no click (ButtonSounds)
	if label then
		UI.label({ Position = UDim2.fromOffset(0, size * 0.63), Size = UDim2.new(1, 0, 0, 24), Text = label, FontFace = T.Heavy, TextSize = 21 }, button, 2)
	end
	button.Activated:Connect(onActivate)
	return box, button
end

local function buildShieldBar(gui)
	local bar = UI.new("Frame", { Name = "ShieldBar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(380, 42), BackgroundColor3 = Color3.fromRGB(28, 96, 214), Visible = false, ZIndex = 20 }, gui)
	UI.corner(bar, UDim.new(0.5, 0))
	refs.shieldStroke = UI.stroke(bar, Color3.new(1, 1, 1), 3)
	local fill = UI.new("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(70, 160, 255), ZIndex = 21 }, bar)
	UI.corner(fill, UDim.new(0.5, 0))
	UI.gradient(fill, Color3.fromRGB(120, 196, 255), Color3.fromRGB(40, 120, 236))
	refs.shieldEmblem = UI.new("ImageLabel", { Name = "Emblem", BackgroundTransparency = 1, Image = SHIELD_EMBLEM, AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(28, 32), ZIndex = 22 }, bar)
	refs.shieldTitle = UI.label({ Name = "Title", Text = "SHIELD", FontFace = T.Heavy, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(46, 0), Size = UDim2.new(0.6, 0, 1, 0), ZIndex = 22 }, bar, true)
	refs.shieldTime = UI.label({ Name = "Time", Text = "", FontFace = T.Heavy, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Right,
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 0), Size = UDim2.new(0.3, 0, 1, 0), ZIndex = 22 }, bar, true)
	refs.shieldBar = bar
	refs.shieldFill = fill
end

local function buildDash(gui)
	if touch then
		-- Cast and Dash sit up-left of Roblox's jump button
		local castBox, cast = roundButton(gui, "Cast", 96, UDim2.new(1, -172, 1, -100), CENTER)
		cast:SetAttribute("Silent", true) -- casting has its own sounds (ButtonSounds)
		local castIcon = UI.spellIcon(cast, 60)
		castIcon.frame.AnchorPoint = CENTER
		castIcon.frame.Position = UDim2.fromScale(0.5, 0.5)
		refs.castIcon = castIcon
		refs.castBox = castBox
		cast.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then
				return
			end
			ctx.setHolding(true, true)
			-- follow this exact touch so a finger sliding off the button still releases the hold
			local connection
			connection = input:GetPropertyChangedSignal("UserInputState"):Connect(function()
				if input.UserInputState == Enum.UserInputState.End or input.UserInputState == Enum.UserInputState.Cancel then
					connection:Disconnect()
					ctx.setHolding(false)
				end
			end)
		end)
	end
	-- touch: 70 px, no labels, Shield above Teleport; desktop: 118 px, labelled, Shield left of Teleport
	local size = touch and 70 or 118
	refs.dashBox, refs.dashIcon = abilityButton(gui, "Dash", TELEPORT_BUTTON, size, not touch and "Teleport", function()
		ctx.dash()
	end)
	refs.shieldBox, refs.shieldIcon = abilityButton(gui, "Shield", SHIELD_BUTTON, size, not touch and "Shield", function()
		ctx.shield()
	end)
	buildShieldBar(gui)
end

---------------------------------------------------------------- boss bar and rune notification (top)

local function buildTop(gui)
	local top = container({ Name = "Top", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(420, 64) }, gui)
	refs.top = top
	local boss = UI.new("Frame", { Name = "Boss", BackgroundTransparency = 1, Size = UDim2.fromOffset(420, 60), Visible = false }, top)
	refs.bossTitle = UI.title({ Size = UDim2.new(1, 0, 0, 24), Text = "Crystal Guardian", TextSize = 20 }, boss)
	local _, bossFill = UI.bar({ Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 30) }, Color3.fromRGB(214, 120, 255), Color3.fromRGB(128, 48, 200), boss)
	refs.bossResists = UI.label({ Name = "Resists", Position = UDim2.fromOffset(0, 58), Size = UDim2.new(1, 0, 0, 18), FontFace = T.Heavy, TextSize = 14, TextColor3 = T.Lilac }, boss, 1.5)
	refs.boss = boss
	refs.bossFill = bossFill
end

local function buildNotify()
	-- a compact toast on the HUD's parchment nameplate (the player name's plaque), in ink like the objective banner:
	-- icon, header, name and one line, the whole toast a button when it leads somewhere
	local box = sprite("nameplate", { Name = "Notify", AutoButtonColor = false, Position = notifyAt(false), Size = UDim2.fromOffset(380, 111), ZIndex = 8 }, refs.menu, true)
	refs.notifyScale = UI.new("UIScale", {}, box) -- smaller than the menu's frame on a computer (the layout sets it: NOTIFY_PC)
	local tile = UI.image("frame_octagon", { Position = UDim2.fromOffset(34, 27), Size = UDim2.fromOffset(57, 57), ZIndex = 9 }, box)
	refs.notifyIcon = UI.image("rune_fire", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.68, 0.68), ZIndex = 10 }, tile)
	local plum, ink, muted = Color3.fromRGB(120, 58, 112), INK, Color3.fromRGB(104, 72, 46)
	refs.notifyHeader = UI.label({ Position = UDim2.fromOffset(100, 27), Size = UDim2.fromOffset(120, 15), Text = "NEW RUNE LEARNED", FontFace = T.Heavy, TextSize = 12, TextColor3 = plum, TextXAlignment = LEFT, ZIndex = 9 }, box, false)
	refs.notifyName = UI.label({ Position = UDim2.fromOffset(100, 41), Size = UDim2.fromOffset(244, 26), Text = "", FontFace = T.Title, TextSize = 22, TextColor3 = ink, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 9 }, box, false)
	refs.notifyBlurb = UI.label({ Position = UDim2.fromOffset(100, 67), Size = UDim2.fromOffset(234, 16), Text = "", FontFace = T.Bold, TextSize = 13, TextColor3 = muted, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 9 }, box, false)
	-- where it leads: "OPEN ›" for a rune (the Spellbook), "AT THE MARKET" for a level-up's new shelves
	refs.notifyOpen = UI.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -58, 0, 27), Size = UDim2.fromOffset(150, 15), Text = "", TextTruncate = Enum.TextTruncate.None,
		FontFace = T.Heavy, TextSize = 12, TextColor3 = Color3.fromRGB(142, 80, 22), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 9 }, box, false)
	refs.notifyOpenText = refs.notifyOpen
	box.Activated:Connect(function()
		local rune = notifyEntry and notifyEntry.rune
		HUD.hideNotify()
		if rune then
			ctx.openSpellbook(rune)
		end
	end)
	refs.notify = box
end

---------------------------------------------------------------- lifecycle

function HUD.init(context)
	ctx = context
	state = context.state

	local gui = UI.new("ScreenGui", { Name = "SpellsmithHUD", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	refs.gui = gui
	refs.vignette = UI.new("Frame", { Name = "Vignette", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 40, 50), BackgroundTransparency = 1 }, gui)
	buildPlayer(gui)
	buildCompass(gui)
	buildCompact(gui)
	buildMenu(gui)
	refs.goals = Goals.build(gui, context) -- under the minimap: what the player works towards
	buildHotbar(gui)
	buildDash(gui)
	buildTop(gui)
	buildNotify()

	-- Toasts get their own layer above the Spell Forge and the shops (MarketView, 35 and 36), so messages raised inside
	-- them are seen too: a purchase refused for distance says so over the shop.
	local toastLayer = UI.new("ScreenGui", { Name = "SpellsmithToast", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 40 }, player.PlayerGui)
	refs.toastBox = container({ Name = "Toast", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(520, 26) }, toastLayer)
	refs.toast = UI.label({ Name = "Text", Size = UDim2.fromScale(1, 1), FontFace = T.Heavy, TextSize = 20 }, refs.toastBox, 2)

	local camera = workspace.CurrentCamera
	local function rescale()
		-- touch screens get a higher floor so the spell slots stay comfortably tappable
		local size = camera.ViewportSize
		local scale = math.clamp(size.Y / 720, touch and 0.62 or 0.6, 1.7)
		for _, uiScale in ipairs(scaled) do
			uiScale.Scale = scale
		end
		local inset = GuiService:GetGuiInset().Y -- Roblox's top bar
		local mobile = UI.phone()
		phoneLayout = mobile
		refs.player.Position = UDim2.fromOffset(10, inset + 6)
		refs.compact.Position = UDim2.fromOffset(10, inset + 6)
		-- on phones the minimap's top lines up with Roblox's buttons in the top bar, which are 44 px tall and end 2 px above
		-- its bottom edge (measured 2026-12-12 on an emulated iPhone 16 Pro: bar 58, buttons 12 to 56); the purse comes with
		-- it. Elsewhere it sits under the bar.
		refs.compass.Position = UDim2.new(1, -8, 0, if mobile then math.max(4, inset - 46) else inset + 2)
		local portrait = size.X < size.Y
		local headerScale = math.min(scale, size.X / (portrait and 640 or 1180))
		refs.player.UIScale.Scale = headerScale
		refs.compass.UIScale.Scale = headerScale
		refs.menu.UIScale.Scale = headerScale
		-- the toast, on a computer, at NOTIFY_PC of its design size as drawn (about half of the header's scale on a big
		-- screen), and never larger than the header's scale; on a phone at the header's scale
		refs.notifyScale.Scale = if mobile then 1 else math.min(1, NOTIFY_PC / headerScale)
		-- the menu's frame (the Runes popover, the notification) goes where MetaHUD's layout says (HUD.setMenuTop)
		refs.hotbar.UIScale.Scale = math.min(scale, size.X / 570)
		refs.hotbar.Position = UDim2.new(.5, 0, 1, portrait and -64 or -10)
		local step = (refs.dashBox.Size.X.Offset + BUTTON_GAP) * scale -- one button and the gap, as drawn now
		touchPortrait = portrait
		if touch and portrait then
			local trayTop = 64 + 134*refs.hotbar.UIScale.Scale
			refs.castBox.Position = UDim2.new(1, -56, 1, -trayTop-56)
			local lift = -trayTop - 150 - BUTTON_GAP * 0.6 * scale -- a small gap above Cast
			refs.dashBox.Position = UDim2.new(1, -54, 1, lift)
			refs.shieldBox.Position = UDim2.new(1, -54 - step, 1, lift) -- left of the teleport
		elseif touch then
			refs.castBox.Position = UDim2.new(1, -172, 1, -100)
			-- the teleport and shield go round Roblox's jump button, every frame (placeAbilities), once it exists
		else
			refs.dashBox.Position = UDim2.new(1, -14, 1, -14)
			refs.shieldBox.Position = UDim2.new(1, -14 - step, 1, -14)
		end
		refs.top.Position = UDim2.new(0.5, 0, 0, inset + 4)
		-- above the hotbar in play; at the bottom edge, under the window, while the forge is open
		refs.toastBox.Position = UDim2.new(0.5, 0, 1, forgeOpen and -14 or -(10 + 140 * scale))
		placeGoals()
		if HUD.onLayout then
			task.defer(HUD.onLayout) -- the menu's buttons follow the player panel (MetaHUD.luau), once the layout has settled
		end
	end
	refs.rescale = rescale
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	rescale()
	HUD.refresh()
end

-- Redraws everything that only changes when the server sends new state or the slot changes.
function HUD.refresh()
	local levelText = "Lv. " .. state.level
	refs.level.Text = tostring(state.level)
	refs.power.Text = if state.stats then UI.number(state.stats.power) else ""
	refs.rebirths.Text = if (state.rebirths or 0) > 0 then "Rebirth " .. state.rebirths else ""
	refs.compactLevel.Text = levelText
	local xp = math.clamp(state.xp / state.xpNeed, 0, 1)
	refs.xpFill.Size = UDim2.fromScale(xp, 1)
	refs.compactFill.Size = UDim2.fromScale(xp, 1)

	-- the runes owned, and the next one the Spells Market puts on its shelves: the lowest level above the player's
	local total, have, nextRune = 0, 0, nil
	for _, category in ipairs(Defs.Categories) do
		for _, def in ipairs(Defs.sorted(category.defs)) do
			total += 1
			if state.unlocked[def.id] then
				have += 1
			elseif def.level > state.level and (not nextRune or def.level < nextRune.level) then
				nextRune = def
			end
		end
	end
	refs.runeCount.Text = string.format("Runes  %d / %d", have, total)
	refs.runeFill.Size = UDim2.fromScale(have / total, 1)
	refs.runeNext.Text = if nextRune then string.format("Next in the Spells Market: %s at level %d", nextRune.name, nextRune.level)
		elseif have < total then "The rest are in the Spells Market now"
		else "Every rune learned"

	local purse = state.coins - heldCoins
	if shownCoins == nil or purse < shownCoins then
		shownCoins = purse -- spending shows at once; earning counts up (HUD.update)
		refs.coins.Text = UI.number(purse)
	end

	-- the hotbar is the item in hand: three slots on a wand, four on a staff, none before the first wand
	local count = #state.spells
	local width = count == 4 and 382 or 293
	refs.hotbar.Visible = state.item ~= nil and not forgeOpen
	refs.hotbar.Size = UDim2.fromOffset(width, 134)
	HUDArt.set(refs.tray, count == 4 and "staff" or "wand")
	refs.swap.Visible = #state.carried >= 2
	for i, slot in ipairs(refs.slots) do
		slot.button.Parent.Visible = i <= math.max(count, 3)
		slot.icon.set(state.built[i])
		local selected = i == state.slot and state.built[i] ~= nil
		slot.glow.Visible = selected
	end

	if refs.castIcon then
		refs.castIcon.set(state.built[state.slot])
	end
	Goals.refresh()
end

local function slowUpdate(char)
	refs.stunned.Visible = player:GetAttribute("Stunned") == true
	refs.chilled.Visible = player:GetAttribute("Chilled") == true and not refs.stunned.Visible
	refs.spored.Visible = player:GetAttribute("Spored") == true and not refs.chilled.Visible and not refs.stunned.Visible

	-- boss bar only while the player is near a boss (EnemyService marks one with Boss): the nearest within 90 studs,
	-- since Mission 4 (2026-12-17) has three at once
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local boss, nearest = nil, 90
	for _, model in ctx.enemies:GetChildren() do
		local part = model.PrimaryPart
		if root and part and (model:GetAttribute("Boss") or model.Name == "Crystal Guardian") then
			local d = (part.Position - root.Position).Magnitude
			if d < nearest then
				boss, nearest = model, d
			end
		end
	end
	local show = false
	if boss then
		show = true
		refs.bossTitle.Text = boss.Name
		local maxHp = boss:GetAttribute("MaxHP") or 1
		refs.bossFill.Size = UDim2.fromScale(math.clamp((boss:GetAttribute("HP") or 0) / maxHp, 0, 1), 1)
		refs.bossResists.Text = boss:GetAttribute("Resists") or ""
	end
	refs.boss.Visible = show and not forgeOpen

	-- the goals panel: in a mission its own panel has the place, in the Battle Arena the players' slots have the top
	refs.goals.Visible = not forgeOpen and player:GetAttribute("Mission") == nil and not player:GetAttribute("Arena")
		and player:GetAttribute("TowerStage") == nil -- in a tower stage the stage bar and the gate ahead are the goal
		and not player:GetAttribute("TowerBar") -- the tower's bars have its place (TowerController: in the funnel, Continue)
	Goals.tick()
end

-- Per-frame: only the bars and cooldown overlays, which need to be smooth.
function HUD.update(dt)
	local now = os.clock()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and (hum.Health ~= lastHealth or hum.MaxHealth ~= lastMaxHealth) then
		lastHealth, lastMaxHealth = hum.Health, hum.MaxHealth
		refs.healthFill.Size = UDim2.fromScale(math.clamp(hum.Health / hum.MaxHealth, 0, 1), 1)
		refs.healthText.Text = math.ceil(hum.Health) .. " / " .. math.floor(hum.MaxHealth)
	end

	local mana, maxMana = ctx.mana(), ctx.maxMana()
	refs.manaFill.Size = UDim2.fromScale(mana / maxMana, 1)
	local whole = math.floor(mana) + maxMana * 1000 -- redraws when either number changes
	if whole ~= lastMana then
		lastMana = whole
		refs.manaText.Text = math.floor(mana) .. " / " .. maxMana
	end

	for i, slot in ipairs(refs.slots) do
		local left = (state.cooldownEnd[i] or 0) - now
		if left > 0 then
			slot.cooldown.Size = UDim2.new(1, -10, math.clamp(left / state.cooldownLen[i], 0, 1), -10 * math.clamp(left / state.cooldownLen[i], 0, 1))
			slot.cooldownText.Text = left >= 1 and string.format("%d", math.ceil(left)) or string.format("%.1f", left)
		elseif slot.cooldownText.Text ~= "" then
			slot.cooldown.Size = UDim2.new(1, -10, 0, 0)
			slot.cooldownText.Text = ""
		end
	end

	-- the purse counts up to what it holds, quick when far behind
	local purse = state.coins - heldCoins
	if shownCoins and shownCoins < purse then
		shownCoins = math.min(purse, shownCoins + math.max(1, (purse - shownCoins) * math.min(1, dt * 6)))
		refs.coins.Text = UI.number(math.floor(shownCoins))
	end

	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root and refs.compass.Visible then
		updateCompass(root) -- every frame, so the minimap glides
	end
	placeAbilities()
	placeGoals()

	slowTimer += dt
	if slowTimer >= 0.2 then
		slowTimer = 0
		slowUpdate(char)
	end
end

-- Short message above the hotbar (below the window while the Spell Forge is open).
function HUD.toast(text, color)
	toastStamp += 1
	local stamp = toastStamp
	refs.toast.Text = text
	refs.toast.TextColor3 = color or T.Text
	task.delay(2.2, function()
		if toastStamp == stamp then
			refs.toast.Text = ""
		end
	end)
end

-- While the Spell Forge is open the HUD steps back to a compact level bar.
function HUD.setForgeMode(open)
	forgeOpen = open
	for _, key in ipairs({ "player", "compass", "menu", "dashBox", "shieldBox", "castBox", "top", "goals" }) do
		if refs[key] then
			refs[key].Visible = not open
		end
	end
	refs.hotbar.Visible = not open and state.item ~= nil
	refs.compact.Visible = open
	if HUD.onForge then
		HUD.onForge(open) -- the menu's buttons step out too (MetaHUD.luau)
	end
	refs.rescale()
end

-- A mission's cinematic takes the whole screen: the HUD and its toasts step out, and come back after it.
function HUD.setVisible(visible)
	refs.gui.Enabled = visible
	refs.toastBox.Parent.Enabled = visible
	if HUD.onVisible then
		HUD.onVisible(visible) -- the meta buttons too (MetaHUD.luau)
	end
end

-- Where the player panel and the minimap are on the screen, in pixels, for the menu's buttons (MetaHUD.luau): the
-- panel's left, top, right and bottom, the header's scale, whether this is a phone, and the minimap's left edge.
function HUD.menuBox()
	if not refs.menu then
		return nil
	end
	local hs = refs.player.UIScale.Scale
	local x, y = refs.player.Position.X.Offset, refs.player.Position.Y.Offset
	return {
		x = x,
		y = y,
		right = x + 375 * hs,
		bottom = y + 158 * hs,
		scale = hs,
		phone = phoneLayout,
		compassLeft = workspace.CurrentCamera.ViewportSize.X - 8 - 192 * refs.compass.UIScale.Scale,
	}
end

-- MetaHUD's layout says where the menu's frame goes: the left edge and the top, in pixels, under its buttons.
function HUD.setMenuTop(x, y)
	refs.menu.Position = UDim2.fromOffset(math.round(x), math.round(y))
end

-- The Runes button: the rune progress popover, shown or put away (a notification takes its place).
function HUD.toggleRunes()
	refs.runes.Visible = not refs.runes.Visible and notifyEntry == nil
	if refs.runes.Visible and phoneLayout then -- on a phone its button is in the Menu, out of sight: it leaves by itself
		local stamp = os.clock()
		refs.runesStamp = stamp
		task.delay(6, function()
			if refs.runesStamp == stamp then
				refs.runes.Visible = false
			end
		end)
	end
end

-- The Quests button: folds the goals panel to its first row and back (Goals.luau).
function HUD.toggleGoals()
	Goals.toggle()
	refs.rescale()
end

function HUD.hurt()
	refs.vignette.BackgroundTransparency = 0.84
	TweenService:Create(refs.vignette, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
end

-- Touch, landscape: Teleport straight above Roblox's jump button, Shield above it to the left, between it and Cast,
-- clear of the minimap and wallet above (measured 2026-12-11 on an emulated iPhone XR, 801 x 413). Placed from the jump
-- button's own rectangle, which Roblox makes and may move, so it is redone every frame; until the button exists they
-- keep their last place.
local jumpButton = nil
placeAbilities = function()
	if not touch or touchPortrait or not refs.dashBox then
		return
	end
	if not jumpButton or not jumpButton.Parent then
		jumpButton = player.PlayerGui:FindFirstChild("JumpButton", true)
		if not jumpButton then
			return
		end
	end
	local inset = GuiService:GetGuiInset().Y -- the HUD ignores the top bar's inset; the touch controls do not
	local w = refs.dashBox.AbsoluteSize.X
	local gap = BUTTON_GAP * 0.6 * (w / 70)
	local jx = jumpButton.AbsolutePosition.X + jumpButton.AbsoluteSize.X / 2
	local jtop = jumpButton.AbsolutePosition.Y + inset
	local ty = jtop - gap - w / 2
	refs.dashBox.Position = UDim2.fromOffset(jx, ty)
	refs.shieldBox.Position = UDim2.fromOffset(jx - w - gap, ty - w / 2)
end

-- The goals panel (Goals.luau) under the purse, at the header's scale, in its full style where that fits above the
-- buttons at the bottom right (the ability buttons, Cast, the hotbar: whichever stand under its column); else in its
-- compact style, one line a row, shrunk to fit down to GOALS_MIN of its size; on a screen too short even for that, compact
-- beside the minimap, level with its top. Every frame, after the ability buttons, which follow Roblox's jump button.
-- Since 2026-12-12: until then it was the full panel at the header's scale everywhere, and on a phone it ran under the
-- Shield and Teleport buttons. On a computer the panel's scale stops at GOALS_PC (since 2026-12-14; the owner: "should be
-- smaller and more compact"), where the header's goes up to 1.7 on a big screen.
local GOALS_MIN = 0.5
local GOALS_PC = 1.1
local GOALS_GAP = 2 -- pixels left between the panel and the button under it
placeGoals = function()
	local goals = refs.goals
	if not goals.Visible then
		return
	end
	local inset = GuiService:GetGuiInset().Y -- the HUD ignores the top bar's inset; AbsolutePosition does not
	local area = refs.gui.AbsoluteSize
	local top = refs.compass.Position.Y.Offset + 272 * refs.compass.UIScale.Scale -- under the purse
	local hs = if phoneLayout then refs.compass.UIScale.Scale else math.min(refs.compass.UIScale.Scale, GOALS_PC)
	local function room(width) -- from `top` down to the first button under a column `width` wide at the right edge
		local limit = area.Y
		for _, key in { "shieldBox", "dashBox", "castBox", "hotbar" } do
			local box = refs[key]
			if box and box.Visible and box.AbsolutePosition.X + box.AbsoluteSize.X > area.X - 10 - width then
				limit = math.min(limit, box.AbsolutePosition.Y + inset)
			end
		end
		return limit - GOALS_GAP - top
	end
	local full, small = Goals.sizes()
	local compact, scale, beside = false, hs, false
	if full.Y * hs > room(full.X * hs) then
		compact = true
		scale = math.min(hs, room(small.X * hs) / small.Y)
		if scale < GOALS_MIN then
			scale, beside = hs, true
		end
	end
	Goals.setCompact(compact)
	if goals.UIScale.Scale ~= scale then
		goals.UIScale.Scale = scale
	end
	goals.Position = if beside then UDim2.new(1, -16 - 192 * refs.compass.UIScale.Scale, 0, refs.compass.Position.Y.Offset)
		else UDim2.new(1, -10, 0, top)
end

-- Whether the menu's buttons stand in rows, for the tutorial's pointer at the Spellbook: always, since 2026-12-14
-- (two rows of five, or the phone's short row), so the pointer comes at it from below.
function HUD.menuRow()
	return true
end

-- The HUD's element for a control, for the tutorial's pointers (Tutorial.luau): "cast" (the slot lit, whose key or
-- button casts it since 2026-12-16; the hotbar, or the Cast button on touch, before), "teleport", "shield". The
-- Spellbook button is MetaHUD's (MetaHUD.target).
function HUD.target(name)
	if name == "cast" then
		local slot = refs.slots[state.slot or 1]
		return slot and slot.button or refs.hotbar
	elseif name == "teleport" then
		return refs.dashBox
	elseif name == "shield" then
		return refs.shieldBox
	elseif name == "swap" then
		return refs.swap
	elseif name == "slot4" then -- a staff's fourth slot (the first time one is held)
		return refs.slots[4] and refs.slots[4].button
	end
	return nil
end

-- The purse (for coins flying into it, Rewards.luau), and its pop as each one lands.
function HUD.wallet()
	return refs.wallet
end
-- Coins bought in the Coin Shop are shown in the reveal first: the purse leaves `amount` uncounted until they fly in
-- (a negative amount lets them in).
function HUD.holdCoins(amount)
	heldCoins = math.max(0, heldCoins + amount)
end
function HUD.bumpWallet()
	refs.walletBump.Scale = 1.16
	TweenService:Create(refs.walletBump, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- The Battle Arena's player slots at the top of the screen (ArenaController), or nil: the shield bar sits below them.
function HUD.setArenaBar(frame)
	arenaBar = frame
end

function HUD.shieldUsed(cooldown)
	local icon = refs.shieldIcon
	if icon then
		icon.ImageTransparency = 0.65
		TweenService:Create(icon, TweenInfo.new(cooldown, Enum.EasingStyle.Linear), { ImageTransparency = 0 }):Play()
	end
end

-- Every frame: the shield bar shows the seconds left on the player's shield (from ShieldEffects.left), below the
-- Battle Arena's slots when they are up. On phones (since 2026-12-12) it is a slim line, 240 x 20 with the emblem and no
-- words or seconds, level with the top of Roblox's buttons (as the minimap is) and narrowed to stay clear of them;
-- elsewhere 380 x 42 under the top bar, "SHIELD" and the seconds on it.
local SHIELD_SLIM = Vector2.new(240, 20)
function HUD.shieldLeft(left, duration)
	local bar = refs.shieldBar
	if not bar then
		return
	end
	bar.Visible = left > 0 and not forgeOpen
	if not bar.Visible then
		return
	end
	refs.shieldFill.Size = UDim2.fromScale(math.clamp(left / duration, 0.08, 1), 1)
	local inset = GuiService:GetGuiInset().Y
	local y, width = 8 + inset, 380
	if phoneLayout then
		y = math.max(4, inset - 46) -- Roblox's buttons start here (HUD.init's rescale)
		local free = GuiService.TopbarInset.Min.X + 8 -- the right end of Roblox's buttons, and a gap
		width = math.max(120, math.min(SHIELD_SLIM.X, 2 * (refs.gui.AbsoluteSize.X / 2 - free)))
	end
	bar.Size = if phoneLayout then UDim2.fromOffset(width, SHIELD_SLIM.Y) else UDim2.fromOffset(380, 42)
	refs.shieldTitle.Visible, refs.shieldTime.Visible = not phoneLayout, not phoneLayout
	refs.shieldStroke.Thickness = if phoneLayout then 2 else 3
	refs.shieldEmblem.Size = if phoneLayout then UDim2.fromOffset(13, 15) else UDim2.fromOffset(28, 32)
	refs.shieldEmblem.Position = if phoneLayout then UDim2.new(0, 7, 0.5, 0) else UDim2.new(0, 12, 0.5, 0)
	if not phoneLayout then
		refs.shieldTime.Text = string.format("%.1f", left)
	end
	if arenaBar and arenaBar.AbsoluteSize.Y > 0 then -- below the arena's slots and their names
		y = math.max(y, arenaBar.AbsolutePosition.Y + arenaBar.AbsoluteSize.Y + 34 + inset)
	end
	bar.Position = UDim2.new(0.5, 0, 0, y)
end

function HUD.dashUsed(cooldown)
	local icon = refs.dashIcon
	if icon then
		icon.ImageTransparency = 0.65
		TweenService:Create(icon, TweenInfo.new(cooldown, Enum.EasingStyle.Linear), { ImageTransparency = 0 }):Play()
	end
end

-- What reaching `level` from `from` put on the Spells Market's shelves and is not owned yet: names, runes first.
local function marketNews(from, level)
	local names = {}
	for _, kind in { "Element", "Behavior", "Modifier", "Spell" } do
		for _, def in Defs.byKind(kind) do
			local owned = if kind == "Spell" then table.find(state.readySpells, def.id) ~= nil else state.unlocked[def.id]
			if def.level > from and def.level <= level and not owned then
				table.insert(names, def.name)
			end
		end
	end
	return names
end

-- One panel, one queue: a rune learned ({ rune = id }) or a level gained ({ level = n, from = n, carry = slots or nil }).
local function showNextNotify()
	local entry = table.remove(notifyQueue, 1)
	if not entry then
		notifying = false
		notifyEntry = nil
		return
	end
	notifying = true
	notifyEntry = entry
	local news = {}
	if entry.header then -- news from a contextual introduction (Tutorial.luau): an upgrade ready, a new area
		UI.setImage(refs.notifyIcon, entry.icon or "orn_crest")
		refs.notifyHeader.Text = entry.header
		refs.notifyName.Text = entry.name
		refs.notifyBlurb.Text = entry.blurb or ""
	elseif entry.rune then
		local def = Defs.find(entry.rune)
		RuneArt.apply(refs.notifyIcon, def)
		refs.notifyHeader.Text = "NEW RUNE LEARNED"
		refs.notifyName.Text = def.name .. " Rune"
		refs.notifyBlurb.Text = def.category .. ". " .. (def.blurb ~= "" and def.blurb or (def.unlockBlurb or ""))
	else
		news = marketNews(entry.from or entry.level - 1, entry.level)
		UI.setImage(refs.notifyIcon, "orn_crest")
		refs.notifyHeader.Text = "LEVEL UP"
		refs.notifyName.Text = "Level " .. entry.level
		local carry = entry.carry and string.format("You can now carry %d wands or staffs.", entry.carry)
		refs.notifyBlurb.Text = if #news > 0 then "New in the Spells Market: " .. table.concat(news, ", ")
			elseif carry then carry
			else "Your magic grows stronger."
	end
	refs.notifyOpen.Visible = entry.rune ~= nil or #news > 0
	refs.notifyOpenText.Text = if entry.rune then "OPEN ›" else "AT THE MARKET"
	refs.runes.Visible = false -- the toast has the popover's place
	TweenService:Create(refs.notify, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = notifyAt(true) }):Play()
	task.delay(entry.rune and 8 or ((entry.header or entry.carry or #news > 0) and 6 or 3.5), function()
		if notifyEntry == entry then
			HUD.hideNotify()
		end
	end)
end

function HUD.hideNotify()
	notifyEntry = nil
	TweenService:Create(refs.notify, TweenInfo.new(0.25), { Position = notifyAt(false) }):Play()
	task.delay(0.3, showNextNotify)
end

local function notify(entry)
	if entry.rune then -- runes bought in a row: only the newest waits its turn
		for i = #notifyQueue, 1, -1 do
			if notifyQueue[i].rune then
				table.remove(notifyQueue, i)
			end
		end
	end
	table.insert(notifyQueue, entry)
	if not notifying then
		showNextNotify()
	end
end

function HUD.notifyUnlock(runeId)
	notify({ rune = runeId })
end

function HUD.notifyLevel(level, carry, from)
	notify({ level = level, carry = carry, from = from })
end

-- A level gained flashes both XP bars (the player panel's and the forge's compact one) gold and pops them (since
-- 2026-12-15, in place of a burst in the middle of the screen, which could land in a fight: the owner, "not in middle
-- of screen"). The toast and the sound stay.
function HUD.flashXp()
	for _, fill in { refs.xpFill, refs.compactFill } do
		local bar = fill and fill.Parent and fill.Parent.Parent -- the gauge's empty sprite
		if bar then
			local glow = UI.new("Frame", { Name = "Flash", BackgroundColor3 = Color3.fromRGB(255, 226, 120), BackgroundTransparency = 0.15,
				Size = UDim2.fromScale(1, 1), ZIndex = 8 }, bar)
			UI.corner(glow, UDim.new(0.5, 0))
			local pop = bar:FindFirstChild("Pop") or UI.new("UIScale", { Name = "Pop" }, bar)
			pop.Scale = 1.18
			game:GetService("TweenService"):Create(pop, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			local fade = game:GetService("TweenService"):Create(glow, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 })
			fade:Play()
			fade.Completed:Connect(function()
				glow:Destroy()
			end)
		end
	end
end

-- { header, name, blurb, icon }: news from the tutorial's contextual introductions.
function HUD.notifyNews(entry)
	notify(entry)
end

-- What the goals panel's first row says (for the checks in studio/check_casts.luau).
HUD.goalNow = Goals.nowText

return HUD
