-- Gameplay HUD: level/XP (top), spellbook + rune progress (left), health/mana/slots (bottom),
-- touch buttons (bottom right), boss bar and rune unlock notifications (contextual).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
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
local hintText = ""
local toastStamp = 0
local slowTimer = 0
local lastHealth, lastMana = -1, -1
local notifyQueue, notifying, notifyRune = {}, false, nil

-- The boss bar and the notification live inside the scaled top container, so these offsets scale with it.
local NOTIFY_SHOWN = UDim2.new(0.5, 0, 0, 84)
local NOTIFY_HIDDEN = UDim2.new(0.5, 0, 0, -220)

-- Transparent container that scales with the viewport so the HUD stays compact on phones.
local function container(props, parent)
	props.BackgroundTransparency = 1
	local frame = UI.new("Frame", props, parent)
	table.insert(scaled, UI.new("UIScale", {}, frame))
	return frame
end

local function buildTop(gui)
	local top = container({ Name = "Top", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(380, 32) }, gui)
	refs.top = top
	refs.level = UI.label({ Position = UDim2.fromOffset(60, 0), Size = UDim2.fromOffset(52, 22), Text = "Lv 1", TextColor3 = T.Gold, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Right }, top)
	local _, fill = UI.bar({ Position = UDim2.fromOffset(122, 5), Size = UDim2.fromOffset(190, 12) }, T.Purple, top)
	refs.xpFill = fill
	refs.xpText = UI.label({ Position = UDim2.fromOffset(122, 19), Size = UDim2.fromOffset(190, 12), TextSize = 10, TextColor3 = T.Muted }, top)

	local boss = UI.new("Frame", { Name = "Boss", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 40), Size = UDim2.fromOffset(380, 36), Visible = false }, top)
	UI.label({ Size = UDim2.new(1, 0, 0, 16), Text = "CRYSTAL GUARDIAN", TextColor3 = T.Gold, TextSize = 13, TextStrokeTransparency = 0.5 }, boss)
	local _, bossFill = UI.bar({ Position = UDim2.fromOffset(0, 18), Size = UDim2.new(1, 0, 0, 14) }, Color3.fromRGB(200, 90, 255), boss)
	refs.boss = boss
	refs.bossFill = bossFill
end

local function buildLeft(gui)
	local left = container({ Name = "Left", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.42, 0), Size = UDim2.fromOffset(164, 110) }, gui)
	local book = UI.button({
		Name = "Spellbook", Size = UDim2.fromOffset(164, 42), BackgroundColor3 = T.Panel, BackgroundTransparency = 0.2, TextSize = 15,
		Text = UserInputService.KeyboardEnabled and "📖  Spellbook  [B]" or "📖  Spellbook",
	}, left)
	UI.stroke(book, T.Gold, 1.5, 0.2)
	book.Activated:Connect(function()
		ctx.toggleSpellbook()
	end)

	local runes = UI.panel({ Name = "Runes", Position = UDim2.fromOffset(0, 50), Size = UDim2.fromOffset(164, 58) }, left)
	refs.runeCount = UI.label({ Position = UDim2.fromOffset(10, 6), Size = UDim2.fromOffset(144, 16), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Gold, TextSize = 13 }, runes)
	local _, fill = UI.bar({ Position = UDim2.fromOffset(10, 26), Size = UDim2.fromOffset(144, 6) }, T.Gold, runes)
	refs.runeFill = fill
	refs.runeNext = UI.label({ Position = UDim2.fromOffset(10, 36), Size = UDim2.fromOffset(150, 16), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = T.Muted, TextSize = 11, Font = T.Regular }, runes)
end

local function buildSlot(parent, index, x)
	local frame = UI.new("TextButton", { Name = "Slot" .. index, Position = UDim2.fromOffset(x, 28), Size = UDim2.fromOffset(62, 62), BackgroundColor3 = T.Panel, BackgroundTransparency = 0.2, Text = "", AutoButtonColor = false }, parent)
	UI.corner(frame, 10)
	local stroke = UI.stroke(frame, T.Purple, 1.5, 0.5)
	local icon = UI.spellIcon(frame, 46)
	icon.frame.Position = UDim2.fromOffset(8, 8)
	local cooldown = UI.new("Frame", { Name = "Cooldown", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4, ZIndex = 3 }, frame)
	UI.corner(cooldown, 10)
	local cooldownText = UI.label({ Size = UDim2.fromScale(1, 1), TextSize = 18, ZIndex = 4 }, frame)
	UI.label({ Position = UDim2.fromOffset(4, 2), Size = UDim2.fromOffset(14, 14), Text = tostring(index), TextSize = 12, TextColor3 = T.Gold, ZIndex = 4 }, frame)
	frame.Activated:Connect(function()
		ctx.slotPressed(index)
	end)
	return { stroke = stroke, icon = icon, cooldown = cooldown, cooldownText = cooldownText }
end

local function buildBottom(gui)
	local bottom = container({ Name = "Bottom", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -10), Size = UDim2.fromOffset(320, 130) }, gui)
	refs.hint = UI.label({ Name = "Hint", Size = UDim2.new(1, 0, 0, 24), TextColor3 = T.Gold, TextSize = 19, TextStrokeTransparency = 0.4 }, bottom)
	for i = 1, 3 do
		refs.slots[i] = buildSlot(bottom, i, 59 + (i - 1) * 70)
	end
	local healthBack, healthFill = UI.bar({ Name = "Health", Position = UDim2.fromOffset(0, 98), Size = UDim2.fromOffset(320, 14) }, T.Health, bottom)
	local manaBack, manaFill = UI.bar({ Name = "Mana", Position = UDim2.fromOffset(0, 116), Size = UDim2.fromOffset(320, 12) }, T.Mana, bottom)
	refs.healthFill = healthFill
	refs.manaFill = manaFill
	refs.healthText = UI.label({ Size = UDim2.fromScale(1, 1), TextSize = 10, ZIndex = 3 }, healthBack)
	refs.manaText = UI.label({ Size = UDim2.fromScale(1, 1), TextSize = 10, ZIndex = 3 }, manaBack)
	refs.chilled = UI.label({ Position = UDim2.fromOffset(250, 76), Size = UDim2.fromOffset(70, 16), Text = "❄ Chilled", TextColor3 = Defs.Elements.Frost.color, TextSize = 12, TextStrokeTransparency = 0.5, Visible = false }, bottom)
end

-- Cast and dash buttons, placed up-left of Roblox's own jump button.
local function buildTouch(gui)
	local function round(name, text, size, x, y, color)
		local button = UI.new("TextButton", {
			Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, x, 1, y), Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = T.Panel, BackgroundTransparency = 0.3, Text = text, TextSize = math.floor(size * 0.42), TextColor3 = T.Text, Font = T.Bold, AutoButtonColor = false,
		}, gui)
		UI.corner(button, size / 2)
		UI.stroke(button, color, 3, 0.1)
		return button
	end

	local cast = round("Cast", "", 96, -172, -100, T.Gold) -- shows the equipped spell's element, set in refresh
	refs.cast = cast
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

	local dash = round("Dash", "💨", 66, -76, -182, T.Purple)
	dash.Activated:Connect(function()
		ctx.dash()
	end)
	refs.dash = dash
end

local function buildNotify()
	local box = UI.new("Frame", { Name = "Notify", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = NOTIFY_HIDDEN, Size = UDim2.fromOffset(360, 126) }, refs.top)
	local panel = UI.new("Frame", { Name = "Panel", Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Panel, BackgroundTransparency = 0.08, Active = true }, box)
	UI.corner(panel, 12)
	UI.stroke(panel, T.Gold, 2, 0.1)
	local disc = UI.new("Frame", { Position = UDim2.fromOffset(14, 14), Size = UDim2.fromOffset(64, 64), BackgroundColor3 = T.Purple }, panel)
	UI.corner(disc, 32)
	refs.notifyDisc = disc
	refs.notifyIcon = UI.label({ Size = UDim2.fromScale(1, 1), TextSize = 34 }, disc)
	UI.label({ Position = UDim2.fromOffset(92, 10), Size = UDim2.fromOffset(250, 14), Text = "NEW RUNE DISCOVERED", TextColor3 = T.Gold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left }, panel)
	refs.notifyName = UI.label({ Position = UDim2.fromOffset(92, 25), Size = UDim2.fromOffset(250, 26), TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left }, panel)
	refs.notifyBlurb = UI.label({ Position = UDim2.fromOffset(92, 53), Size = UDim2.fromOffset(256, 34), TextSize = 12, Font = T.Regular, TextColor3 = T.Muted, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top }, panel)
	local open = UI.button({ Name = "Open", Position = UDim2.fromOffset(92, 91), Size = UDim2.fromOffset(150, 26), Text = "Open Spellbook", BackgroundColor3 = T.Gold, TextColor3 = T.Panel, TextSize = 13 }, panel)
	open.Activated:Connect(function()
		local rune = notifyRune
		HUD.hideNotify()
		ctx.openSpellbook(rune)
	end)
	refs.notify = box
end

function HUD.init(context)
	ctx = context
	state = context.state

	local gui = UI.new("ScreenGui", { Name = "SpellsmithHUD", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	refs.vignette = UI.new("Frame", { Name = "Vignette", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 40, 50), BackgroundTransparency = 1 }, gui)
	buildTop(gui)
	buildLeft(gui)
	buildBottom(gui)
	buildNotify(gui)
	if UserInputService.TouchEnabled then
		buildTouch(gui)
	end

	hintText = UserInputService.TouchEnabled and "Cast your spell!  Hold the gold button" or "Cast your spell!  Left click"
	refs.hint.Text = hintText

	local camera = workspace.CurrentCamera
	local function rescale()
		-- touch screens get a higher floor so the spell slots stay comfortably tappable
		local scale = math.clamp(camera.ViewportSize.Y / 720, UserInputService.TouchEnabled and 0.75 or 0.6, 1.7)
		for _, uiScale in ipairs(scaled) do
			uiScale.Scale = scale
		end
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	rescale()
	HUD.refresh()
end

-- Redraws everything that only changes when the server sends new state or the slot changes.
function HUD.refresh()
	refs.level.Text = "Lv " .. state.level
	refs.xpFill.Size = UDim2.fromScale(math.clamp(state.xp / state.xpNeed, 0, 1), 1)
	refs.xpText.Text = state.xp .. " / " .. state.xpNeed .. " XP"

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
		local selected = i == state.slot
		slot.stroke.Color = selected and T.Gold or T.Purple
		slot.stroke.Thickness = selected and 3 or 1.5
		slot.stroke.Transparency = selected and 0 or 0.5
	end

	if refs.cast then
		local spell = state.built[state.slot]
		refs.cast.Text = spell and spell.element.icon or "✨"
	end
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
	refs.boss.Visible = show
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
			slot.cooldown.Size = UDim2.fromScale(1, math.clamp(left / state.cooldownLen[i], 0, 1))
			slot.cooldownText.Text = left >= 1 and string.format("%d", math.ceil(left)) or string.format("%.1f", left)
		elseif slot.cooldownText.Text ~= "" then
			slot.cooldown.Size = UDim2.fromScale(1, 0)
			slot.cooldownText.Text = ""
		end
	end

	slowTimer += dt
	if slowTimer >= 0.2 then
		slowTimer = 0
		slowUpdate(char)
	end
end

-- Short message in the hint line above the hotbar.
function HUD.toast(text, color)
	toastStamp += 1
	local stamp = toastStamp
	refs.hint.Text = text
	refs.hint.TextColor3 = color or T.Text
	task.delay(2, function()
		if toastStamp == stamp then
			refs.hint.Text = hintText
			refs.hint.TextColor3 = T.Gold
		end
	end)
end

function HUD.clearHint()
	if hintText ~= "" then
		if refs.hint.Text == hintText then
			refs.hint.Text = ""
		end
		hintText = ""
	end
end

function HUD.hurt()
	refs.vignette.BackgroundTransparency = 0.84
	TweenService:Create(refs.vignette, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
end

function HUD.dashUsed(cooldown)
	local dash = refs.dash
	if dash then
		dash.TextTransparency = 0.7
		task.delay(cooldown, function()
			dash.TextTransparency = 0
		end)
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
	refs.notifyIcon.Text = def.icon
	refs.notifyDisc.BackgroundColor3 = def.color or T.Purple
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
