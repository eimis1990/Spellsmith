-- Gameplay HUD, laid out after the owner's concept (raw/2026-12-07-gui-concept-hud.webp):
-- portrait, name, HP and MP (top left); Spellbook, Runes and Quests (left); the "Cast your spell!" banner (top);
-- the hotbar (bottom centre); Dash (bottom right; on touch, Cast and Dash beside the jump button);
-- boss bar and rune notifications (top, when needed). While the Spell Forge is open only a compact level bar stays.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Config = require(Shared.Config)
local Defs = require(Shared.SpellDefinitions)
local UI = require(script.Parent.UIKit)
local T = UI.Theme

local player = Players.LocalPlayer
local HUD = {}

local ctx, state
local refs = { slots = {} }
local scaled = {}
local touch = UserInputService.TouchEnabled
local bannerShown = true -- until the first cast
local bannerAway = false -- out of sight while spells are off where the player stands
local bannerY = 10
local function bannerPosition()
	return UDim2.new(0.5, 0, 0, (bannerShown and not bannerAway) and bannerY or -200)
end
local forgeOpen = false
local toastStamp = 0
local slowTimer = 0
local lastHealth, lastMana = -1, -1
local notifyQueue, notifying, notifyRune = {}, false, nil

local NOTIFY_SHOWN = UDim2.new(0.5, 0, 0, 84)
local NOTIFY_HIDDEN = UDim2.new(0.5, 0, 0, -240)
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

local function buildPlayer(gui)
	local panel = container({ Name = "Player", Size = UDim2.fromOffset(340, 136) }, gui)
	refs.player = panel

	local back = UI.new("Frame", { Name = "Back", Position = UDim2.fromOffset(56, 34), Size = UDim2.fromOffset(284, 86), BackgroundColor3 = T.Panel, BackgroundTransparency = 0.3, ZIndex = 1 }, panel)
	UI.corner(back, 16)
	UI.new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.85, 0.1), NumberSequenceKeypoint.new(1, 0.6) }) }, back)

	local portrait = UI.new("Frame", { Name = "Portrait", Size = UDim2.fromOffset(112, 112), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 2 }, panel)
	UI.corner(portrait, UDim.new(0.5, 0))
	UI.gradient(portrait, Color3.fromRGB(132, 168, 240), Color3.fromRGB(86, 58, 140))
	local face = UI.new("ImageLabel", { Name = "Avatar", BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.92, 0.92), ZIndex = 3 }, portrait)
	UI.corner(face, UDim.new(0.5, 0))
	task.spawn(function()
		local ok, url = pcall(function()
			return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size420x420)
		end)
		if ok then
			face.Image = url
		end
	end)
	UI.image("frame_portrait_ring", { Name = "Ring", Size = UDim2.fromOffset(112, 112), ZIndex = 4 }, panel)

	local badge = UI.image("frame_level", { Name = "Level", Position = UDim2.fromOffset(20, 92), Size = UDim2.fromOffset(72, 34), ZIndex = 5 }, panel, 12)
	refs.level = UI.title({ Size = UDim2.fromScale(1, 1), TextSize = 18, Text = "Lv. 1", ZIndex = 6 }, badge, 2)

	UI.label({ Name = "Name", Position = UDim2.fromOffset(124, 2), Size = UDim2.fromOffset(208, 32), Text = player.DisplayName, FontFace = T.Title, TextSize = 24, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 2 }, panel, 2.5)

	local function statBar(name, iconName, y, top, bottom)
		UI.image(iconName, { Name = name .. "Icon", Position = UDim2.fromOffset(114, y - 1), Size = UDim2.fromOffset(36, 36), ZIndex = 3 }, panel)
		local frame, fill = UI.bar({ Name = name, Position = UDim2.fromOffset(148, y), Size = UDim2.fromOffset(188, 34), ZIndex = 2 }, top, bottom, panel)
		UI.label({ Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0, 34, 1, 0), Text = name, FontFace = T.Heavy, TextSize = 18, TextXAlignment = LEFT, ZIndex = 4 }, frame, 2)
		local value = UI.label({ Position = UDim2.fromOffset(44, 0), Size = UDim2.new(1, -56, 1, 0), FontFace = T.Heavy, TextSize = 18, ZIndex = 4 }, frame, 2)
		return fill, value
	end
	refs.healthFill, refs.healthText = statBar("HP", "icon_heart", 38, T.Health, T.Health2)
	refs.manaFill, refs.manaText = statBar("MP", "icon_mana", 76, T.Mana, T.Mana2)

	local xp = UI.new("Frame", { Name = "XP", Position = UDim2.fromOffset(156, 113), Size = UDim2.fromOffset(172, 6), BackgroundColor3 = Color3.fromRGB(18, 12, 30), BackgroundTransparency = 0.2, ZIndex = 2 }, panel)
	UI.corner(xp, UDim.new(1, 0))
	refs.xpFill = UI.new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.fromRGB(190, 130, 255), ZIndex = 3 }, xp)
	UI.corner(refs.xpFill, UDim.new(1, 0))

	local chilled = row({ Name = "Chilled", Position = UDim2.fromOffset(152, 122), Size = UDim2.fromOffset(110, 18), Visible = false }, panel, 3)
	UI.image("rune_frost", { Size = UDim2.fromOffset(18, 18), LayoutOrder = 1 }, chilled)
	autoText({ Text = "Chilled", TextSize = 13, TextColor3 = Defs.Elements.Frost.color, LayoutOrder = 2 }, chilled)
	refs.chilled = chilled
end

-- Compact level and XP bar shown instead of the player panel while the Spell Forge is open.
local function buildCompact(gui)
	local compact = container({ Name = "Compact", Size = UDim2.fromOffset(280, 40), Visible = false }, gui)
	local _, fill = UI.bar({ Name = "XP", Position = UDim2.fromOffset(62, 8), Size = UDim2.fromOffset(200, 24) }, Color3.fromRGB(200, 140, 255), Color3.fromRGB(120, 60, 210), compact)
	refs.compactFill = fill
	local badge = UI.image("frame_level", { Name = "Level", Position = UDim2.fromOffset(0, 2), Size = UDim2.fromOffset(72, 36), ZIndex = 3 }, compact, 12)
	refs.compactLevel = UI.title({ Size = UDim2.fromScale(1, 1), TextSize = 18, Text = "Lv. 1", ZIndex = 4 }, badge, 2)
	refs.compact = compact
end

---------------------------------------------------------------- menu (left)

local function buildMenu(gui)
	local menu = container({ Name = "Menu", Size = UDim2.fromOffset(320, 280) }, gui)
	refs.menu = menu
	local function menuButton(name, iconName, y, onClick)
		local button = UI.imageButton("frame_button_square", { Name = name, Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(88, 86) }, menu, 24)
		UI.image(iconName, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 7), Size = UDim2.fromOffset(48, 48) }, button)
		UI.label({ Position = UDim2.fromOffset(0, 55), Size = UDim2.new(1, 0, 0, 22), Text = name, FontFace = T.Heavy, TextSize = 16 }, button)
		button.Activated:Connect(onClick)
		return button
	end
	menuButton("Spellbook", "icon_spellbook", 0, function()
		ctx.toggleSpellbook()
	end)
	menuButton("Runes", "icon_runes", 95, function()
		refs.runes.Visible = not refs.runes.Visible
		ctx.click()
	end)
	menuButton("Quests", "icon_quests", 190, function()
		ctx.click()
		HUD.toast("Quests are coming soon", T.Lilac)
	end)

	-- rune progress, opened from the Runes button
	local runes = UI.image("frame_hotbar", { Name = "RuneProgress", Position = UDim2.fromOffset(98, 100), Size = UDim2.fromOffset(214, 76), Visible = false }, menu, 16)
	refs.runeCount = UI.title({ Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(186, 20), TextSize = 16, TextXAlignment = LEFT }, runes, 2)
	local _, fill = UI.bar({ Position = UDim2.fromOffset(12, 30), Size = UDim2.fromOffset(190, 18) }, Color3.fromRGB(255, 214, 110), Color3.fromRGB(226, 146, 44), runes)
	refs.runeFill = fill
	refs.runeNext = UI.label({ Position = UDim2.fromOffset(14, 50), Size = UDim2.fromOffset(190, 18), TextSize = 13, TextColor3 = T.Lilac, FontFace = T.Bold, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd }, runes, 1)
	refs.runes = runes
end

---------------------------------------------------------------- tutorial banner (top)

local function buildBanner(gui)
	local banner = container({ Name = "Banner", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(580, 88) }, gui)
	refs.banner = banner
	local fade = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.16, 0.1), NumberSequenceKeypoint.new(0.84, 0.1), NumberSequenceKeypoint.new(1, 1) })
	local bg = UI.new("Frame", { Name = "Back", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, banner)
	UI.new("UIGradient", { Transparency = fade, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(40, 20, 74)), ColorSequenceKeypoint.new(0.5, Color3.fromRGB(96, 48, 160)), ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 20, 74)),
	}) }, bg)
	for _, y in ipairs({ 0, 1 }) do
		local line = UI.new("Frame", { AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = T.Gold }, banner)
		UI.new("UIGradient", { Transparency = fade }, line)
	end

	local top = row({ Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 46) }, banner, 8)
	UI.image("icon_wand", { Size = UDim2.fromOffset(44, 44), LayoutOrder = 1 }, top)
	autoText({ Text = "Cast your spell!", TextSize = 32, LayoutOrder = 2 }, top, true)

	local sub = row({ Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, 0, 0, 24) }, banner, 6)
	if touch then
		refs.bannerText = autoText({ TextSize = 16, FontFace = T.Heavy, LayoutOrder = 1 }, sub)
	else
		autoText({ Text = "Click", TextSize = 16, FontFace = T.Heavy, LayoutOrder = 1 }, sub)
		UI.image("icon_mouse", { Size = UDim2.fromOffset(18, 22), LayoutOrder = 2 }, sub)
		refs.bannerText = autoText({ TextSize = 16, FontFace = T.Heavy, LayoutOrder = 3 }, sub)
	end
end

---------------------------------------------------------------- hotbar (bottom centre)

local function buildSlot(parent, index, x)
	local holder = UI.new("Frame", { Name = "Slot" .. index, BackgroundTransparency = 1, Position = UDim2.fromOffset(x, 32), Size = UDim2.fromOffset(92, 86) }, parent)
	local button = UI.imageButton("frame_slot", { Name = "Frame", Size = UDim2.fromScale(1, 1), ZIndex = 2 }, holder)
	local glow = UI.glowBehind(button, Color3.fromRGB(255, 150, 40), 16, 0.25)
	local icon = UI.spellIcon(button, 66)
	icon.frame.AnchorPoint = CENTER
	icon.frame.Position = UDim2.fromScale(0.5, 0.5)
	local cooldown = UI.new("Frame", { Name = "Cooldown", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 5, 1, -5), Size = UDim2.new(1, -10, 0, 0), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4, ZIndex = 6 }, button)
	UI.corner(cooldown, 12)
	local cooldownText = UI.label({ Size = UDim2.fromScale(1, 1), FontFace = T.Heavy, TextSize = 24, ZIndex = 7 }, button, 2)
	local badge = UI.image("frame_badge", { Name = "Number", Position = UDim2.fromOffset(-9, -9), Size = UDim2.fromOffset(30, 30), ZIndex = 8 }, holder)
	UI.label({ Size = UDim2.fromScale(1, 1), Text = tostring(index), FontFace = T.Heavy, TextSize = 17, ZIndex = 9 }, badge)
	button.Activated:Connect(function()
		ctx.slotPressed(index)
	end)
	return { button = button, glow = glow, icon = icon, cooldown = cooldown, cooldownText = cooldownText }
end

local function buildHotbar(gui)
	local bottom = container({ Name = "Hotbar", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(334, 134) }, gui)
	refs.hotbar = bottom
	UI.image("frame_hotbar", { Name = "Panel", Position = UDim2.fromOffset(0, 16), Size = UDim2.fromOffset(334, 118), ZIndex = 1 }, bottom, 22)
	UI.image("orn_gem", { Name = "Gem", AnchorPoint = CENTER, Position = UDim2.fromOffset(167, 15), Size = UDim2.fromOffset(34, 34), ZIndex = 3 }, bottom)
	for i = 1, 3 do
		refs.slots[i] = buildSlot(bottom, i, 17 + (i - 1) * 104)
	end
end

---------------------------------------------------------------- dash (bottom right) and touch buttons

local function roundButton(gui, name, size, position, anchor)
	local box = container({ Name = name, AnchorPoint = anchor, Position = position, Size = UDim2.fromOffset(size, size) }, gui)
	local button = UI.imageButton("frame_dash", { Name = "Button", Size = UDim2.fromScale(1, 1) }, box)
	return box, button
end

local function buildDash(gui)
	if touch then
		-- Cast and Dash sit up-left of Roblox's jump button
		local castBox, cast = roundButton(gui, "Cast", 96, UDim2.new(1, -172, 1, -100), CENTER)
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
		local dashBox, dash = roundButton(gui, "Dash", 70, UDim2.new(1, -76, 1, -182), CENTER)
		refs.dashIcon = UI.image("icon_dash", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.58, 0.58) }, dash)
		refs.dashBox = dashBox
		dash.Activated:Connect(function()
			ctx.dash()
		end)
	else
		local dashBox, dash = roundButton(gui, "Dash", 118, UDim2.new(1, -14, 1, -14), Vector2.new(1, 1))
		refs.dashIcon = UI.image("icon_dash", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 18), Size = UDim2.fromOffset(58, 58) }, dash)
		UI.label({ Position = UDim2.fromOffset(0, 74), Size = UDim2.new(1, 0, 0, 24), Text = "Dash", FontFace = T.Heavy, TextSize = 21 }, dash, 2)
		refs.dashBox = dashBox
		dash.Activated:Connect(function()
			ctx.dash()
		end)
	end
end

---------------------------------------------------------------- boss bar and rune notification (top)

local function buildTop(gui)
	local top = container({ Name = "Top", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(420, 64) }, gui)
	refs.top = top
	local boss = UI.new("Frame", { Name = "Boss", BackgroundTransparency = 1, Size = UDim2.fromOffset(420, 60), Visible = false }, top)
	UI.title({ Size = UDim2.new(1, 0, 0, 24), Text = "Crystal Guardian", TextSize = 20 }, boss)
	local _, bossFill = UI.bar({ Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 30) }, Color3.fromRGB(214, 120, 255), Color3.fromRGB(128, 48, 200), boss)
	refs.boss = boss
	refs.bossFill = bossFill
end

local function buildNotify()
	local box = UI.new("Frame", { Name = "Notify", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = NOTIFY_HIDDEN, Size = UDim2.fromOffset(384, 130) }, refs.top)
	local panel = UI.image("frame_hotbar", { Name = "Panel", Size = UDim2.fromScale(1, 1), Active = true }, box, 20)
	local tile = UI.image("frame_octagon", { Position = UDim2.fromOffset(16, 24), Size = UDim2.fromOffset(80, 80) }, panel)
	refs.notifyIcon = UI.image("rune_fire", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.68, 0.68) }, tile)
	UI.label({ Position = UDim2.fromOffset(108, 12), Size = UDim2.fromOffset(260, 16), Text = "NEW RUNE DISCOVERED", FontFace = T.Heavy, TextSize = 13, TextColor3 = T.Lilac, TextXAlignment = LEFT }, panel, 1)
	refs.notifyName = UI.title({ Position = UDim2.fromOffset(108, 28), Size = UDim2.fromOffset(264, 30), TextSize = 24, TextXAlignment = LEFT }, panel)
	refs.notifyBlurb = UI.label({ Position = UDim2.fromOffset(108, 58), Size = UDim2.fromOffset(264, 34), TextSize = 13, FontFace = T.Regular, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top }, panel, 1)
	local open = UI.imageButton("frame_button_gold", { Name = "Open", Position = UDim2.fromOffset(108, 92), Size = UDim2.fromOffset(160, 30) }, panel, 12)
	UI.label({ Size = UDim2.fromScale(1, 1), Text = "Open Spellbook", FontFace = T.Title, TextSize = 14, TextColor3 = T.ButtonInk }, open, false)
	open.Activated:Connect(function()
		local rune = notifyRune
		HUD.hideNotify()
		ctx.openSpellbook(rune)
	end)
	refs.notify = box
end

---------------------------------------------------------------- lifecycle

function HUD.init(context)
	ctx = context
	state = context.state

	local gui = UI.new("ScreenGui", { Name = "SpellsmithHUD", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	refs.vignette = UI.new("Frame", { Name = "Vignette", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 40, 50), BackgroundTransparency = 1 }, gui)
	buildPlayer(gui)
	buildCompact(gui)
	buildMenu(gui)
	buildBanner(gui)
	buildHotbar(gui)
	buildDash(gui)
	buildTop(gui)
	buildNotify()

	-- Toasts get their own layer above the Spell Forge, so messages raised inside the forge are seen too.
	local toastLayer = UI.new("ScreenGui", { Name = "SpellsmithToast", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 20 }, player.PlayerGui)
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
		refs.player.Position = UDim2.fromOffset(10, inset + 6)
		refs.compact.Position = UDim2.fromOffset(10, inset + 6)
		refs.menu.Position = UDim2.fromOffset(10, inset + 6 + 150 * scale)
		bannerY = math.max(10, inset - 30 * scale)
		refs.banner.Position = bannerPosition()
		refs.top.Position = UDim2.new(0.5, 0, 0, inset + 4)
		-- above the hotbar in play; at the bottom edge, under the window, while the forge is open
		refs.toastBox.Position = UDim2.new(0.5, 0, 1, forgeOpen and -14 or -(10 + 140 * scale))
	end
	refs.rescale = rescale
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	rescale()
	HUD.refresh()
end

-- Redraws everything that only changes when the server sends new state or the slot changes.
function HUD.refresh()
	local levelText = "Lv. " .. state.level
	refs.level.Text = levelText
	refs.compactLevel.Text = levelText
	local xp = math.clamp(state.xp / state.xpNeed, 0, 1)
	refs.xpFill.Size = UDim2.fromScale(xp, 1)
	refs.compactFill.Size = UDim2.fromScale(xp, 1)

	local total, have = 0, 0
	for _, category in ipairs(Defs.Categories) do
		for id in pairs(category.defs) do
			total += 1
			if state.unlocked[id] then
				have += 1
			end
		end
	end
	refs.runeCount.Text = string.format("Runes  %d / %d", have, total)
	refs.runeFill.Size = UDim2.fromScale(have / total, 1)
	local nextText = "All runes discovered!"
	for _, milestone in ipairs(Config.Milestones) do
		if not state.unlocked[milestone.rune] then
			local left = math.max(1, milestone.defeats - state.defeats)
			nextText = string.format("Next: %s in %d defeat%s", Defs.find(milestone.rune).name, left, left == 1 and "" or "s")
			break
		end
	end
	refs.runeNext.Text = nextText

	for i, slot in ipairs(refs.slots) do
		slot.icon.set(state.built[i])
		local selected = i == state.slot and state.built[i] ~= nil
		UI.setImage(slot.button, selected and "frame_slot_selected" or "frame_slot")
		slot.glow.Visible = selected
	end

	local spell = state.built[state.slot]
	if refs.castIcon then
		refs.castIcon.set(spell)
	end
	local verb = touch and "Hold the round button to throw a " or "to throw a "
	refs.bannerText.Text = verb .. (spell and spell.name or "spell") .. " and defeat the slimes!"
end

local function slowUpdate(char)
	refs.chilled.Visible = player:GetAttribute("Chilled") == true

	-- boss bar only while the player is near the Crystal Guardian
	local boss = ctx.enemies:FindFirstChild("Crystal Guardian")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local bossPart = boss and boss.PrimaryPart
	local show = false
	if bossPart and root and (bossPart.Position - root.Position).Magnitude < 80 then
		show = true
		local maxHp = boss:GetAttribute("MaxHP") or 1
		refs.bossFill.Size = UDim2.fromScale(math.clamp((boss:GetAttribute("HP") or 0) / maxHp, 0, 1), 1)
	end
	refs.boss.Visible = show and not forgeOpen

	-- the "Cast your spell!" banner steps away where spells are off (the lobby outside the training ground)
	local away = not ctx.canCast()
	if away ~= bannerAway then
		bannerAway = away
		if bannerShown then
			TweenService:Create(refs.banner, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = bannerPosition() }):Play()
		end
	end
end

-- Per-frame: only the bars and cooldown overlays, which need to be smooth.
function HUD.update(dt)
	local now = os.clock()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health ~= lastHealth then
		lastHealth = hum.Health
		refs.healthFill.Size = UDim2.fromScale(math.clamp(hum.Health / hum.MaxHealth, 0, 1), 1)
		refs.healthText.Text = math.ceil(hum.Health) .. " / " .. math.floor(hum.MaxHealth)
	end

	local mana = ctx.mana()
	refs.manaFill.Size = UDim2.fromScale(mana / Config.MaxMana, 1)
	local whole = math.floor(mana)
	if whole ~= lastMana then
		lastMana = whole
		refs.manaText.Text = whole .. " / " .. Config.MaxMana
	end

	for i, slot in ipairs(refs.slots) do
		local left = state.cooldownEnd[i] - now
		if left > 0 then
			slot.cooldown.Size = UDim2.new(1, -10, math.clamp(left / state.cooldownLen[i], 0, 1), -10 * math.clamp(left / state.cooldownLen[i], 0, 1))
			slot.cooldownText.Text = left >= 1 and string.format("%d", math.ceil(left)) or string.format("%.1f", left)
		elseif slot.cooldownText.Text ~= "" then
			slot.cooldown.Size = UDim2.new(1, -10, 0, 0)
			slot.cooldownText.Text = ""
		end
	end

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

-- The tutorial banner leaves after the first cast (or the first forged spell).
function HUD.clearHint()
	if bannerShown then
		bannerShown = false
		TweenService:Create(refs.banner, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Position = UDim2.new(0.5, 0, 0, -200) }):Play()
	end
end

-- While the Spell Forge is open the HUD steps back to a compact level bar.
function HUD.setForgeMode(open)
	forgeOpen = open
	for _, key in ipairs({ "player", "menu", "hotbar", "dashBox", "castBox", "top" }) do
		if refs[key] then
			refs[key].Visible = not open
		end
	end
	refs.banner.Visible = not open
	refs.compact.Visible = open
	refs.rescale()
end

function HUD.hurt()
	refs.vignette.BackgroundTransparency = 0.84
	TweenService:Create(refs.vignette, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
end

function HUD.dashUsed(cooldown)
	local icon = refs.dashIcon
	if icon then
		icon.ImageTransparency = 0.65
		TweenService:Create(icon, TweenInfo.new(cooldown, Enum.EasingStyle.Linear), { ImageTransparency = 0 }):Play()
	end
end

local function showNextNotify()
	local runeId = table.remove(notifyQueue, 1)
	if not runeId then
		notifying = false
		notifyRune = nil
		return
	end
	notifying = true
	notifyRune = runeId
	local def = Defs.find(runeId)
	UI.setImage(refs.notifyIcon, "rune_" .. string.lower(runeId))
	refs.notifyName.Text = def.name .. " Rune"
	refs.notifyBlurb.Text = def.category .. ". " .. (def.blurb ~= "" and def.blurb or (def.unlockBlurb or ""))
	TweenService:Create(refs.notify, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Position = NOTIFY_SHOWN }):Play()
	task.delay(8, function()
		if notifyRune == runeId then
			HUD.hideNotify()
		end
	end)
end

function HUD.hideNotify()
	notifyRune = nil
	TweenService:Create(refs.notify, TweenInfo.new(0.25), { Position = NOTIFY_HIDDEN }):Play()
	task.delay(0.3, showNextNotify)
end

function HUD.notifyUnlock(runeId)
	table.insert(notifyQueue, runeId)
	if not notifying then
		showNextNotify()
	end
end

return HUD
