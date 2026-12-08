-- The Spell Forge window, laid out after the owner's concept (raw/2026-12-07-gui-concept-forge.webp):
-- rows of Element, Behavior and Modifier runes, the chosen formula, the runes unlocked so far, and a preview of the
-- resulting spell (art, name, description, mana and cooldown) with Create & Equip and Test Spell. Create & Equip
-- writes the spell into a slot of the wand or staff in hand (three slots on a wand, four on a staff).
-- The rune buttons are generated from SpellDefinitions, so new runes show up here automatically.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Config = require(Shared.Config)
local Defs = require(Shared.SpellDefinitions)
local Factory = require(Shared.SpellFactory)
local UI = require(script.Parent.UIKit)
local T = UI.Theme

local player = Players.LocalPlayer
local Book = {}

local ctx, state
local refs = { runes = {}, formula = {}, strip = {} }
local selection = { ElementId = Config.Starting[1], BehaviorId = Config.Starting[2], ModifierId = Config.Starting[3] }
local targetSlot = 1
local isOpen, watching = false, false
local blur

local W, H = 956, 534 -- window size at scale 1
local CENTER = Vector2.new(0.5, 0.5)
local LEFT = Enum.TextXAlignment.Left
local ROW_Y = { 80, 166, 252 }
local COLUMN_X = { 158, 278, 398 }
local DEFEATS = {}
for _, milestone in ipairs(Config.Milestones) do
	DEFEATS[milestone.rune] = milestone.defeats
end

local function runeImage(id)
	return "rune_" .. string.lower(id)
end

local function divider(parent, x, y, w, h)
	return UI.new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = T.Lilac, BackgroundTransparency = 0.8, ZIndex = 2 }, parent)
end

function Book.refresh()
	if not refs.window then
		return
	end
	for _, entry in ipairs(refs.runes) do
		local def = entry.def
		local unlocked = state.unlocked[def.id] == true
		local selected = selection[entry.key] == def.id
		UI.setImage(entry.button, selected and "frame_rune_selected" or "frame_rune", 18)
		entry.glow.Visible = selected
		entry.check.Visible = selected
		UI.setImage(entry.icon, unlocked and runeImage(def.id) or "icon_lock")
		entry.icon.ImageTransparency = unlocked and 0 or 0.35
		entry.icon.Size = unlocked and UDim2.fromOffset(38, 38) or UDim2.fromOffset(28, 28)
		entry.icon.Position = UDim2.new(0.5, 0, 0, unlocked and 4 or 6)
		entry.name.TextColor3 = unlocked and T.Text or T.Muted
		entry.name.Position = UDim2.fromOffset(0, unlocked and 42 or 35)
		entry.sub.Visible = not unlocked
		if not unlocked then
			local left = math.max(1, (DEFEATS[def.id] or 0) - state.defeats)
			entry.sub.Text = left .. (left == 1 and " more defeat" or " more defeats")
		end
	end

	-- everything below is derived from the three selected runes, so it updates the moment one changes
	for i, category in ipairs(Defs.Categories) do
		local def = category.defs[selection[category.key]]
		UI.setImage(refs.formula[i].icon, runeImage(def.id))
		refs.formula[i].name.Text = def.name
	end

	local owned, locked = {}, 0
	for _, category in ipairs(Defs.Categories) do
		for _, def in ipairs(Defs.sorted(category.defs)) do
			if state.unlocked[def.id] then
				table.insert(owned, def)
			else
				locked += 1
			end
		end
	end
	for i, tile in ipairs(refs.strip) do
		local def = owned[i]
		tile.frame.Visible = def ~= nil or i <= #owned + locked
		local chosen = def ~= nil and (selection.ElementId == def.id or selection.BehaviorId == def.id or selection.ModifierId == def.id)
		UI.setImage(tile.frame, chosen and "frame_tile_gold" or "frame_tile")
		UI.setImage(tile.icon, def and runeImage(def.id) or "icon_lock")
		tile.icon.ImageTransparency = def and 0 or 0.45
		tile.icon.Size = def and UDim2.fromScale(0.74, 0.74) or UDim2.fromScale(0.56, 0.56)
	end

	local spell = Factory.build(selection)
	refs.art.Image = UI.Previews[spell.key] or ""
	refs.name.Text = spell.name
	-- the runes give the base numbers; the wand or staff in hand multiplies the damage and shortens the cooldown
	local item = state.item
	local bonus = (item and item.damage ~= 1) and string.format("  (×%.2f with %s)", item.damage, item.name) or ""
	refs.desc.Text = string.format('%s\n<font color="#FFD27A">Damage %s%s</font>', spell.description, (spell.damageText:gsub("%s+", " ")), bonus)
	refs.mana.Text = tostring(spell.mana)
	refs.cooldown.Text = string.format("%gs", math.floor(Config.cooldown(spell, item) * 100 + 0.5) / 100)
	refs.slotNumber.Text = tostring(targetSlot)
end

local function watchDummy()
	if watching then
		return
	end
	watching = true
	while isOpen do
		local ready = ctx.nearDummy()
		if ready ~= refs.testReady then
			refs.testReady = ready
			refs.test.ImageTransparency = ready and 0 or 0.45
			refs.testLabel.TextTransparency = ready and 0 or 0.4
		end
		task.wait(0.25)
	end
	watching = false
end

local function setBlur(on)
	if on and not blur then
		blur = UI.new("BlurEffect", { Name = "ForgeBlur", Size = 10 }, workspace.CurrentCamera)
	elseif not on and blur then
		blur:Destroy()
		blur = nil
	end
end

function Book.open(slot, runeId)
	if not state.item then -- spells are forged into a wand or staff
		ctx.toast("Buy your first wand at Wands & Staffs", T.Gold)
		return
	end
	if not isOpen then
		-- start from the equipped spell so one click makes a variation of it
		local current = state.spells[state.slot]
		if current then
			selection = { ElementId = current.ElementId, BehaviorId = current.BehaviorId, ModifierId = current.ModifierId }
		end
	end
	if slot then
		targetSlot = slot
	elseif not isOpen then
		targetSlot = state.slot
		for i = 1, #state.spells do
			if not state.built[i] then
				targetSlot = i -- prefer an empty slot so nothing is overwritten by accident
				break
			end
		end
	end
	if runeId and state.unlocked[runeId] then
		-- opened from an unlock notification: preselect the new rune
		for _, category in ipairs(Defs.Categories) do
			if category.defs[runeId] then
				selection[category.key] = runeId
			end
		end
	end
	isOpen = true
	refs.gui.Enabled = true
	refs.window.Visible = true
	setBlur(true)
	ctx.forgeChanged(true)
	Book.refresh()
	task.spawn(watchDummy)
end

function Book.close()
	isOpen = false
	refs.gui.Enabled = false
	setBlur(false)
	ctx.forgeChanged(false)
end

function Book.toggle()
	if isOpen then
		Book.close()
	else
		Book.open()
	end
end

function Book.isOpen()
	return isOpen
end

-- Which slot Create & Equip saves to (the number keys pick it while the forge is open).
function Book.setTarget(slot)
	if slot > #state.spells then
		return -- a wand has no fourth slot
	end
	targetSlot = slot
	ctx.click()
	Book.refresh()
end

local function buildRuneButton(window, category, def, x, y)
	local holder = UI.new("Frame", { Name = def.id, BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(108, 68), ZIndex = 3 }, window)
	local button = UI.imageButton("frame_rune", { Name = "Button", Size = UDim2.fromScale(1, 1), ZIndex = 3 }, holder, 18)
	local glow = UI.glowBehind(button, Color3.fromRGB(255, 196, 80), 10, 0.45)
	local icon = UI.image(runeImage(def.id), { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4), Size = UDim2.fromOffset(38, 38) }, button)
	local name = UI.label({ Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 20), Text = def.name, FontFace = T.Heavy, TextSize = 16 }, button)
	local sub = UI.label({ Position = UDim2.fromOffset(0, 52), Size = UDim2.new(1, 0, 0, 14), FontFace = T.Bold, TextSize = 11, TextColor3 = T.Muted, Visible = false }, button, 1)
	local check = UI.image("icon_check", { AnchorPoint = CENTER, Position = UDim2.new(1, -4, 0, 4), Size = UDim2.fromOffset(28, 28), ZIndex = 6 }, holder)
	button.Activated:Connect(function()
		if state.unlocked[def.id] then
			selection[category.key] = def.id
			ctx.click()
			Book.refresh()
		else
			ctx.toast("Defeat more enemies to discover " .. def.name, T.Muted)
		end
	end)
	table.insert(refs.runes, { def = def, key = category.key, button = button, glow = glow, icon = icon, name = name, sub = sub, check = check })
end

function Book.init(context)
	ctx = context
	state = context.state

	local gui = UI.new("ScreenGui", { Name = "SpellsmithSpellbook", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 10, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	refs.gui = gui
	-- the dimmed, blurred world behind the window also swallows clicks, so clicking around never casts
	UI.new("Frame", { Name = "Dim", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(12, 6, 24), BackgroundTransparency = 0.55, Active = true }, gui)

	local window = UI.new("Frame", { Name = "Forge", AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.5, 18), Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, Active = true }, gui)
	local scale = UI.new("UIScale", {}, window)
	refs.window = window
	UI.image("frame_window", { Name = "Frame", Size = UDim2.fromScale(1, 1), ZIndex = 1 }, window, 26)

	-- title plaque, crest and close button
	local plaque = UI.image("frame_title", { Name = "Title", AnchorPoint = CENTER, Position = UDim2.fromOffset(W / 2, 2), Size = UDim2.fromOffset(332, 62), ZIndex = 5 }, window, 24)
	UI.title({ Size = UDim2.fromScale(1, 1), Text = "Spell Forge", TextSize = 34, ZIndex = 6 }, plaque, 3)
	UI.image("orn_crest", { Name = "Crest", AnchorPoint = CENTER, Position = UDim2.fromOffset(W / 2, -36), Size = UDim2.fromOffset(56, 56), ZIndex = 7 }, window)
	local close = UI.imageButton("frame_close", { Name = "Close", AnchorPoint = CENTER, Position = UDim2.fromOffset(W - 26, 26), Size = UDim2.fromOffset(50, 50), ZIndex = 8 }, window)
	close.Activated:Connect(Book.close)

	-- rune rows
	divider(window, 18, 70, 492, 1)
	for r, category in ipairs(Defs.Categories) do
		local y = ROW_Y[r]
		UI.image("cat_" .. string.lower(category.title), { Position = UDim2.fromOffset(20, y + 15), Size = UDim2.fromOffset(38, 38), ZIndex = 3 }, window)
		UI.label({ Position = UDim2.fromOffset(64, y), Size = UDim2.fromOffset(92, 68), Text = category.title, FontFace = T.Heavy, TextSize = 20, TextXAlignment = LEFT, ZIndex = 3 }, window)
		for i, def in ipairs(Defs.sorted(category.defs)) do
			buildRuneButton(window, category, def, COLUMN_X[i] or (COLUMN_X[3] + (i - 3) * 120), y)
		end
		divider(window, 18, y + 78, 492, 1)
	end

	-- the formula: element + behavior + modifier
	UI.image("glow_round", { AnchorPoint = CENTER, Position = UDim2.fromOffset(268, 400), Size = UDim2.fromOffset(480, 92), ImageColor3 = Color3.fromRGB(150, 80, 235), ImageTransparency = 0.3, ZIndex = 2 }, window)
	for i, x in ipairs({ 82, 228, 374 }) do
		local tile = UI.image("frame_octagon", { Position = UDim2.fromOffset(x, 342), Size = UDim2.fromOffset(90, 88), ZIndex = 3 }, window)
		local icon = UI.image("rune_fire", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 7), Size = UDim2.fromOffset(48, 48) }, tile)
		local name = UI.label({ Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 0, 22), FontFace = T.Heavy, TextSize = 16 }, tile)
		refs.formula[i] = { icon = icon, name = name }
	end
	for _, x in ipairs({ 200, 346 }) do
		UI.title({ AnchorPoint = CENTER, Position = UDim2.fromOffset(x, 386), Size = UDim2.fromOffset(40, 44), Text = "+", TextSize = 44, ZIndex = 3 }, window, 2)
	end

	-- runes unlocked so far, locked ones as padlocks
	divider(window, 18, 446, 492, 1)
	UI.image("orn_sparkle", { Position = UDim2.fromOffset(18, 465), Size = UDim2.fromOffset(24, 24), ZIndex = 3 }, window)
	UI.label({ Position = UDim2.fromOffset(46, 456), Size = UDim2.fromOffset(80, 42), Text = "Runes\nUnlocked", FontFace = T.Heavy, TextSize = 14, TextColor3 = T.Gold, TextXAlignment = LEFT, LineHeight = 0.95, ZIndex = 3 }, window)
	local runeCount = 0
	for _, category in ipairs(Defs.Categories) do
		for _ in pairs(category.defs) do
			runeCount += 1
		end
	end
	local step = math.min(42, math.floor(380 / runeCount))
	for i = 1, runeCount do
		local frame = UI.image("frame_tile", { Position = UDim2.fromOffset(128 + (i - 1) * step, 458), Size = UDim2.fromOffset(step - 4, step - 4), ZIndex = 3 }, window)
		local icon = UI.image("icon_lock", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.74, 0.74) }, frame)
		refs.strip[i] = { frame = frame, icon = icon }
	end

	divider(window, 524, 74, 1, 436)

	-- the preview of the resulting spell
	local art = UI.new("ImageLabel", { Name = "Art", Position = UDim2.fromOffset(540, 58), Size = UDim2.fromOffset(392, 219), BackgroundColor3 = Color3.fromRGB(26, 16, 40), ScaleType = Enum.ScaleType.Crop, ZIndex = 3 }, window)
	UI.corner(art, 14)
	refs.art = art

	local nameRow = UI.new("Frame", { Name = "NameRow", BackgroundTransparency = 1, Position = UDim2.fromOffset(536, 284), Size = UDim2.fromOffset(400, 38), ZIndex = 3 }, window)
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, nameRow)
	UI.image("orn_sparkle", { Size = UDim2.fromOffset(20, 20), LayoutOrder = 1, ZIndex = 3 }, nameRow)
	refs.name = UI.title({ Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, TextSize = 30, LayoutOrder = 2, ZIndex = 3 }, nameRow, 2.5)
	UI.image("orn_sparkle", { Size = UDim2.fromOffset(20, 20), LayoutOrder = 3, ZIndex = 3 }, nameRow)

	refs.desc = UI.label({ Position = UDim2.fromOffset(546, 324), Size = UDim2.fromOffset(380, 70), FontFace = T.Regular, TextSize = 14, TextColor3 = Color3.fromRGB(226, 216, 246), TextWrapped = true, RichText = true, TextYAlignment = Enum.TextYAlignment.Top, LineHeight = 1.05, ZIndex = 3 }, window, false)

	local function statBox(x, iconName, title)
		local box = UI.image("frame_statbox", { Position = UDim2.fromOffset(x, 398), Size = UDim2.fromOffset(178, 58), ZIndex = 3 }, window, 18)
		UI.image(iconName, { Position = UDim2.fromOffset(14, 13), Size = UDim2.fromOffset(32, 32) }, box)
		UI.label({ Position = UDim2.fromOffset(56, 8), Size = UDim2.fromOffset(116, 18), Text = title, FontFace = T.Bold, TextSize = 13, TextColor3 = T.Lilac, TextXAlignment = LEFT }, box, false)
		return UI.label({ Position = UDim2.fromOffset(56, 24), Size = UDim2.fromOffset(116, 28), FontFace = T.Heavy, TextSize = 24, TextXAlignment = LEFT }, box, 1.5)
	end
	refs.mana = statBox(546, "icon_drop", "Mana Cost")
	refs.cooldown = statBox(752, "icon_stopwatch", "Cooldown")
	divider(window, 739, 406, 1, 42)

	-- Create & Equip (into the slot on its badge) and Test Spell
	local create = UI.imageButton("frame_button_gold", { Name = "Create", Position = UDim2.fromOffset(546, 466), Size = UDim2.fromOffset(236, 54), ZIndex = 3 }, window, 22)
	UI.label({ Size = UDim2.fromScale(1, 1), Text = "Create & Equip", FontFace = T.Title, TextSize = 21, TextColor3 = T.ButtonInk }, create, false)
	create.Activated:Connect(function()
		ctx.saveSpell(targetSlot, table.clone(selection))
		Book.close()
	end)
	local slotBadge = UI.imageButton("frame_badge", { Name = "TargetSlot", AnchorPoint = CENTER, Position = UDim2.fromOffset(550, 468), Size = UDim2.fromOffset(32, 32), ZIndex = 6 }, window)
	refs.slotNumber = UI.label({ Size = UDim2.fromScale(1, 1), FontFace = T.Heavy, TextSize = 17, ZIndex = 7 }, slotBadge)
	slotBadge.Activated:Connect(function()
		Book.setTarget(targetSlot % #state.spells + 1)
	end)

	local test = UI.imageButton("frame_button_purple", { Name = "Test", Position = UDim2.fromOffset(794, 470), Size = UDim2.fromOffset(146, 46), ZIndex = 3 }, window, 18)
	local testRow = UI.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, test)
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, testRow)
	UI.image("icon_play", { Size = UDim2.fromOffset(16, 16), LayoutOrder = 1 }, testRow)
	refs.testLabel = UI.label({ Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = "Test Spell", FontFace = T.Heavy, TextSize = 18, LayoutOrder = 2 }, testRow)
	refs.test = test
	refs.testReady = true
	test.Activated:Connect(function()
		if not refs.testReady then
			ctx.toast("Stand near the training dummy to test spells", T.Muted)
			return
		end
		-- step aside for a moment so the test cast can be watched
		ctx.testSpell(table.clone(selection))
		window.Visible = false
		gui.Dim.Visible = false
		setBlur(false)
		task.delay(2.4, function()
			if isOpen then
				window.Visible = true
				gui.Dim.Visible = true
				setBlur(true)
			end
		end)
	end)

	if RunService:IsStudio() then -- development only; the server also refuses this outside Studio
		local dev = UI.button({ Name = "DevUnlock", Position = UDim2.fromOffset(22, H - 26), Size = UDim2.fromOffset(200, 16), Text = "DEV: unlock all runes", FontFace = T.Regular, TextSize = 12, TextColor3 = T.Muted, TextXAlignment = LEFT, ZIndex = 3 }, window)
		dev.Activated:Connect(function()
			ctx.devUnlockAll()
		end)
	end

	local camera = workspace.CurrentCamera
	local function rescale()
		local size = camera.ViewportSize
		scale.Scale = math.min((size.Y - 80) / (H + 70), (size.X - 24) / (W + 20), 1.6)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	rescale()

	Book.refresh()
end

return Book
