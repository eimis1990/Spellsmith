-- The Spells Market at the Spell Merchant: runes and ready spells for coins, in four tabs. A rune is owned for good
-- and combined in the Spellbook; a ready spell is bought whole and goes into a slot of the wand or staff in hand.
-- The server owns the purse, the levels and what is owned (ProgressionService.buy); this only asks it and redraws from
-- the snapshots it sends back. MarketBookView lays out the owner's illustrated book and RuneArt fills its frames.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local Input = game:GetService("UserInputService")
local Prompts = game:GetService("ProximityPromptService")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Spellsmith")
local Config = require(Shared:WaitForChild("Config"))
local Defs = require(Shared:WaitForChild("SpellDefinitions"))
local Factory = require(Shared:WaitForChild("SpellFactory"))
local UI = require(script.Parent.UIKit)
local View = require(script.Parent.MarketBookView)
local RuneArt = require(script.Parent.RuneArt)
local Reveal = require(script.Parent.ItemReveal)
local T = UI.Theme

local SpellMarket = {}
local player = Players.LocalPlayer
local TABS = { "Spells", "Elements", "Behaviors", "Modifiers" } -- each sells one kind: its name without the "s"
local lists, rows = {}, 0 -- the shelves by tab, in shop order; rows: the longest
for _, name in TABS do
	lists[name] = Defs.byKind(string.sub(name, 1, -2))
	rows = math.max(rows, #lists[name])
end
local NO_WAND = "Buy your first wand at Wands & Staffs"

local ctx, state, view, close
local tab, selected = "Spells", 1
local lastSelection = {} -- per tab, while the shop is open
local pictures, connections = {}, {}
local step -- the tutorial's step in the last snapshot

local function owned(def)
	if def.category == "Spell" then
		return table.find(state.readySpells, def.id) ~= nil
	end
	return state.unlocked[def.id] == true
end

-- What the server would sell now (it checks again): not owned, at the player's level, within the purse, and only to a
-- player who has a wand or staff.
local function buyable(def)
	return not owned(def) and state.level >= def.level and state.coins >= def.price and state.item ~= nil
end

local function firstBuyable(name)
	for i, def in lists[name] do
		if buyable(def) then
			return i
		end
	end
	return nil
end

-- The slot of the item in hand that holds this ready spell, or nil.
local function slotOf(id)
	for i = 1, #state.spells do
		if state.spells[i] and state.spells[i].SpellId == id then
			return i
		end
	end
	return nil
end

-- Where Equip puts a ready spell: the first empty slot of the item in hand, else the selected one (as the forge does).
local function equipSlot()
	for i = 1, #state.spells do
		if not state.spells[i] then
			return i
		end
	end
	return state.slot
end

-- What the button says for an entry, and what pressing it does (nil: nothing, the words only inform), and whether the
-- player is short of coins for it (the button then looks shut, and opens the Coin Shop).
local function action(def)
	if owned(def) and def.category ~= "Spell" then
		return "Owned  ·  open the forge", function()
			close()
			ctx.openSpellbook(def.id)
		end
	elseif owned(def) then
		local slot = slotOf(def.id)
		if not state.item then
			return NO_WAND
		elseif slot then
			return "In slot " .. slot
		end
		local target = equipSlot()
		return "Equip to slot " .. target, function()
			ctx.market("equip", def.id, target)
			ctx.sound("equip")
		end
	elseif state.level < def.level then
		return "Reaches level " .. def.level
	elseif not state.item then
		return NO_WAND
	elseif state.coins < def.price then
		return "Need " .. UI.number(def.price - state.coins) .. " more coins", ctx.openCoinStore, true
	end
	return "Buy  ·  " .. UI.number(def.price) .. " coins", function()
		ctx.market("buy", def.category, def.id)
	end
end

local function factor(value)
	return string.format("×%.2f", value or 1)
end

-- A behavior's reach in words, from whichever shape fields it has (Defs.Behaviors), so new behaviors read too.
local SHAPE = {
	{ "count", "%d bolts" }, { "spread", "%g° fan" }, { "drops", "%d drops" }, { "width", "%g wide" }, { "length", "%g long" },
	{ "radius", "radius %g" }, { "range", "range %g" }, { "duration", "%g s" }, { "delay", "after %g s" },
}
local function shape(b)
	local parts = {}
	for _, field in SHAPE do
		if b[field[1]] then
			table.insert(parts, string.format(field[2], b[field[1]]))
		end
	end
	return table.concat(parts, "  ·  ")
end

local function status(element)
	local s = element.status
	if not s then
		return "None"
	end
	local name = string.upper(string.sub(s.kind, 1, 1)) .. string.sub(s.kind, 2)
	return if s.duration then string.format("%s  ·  %g s", name, s.duration)
		elseif s.distance then string.format("%s  ·  %g studs", name, s.distance)
		else name
end

-- The numbers shown for an entry, a { name, value } a row: an element's factors and status, a behavior's damage,
-- cooldown, mana and shape, a modifier's three factors, a ready spell's damage, cooldown and mana as the forge shows
-- them and its three runes. What it does is the description above them.
local function facts(def, spell)
	if spell then
		return {
			{ "Damage", (spell.damageText:gsub("%s+", " ")) },
			{ "Cooldown", string.format("%g s", math.floor(Config.cooldown(spell, state.item) * 100 + 0.5) / 100) },
			{ "Mana", tostring(spell.mana) },
			{ "Runes", spell.element.name .. " + " .. spell.behavior.name .. " + " .. spell.modifier.name },
		}
	elseif def.category == "Element" then
		return { { "Damage", factor(def.damageMult) }, { "Mana", factor(def.manaMult) }, { "Speed", factor(def.speedMult) }, { "Status", status(def) } }
	elseif def.category == "Behavior" then
		return { { "Damage", Factory.hits(def, def.damage) }, { "Cooldown", string.format("%g s", def.cooldown) }, { "Mana", tostring(def.mana) }, { "Shape", shape(def) } }
	end
	return { { "Damage", factor(def.damageMult) }, { "Mana", factor(def.manaMult) }, { "Cooldown", factor(def.cooldownMult) } }
end

local function draw()
	View.paintTabs(view.tabs, table.find(TABS, tab), view.tabW)
	view.wallet.Text = UI.number(state.coins)
	local list = lists[tab]
	for i, row in view.rows do
		local def, pic = list[i], pictures[i]
		row.button.Visible = def ~= nil
		-- the tutorial's rune step: the runes the player can buy now glow (Frost, Burst and Chain for a new player)
		pic.glow.Visible = def ~= nil and state.tutorial == "rune" and def.category ~= "Spell" and buyable(def)
		if def then
			local have, locked = owned(def), state.level < def.level
			local spell = def.category == "Spell" and Factory.build({ SpellId = def.id }) or nil
			row.button.Name = def.id
			row.words.FontFace = UI.Theme.Title
			row.words.TextSize = if #def.name > 14 then 28 else 31
			row.words.Text = def.name
			View.skin(row.button, if i == selected then "chosen" elseif locked and not have then "locked" else "normal")
			row.seal.Visible = locked and not have
			row.required.Text = "Req.\nLevel " .. def.level
			row.words.Size = UDim2.fromOffset(if row.seal.Visible then 309 else 392, 46)
			row.status.Text = if have then "Owned" elseif locked then "Level " .. def.level else UI.number(def.price) .. " coins"
			row.status.TextColor3 = Color3.fromRGB(71, 44, 26)
			pic.icon.Visible, pic.art.Visible = spell == nil, spell ~= nil
			if spell then
				RuneArt.show(pic.art, spell, false, true)
			else
				RuneArt.apply(pic.icon, def)
			end
			pic.lock.Parent = if spell then pic.art else pic.icon
			pic.lock.Visible = not have and locked
		end
	end

	local def = list[selected]
	local spell = def.category == "Spell" and Factory.build({ SpellId = def.id }) or nil
	view.picture.Visible, view.art.Visible = spell == nil, spell ~= nil
	if spell then
		RuneArt.show(view.art, spell, false, true) -- nameless: the name is beside it
	else
		RuneArt.apply(view.picture, def)
	end
	-- "READY SPELL · TIER V ULTIMATE", "· TIER VI MYTHIC" (SpellFactory's names for the tiers)
	view.tier.Text = string.upper(if spell then "Ready spell · Tier " .. (Factory.TIER_NAMES[spell.tier] or tostring(spell.tier))
		.. (Factory.TIER_TITLES[spell.tier] and (" " .. Factory.TIER_TITLES[spell.tier]) or "") else def.category .. " rune")
	view.detail.TierStar.Visible = spell ~= nil
	if spell then -- the star follows the heading, however long its tier makes it
		local width = game:GetService("TextService"):GetTextSize(view.tier.Text, view.tier.TextSize, view.tier.Font, Vector2.new(1000, 200)).X
		view.detail.TierStar.Position = UDim2.fromOffset(math.min(10 + width + 14, 540), 15)
	end
	view.itemName.Text = def.name
	local initial = string.sub(def.name,1,1)
	View.skin(view.capital, if initial == "B" then "capitalB" else "stats")
	view.initial.Text = if initial == "B" then "" else initial
	view.remainder.Text = string.sub(def.name,2)
	view.remainder.TextSize = if #def.name > 14 then 82 else 100

	view.blurb.Text = if def.blurb ~= "" then def.blurb else def.unlockBlurb or ""
	local numbers = facts(def, spell)
	for i, fact in view.facts do
		fact.row.Visible = numbers[i] ~= nil
		if numbers[i] then
			local key, value = numbers[i][1], numbers[i][2]
			fact.name.Text, fact.value.Text = key, value
			View.skin(fact.icon, if key == "Damage" or key == "Mana" or key == "Cooldown" then key else "Runes")
			fact.value.TextSize = if #value > 37 then 28 elseif #value > 19 then 33 else 40
		end
	end
	local item = state.item
	view.note.Text = if not spell then "Combine runes into spells in your Spellbook."
		elseif item and item.damage ~= 1 then string.format("Damage ×%.2f with %s", item.damage, item.name)
		else ""
	local text, press, short = action(def)
	view.buy.Interactable = press ~= nil
	View.skin(view.buy, if press and not short then "buy" else "disabled")
	view.latch.Visible = (press == nil or short) and not owned(def)
	view.actionText.TextColor3 = if press and not short then T.ButtonInk else T.GoldLight
	view.actionText.FontFace = UI.Theme.Title
	view.actionText.TextSize = if #text > 25 then 29 else 39
	view.actionText.Text = string.upper(text)
end

local function selectTab(nextTab)
	if tab == nextTab then
		return
	end
	lastSelection[tab] = selected
	tab, selected = nextTab, lastSelection[nextTab] or firstBuyable(nextTab) or 1
	draw()
end

close = function()
	if not view then
		return
	end
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(pictures)
	View.destroy(view) -- gives back the prompts, walking and the gamepad's selection
	view = nil
end

-- Opens on a tab ("Spells", "Elements", "Behaviors" or "Modifiers") at the entry with selectId; by default the last
-- tab. A tab shows the first entry the player can buy until another is picked. In the tutorial's rune step: Elements,
-- at the rune to buy (Frost).
function SpellMarket.open(tabName, selectId)
	if view then
		return
	end
	ctx.interrupt() -- no held cast, no forge underneath
	table.clear(lastSelection)
	tab = tabName or (if state.tutorial == "rune" then "Elements" else tab)
	selected = firstBuyable(tab) or 1
	for i, def in lists[tab] do
		if def.id == selectId then
			selected = i
		end
	end
	view = View.new(rows, TABS)
	for i, row in view.rows do
		local icon = UI.new("ImageLabel", { Name = "Rune", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, row.thumbnail)
		UI.new("UIAspectRatioConstraint", { AspectRatio = 1 }, icon)
		local art = UI.new("ImageLabel", { Name = "Spell", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop }, row.thumbnail)
		UI.new("UIAspectRatioConstraint", { AspectRatio = 16 / 9 }, art)
		UI.corner(art, 6)
		local lock = UI.new("ImageLabel", { Name = "Lock", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1.12, 1.12), Size = UDim2.fromScale(0.5, 0.5), ZIndex = 5 }, icon)
		View.skin(lock, "lock")
		lock.ScaleType = Enum.ScaleType.Fit
		-- inside the row, under its words: it shows on the selected row too
		local glow = UI.image("glow_soft", { Name = "Glow", Size = UDim2.fromScale(1, 1), ImageColor3 = T.Gold, ImageTransparency = 0.5, ZIndex = 0 }, row.button, 10)
		TweenService:Create(glow, TweenInfo.new(0.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { ImageTransparency = 0.85 }):Play()
		pictures[i] = { icon = icon, art = art, lock = lock, glow = glow }
		row.button.Activated:Connect(function()
			if selected ~= i then
				selected = i
				draw()
			end
		end)
	end
	for i, name in TABS do
		view.tabs[i].Activated:Connect(function()
			selectTab(name)
		end)
	end
	view.buy.Activated:Connect(function()
		local _, press = action(lists[tab][selected])
		if press then
			press()
		end
	end)
	view.close.Activated:Connect(close)
	view.coinInfo.Activated:Connect(ctx.openCoinStore)
	if view.dev then
		view.devReset.Activated:Connect(function() ctx.market("devReset") end)
		view.devCoins.Activated:Connect(function() ctx.market("devCoins") end)
		view.devUnlock.Activated:Connect(ctx.devUnlockAll)
	end
	table.insert(connections, Input.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB then
			close()
		end
	end))
	draw()
	if Input:GetLastInputType() == Enum.UserInputType.Gamepad1 then
		GuiService.SelectedObject = view.rows[selected].button
	end
end

-- The Buy button while the shop is open: the tutorial points at it (Tutorial.luau).
function SpellMarket.buyTarget()
	return view and view.buy
end

function SpellMarket.isOpen()
	return view ~= nil
end

-- Called when the server sends new state. The first rune of the tutorial closes the shop (behind its reveal), so the
-- forge step's banner is there when the reveal is put away.
function SpellMarket.refresh()
	if view and step == "rune" and state.tutorial == "forge" then
		close()
	elseif view then
		draw()
	end
	step = state.tutorial
end

function SpellMarket.init(context)
	ctx, state = context, context.state
	step = state.tutorial
	Prompts.PromptTriggered:Connect(function(prompt)
		-- not under a reveal: the tutorial's first rune closes the shop behind it, and the prompts come back at once
		if prompt.Name == "SpellMarketPrompt" and prompt:FindFirstAncestor("Spell Merchant") and not Reveal.active() then
			SpellMarket.open()
		end
	end)
	player.CharacterRemoving:Connect(close)
end

return SpellMarket
