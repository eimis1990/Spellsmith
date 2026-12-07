-- Spell forging window: pick an element, a behavior and a modifier, preview the result, save it to a slot.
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
local refs = { runes = {}, slots = {} }
local selection = { ElementId = Config.Starting[1], BehaviorId = Config.Starting[2], ModifierId = Config.Starting[3] }
local targetSlot = 1
local isOpen, watching = false, false
local LEFT = Enum.TextXAlignment.Left

local function defeatsFor(runeId)
	for _, milestone in ipairs(Config.Milestones) do
		if milestone.rune == runeId then
			return milestone.defeats
		end
	end
	return 0
end

function Book.refresh()
	if not refs.panel then
		return
	end
	for _, entry in ipairs(refs.runes) do
		local def = entry.def
		local unlocked = state.unlocked[def.id] == true
		local selected = selection[entry.key] == def.id
		entry.icon.Text = unlocked and def.icon or "🔒"
		entry.name.TextColor3 = unlocked and T.Text or T.Muted
		if unlocked then
			entry.sub.Text = ""
		else
			local left = math.max(1, defeatsFor(def.id) - state.defeats)
			entry.sub.Text = left .. (left == 1 and " more defeat" or " more defeats")
		end
		local accent = def.color or T.Purple
		entry.button.BackgroundColor3 = selected and accent:Lerp(T.Panel, 0.5) or (unlocked and T.PanelLight or T.Panel)
		entry.button.BackgroundTransparency = unlocked and 0 or 0.45
		entry.stroke.Color = selected and T.Gold or T.Purple
		entry.stroke.Thickness = selected and 2.5 or 1.5
		entry.stroke.Transparency = selected and 0 or (unlocked and 0.5 or 0.8)
	end

	-- everything below is derived from the three selected runes, so it updates the moment one changes
	local spell = Factory.build(selection)
	refs.icon.set(spell)
	refs.name.Text = spell.name
	refs.stats.Text = string.format("Damage   %s\nCooldown   %.2fs        Mana   %d", spell.damageText, spell.cooldown, spell.mana)
	refs.desc.Text = spell.description

	for i, slot in ipairs(refs.slots) do
		slot.icon.set(state.built[i])
		slot.stroke.Color = i == targetSlot and T.Gold or T.Purple
		slot.stroke.Transparency = i == targetSlot and 0 or 0.6
	end
	refs.create.Text = "Create & Equip  →  Slot " .. targetSlot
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
			refs.test.BackgroundTransparency = ready and 0 or 0.6
			refs.test.Text = ready and "Test Spell" or "Test: go to dummy"
		end
		task.wait(0.25)
	end
	watching = false
end

function Book.open(slot, runeId)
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
		for i = 1, 3 do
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
	Book.refresh()
	task.spawn(watchDummy)
end

function Book.close()
	isOpen = false
	refs.gui.Enabled = false
end

function Book.toggle()
	if isOpen then
		Book.close()
	else
		Book.open()
	end
end

function Book.init(context)
	ctx = context
	state = context.state

	local gui = UI.new("ScreenGui", { Name = "SpellsmithSpellbook", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 10, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	refs.gui = gui

	-- Docked left so the world (and the training dummy) stays visible while forging.
	local panel = UI.panel({ Name = "Forge", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 186, 0.5, 0), Size = UDim2.fromOffset(400, 548), BackgroundTransparency = 0.06, Active = true }, gui)
	local scale = UI.new("UIScale", {}, panel)

	UI.label({ Position = UDim2.fromOffset(16, 10), Size = UDim2.fromOffset(300, 24), Text = "SPELL FORGE", TextColor3 = T.Gold, TextSize = 20, TextXAlignment = LEFT }, panel)
	UI.label({ Position = UDim2.fromOffset(16, 34), Size = UDim2.fromOffset(330, 14), Text = "Combine an element, a behavior and a modifier.", TextSize = 11, TextColor3 = T.Muted, Font = T.Regular, TextXAlignment = LEFT }, panel)
	local close = UI.button({ Name = "Close", Position = UDim2.new(1, -40, 0, 10), Size = UDim2.fromOffset(28, 28), Text = "X", TextSize = 14 }, panel)
	close.Activated:Connect(Book.close)

	local y = 56
	for _, category in ipairs(Defs.Categories) do
		UI.label({ Position = UDim2.fromOffset(16, y), Size = UDim2.fromOffset(200, 14), Text = string.upper(category.title), TextSize = 11, TextColor3 = T.Muted, TextXAlignment = LEFT }, panel)
		for i, def in ipairs(Defs.sorted(category.defs)) do
			local button = UI.button({ Name = def.id, Position = UDim2.fromOffset(14 + (i - 1) * 126, y + 16), Size = UDim2.fromOffset(120, 50), AutoButtonColor = false }, panel)
			local stroke = UI.stroke(button, T.Purple, 1.5, 0.5)
			local icon = UI.label({ Position = UDim2.fromOffset(4, 0), Size = UDim2.fromOffset(36, 50), TextSize = 22 }, button)
			local name = UI.label({ Position = UDim2.fromOffset(42, 9), Size = UDim2.fromOffset(76, 18), Text = def.name, TextSize = 13, TextXAlignment = LEFT }, button)
			local sub = UI.label({ Position = UDim2.fromOffset(42, 27), Size = UDim2.fromOffset(76, 14), TextSize = 9, TextColor3 = T.Muted, Font = T.Regular, TextXAlignment = LEFT }, button)
			button.Activated:Connect(function()
				if state.unlocked[def.id] then
					selection[category.key] = def.id
					ctx.click()
					Book.refresh()
				else
					ctx.toast("Defeat more enemies to discover " .. def.name, T.Muted)
				end
			end)
			table.insert(refs.runes, { def = def, key = category.key, button = button, stroke = stroke, icon = icon, name = name, sub = sub })
		end
		y += 74
	end

	local preview = UI.new("Frame", { Name = "Preview", Position = UDim2.fromOffset(14, y + 4), Size = UDim2.fromOffset(372, 132), BackgroundColor3 = T.Panel, BackgroundTransparency = 0.3 }, panel)
	UI.corner(preview, 10)
	UI.stroke(preview, T.Gold, 1, 0.6)
	refs.icon = UI.spellIcon(preview, 70)
	refs.icon.frame.Position = UDim2.fromOffset(12, 10)
	refs.name = UI.label({ Position = UDim2.fromOffset(96, 8), Size = UDim2.fromOffset(266, 24), TextSize = 20, TextColor3 = T.Gold, TextXAlignment = LEFT }, preview)
	refs.stats = UI.label({ Position = UDim2.fromOffset(96, 36), Size = UDim2.fromOffset(266, 40), TextSize = 12, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, LineHeight = 1.25 }, preview)
	refs.desc = UI.label({ Position = UDim2.fromOffset(12, 86), Size = UDim2.fromOffset(350, 42), TextSize = 11, TextWrapped = true, TextColor3 = T.Muted, Font = T.Regular, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top }, preview)
	y += 144

	UI.label({ Position = UDim2.fromOffset(16, y + 15), Size = UDim2.fromOffset(100, 16), Text = "SAVE TO SLOT", TextSize = 11, TextColor3 = T.Muted, TextXAlignment = LEFT }, panel)
	for i = 1, 3 do
		local button = UI.new("TextButton", { Name = "Slot" .. i, Position = UDim2.fromOffset(120 + (i - 1) * 54, y), Size = UDim2.fromOffset(46, 46), BackgroundColor3 = T.Panel, BackgroundTransparency = 0.2, Text = "", AutoButtonColor = false }, panel)
		UI.corner(button, 8)
		local stroke = UI.stroke(button, T.Purple, 2, 0.6)
		local icon = UI.spellIcon(button, 34)
		icon.frame.Position = UDim2.fromOffset(6, 6)
		UI.label({ Position = UDim2.fromOffset(2, 0), Size = UDim2.fromOffset(12, 12), Text = tostring(i), TextSize = 10, TextColor3 = T.Gold, ZIndex = 3 }, button)
		button.Activated:Connect(function()
			targetSlot = i
			ctx.click()
			Book.refresh()
		end)
		refs.slots[i] = { icon = icon, stroke = stroke }
	end
	y += 56

	refs.create = UI.button({ Name = "Create", Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(218, 40), BackgroundColor3 = T.Gold, TextColor3 = T.Panel, TextSize = 14 }, panel)
	refs.create.Activated:Connect(function()
		ctx.saveSpell(targetSlot, table.clone(selection))
		Book.close()
	end)
	refs.test = UI.button({ Name = "Test", Position = UDim2.fromOffset(240, y), Size = UDim2.fromOffset(146, 40), BackgroundColor3 = T.Purple, BackgroundTransparency = 0.6, Text = "Test: go to dummy", TextSize = 13 }, panel)
	refs.testReady = false
	refs.test.Activated:Connect(function()
		if refs.testReady then
			ctx.testSpell(table.clone(selection))
		else
			ctx.toast("Stand near the training dummy to test spells", T.Muted)
		end
	end)
	y += 46

	if RunService:IsStudio() then -- development only; the server also refuses this outside Studio
		local dev = UI.new("TextButton", { Name = "DevUnlock", Position = UDim2.fromOffset(14, y), Size = UDim2.fromOffset(372, 18), BackgroundTransparency = 1, Text = "DEV: unlock all runes", TextSize = 11, TextColor3 = T.Muted, Font = T.Regular }, panel)
		dev.Activated:Connect(function()
			ctx.devUnlockAll()
		end)
	end

	local camera = workspace.CurrentCamera
	local function rescale()
		-- same scale as the HUD (but never taller than the screen), docked just right of its left column
		local height = camera.ViewportSize.Y
		local hudScale = math.clamp(height / 720, 0.6, 1.7)
		scale.Scale = math.min(hudScale, (height - 16) / 548)
		panel.Position = UDim2.new(0, 10 + 176 * hudScale, 0.5, 0)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	rescale()

	refs.panel = panel
	Book.refresh()
end

return Book
