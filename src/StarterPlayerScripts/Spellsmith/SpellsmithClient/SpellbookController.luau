-- The illustrated Spellbook (wiki/concepts/hud-and-spellbook.md), matching the Spells Market's open-book library
-- style (SpellbookArt + shared MarketBookArt chrome) on a responsive canvas (two-page 2720 x 1530 spread on
-- desktop/landscape; clean single-page scroll layout on portrait mobile):
--   Tab 1 ("Forge"):  combine owned Element + Behavior + Modifier runes, preview the resulting spell, pick any
--                     hotbar slot (1-3 on a wand, 1-4 on a staff), and Forge & Equip directly into that slot.
--   Tab 2 ("Spells"): browse both the player's forged custom spells (state.forged) and all Premade Ready Spells
--                     (bought in the Spells Market), and equip any owned spell directly into any hotbar slot.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Config = require(Shared.Config)
local Defs = require(Shared.SpellDefinitions)
local Factory = require(Shared.SpellFactory)
local UI = require(script.Parent.UIKit)
local Art = require(script.Parent.SpellbookArt)
local BookView = require(script.Parent.MarketBookView) -- the shops' book: its pages, size and tabs (since 2026-12-11)
local RuneArt = require(script.Parent.RuneArt)
local T = UI.Theme

local player = Players.LocalPlayer
local Book = {}

local INK = Color3.fromRGB(57, 34, 20)
local INK_MUTED = Color3.fromRGB(108, 76, 52)
local INK_PLUM = Color3.fromRGB(110, 56, 128)
local INK_EMERALD = Color3.fromRGB(44, 112, 52)
local INK_AMBER = Color3.fromRGB(146, 82, 12)
local GOLD_TEXT = Color3.fromRGB(255, 232, 179)
local SERIF = Enum.Font.Garamond
local GOTHIC = Enum.Font.GrenzeGotisch
local LEFT, RIGHT, CENTER_X = Enum.TextXAlignment.Left, Enum.TextXAlignment.Right, Enum.TextXAlignment.Center
local CENTER = Vector2.new(0.5, 0.5)
local GLOW_GOLD = Color3.fromRGB(255, 204, 88)

local SPINE_X = 1360 -- exact horizontal centre of the 2720 landscape canvas
local TABS = { "Forge", "Spells" }
local FILTERS = {
	{ id = "All", label = "All" },
	{ id = "Forged", label = "My Forged" },
	{ id = "Premade", label = "Premade" },
}

local ctx, state
local refs = { tabs = {}, filters = {}, rows = {}, formula = {}, slots = {} }
local activeTab = "Forge" -- "Forge" | "Spells"
local spellFilter = "All" -- "All" | "Forged" | "Premade"
local selection = { ElementId = Config.Starting[1], BehaviorId = Config.Starting[2], ModifierId = Config.Starting[3] }
local selectedSpellEntry = nil
local spellEntries = {}
local hovered = nil
local targetSlot = 1
local guideHook = nil -- the tutorial's listener (Tutorial.luau): "bookOpen", "bookClosed", "pick", "slot", "forged"
local function guide(kind, data)
	if guideHook then
		guideHook(kind, data)
	end
end
local isOpen = false

local function place(gui, x, y, w, h)
	gui.Position = UDim2.fromOffset(x, y)
	gui.Size = UDim2.fromOffset(w, h)
	return gui
end

local function make(class, parent, name, x, y, w, h)
	local gui = UI.new(class, { Name = name, BackgroundTransparency = 1 }, parent)
	return place(gui, x, y, w, h)
end

local function sprite(parent, name, key, x, y, w, h, clickable)
	local gui = make(if clickable then "ImageButton" else "ImageLabel", parent, name, x, y, w, h)
	Art.skin(gui, key)
	if clickable then
		gui.AutoButtonColor = false
	end
	return gui
end

local function words(parent, name, value, x, y, w, h, size, align, color, font)
	local gui = make("TextLabel", parent, name, x, y, w, h)
	gui.Text = value or ""
	gui.TextColor3 = color or INK
	gui.Font = font or SERIF
	gui.TextSize = size or 30
	gui.TextWrapped = true
	gui.TextXAlignment = align or LEFT
	return gui
end

local function configsEqual(a, b)
	if not a or not b then
		return false
	end
	if a.SpellId or b.SpellId then
		return a.SpellId ~= nil and a.SpellId == b.SpellId
	end
	return a.ElementId == b.ElementId and a.BehaviorId == b.BehaviorId and a.ModifierId == b.ModifierId
end

local function recipeKey(cfg)
	if not cfg then
		return ""
	end
	if cfg.SpellId then
		return "S:" .. cfg.SpellId
	end
	return string.format("F:%s|%s|%s", tostring(cfg.ElementId), tostring(cfg.BehaviorId), tostring(cfg.ModifierId))
end

local function slotHolding(cfg)
	for i = 1, #state.spells do
		if state.spells[i] and configsEqual(state.spells[i], cfg) then
			return i
		end
	end
	return nil
end

local function ownsConfig(cfg)
	if not cfg then
		return false
	end
	if cfg.SpellId then
		return table.find(state.readySpells, cfg.SpellId) ~= nil
	end
	return state.unlocked[cfg.ElementId] == true
		and state.unlocked[cfg.BehaviorId] == true
		and state.unlocked[cfg.ModifierId] == true
end

local function currentPreview()
	if activeTab == "Spells" and selectedSpellEntry then
		return selectedSpellEntry.config, selectedSpellEntry.owned, selectedSpellEntry.kind, selectedSpellEntry.def
	end
	local cfg = table.clone(selection)
	return cfg, ownsConfig(cfg), "forge", nil
end

-- Collects all user-forged custom spells + all 10 Premade Ready Spells (owned first) for Tab 2 ("Spells").
local function collectSpellEntries()
	local forgedList, seen = {}, {}
	local function addForged(cfg)
		if not cfg or cfg.SpellId or not Factory.isValid(cfg) or not ownsConfig(cfg) then
			return
		end
		local k = recipeKey(cfg)
		if seen[k] then
			return
		end
		seen[k] = true
		table.insert(forgedList, {
			kind = "forged",
			key = k,
			config = { ElementId = cfg.ElementId, BehaviorId = cfg.BehaviorId, ModifierId = cfg.ModifierId },
			owned = true,
		})
	end
	for i = 1, #state.spells do
		addForged(state.spells[i])
	end
	for _, cfg in ipairs(state.forged or {}) do
		addForged(cfg)
	end

	local premadeOwned, premadeLocked = {}, {}
	for _, def in ipairs(Defs.byKind("Spell")) do
		local have = table.find(state.readySpells, def.id) ~= nil
		local entry = {
			kind = "premade",
			key = "S:" .. def.id,
			config = { SpellId = def.id },
			owned = have,
			def = def,
		}
		if have then
			table.insert(premadeOwned, entry)
		else
			table.insert(premadeLocked, entry)
		end
	end
	local premadeList = {}
	for _, e in ipairs(premadeOwned) do
		table.insert(premadeList, e)
	end
	for _, e in ipairs(premadeLocked) do
		table.insert(premadeList, e)
	end
	return forgedList, premadeList, #premadeOwned
end

local function rebuildSpellsList()
	local scroller = refs.spellsScroll
	if not scroller then
		return
	end
	for _, child in ipairs(scroller:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local forgedList, premadeList, premadeOwnedCount = collectSpellEntries()
	table.clear(spellEntries)

	local prevKey = selectedSpellEntry and selectedSpellEntry.key or nil
	local matched = nil
	local rowCards = {}

	local y = 0
	local function addSectionHeader(title)
		local hdr = make("Frame", scroller, "Header", 6, y, 892, 46)
		UI.image("orn_sparkle", { Name = "Sparkle", Position = UDim2.fromOffset(6, 11), Size = UDim2.fromOffset(22, 22), ScaleType = Enum.ScaleType.Fit }, hdr)
		local lbl = words(hdr, "Caption", title, 36, 5, 846, 34, 23, LEFT, INK_PLUM)
		lbl.FontFace = T.Heavy
		local rule = make("Frame", hdr, "Rule", 6, 41, 880, 2)
		rule.BackgroundColor3 = INK
		rule.BackgroundTransparency = 0.74
		y += 52
	end

	local function paintRowCard(card, stroke, isSelected, owned)
		if isSelected then
			card.BackgroundColor3 = Color3.fromRGB(253, 240, 198)
			stroke.Color = Color3.fromRGB(218, 158, 42)
			stroke.Thickness = 3.5
		elseif not owned then
			card.BackgroundColor3 = Color3.fromRGB(196, 182, 160)
			stroke.Color = Color3.fromRGB(116, 94, 72)
			stroke.Thickness = 2
		else
			card.BackgroundColor3 = Color3.fromRGB(240, 225, 190)
			stroke.Color = Color3.fromRGB(152, 116, 70)
			stroke.Thickness = 2
		end
	end

	local function addRow(entry)
		table.insert(spellEntries, entry)
		if prevKey and entry.key == prevKey then
			matched = entry
		end
		local spell = Factory.build(entry.config)
		local isSelected = selectedSpellEntry and selectedSpellEntry.key == entry.key
		local eqSlot = entry.owned and slotHolding(entry.config) or nil

		-- Clean unstretched storybook parchment card (zero distortion on padlocks, seals or borders!)
		local card = UI.new("TextButton", {
			Name = entry.key,
			Position = UDim2.fromOffset(6, y),
			Size = UDim2.fromOffset(888, 100),
			BackgroundColor3 = Color3.fromRGB(240, 225, 190),
			Text = "",
			AutoButtonColor = false,
			ZIndex = 3,
		}, scroller)
		UI.corner(card, 12)
		local stroke = UI.stroke(card, Color3.fromRGB(152, 116, 70), 2, 0.08)
		paintRowCard(card, stroke, isSelected, entry.owned)
		rowCards[entry.key] = { card = card, stroke = stroke, owned = entry.owned }

		-- Subtle inner trim line matching our parchment book aesthetic
		local innerTrim = make("Frame", card, "Trim", 5, 5, 878, 90)
		innerTrim.ZIndex = 3
		UI.corner(innerTrim, 9)
		UI.stroke(innerTrim, Color3.fromRGB(178, 142, 86), 1, isSelected and 0.35 or 0.68)

		-- Native 16:9 framed spell thumbnail (zero horizontal stretch!)
		local thumbWrap = make("Frame", card, "ThumbWrap", 14, 10, 144, 80)
		thumbWrap.BackgroundColor3 = Color3.fromRGB(48, 30, 22)
		thumbWrap.BackgroundTransparency = 0
		thumbWrap.ZIndex = 4
		UI.corner(thumbWrap, 8)
		UI.stroke(thumbWrap, Color3.fromRGB(142, 104, 54), 2, 0.1)

		local thumb = make("ImageLabel", thumbWrap, "Thumb", 2, 2, 140, 76)
		thumb.BackgroundColor3 = Color3.fromRGB(28, 18, 40)
		thumb.BackgroundTransparency = 0
		thumb.ScaleType = Enum.ScaleType.Crop
		thumb.ZIndex = 5
		UI.corner(thumb, 6)
		RuneArt.show(thumb, spell, false, true)
		if entry.kind == "forged" then
			local b = RuneArt.badge(thumb, 30)
			b.set(spell.ModifierId)
		end
		if not entry.owned then
			local shade = make("Frame", thumb, "Shade", 0, 0, 140, 76)
			shade.BackgroundColor3 = Color3.fromRGB(16, 10, 20)
			shade.BackgroundTransparency = 0.48
			shade.ZIndex = 6
			UI.corner(shade, 6)
		end

		-- Spell title + recipe/level line cleanly spaced to the right of the thumbnail
		local nameLbl = words(card, "Name", spell.name, 178, 12, 510, 40, #spell.name > 20 and 26 or 30, LEFT, entry.owned and INK or Color3.fromRGB(68, 52, 40))
		nameLbl.FontFace = T.Title
		nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nameLbl.ZIndex = 4

		local recipeLine = spell.element.name .. " + " .. spell.behavior.name .. " + " .. spell.modifier.name
		local subText, subColor
		if not entry.owned and entry.def then
			subText = string.format("Buy in Spells Market  ·  Level %d", entry.def.level)
			subColor = Color3.fromRGB(88, 66, 50)
		elseif eqSlot then
			subText = string.format("Equipped in Slot %d  ·  %s", eqSlot, recipeLine)
			subColor = INK_EMERALD
		else
			subText = recipeLine
			subColor = INK_MUTED
		end
		local subLbl = words(card, "Sub", subText, 178, 54, 520, 32, 23, LEFT, subColor)
		subLbl.TextTruncate = Enum.TextTruncate.AtEnd
		subLbl.ZIndex = 4

		-- Right status badges: 100% native-aspect unstretched padlock & crimson wax seal!
		if not entry.owned and entry.def then
			local lk = sprite(card, "Padlock", "lock", 726, 22, 40, 56)
			lk.ScaleType = Enum.ScaleType.Fit
			lk.ZIndex = 5
			local seal = sprite(card, "Seal", "seal", 786, 8, 84, 84)
			seal.ScaleType = Enum.ScaleType.Fit
			seal.ZIndex = 5
			local req = words(seal, "Required", "Req.\nLv. " .. entry.def.level, 8, 10, 68, 64, 21, CENTER_X, GOLD_TEXT)
			req.FontFace = T.Heavy
			req.ZIndex = 6
		elseif eqSlot then
			local pill = make("Frame", card, "EquippedPill", 714, 26, 154, 48)
			pill.BackgroundColor3 = Color3.fromRGB(54, 118, 60)
			pill.BackgroundTransparency = 0.06
			pill.ZIndex = 5
			UI.corner(pill, 10)
			UI.stroke(pill, Color3.fromRGB(224, 184, 96), 2, 0.1)
			local pt = words(pill, "Text", "SLOT " .. eqSlot, 0, 0, 154, 48, 24, CENTER_X, GOLD_TEXT)
			pt.FontFace = T.Heavy
			pt.ZIndex = 6
		elseif entry.kind == "premade" then
			local pill = make("Frame", card, "OwnedPill", 714, 26, 154, 48)
			pill.BackgroundColor3 = Color3.fromRGB(110, 64, 128)
			pill.BackgroundTransparency = 0.1
			pill.ZIndex = 5
			UI.corner(pill, 10)
			UI.stroke(pill, Color3.fromRGB(224, 184, 96), 1.8, 0.16)
			local pt = words(pill, "Text", "PREMADE", 0, 0, 154, 48, 22, CENTER_X, GOLD_TEXT)
			pt.FontFace = T.Heavy
			pt.ZIndex = 6
		end

		card.Activated:Connect(function()
			selectedSpellEntry = entry
			ctx.click()
			Book.refresh()
		end)
		y += 108
	end

	if spellFilter == "All" or spellFilter == "Forged" then
		addSectionHeader(string.format("MY FORGED SPELLS  (%d)", #forgedList))
		if #forgedList == 0 then
			local empty = words(scroller, "EmptyForged", "No custom spells forged yet — switch to Forge to combine runes!", 12, y, 870, 52, 24, LEFT, INK_MUTED)
			empty.ZIndex = 4
			y += 60
		else
			for _, entry in ipairs(forgedList) do
				addRow(entry)
			end
		end
		y += 12
	end

	if spellFilter == "All" or spellFilter == "Premade" then
		addSectionHeader(string.format("PREMADE SPELLS  ·  SPELLS MARKET  (%d / %d OWNED)", premadeOwnedCount, #premadeList))
		for _, entry in ipairs(premadeList) do
			addRow(entry)
		end
	end

	scroller.CanvasSize = UDim2.fromOffset(0, math.max(y + 12, 100))

	if matched then
		selectedSpellEntry = matched
	else
		selectedSpellEntry = spellEntries[1]
		if selectedSpellEntry and rowCards[selectedSpellEntry.key] then
			local rc = rowCards[selectedSpellEntry.key]
			paintRowCard(rc.card, rc.stroke, true, rc.owned)
		end
	end
end

function Book.refresh()
	if not refs.shell then
		return
	end
	local slotCount = math.max(1, #state.spells)
	targetSlot = math.clamp(targetSlot, 1, slotCount)

	-- Header tabs (centred symmetrically over the book spine) & wallet
	refs.wallet.Text = UI.number(state.coins)
	BookView.paintTabs(refs.tabs, table.find(TABS, activeTab), 290)

	refs.forgePane.Visible = activeTab == "Forge"
	refs.spellsPane.Visible = activeTab == "Spells"

	if activeTab == "Forge" then
		for r, row in ipairs(refs.rows) do
			for _, entry in ipairs(row.entries) do
				local id = entry.def.id
				entry.owned = state.unlocked[id] == true
				entry.chosen = selection[row.key] == id
				entry.shade.Visible = not entry.owned
				entry.lock.Visible = not entry.owned
				Art.skin(entry.button, if entry.chosen then "runeTileGold" else "runeTile")
				entry.glow.Visible = entry.chosen
			end
			local shown = hovered and hovered.row == r and hovered or nil
			if not shown then
				for _, entry in ipairs(row.entries) do
					if entry.chosen then
						shown = entry
						break
					end
				end
			end
			local def = shown and shown.def
			if not def then
				row.name.Text = ""
			elseif shown.owned then
				row.name.Text = def.name
				row.name.TextColor3 = INK
			else
				row.name.Text = string.format("%s  ·  Spells Market  ·  Lv. %d", def.name, def.level)
				row.name.TextColor3 = INK_PLUM
			end
		end
		local fSpell = Factory.build(selection)
		for i, def in ipairs({ fSpell.element, fSpell.behavior, fSpell.modifier }) do
			RuneArt.apply(refs.formula[i].icon, def)
			refs.formula[i].name.Text = def.name
		end
	else
		for _, f in ipairs(refs.filters) do
			local on = spellFilter == f.id
			f.button.BackgroundColor3 = if on then Color3.fromRGB(78, 44, 114) else Color3.fromRGB(232, 214, 176)
			f.stroke.Color = if on then Color3.fromRGB(232, 188, 92) else Color3.fromRGB(146, 110, 66)
			f.label.TextColor3 = if on then GOLD_TEXT else INK
		end
		rebuildSpellsList()
	end

	-- Right page: unified centre-aligned showcase, clean 3-stat bar, unmistakable target slot cards, and single primary button
	local cfg, isOwned, kind, premadeDef = currentPreview()
	local spell = Factory.build(cfg)
	local item = state.item

	-- "· TIER V ULTIMATE", "· TIER VI MYTHIC" (SpellFactory's names for the tiers)
	refs.eyebrowText.Text = (if kind == "premade" then "PREMADE SPELL"
		elseif kind == "forged" then "MY FORGED SPELL"
		else "FORGED SPELL") .. "  ·  TIER " .. (Factory.TIER_NAMES[spell.tier] or tostring(spell.tier))
		.. (Factory.TIER_TITLES[spell.tier] and (" " .. Factory.TIER_TITLES[spell.tier]) or "")
	refs.eyebrowStar.Visible = kind == "premade"

	refs.spellName.Text = spell.name
	refs.spellName.TextSize = if #spell.name > 21 then 50 elseif #spell.name > 16 then 58 else 64

	RuneArt.show(refs.art, spell, false, true)
	refs.badge.set(spell.ModifierId)
	refs.desc.Text = spell.description

	local dmgVal = (spell.damageText:gsub("%s+", " "))
	if item and item.damage ~= 1 then
		dmgVal ..= string.format(" (×%.2f)", item.damage)
	end
	refs.statDamage.Text = dmgVal
	refs.statCooldown.Text = string.format("%g s", math.floor(Config.cooldown(spell, item) * 100 + 0.5) / 100)
	refs.statMana.Text = tostring(spell.mana)
	refs.runesLine.Text = string.format("Runes:  %s  +  %s  +  %s", spell.element.name, spell.behavior.name, spell.modifier.name)

	-- Unmistakable Hotbar Slot Picker (3 slots on Wand, 4 on Staff)
	local itemLabel = if item then string.format("%s  (%d SLOTS)", string.upper(item.name), item.slots) else ""
	refs.slotHeader.Text = "CHOOSE TARGET SLOT  ·  " .. itemLabel

	local cardW = if slotCount >= 4 then 196 else 224
	for i, sc in ipairs(refs.slots) do
		local visible = i <= slotCount
		sc.wrap.Visible = visible
		if visible then
			sc.wrap.Size = UDim2.fromOffset(cardW, 162)
			local chosen = i == targetSlot
			sc.card.BackgroundColor3 = if chosen then Color3.fromRGB(255, 243, 196) else Color3.fromRGB(232, 218, 184)
			sc.card.BackgroundTransparency = if chosen then 0 else 0.15
			sc.stroke.Color = if chosen then Color3.fromRGB(218, 152, 30) else Color3.fromRGB(152, 118, 76)
			sc.stroke.Thickness = if chosen then 4 else 1.8
			sc.glow.Visible = chosen
			sc.banner.BackgroundColor3 = if chosen then Color3.fromRGB(96, 44, 134) else Color3.fromRGB(142, 108, 70)
			sc.bannerText.Text = if chosen then ("✓ TARGET · SLOT " .. i) else ("SLOT " .. i)
			sc.bannerText.TextColor3 = if chosen then Color3.fromRGB(255, 236, 158) else Color3.fromRGB(246, 234, 206)

			Art.skin(sc.frame, if chosen then "slotActive" else "runeTile")
			local equipped = state.built[i]
			if equipped then
				sc.icon.Visible = true
				sc.empty.Visible = false
				RuneArt.show(sc.icon, equipped, true)
				sc.modBadge.set(equipped.ModifierId)
				local sameHere = state.spells[i] and configsEqual(state.spells[i], cfg)
				if chosen and isOwned and sameHere then
					sc.caption.Text = "Already here"
					sc.caption.TextColor3 = INK_EMERALD
				elseif chosen and isOwned then
					sc.caption.Text = "Replaces: " .. equipped.name
					sc.caption.TextColor3 = INK_AMBER
				else
					sc.caption.Text = equipped.name
					sc.caption.TextColor3 = if chosen then INK else INK_MUTED
				end
			else
				sc.icon.Visible = false
				sc.empty.Visible = true
				sc.modBadge.set("None")
				sc.caption.Text = if chosen and isOwned then "Will fill empty slot" else "Empty"
				sc.caption.TextColor3 = if chosen and isOwned then INK_EMERALD else INK_MUTED
			end
		end
	end

	-- Single grand centred Primary Action Button (no Test Spell button!)
	local alreadyInTarget = state.spells[targetSlot] and configsEqual(state.spells[targetSlot], cfg)
	if not isOwned and premadeDef then
		Art.skin(refs.primary, "btnPurple")
		refs.primary.ImageTransparency = 0.25
		refs.primary.Interactable = false
		refs.primaryLock.Visible = true
		refs.primaryText.Text = string.format("SPELLS MARKET · LEVEL %d", premadeDef.level)
		refs.primaryText.TextColor3 = GOLD_TEXT
		refs.primaryText.TextSize = 25
		refs.primaryGlow.Visible = false
	else
		Art.skin(refs.primary, "btnGold")
		refs.primary.ImageTransparency = 0
		refs.primary.Interactable = true
		refs.primaryLock.Visible = false
		refs.primaryText.TextColor3 = T.ButtonInk
		refs.primaryText.TextSize = 31
		if activeTab == "Forge" then
			refs.primaryText.Text = string.format("FORGE & EQUIP  →  SLOT %d", targetSlot)
		elseif alreadyInTarget then
			refs.primaryText.Text = string.format("EQUIPPED IN SLOT %d", targetSlot)
		else
			refs.primaryText.Text = string.format("EQUIP TO SLOT %d", targetSlot)
		end
		refs.primaryGlow.Visible = activeTab == "Forge" and state.tutorial == "forge"
	end
end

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
	if not state.item then
		ctx.toast("Buy your first wand at Wands & Staffs", T.Gold)
		return
	end
	if not isOpen then
		local current = state.spells[state.slot]
		if current and not current.SpellId then
			selection = { ElementId = current.ElementId, BehaviorId = current.BehaviorId, ModifierId = current.ModifierId }
		end
		if state.tutorial == "forge" then
			runeId = runeId or newestRune()
		end
	end
	if slot then
		targetSlot = slot
	elseif not isOpen then
		targetSlot = state.slot
		for i = 1, #state.spells do
			if not state.built[i] then
				targetSlot = i
				break
			end
		end
	end
	if runeId and state.unlocked[runeId] then
		activeTab = "Forge"
		for _, category in ipairs(Defs.Categories) do
			if category.defs[runeId] then
				selection[category.key] = runeId
			end
		end
	end
	hovered = nil
	isOpen = true
	refs.gui.Enabled = true
	refs.safe.Enabled = true
	ctx.forgeChanged(true)
	Book.refresh()
	guide("bookOpen")
end

function Book.close()
	if not isOpen then
		return
	end
	isOpen = false
	refs.gui.Enabled = false
	refs.safe.Enabled = false
	ctx.forgeChanged(false)
	guide("bookClosed")
end

-- For the tutorial (Tutorial.luau): who listens, and the buttons it points at: "Element", "Behavior", "Modifier" (that
-- row's rune tiles), "slots" (the target slot cards), "forge" (Forge & Equip), "forgeTab" (the Forge tab's button).
function Book.setGuideHook(fn)
	guideHook = fn
end
function Book.guideTargets(name)
	local list = {}
	if name == "slots" then
		for i = 1, #state.spells do
			if refs.slots[i] and refs.slots[i].card.Visible then
				table.insert(list, refs.slots[i].card)
			end
		end
	elseif name == "forge" then
		table.insert(list, refs.primary)
	else
		for _, row in ipairs(refs.rows) do
			if row.key == name .. "Id" then
				for _, e in ipairs(row.entries) do
					table.insert(list, e.button)
				end
			end
		end
	end
	return list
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

function Book.setTarget(slot)
	if slot < 1 or slot > #state.spells then
		return
	end
	targetSlot = slot
	ctx.click()
	Book.refresh()
	guide("slot", slot)
end

function Book.init(context)
	ctx = context
	state = context.state
	Art.preload()

	local pg = player:WaitForChild("PlayerGui")
	refs.gui = UI.new("ScreenGui", {
		Name = "SpellsmithSpellbook",
		ResetOnSpawn = false,
		DisplayOrder = 35,
		Enabled = false,
		ScreenInsets = Enum.ScreenInsets.None,
		ClipToDeviceSafeArea = false,
	}, pg)
	local library = sprite(refs.gui, "Library", "library", 0, 0, 1, 1)
	library.Size = UDim2.fromScale(1, 1)
	library.ScaleType = Enum.ScaleType.Crop
	library.Active = true

	refs.safe = UI.new("ScreenGui", {
		Name = "SpellsmithSpellbookControls",
		ResetOnSpawn = false,
		DisplayOrder = 36,
		Enabled = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	}, pg)
	local safeArea = make("Frame", refs.safe, "SafeArea", 0, 0, 1, 1)
	safeArea.Size = UDim2.fromScale(1, 1)

	local shell = make("Frame", safeArea, "BookShell", 0, 0, 2720, 1530)
	shell.AnchorPoint = CENTER
	shell.Position = UDim2.fromScale(0.5, 0.5)
	local shellScale = UI.new("UIScale", {}, shell)
	refs.shell = shell

	-- The Spells Market's open book with its pages left blank, at the same place and size (since 2026-12-11; until
	-- then the Spellbook's own, smaller pages at 95 % of the fit)
	local spread = make("Frame", shell, "Spread", 0, 0, 2720, 1530)
	BookView.skin(make("ImageLabel", spread, "LeftPage", 138, 262, 1268, 1212), "blankLeft")
	BookView.skin(make("ImageLabel", spread, "RightPage", 1406, 262, 1268, 1212), "blankRight")

	-- Portrait single-page parchment backdrop (shown only when screen is taller than wide, e.g. portrait mobile)
	local mobileBg = sprite(shell, "MobileParchment", "stats", 16, 232, 948, 1740)
	mobileBg.Visible = false

	-- Header: gold "Spellbook" calligraphy, spine-centred Forge/Spells tabs, coin purse, Close X
	local header = make("Frame", shell, "Header", 0, 0, 2720, 270)
	local headerScale = UI.new("UIScale", {}, header)
	local titleSpr = sprite(header, "Title", "title", 300, 50, 480, 216)
	-- the tabs hang from the shops' leather band, centred on the spine
	local tabs, tabRail, tabX = BookView.tabStrip(header, TABS, 290, 318)
	for i, name in ipairs(TABS) do
		local tabBtn = tabs[i]
		tabBtn.Name = name .. "Tab"
		tabBtn.Activated:Connect(function()
			if activeTab ~= name then
				activeTab = name
				hovered = nil
				ctx.click()
				Book.refresh()
			end
		end)
		refs.tabs[i] = tabBtn
	end

	local purse = sprite(header, "Purse", "wallet", 2016, 118, 298, 93)
	refs.wallet = words(purse, "Balance", "0", 72, 22, 126, 50, 42, RIGHT, INK)
	local plus = make("TextButton", purse, "CoinInfo", 209, 10, 78, 73) -- the purse's "+": the Coin Shop (since 2026-12-12)
	plus.Text = ""
	plus.Activated:Connect(ctx.openCoinStore)
	local close = sprite(header, "Close", "close", 2347, 109, 107, 109, true)
	close.Modal = true
	close.Activated:Connect(Book.close)

	---------------------------------------------------------------- LEFT PAGE: TAB 1 ("Forge")
	local forgePane = make("Frame", shell, "ForgePane", 382, 342, 920, 1020)
	local forgeScale = UI.new("UIScale", {}, forgePane)
	refs.forgePane = forgePane

	local forgeHeading = words(forgePane, "Heading", "COMBINE RUNES", 0, 2, 920, 32, 24, CENTER_X, INK_PLUM)
	forgeHeading.FontFace = T.Heavy
	sprite(forgePane, "HeadingRule", "flourish", 290, 34, 340, 34)

	local ROW_Y = { 76, 274, 472 }
	for r, category in ipairs(Defs.Categories) do
		local y = ROW_Y[r]
		local row = { key = category.key, entries = {} }
		refs.rows[r] = row

		UI.image("cat_" .. string.lower(category.title), { Position = UDim2.fromOffset(8, y + 2), Size = UDim2.fromOffset(36, 36), ZIndex = 3 }, forgePane)
		local catTitle = words(forgePane, category.title .. "Title", category.title, 54, y, 250, 42, 32, LEFT, INK)
		catTitle.FontFace = T.Title
		row.name = words(forgePane, category.title .. "Chosen", "", 300, y + 6, 610, 34, 25, RIGHT, INK)
		row.name.FontFace = T.Heavy

		for j, def in ipairs(Defs.sorted(category.defs)) do
			local tx = 8 + (j - 1) * 91
			local ty = y + 48
			local holder = make("Frame", forgePane, def.id, tx, ty, 84, 84)
			holder.ZIndex = 3
			local btn = sprite(holder, "Tile", "runeTile", 0, 0, 84, 84, true)
			btn.ZIndex = 3
			local glow = UI.glowBehind(btn, GLOW_GOLD, 12, 0.25)
			glow.Visible = false
			local icon = UI.new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(60, 60), ZIndex = 4 }, btn)
			RuneArt.apply(icon, def)
			local shade = make("Frame", btn, "Shade", 5, 5, 74, 74)
			shade.BackgroundColor3 = Color3.fromRGB(28, 18, 14)
			shade.BackgroundTransparency = 0.45
			shade.ZIndex = 5
			UI.corner(shade, 8)
			local lk = sprite(btn, "Lock", "lock", 52, 44, 28, 38)
			lk.ScaleType = Enum.ScaleType.Fit
			lk.ZIndex = 6

			local entry = { def = def, row = r, button = btn, glow = glow, shade = shade, lock = lk, owned = false, chosen = false }
			btn.MouseEnter:Connect(function()
				hovered = entry
				Book.refresh()
			end)
			btn.MouseLeave:Connect(function()
				if hovered == entry then
					hovered = nil
					Book.refresh()
				end
			end)
			btn.Activated:Connect(function()
				if state.unlocked[def.id] then
					selection[category.key] = def.id
					ctx.click()
					Book.refresh()
					guide("pick", category.key)
				else
					ctx.toast(string.format("Learn %s at the Spells Market  ·  Level %d", def.name, def.level), T.Gold)
				end
			end)
			table.insert(row.entries, entry)
		end

		local rule = make("Frame", forgePane, "Rule" .. r, 8, y + 158, 904, 2)
		rule.BackgroundColor3 = INK
		rule.BackgroundTransparency = 0.78
	end

	-- Formula Trio in 3 ornate octagonal medallions
	local formHead = words(forgePane, "FormulaHead", "SPELL FORMULA", 0, 670, 920, 32, 23, CENTER_X, INK_PLUM)
	formHead.FontFace = T.Heavy
	for i, mx in ipairs({ 76, 368, 660 }) do
		local med = sprite(forgePane, "Formula" .. i, "formulaMedallion", mx, 714, 184, 184)
		med.ZIndex = 3
		local icon = UI.new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromOffset(92, 72), Size = UDim2.fromOffset(82, 82), ZIndex = 4 }, med)
		local name = words(med, "Name", "", 14, 118, 156, 36, 22, CENTER_X, INK)
		name.FontFace = T.Heavy
		name.ZIndex = 4
		refs.formula[i] = { icon = icon, name = name }
	end
	for _, px in ipairs({ 286, 578 }) do
		local plus = words(forgePane, "Plus", "+", px, 768, 56, 72, 60, CENTER_X, Color3.fromRGB(148, 102, 36))
		plus.FontFace = T.Title
	end
	words(forgePane, "Tip", "Pick a target slot on the right page, then click Forge & Equip.", 16, 932, 888, 38, 24, CENTER_X, INK_MUTED)

	---------------------------------------------------------------- LEFT PAGE: TAB 2 ("Spells")
	local spellsPane = make("Frame", shell, "SpellsPane", 382, 342, 920, 1020)
	local spellsScale = UI.new("UIScale", {}, spellsPane)
	spellsPane.Visible = false
	refs.spellsPane = spellsPane

	-- Equal-width filter pills aligned cleanly with the 888 px spell cards below (284*3 + 18*2 = 888)
	local filterBar = make("Frame", spellsPane, "FilterBar", 10, 4, 888, 56)
	local fl = Instance.new("UIListLayout")
	fl.FillDirection = Enum.FillDirection.Horizontal
	fl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	fl.VerticalAlignment = Enum.VerticalAlignment.Center
	fl.SortOrder = Enum.SortOrder.LayoutOrder
	fl.Padding = UDim.new(0, 18)
	fl.Parent = filterBar
	for idx, f in ipairs(FILTERS) do
		local fw = 284
		local btn = UI.new("TextButton", {
			Name = "Filter_" .. f.id,
			Size = UDim2.fromOffset(fw, 54),
			BackgroundColor3 = Color3.fromRGB(232, 214, 176),
			Text = "",
			AutoButtonColor = false,
			LayoutOrder = idx,
			ZIndex = 3,
		}, filterBar)
		UI.corner(btn, 12)
		local st = UI.stroke(btn, Color3.fromRGB(146, 110, 66), 2.5, 0.1)
		local lbl = words(btn, "Label", f.label, 0, 0, fw, 54, 27, CENTER_X, INK)
		lbl.FontFace = T.Title
		lbl.ZIndex = 4
		btn.Activated:Connect(function()
			if spellFilter ~= f.id then
				spellFilter = f.id
				ctx.click()
				Book.refresh()
			end
		end)
		table.insert(refs.filters, { id = f.id, button = btn, stroke = st, label = lbl })
	end

	local scroller = make("ScrollingFrame", spellsPane, "SpellsScroll", 4, 74, 916, 944)
	scroller.ScrollingDirection = Enum.ScrollingDirection.Y
	scroller.ScrollBarThickness = 8
	scroller.ScrollBarImageColor3 = Color3.fromRGB(168, 130, 72)
	scroller.BorderSizePixel = 0
	scroller.CanvasSize = UDim2.fromOffset(0, 400)
	refs.spellsScroll = scroller

	---------------------------------------------------------------- RIGHT PAGE: STRICTLY CENTRED SHOWCASE, STATS, SLOT PICKER & PRIMARY ACTION
	local rightPane = make("Frame", shell, "RightPane", 1418, 342, 920, 1020)
	local rightScale = UI.new("UIScale", {}, rightPane)

	-- Centred eyebrow pill (FORGED SPELL / MY FORGED SPELL / PREMADE SPELL)
	local eyebrowRow = make("Frame", rightPane, "EyebrowRow", 0, 0, 920, 32)
	local el = Instance.new("UIListLayout")
	el.FillDirection = Enum.FillDirection.Horizontal
	el.HorizontalAlignment = Enum.HorizontalAlignment.Center
	el.VerticalAlignment = Enum.VerticalAlignment.Center
	el.Padding = UDim.new(0, 8)
	el.Parent = eyebrowRow
	refs.eyebrowStar = UI.image("orn_sparkle", { Name = "Star", Size = UDim2.fromOffset(24, 24), ScaleType = Enum.ScaleType.Fit, LayoutOrder = 1 }, eyebrowRow)
	refs.eyebrowText = UI.label({
		Name = "Eyebrow",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 30),
		Text = "FORGED SPELL",
		FontFace = T.Heavy,
		TextSize = 23,
		TextColor3 = INK_PLUM,
		LayoutOrder = 2,
	}, eyebrowRow, false)

	-- Centred gothic spell name + centred flourish
	refs.spellName = words(rightPane, "SpellName", "", 24, 34, 872, 76, 64, CENTER_X, INK, GOTHIC)
	refs.spellName.TextTruncate = Enum.TextTruncate.AtEnd
	sprite(rightPane, "NameFlourish", "flourish", 240, 110, 440, 38)

	-- Centred 16:9 ornate framed spell painting (native 560:357 frame aspect preserved!)
	local art = make("ImageLabel", rightPane, "Art", 214, 174, 492, 276)
	art.BackgroundColor3 = Color3.fromRGB(28, 18, 42)
	art.BackgroundTransparency = 0
	art.ScaleType = Enum.ScaleType.Crop
	art.ZIndex = 3
	UI.corner(art, 8)
	refs.art = art
	refs.badge = RuneArt.badge(art, 68)
	local pFrame = sprite(rightPane, "PreviewFrame", "previewFrame", 190, 152, 540, 320)
	pFrame.ZIndex = 6

	-- Centred description (clean 2 lines max)
	refs.desc = words(rightPane, "Desc", "", 48, 480, 824, 62, 26, CENTER_X, INK)
	refs.desc.TextYAlignment = Enum.TextYAlignment.Top

	-- Clean unstretched 3-stat parchment bar (Damage | Cooldown | Mana) + centred Runes line underneath
	local statBar = make("Frame", rightPane, "StatBar", 40, 550, 840, 74)
	statBar.BackgroundColor3 = Color3.fromRGB(238, 222, 186)
	statBar.BackgroundTransparency = 0.08
	statBar.ZIndex = 3
	UI.corner(statBar, 12)
	UI.stroke(statBar, Color3.fromRGB(160, 122, 68), 2, 0.12)

	local function statPill(idx, iconKey, label)
		local colW = 280
		local x0 = (idx - 1) * colW
		if idx > 1 then
			local sep = make("Frame", statBar, "Sep" .. idx, x0, 14, 2, 46)
			sep.BackgroundColor3 = INK
			sep.BackgroundTransparency = 0.78
			sep.ZIndex = 4
		end
		local ico = sprite(statBar, label .. "Icon", iconKey, x0 + 20, 18, 34, 38)
		ico.ScaleType = Enum.ScaleType.Fit
		ico.ZIndex = 4
		local nm = words(statBar, label .. "Name", label, x0 + 62, 8, 200, 24, 20, LEFT, INK_MUTED)
		nm.FontFace = T.Bold
		nm.ZIndex = 4
		local val = words(statBar, label .. "Val", "", x0 + 62, 32, 204, 34, 26, LEFT, INK)
		val.FontFace = T.Heavy
		val.TextTruncate = Enum.TextTruncate.AtEnd
		val.ZIndex = 4
		return val
	end
	refs.statDamage = statPill(1, "Damage", "Damage")
	refs.statCooldown = statPill(2, "Cooldown", "Cooldown")
	refs.statMana = statPill(3, "Mana", "Mana")

	refs.runesLine = words(rightPane, "RunesLine", "", 40, 632, 840, 28, 22, CENTER_X, INK_MUTED)
	refs.runesLine.FontFace = T.Bold

	-- Unmistakable Hotbar Slot Picker (3 slots on Wand, 4 on Staff)
	refs.slotHeader = words(rightPane, "SlotHeader", "CHOOSE TARGET SLOT", 20, 672, 880, 30, 23, CENTER_X, INK_PLUM)
	refs.slotHeader.FontFace = T.Heavy

	local slotRow = make("Frame", rightPane, "SlotRow", 20, 710, 880, 166)
	local slotLayout = Instance.new("UIListLayout")
	slotLayout.FillDirection = Enum.FillDirection.Horizontal
	slotLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	slotLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	slotLayout.SortOrder = Enum.SortOrder.LayoutOrder
	slotLayout.Padding = UDim.new(0, 20)
	slotLayout.Parent = slotRow

	for i = 1, 4 do
		-- Wrapper keeps each slot's background glow out of UIListLayout so it sits strictly behind its own card!
		local wrap = UI.new("Frame", {
			Name = "SlotWrap" .. i,
			Size = UDim2.fromOffset(224, 162),
			BackgroundTransparency = 1,
			ClipsDescendants = false,
			LayoutOrder = i,
			ZIndex = 3,
		}, slotRow)
		local card = UI.new("TextButton", {
			Name = "Slot" .. i,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = Color3.fromRGB(232, 218, 184),
			BackgroundTransparency = 0.15,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 4,
		}, wrap)
		UI.corner(card, 14)
		local st = UI.stroke(card, Color3.fromRGB(152, 118, 76), 1.8, 0.1)
		local glow = UI.glowBehind(card, GLOW_GOLD, 16, 0.28)
		glow.Visible = false

		-- Top banner bar inside each slot card ("✓ TARGET · SLOT 1" in purple/gold when selected!)
		local banner = UI.new("Frame", {
			Name = "Banner",
			Position = UDim2.fromOffset(0, 0),
			Size = UDim2.new(1, 0, 0, 34),
			BackgroundColor3 = Color3.fromRGB(142, 108, 70),
			ZIndex = 5,
		}, card)
		UI.corner(banner, 12)
		-- Flatten bottom edge of top banner cleanly
		local flat = UI.new("Frame", {
			Name = "Flat",
			Position = UDim2.fromOffset(0, 20),
			Size = UDim2.new(1, 0, 0, 14),
			BackgroundColor3 = banner.BackgroundColor3,
			ZIndex = 5,
		}, banner)
		banner:GetPropertyChangedSignal("BackgroundColor3"):Connect(function()
			flat.BackgroundColor3 = banner.BackgroundColor3
		end)
		local bannerText = UI.label({
			Name = "Text",
			Size = UDim2.fromScale(1, 1),
			Text = "SLOT " .. i,
			FontFace = T.Heavy,
			TextSize = 18,
			TextColor3 = GOLD_TEXT,
			ZIndex = 6,
		}, banner, false)

		local frame = UI.new("ImageLabel", {
			Name = "Frame",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 42),
			Size = UDim2.fromOffset(82, 82),
			ZIndex = 5,
		}, card)
		Art.skin(frame, "runeTile")
		local icon = UI.new("ImageLabel", {
			Name = "Icon",
			BackgroundTransparency = 1,
			AnchorPoint = CENTER,
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(60, 60),
			ScaleType = Enum.ScaleType.Crop,
			ZIndex = 6,
		}, frame)
		UI.corner(icon, 8)
		local modBadge = RuneArt.badge(icon, 22)
		local empty = UI.label({
			Name = "Empty",
			Size = UDim2.fromScale(1, 1),
			Text = "+",
			FontFace = T.Title,
			TextSize = 44,
			TextColor3 = INK_MUTED,
			ZIndex = 6,
		}, frame, false)

		local cap = UI.label({
			Name = "Caption",
			Position = UDim2.new(0, 8, 0, 128),
			Size = UDim2.new(1, -16, 0, 28),
			Text = "Empty",
			FontFace = T.Bold,
			TextSize = 18,
			TextColor3 = INK_MUTED,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 6,
		}, card, false)

		card.Activated:Connect(function()
			Book.setTarget(i)
		end)
		refs.slots[i] = {
			wrap = wrap, card = card, stroke = st, glow = glow,
			banner = banner, bannerText = bannerText,
			frame = frame, icon = icon, modBadge = modBadge, empty = empty, caption = cap,
		}
	end

	-- Single grand centred Primary Action Button (native 460:109 aspect -> 516x122, zero stretch, no Test Spell button!)
	local primary = sprite(rightPane, "Primary", "btnGold", 202, 892, 516, 122, true)
	primary.ZIndex = 4
	refs.primary = primary
	local primaryRow = make("Frame", primary, "Content", 28, 12, 460, 98)
	primaryRow.ZIndex = 5
	local pl = Instance.new("UIListLayout")
	pl.FillDirection = Enum.FillDirection.Horizontal
	pl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	pl.VerticalAlignment = Enum.VerticalAlignment.Center
	pl.SortOrder = Enum.SortOrder.LayoutOrder
	pl.Padding = UDim.new(0, 12)
	pl.Parent = primaryRow
	refs.primaryLock = sprite(primaryRow, "PrimaryLock", "lock", 0, 0, 32, 44)
	refs.primaryLock.ScaleType = Enum.ScaleType.Fit
	refs.primaryLock.LayoutOrder = 1
	refs.primaryLock.Visible = false
	refs.primaryLock.ZIndex = 6
	refs.primaryText = UI.label({
		Name = "Caption",
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 64),
		Text = "FORGE & EQUIP  →  SLOT 1",
		FontFace = T.Title,
		TextSize = 31,
		TextColor3 = T.ButtonInk,
		LayoutOrder = 2,
		ZIndex = 6,
	}, primaryRow, false)
	refs.primaryGlow = UI.glowBehind(primary, T.Gold, 18, 0.15)
	refs.primaryGlow.Visible = false
	TweenService:Create(refs.primaryGlow, TweenInfo.new(0.75, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { ImageTransparency = 0.72 }):Play()
	primary.Activated:Connect(function()
		local cfg, isOwned = currentPreview()
		if not isOwned then
			return
		end
		ctx.saveSpell(targetSlot, cfg)
		guide("forged")
		if activeTab == "Forge" then
			Book.close()
		else
			Book.refresh()
		end
	end)

	-- Studio-only DEV unlock button neatly below the book spine
	local devBtn
	if RunService:IsStudio() then
		devBtn = make("TextButton", shell, "DevUnlock", SPINE_X - 140, 1466, 280, 44)
		devBtn.Text = "DEV: unlock all"
		devBtn.Font = SERIF
		devBtn.TextSize = 28
		devBtn.TextColor3 = GOLD_TEXT
		devBtn.Activated:Connect(function()
			ctx.devUnlockAll()
		end)
	end

	-- Responsive layout: generous breathing margin on desktop/landscape + clean single-page stack on portrait mobile!
	local function layout()
		local size = safeArea.AbsoluteSize
		if size.X <= 0 or size.Y <= 0 then
			return
		end
		local portrait = size.X < size.Y
		spread.Visible = not portrait
		mobileBg.Visible = portrait
		tabRail.Visible = not portrait
		if devBtn then
			devBtn.Visible = not portrait
		end

		if portrait then
			local w, h = 980, 2060
			shell.Size = UDim2.fromOffset(w, h)
			shellScale.Scale = math.min((size.X - 16) / w, (size.Y - 16) / h)
			headerScale.Scale = 0.56
			place(header, 0, 8, 1750, 260)
			BookView.placeTitle(titleSpr, 480, 216, 30, 10, size.X, shellScale.Scale, false)
			refs.tabs[1].Position = UDim2.fromOffset(560, 46)
			refs.tabs[2].Position = UDim2.fromOffset(876, 46)
			place(purse, 1210, 62, 298, 93)
			place(close, 1554, 54, 105, 106)
			place(mobileBg, 16, 166, 948, 1878)
			forgeScale.Scale = 0.88
			spellsScale.Scale = 0.88
			rightScale.Scale = 0.88
			place(forgePane, 85, 196, 920, 1020)
			place(spellsPane, 85, 196, 920, 960)
			scroller.Size = UDim2.fromOffset(916, 860)
			place(rightPane, 85, 1116, 920, 1020)
		else
			local w, h = 2720, 1530
			shell.Size = UDim2.fromOffset(w, h)
			-- the same fit as the Spells Market's book
			shellScale.Scale = math.min(size.X / w, size.Y / h)
			headerScale.Scale = 1
			place(header, 0, 0, 2720, 270)
			BookView.placeTitle(titleSpr, 480, 216, 300, 50, size.X, shellScale.Scale, UI.phone()) -- on its side on phones
			refs.tabs[1].Position = UDim2.fromOffset(tabX, 150)
			refs.tabs[2].Position = UDim2.fromOffset(tabX + 318, 150)
			place(purse, 2016, 118, 298, 93)
			place(close, 2347, 109, 107, 109)
			forgeScale.Scale = 1
			spellsScale.Scale = 1
			rightScale.Scale = 1
			place(forgePane, 362, 342, 920, 1020)
			place(spellsPane, 362, 342, 920, 1020)
			scroller.Size = UDim2.fromOffset(916, 944)
			place(rightPane, 1460, 342, 920, 1020)
		end
	end
	safeArea:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()

	UserInputService.InputBegan:Connect(function(input, processed)
		if isOpen and not processed and (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB) then
			Book.close()
		end
	end)

	Book.refresh()
end

return Book
