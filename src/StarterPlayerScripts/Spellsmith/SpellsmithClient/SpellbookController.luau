-- The Spell Forge window, laid out after the owner's concept (raw/2026-12-07-gui-concept-forge.webp): a row each of
-- Element, Behavior and Modifier runes (ten small icon buttons, the chosen one's name under the row), a row of the
-- ready spells owned, the chosen formula, and a preview of the resulting spell (art, name, description, mana and
-- cooldown) with Create & Equip (Equip for a ready spell) and Test Spell. Runes not owned are dimmed with a lock: they
-- are bought in the Spells Market. Create & Equip writes the spell into a slot of the wand or staff in hand (three
-- slots on a wand, four on a staff). The buttons are generated from SpellDefinitions, so new runes and ready spells
-- show up here automatically.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Config = require(Shared.Config)
local Defs = require(Shared.SpellDefinitions)
local Factory = require(Shared.SpellFactory)
local UI = require(script.Parent.UIKit)
local RuneArt = require(script.Parent.RuneArt)
local T = UI.Theme

local player = Players.LocalPlayer
local Book = {}

local ctx, state
local refs = { rows = {}, formula = {} }
local selection = { ElementId = Config.Starting[1], BehaviorId = Config.Starting[2], ModifierId = Config.Starting[3] }
local ready = nil -- the ready spell chosen in its row (its id); nil while the three runes make the spell
local hovered = nil -- the button under the mouse: its name shows under its row
local targetSlot = 1
local isOpen, watching = false, false
local blur

local W, H = 956, 534 -- window size at scale 1
local CENTER = Vector2.new(0.5, 0.5)
local LEFT = Enum.TextXAlignment.Left
local GLOW = Color3.fromRGB(255, 196, 80)
-- the left pane: four rows (Element, Behavior, Modifier, Ready spells), each a title and ten 34-pixel buttons with the
-- chosen one's name under them, then the formula
local ROW_Y = { 78, 150, 222, 294 }
local TILE, PITCH, FIRST_X = 34, 36.5, 142
local ROW_W = 362 -- from the first button to the last one's right edge

local function divider(parent, x, y, w, h)
	return UI.new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = T.Lilac, BackgroundTransparency = 0.8, ZIndex = 2 }, parent)
end

-- What Create & Equip saves and Test Spell casts.
local function config()
	return if ready then { SpellId = ready } else table.clone(selection)
end

function Book.refresh()
	if not refs.window then
		return
	end
	if ready and not table.find(state.readySpells, ready) then
		ready = nil -- not owned any more (a DEV reset): back to the runes
	end
	-- the buttons: chosen, owned or locked; the ready spells owned are packed from the left, in shop order
	local packed = 0
	for r, row in refs.rows do
		for _, entry in row.entries do
			local id = entry.def.id
			if row.key then
				entry.owned = state.unlocked[id] == true
				entry.chosen = not ready and selection[row.key] == id
				entry.shade.Visible = not entry.owned
				entry.lock.Visible = not entry.owned
			else
				entry.owned = table.find(state.readySpells, id) ~= nil
				entry.chosen = ready == id
				entry.holder.Visible = entry.owned
				if entry.owned then
					entry.holder.Position = UDim2.fromOffset(FIRST_X + packed * PITCH, ROW_Y[r])
					packed += 1
				end
			end
			UI.setImage(entry.button, entry.chosen and "frame_tile_gold" or "frame_tile")
			entry.glow.Visible = entry.chosen
		end
		-- under the row: the name of the button under the mouse, else of the chosen one
		local shown = hovered and hovered.row == r and hovered or nil
		for _, entry in row.entries do
			shown = shown or (entry.chosen and entry or nil)
		end
		local def = shown and shown.def
		row.name.Text = if not def then "" elseif shown.owned then def.name else string.format("%s  ·  Spells Market  ·  Level %d", def.name, def.level)
		row.name.TextColor3 = if def and not shown.owned then T.Muted else T.GoldLight
	end
	refs.noSpells.Visible = packed == 0

	-- everything below is derived from the chosen runes or ready spell, so it updates the moment one changes
	local spell = Factory.build(config())
	for i, def in { spell.element, spell.behavior, spell.modifier } do -- a ready spell shows its recipe
		RuneArt.apply(refs.formula[i].icon, def)
		refs.formula[i].name.Text = def.name
	end
	RuneArt.show(refs.art, spell, false, true)
	refs.badge.set(spell.ModifierId)
	refs.name.Text = spell.name
	-- the runes give the base numbers; the wand or staff in hand multiplies the damage and shortens the cooldown
	local item = state.item
	local bonus = (item and item.damage ~= 1) and string.format("  (×%.2f with %s)", item.damage, item.name) or ""
	refs.desc.Text = string.format('%s\n<font color="#FFD27A">Damage %s%s</font>', spell.description, (spell.damageText:gsub("%s+", " ")), bonus)
	refs.mana.Text = tostring(spell.mana)
	refs.cooldown.Text = string.format("%gs", math.floor(Config.cooldown(spell, item) * 100 + 0.5) / 100)
	refs.slotNumber.Text = tostring(targetSlot)
	refs.createText.Text = if ready then "Equip" else "Create & Equip"
	refs.createGlow.Visible = state.tutorial == "forge" -- the tutorial's forge step: this is the button to press
end

local function watchDummy()
	if watching then
		return
	end
	watching = true
	while isOpen do
		local near = ctx.nearDummy()
		if near ~= refs.testReady then
			refs.testReady = near
			refs.test.ImageTransparency = near and 0 or 0.45
			refs.testLabel.TextTransparency = near and 0 or 0.4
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

-- The rune bought last in this session, else any rune bought (after a rejoin): where the tutorial's forge step starts.
local function newestRune()
	if state.newRune and state.unlocked[state.newRune] then
		return state.newRune
	end
	for id in state.unlocked do
		if not Defs.free[id] then
			return id
		end
	end
	return nil
end

function Book.open(slot, runeId)
	if not state.item then -- spells are forged into a wand or staff
		ctx.toast("Buy your first wand at Wands & Staffs", T.Gold)
		return
	end
	if not isOpen then
		-- start from the equipped spell so one click makes a variation of it; a ready spell is chosen in its row
		local current = state.spells[state.slot]
		ready = current and current.SpellId or nil
		if current and not ready then
			selection = { ElementId = current.ElementId, BehaviorId = current.BehaviorId, ModifierId = current.ModifierId }
		end
		if state.tutorial == "forge" then
			runeId = runeId or newestRune() -- the tutorial's forge step: start from the rune just learned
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
		-- opened on a rune just learned: preselect it
		for _, category in ipairs(Defs.Categories) do
			if category.defs[runeId] then
				selection[category.key] = runeId
				ready = nil
			end
		end
	end
	hovered = nil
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

-- A row's title on the left, and under its buttons the line with the name of its chosen (or hovered) one.
local function rowTitle(window, r, iconName, text)
	local y = ROW_Y[r]
	UI.image(iconName, { Position = UDim2.fromOffset(20, y + 1), Size = UDim2.fromOffset(32, 32), ZIndex = 3 }, window)
	UI.label({ Position = UDim2.fromOffset(58, y - 4), Size = UDim2.fromOffset(82, 42), Text = text, FontFace = T.Heavy, TextSize = 17, TextWrapped = true, TextXAlignment = LEFT, LineHeight = 0.9, ZIndex = 3 }, window)
	refs.rows[r].name = UI.label({ Name = "Chosen", Position = UDim2.fromOffset(FIRST_X, y + TILE + 3), Size = UDim2.fromOffset(ROW_W, 18), FontFace = T.Heavy, TextSize = 14, ZIndex = 3 }, window)
	divider(window, 18, y + 62, 492, 1)
end

-- One small square button in row r: a rune's icon or a ready spell's picture, with a gold frame and a glow when chosen.
-- It sits in a holder named after the rune or spell (the ready spells row moves the holders about).
local function tile(window, r, def)
	local holder = UI.new("Frame", { Name = def.id, BackgroundTransparency = 1, Position = UDim2.fromOffset(FIRST_X + #refs.rows[r].entries * PITCH, ROW_Y[r]), Size = UDim2.fromOffset(TILE, TILE), ZIndex = 3 }, window)
	local button = UI.imageButton("frame_tile", { Name = "Button", Size = UDim2.fromScale(1, 1), ZIndex = 3 }, holder)
	local entry = { def = def, row = r, holder = holder, button = button, glow = UI.glowBehind(button, GLOW, 7, 0.3) }
	entry.picture = UI.new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.78, 0.78), ZIndex = 4 }, button)
	button.MouseEnter:Connect(function()
		hovered = entry
		Book.refresh()
	end)
	button.MouseLeave:Connect(function()
		if hovered == entry then
			hovered = nil
			Book.refresh()
		end
	end)
	table.insert(refs.rows[r].entries, entry)
	return entry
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

	-- the rune rows: a rune not owned is dimmed with a lock, and clicking it says where to learn it
	divider(window, 18, 70, 492, 1)
	for r, category in ipairs(Defs.Categories) do
		refs.rows[r] = { key = category.key, entries = {} }
		rowTitle(window, r, "cat_" .. string.lower(category.title), category.title)
		for _, def in ipairs(Defs.sorted(category.defs)) do
			local entry = tile(window, r, def)
			RuneArt.apply(entry.picture, def)
			entry.shade = UI.new("Frame", { Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(16, 8, 30), BackgroundTransparency = 0.35, ZIndex = 6 }, entry.button)
			UI.corner(entry.shade, 7)
			entry.lock = UI.image("icon_lock", { Name = "Lock", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 4, 1, 4), Size = UDim2.fromOffset(17, 17), ZIndex = 7 }, entry.button)
			entry.button.Activated:Connect(function()
				if state.unlocked[def.id] then
					selection[category.key] = def.id
					ready = nil
					ctx.click()
					Book.refresh()
				else
					ctx.toast(string.format("Learn %s at the Spells Market  ·  Level %d", def.name, def.level), T.Muted)
				end
			end)
		end
	end

	-- the ready spells owned (bought whole in the Spells Market): choosing one makes the button Equip
	refs.rows[4] = { entries = {} }
	rowTitle(window, 4, "orn_sparkle", "Ready spells")
	for _, def in Defs.byKind("Spell") do
		local entry = tile(window, 4, def)
		entry.picture.ScaleType = Enum.ScaleType.Crop
		UI.corner(entry.picture, 5)
		RuneArt.show(entry.picture, Factory.build({ SpellId = def.id }), true)
		entry.button.Activated:Connect(function()
			ready = def.id
			ctx.click()
			Book.refresh()
		end)
	end
	refs.noSpells = UI.label({ Name = "NoSpells", Position = UDim2.fromOffset(FIRST_X + 4, ROW_Y[4]), Size = UDim2.fromOffset(ROW_W, TILE), Text = "Buy ready spells at the Spells Market", FontFace = T.Bold, TextSize = 15, TextColor3 = T.Muted, TextXAlignment = LEFT, ZIndex = 3 }, window, 1)

	-- the formula: element + behavior + modifier
	UI.image("glow_round", { AnchorPoint = CENTER, Position = UDim2.fromOffset(268, 414), Size = UDim2.fromOffset(470, 84), ImageColor3 = Color3.fromRGB(150, 80, 235), ImageTransparency = 0.3, ZIndex = 2 }, window)
	for i, x in ipairs({ 90, 225, 360 }) do
		local octagon = UI.image("frame_octagon", { Position = UDim2.fromOffset(x, 372), Size = UDim2.fromOffset(86, 84), ZIndex = 3 }, window)
		local icon = UI.image("rune_fire", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 7), Size = UDim2.fromOffset(46, 46) }, octagon)
		local name = UI.label({ Position = UDim2.fromOffset(0, 53), Size = UDim2.new(1, 0, 0, 22), FontFace = T.Heavy, TextSize = 15 }, octagon)
		refs.formula[i] = { icon = icon, name = name }
	end
	for _, x in ipairs({ 200, 335 }) do
		UI.title({ AnchorPoint = CENTER, Position = UDim2.fromOffset(x, 414), Size = UDim2.fromOffset(40, 44), Text = "+", TextSize = 40, ZIndex = 3 }, window, 2)
	end

	divider(window, 524, 74, 1, 436)

	-- the preview of the resulting spell
	local art = UI.new("ImageLabel", { Name = "Art", Position = UDim2.fromOffset(540, 58), Size = UDim2.fromOffset(392, 219), BackgroundColor3 = Color3.fromRGB(26, 16, 40), ScaleType = Enum.ScaleType.Crop, ZIndex = 3 }, window)
	UI.corner(art, 14)
	refs.art = art
	refs.badge = RuneArt.badge(art, 64)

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
	refs.createText = UI.label({ Size = UDim2.fromScale(1, 1), Text = "Create & Equip", FontFace = T.Title, TextSize = 21, TextColor3 = T.ButtonInk }, create, false)
	-- it glows during the tutorial's forge step (Book.refresh)
	refs.createGlow = UI.glowBehind(create, T.Gold, 14, 0.15)
	TweenService:Create(refs.createGlow, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { ImageTransparency = 0.75 }):Play()
	create.Activated:Connect(function()
		ctx.saveSpell(targetSlot, config())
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
		ctx.testSpell(config())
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
		local dev = UI.button({ Name = "DevUnlock", Position = UDim2.fromOffset(22, H - 26), Size = UDim2.fromOffset(200, 16), Text = "DEV: unlock all", FontFace = T.Regular, TextSize = 12, TextColor3 = T.Muted, TextXAlignment = LEFT, ZIndex = 3 }, window)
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
