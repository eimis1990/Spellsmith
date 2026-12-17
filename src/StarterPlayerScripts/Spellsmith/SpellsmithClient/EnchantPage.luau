-- The Wizard Gear window's Enchant tab (wiki/concepts/gear-and-enchanting.md, since 2026-12-16), after the owner's
-- "Rune Forge" reference: the live slots on the left, the chosen slot's item turning over two counter-turning magic
-- circles in the middle with its level ("+7 → +8"), its look and how far the next look is, and on the right what the
-- next level adds (every stat before and after, the gain in green), what it costs in essence and coins (red when short)
-- and the Enchant button. An enchantment always succeeds; the server's "enchanted" event sets off the celebration (a
-- flash, sparkles, the item's pop, the new numbers in green), bigger with the new look's name when one is reached.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))
local UI = require(script.Parent.UIKit)
local WindowKit = require(script.Parent.WindowKit)
local ShopArt = require(script.Parent.ShopArt)
local GearInfo = require(script.Parent.GearInfo)
local ItemView = require(script.Parent.ItemView)
local MagicCircles = require(script.Parent.MagicCircles)
local T = UI.Theme

local EnchantPage = {}

local CENTER = Vector2.new(0.5, 0.5)
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right
local GREEN = Color3.fromRGB(130, 236, 120)
local RED = Color3.fromRGB(255, 110, 110)
local VIOLET = Color3.fromRGB(176, 130, 255)
local LIST_W, FORGE_X, FORGE_W, PANE_X = 330, 346, 520, 882

local ctx, opts, page
local chosen = nil -- the slot key shown
local cards = {}
local forge = {}
local pane = {}
local waiting = 0 -- os.clock() until which the button shows "..." (a request on its way)
local spin = 0

local function tween(object, seconds, goal, style, direction)
	return WindowKit.tween(object, seconds, goal, style)
end

---------------------------------------------------------------- the list of slots

local function makeCard(y, key)
	local h = 100
	local holder = UI.new("Frame", { Name = key, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(LIST_W, h), ZIndex = 3 }, page)
	local glow = UI.image("glow_soft", { Name = "Glow", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 34, 1, 34),
		ImageColor3 = T.Gold, ImageTransparency = 1, ZIndex = 2 }, holder, 24)
	local plate = WindowKit.plate(holder, { Size = UDim2.fromOffset(LIST_W, h), ZIndex = 3 }, "row", true)
	local tile = WindowKit.plate(holder, { Name = "Tile", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(78, 78), ZIndex = 4 }, "tile")
	local picture = UI.new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.54),
		Size = UDim2.fromScale(0.78, 0.78), ZIndex = 5 }, tile)
	local lock = UI.new("ImageLabel", { Name = "Padlock", BackgroundTransparency = 1, Image = ShopArt.padlock, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.fromScale(0.56, 0.56), ZIndex = 7, Visible = false }, tile)
	local label = UI.label({ Name = "Slot", Position = UDim2.fromOffset(104, 16), Size = UDim2.fromOffset(150, 18), Text = "", FontFace = T.Heavy, TextSize = 15,
		TextColor3 = T.Muted, TextXAlignment = LEFT, ZIndex = 6 }, holder, 1)
	local name = UI.title({ Name = "ItemName", Position = UDim2.fromOffset(104, 36), Size = UDim2.fromOffset(150, 30), Text = "", TextSize = 23, TextXAlignment = LEFT, ZIndex = 6 }, holder, 2)
	WindowKit.fitText(name, 23)
	local look = UI.label({ Name = "Look", Position = UDim2.fromOffset(104, 66), Size = UDim2.fromOffset(150, 20), Text = "", FontFace = T.Heavy, TextSize = 16,
		TextColor3 = T.Lilac, TextXAlignment = LEFT, ZIndex = 6 }, holder, 1.2)
	local level = UI.title({ Name = "Level", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(62, 44), Text = "+0",
		TextSize = 34, TextXAlignment = RIGHT, ZIndex = 6 }, holder, 2.2)
	local dot = UI.new("Frame", { Name = "Ready", AnchorPoint = CENTER, Position = UDim2.new(1, -12, 0, 12), Size = UDim2.fromOffset(20, 20), BackgroundColor3 = T.Danger,
		Visible = false, ZIndex = 9 }, holder)
	UI.corner(dot, UDim.new(0.5, 0))
	UI.stroke(dot, Color3.new(1, 1, 1), 2, 0)
	UI.label({ Size = UDim2.fromScale(1, 1), Text = "!", FontFace = T.Heavy, TextSize = 15, TextColor3 = Color3.new(1, 1, 1), ZIndex = 10 }, dot, false)
	local scale = UI.new("UIScale", {}, holder)
	plate.MouseEnter:Connect(function()
		tween(scale, 0.15, { Scale = 1.03 }, Enum.EasingStyle.Back)
	end)
	plate.MouseLeave:Connect(function()
		tween(scale, 0.15, { Scale = 1 })
	end)
	local card = { key = key, holder = holder, plate = plate, tile = tile, picture = picture, lock = lock, label = label, name = name, look = look,
		level = level, dot = dot, glow = glow }
	plate.Activated:Connect(function()
		local slot = GearInfo.slot(ctx.state, key)
		if slot and not slot.locked then
			ctx.sound("click")
			EnchantPage.choose(key)
		elseif slot then
			ctx.toast(slot.label .. ": " .. slot.lockText, T.GoldLight)
		end
	end)
	return card
end

local function cardPicture(card, slot)
	local key = (slot.kind or "") .. ":" .. tostring(slot.id) .. ":" .. tostring(slot.locked)
	if card.pictureKey == key then
		return
	end
	card.pictureKey = key
	if card.view then
		card.view.destroy()
		card.view = nil
	end
	card.picture.Image = ""
	card.picture.ImageColor3 = Color3.new(1, 1, 1)
	card.picture.ImageTransparency = 0
	if slot.locked then
		card.picture.Image = ShopArt.slotWeapon
		card.picture.ImageColor3 = Color3.fromRGB(58, 50, 78)
	elseif slot.kind == "weapon" and slot.id then
		card.view = ItemView.weapon(card.picture, slot.id, "bare", 0, math.rad(-42))
	elseif slot.kind == "cape" and slot.cape then
		card.picture.Image = ShopArt.capeTint
		card.picture.ImageColor3 = slot.cape.color:Lerp(Color3.new(1, 1, 1), 0.15)
	else
		card.picture.Image = if slot.kind == "cape" then ShopArt.slotCape else ShopArt.slotWeapon
		card.picture.ImageTransparency = 0.55
	end
end

local function layoutList()
	local slots = GearInfo.slots(ctx.state)
	local keys = {}
	for _, slot in slots do
		table.insert(keys, slot.key)
	end
	local sig = table.concat(keys, ",")
	if sig == forge.listSig then
		return slots
	end
	forge.listSig = sig
	for _, card in cards do
		if card.view then
			card.view.destroy()
		end
		card.holder:Destroy()
	end
	cards = {}
	for i, key in ipairs(keys) do
		cards[key] = makeCard((i - 1) * 114, key)
	end
	-- the rule, under the list
	if not forge.rule then
		forge.rule = UI.label({ Name = "Rule", Position = UDim2.fromOffset(6, 0), Size = UDim2.fromOffset(LIST_W - 12, 96), Text = "", FontFace = T.Bold, TextSize = 17,
			TextColor3 = T.Muted, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 4 }, page, 1)
		forge.rule.Text = "An enchantment stays with its slot when a better wand, staff or cape goes in. Every enchant succeeds."
	end
	forge.rule.Position = UDim2.fromOffset(6, #keys * 114 + 8)
	return slots
end

local function paintList(slots)
	for _, slot in slots do
		local card = cards[slot.key]
		if card then
			local on = slot.key == chosen
			card.glow.ImageTransparency = if on then 0.35 else 1
			card.plate.ImageColor3 = if slot.locked then Color3.fromRGB(140, 128, 160) elseif on then Color3.fromRGB(255, 240, 214) else Color3.new(1, 1, 1)
			WindowKit.setPlate(card.tile, if on then "hot" else "tile")
			card.lock.Visible = slot.locked == true
			card.label.Text = string.upper(slot.label) .. (if slot.inHand then "  ·  IN HAND" else "")
			cardPicture(card, slot)
			local look, color = GearInfo.look(slot.level)
			if slot.locked then
				card.name.Text = slot.label
				card.name.TextTransparency = 0.35
				card.look.Text = slot.lockText
				card.look.TextColor3 = T.Muted
				card.level.Text = ""
				card.dot.Visible = false
			else
				card.name.TextTransparency = 0
				card.name.Text = if slot.kind == "weapon" then (slot.item and slot.item.name or "Empty") else (slot.cape and slot.cape.name or "No cape")
				card.look.Text = if slot.level > 0 then look else "Not enchanted"
				card.look.TextColor3 = color or T.Muted
				card.level.Text = "+" .. slot.level
				local stroke = card.level:FindFirstChildOfClass("UIGradient")
				if stroke then
					stroke.Color = if color then ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.5), color) else ColorSequence.new(T.GoldLight, T.GoldDeep)
				end
				local _, _, ok = GearInfo.next(ctx.state, slot)
				card.dot.Visible = ok
			end
		end
	end
end

---------------------------------------------------------------- the forge in the middle

local function buildForge()
	local frame = UI.new("Frame", { Name = "Forge", BackgroundTransparency = 1, Position = UDim2.fromOffset(FORGE_X, 0), Size = UDim2.fromOffset(FORGE_W, opts.height), ZIndex = 3 }, page)
	forge.frame = frame
	local cx, cy = FORGE_W / 2, 232
	local rig = UI.new("Frame", { Name = "Circle", BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(470, 470), ZIndex = 3 }, frame)
	forge.rig = rig
	forge.rigScale = UI.new("UIScale", {}, rig)
	forge.glow = UI.image("glow_round", { Name = "Glow", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(470, 470), ImageColor3 = VIOLET,
		ImageTransparency = 0.55, ZIndex = 3 }, rig)
	local d = MagicCircles.DESIGNS.astral
	forge.outer = UI.new("ImageLabel", { Name = "Outer", BackgroundTransparency = 1, Image = d.outer, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(440, 440), ImageColor3 = T.Gold, ImageTransparency = 0.3, ZIndex = 4 }, rig)
	forge.inner = UI.new("ImageLabel", { Name = "Inner", BackgroundTransparency = 1, Image = d.inner, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(286, 286), ImageColor3 = Color3.fromRGB(210, 180, 255), ImageTransparency = 0.25, ZIndex = 4 }, rig)
	forge.host = UI.new("Frame", { Name = "Item", BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(300, 300), ZIndex = 6 }, frame)
	forge.pop = UI.new("UIScale", {}, forge.host)
	forge.empty = UI.new("ImageLabel", { Name = "Empty", BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(200, 200),
		ImageTransparency = 0.5, ZIndex = 6, Visible = false }, forge.host)
	forge.burst = UI.new("Frame", { Name = "Burst", BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromOffset(cx, cy), Size = UDim2.fromOffset(10, 10), ZIndex = 12 }, frame)
	-- "+7 → +8", the look and the pips
	local levels = UI.new("Frame", { Name = "Levels", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(cx, 462), Size = UDim2.fromOffset(FORGE_W, 64), ZIndex = 6 }, frame)
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder }, levels)
	forge.from = UI.title({ Name = "From", LayoutOrder = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 56), Text = "+0", TextSize = 46, ZIndex = 6 }, levels, 2.5)
	forge.arrow = UI.label({ Name = "Arrow", LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 56), Text = "→", FontFace = T.Heavy, TextSize = 42,
		TextColor3 = T.Gold, ZIndex = 6 }, levels, 2)
	forge.to = UI.title({ Name = "To", LayoutOrder = 3, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 60), Text = "+1", TextSize = 56, ZIndex = 6 }, levels, 3)
	forge.toScale = UI.new("UIScale", {}, forge.to)
	forge.look = UI.label({ Name = "Look", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(cx, 528), Size = UDim2.fromOffset(FORGE_W, 26), Text = "",
		FontFace = T.Heavy, TextSize = 21, TextColor3 = T.Lilac, ZIndex = 6 }, frame, 1.6)
	forge.pips = UI.new("Frame", { Name = "Pips", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(cx, 562), Size = UDim2.fromOffset(FORGE_W, 30), ZIndex = 6 }, frame)
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, forge.pips)
	forge.pipList = {}
	for i = 1, 5 do
		local pip = UI.image("orn_gem", { Name = "Pip" .. i, LayoutOrder = i, Size = UDim2.fromOffset(26, 26), ZIndex = 6 }, forge.pips)
		forge.pipList[i] = pip
	end
end

-- The item over the forge's circles, wearing the enchant aura of its slot's level (since 2026-12-16): after an enchant
-- it is drawn again with the next level's aura.
local function forgeItem(slot)
	local key = (slot.kind or "") .. ":" .. tostring(slot.id) .. ":" .. tostring(slot.level)
	if forge.itemKey == key and forge.view then
		return
	end
	forge.itemKey = key
	if forge.view then
		forge.view.destroy()
		forge.view = nil
	end
	forge.empty.Visible = false
	if slot.kind == "weapon" and slot.id then
		local pair = Config.Enchant.colors[slot.id]
		forge.view = ItemView.weapon(forge.host, slot.id, "bare", 0.9, nil,
			pair and { level = slot.level or 0, c1 = pair[1], c2 = pair[2] } or nil)
	elseif slot.kind == "cape" and slot.cape then
		forge.view = ItemView.cape(forge.host, true,
			{ level = slot.level or 0, c1 = slot.cape.color, c2 = slot.cape.accent or slot.cape.color })
		if not forge.view then -- the cape is not on the wizard yet (just put on): its picture until it is
			forge.empty.Visible = true
			forge.empty.Image = ShopArt.capeTint
			forge.empty.ImageColor3 = slot.cape.color
			forge.empty.ImageTransparency = 0
			forge.itemKey = nil
		end
	end
	if not forge.view and not forge.empty.Visible then
		forge.empty.Visible = true
		forge.empty.Image = if slot.kind == "cape" then ShopArt.slotCape else ShopArt.slotWeapon
		forge.empty.ImageColor3 = Color3.new(1, 1, 1)
		forge.empty.ImageTransparency = 0.5
	end
end

local function paintForge(slot)
	forgeItem(slot)
	local _, color, nextAt, nextName = GearInfo.look(slot.level)
	local nextLevel = math.min(Config.Enchant.max, slot.level + 1)
	local _, toColor = GearInfo.look(nextLevel)
	local tint = toColor or VIOLET
	forge.glow.ImageColor3 = tint
	forge.inner.ImageColor3 = tint:Lerp(Color3.new(1, 1, 1), 0.4)
	forge.outer.ImageColor3 = (color or T.Gold):Lerp(T.Gold, 0.5)
	local max = slot.level >= Config.Enchant.max
	forge.from.Text = "+" .. slot.level
	forge.arrow.Visible = not max
	forge.to.Visible = true
	forge.to.Text = if max then "MAX" else "+" .. nextLevel
	local grad = forge.to:FindFirstChildOfClass("UIGradient")
	if grad then
		grad.Color = ColorSequence.new(tint:Lerp(Color3.new(1, 1, 1), 0.55), tint)
	end
	local fromGrad = forge.from:FindFirstChildOfClass("UIGradient")
	if fromGrad then
		local c = color or Color3.fromRGB(170, 160, 190)
		fromGrad.Color = ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.5), c)
	end
	forge.from.Visible = not max
	-- the look: where this enchant takes it, and how far the next one is
	local nextLook, nextLookColor = GearInfo.look(nextLevel)
	if max then
		forge.look.Text = "Ascended  ·  fully enchanted"
		forge.look.TextColor3 = color or T.Gold
	elseif nextAt and nextLevel >= nextAt then
		forge.look.Text = "This enchant makes it " .. nextName .. "!"
		forge.look.TextColor3 = nextLookColor or T.Gold
	elseif nextAt then
		forge.look.Text = string.format("%s at +%d", nextName, nextAt)
		local _, upcoming = GearInfo.look(nextAt)
		forge.look.TextColor3 = upcoming or T.Lilac
	else
		forge.look.Text = nextLook
		forge.look.TextColor3 = nextLookColor or T.Lilac
	end
	-- the pips: the five levels up to the next look (+6 to +10 at +7), filled up to now, the next one lit, the last (the
	-- look's own level) bigger
	local start = math.floor(slot.level / 5) * 5 + 1
	for i, pip in forge.pipList do
		local lvl = start + i - 1
		local done = lvl <= slot.level
		local nextOne = lvl == slot.level + 1
		local _, lookColor = GearInfo.look(lvl)
		pip.ImageColor3 = if done then (lookColor or T.Gold) elseif nextOne then tint else Color3.fromRGB(70, 60, 90)
		pip.ImageTransparency = if done then 0 elseif nextOne then 0.15 else 0.5
		pip.Size = if i == 5 then UDim2.fromOffset(34, 34) else UDim2.fromOffset(24, 24)
	end
	forge.pips.Visible = not max
end

---------------------------------------------------------------- the pane on the right

local function buildPane()
	local w = opts.width - PANE_X
	local frame = WindowKit.plate(page, { Name = "Pane", Position = UDim2.fromOffset(PANE_X, 0), Size = UDim2.fromOffset(w, opts.height), ZIndex = 3 }, "row")
	pane.frame = frame
	pane.name = UI.title({ Name = "ItemName", Position = UDim2.fromOffset(26, 22), Size = UDim2.fromOffset(w - 52, 40), Text = "", TextSize = 32, TextXAlignment = LEFT, ZIndex = 5 }, frame, 2.5)
	WindowKit.fitText(pane.name, 32)
	pane.sub = UI.label({ Name = "Slot", Position = UDim2.fromOffset(26, 62), Size = UDim2.fromOffset(w - 52, 22), Text = "", FontFace = T.Heavy, TextSize = 17,
		TextColor3 = T.Muted, TextXAlignment = LEFT, ZIndex = 5 }, frame, 1)
	local function heading(y, text)
		UI.label({ Name = text, Position = UDim2.fromOffset(26, y), Size = UDim2.fromOffset(w - 52, 20), Text = text, FontFace = T.Heavy, TextSize = 16,
			TextColor3 = T.Gold, TextXAlignment = LEFT, ZIndex = 5 }, frame, 1.2)
		UI.new("Frame", { Name = "Rule", BackgroundColor3 = T.Gold, BackgroundTransparency = 0.6, Position = UDim2.fromOffset(26, y + 22), Size = UDim2.fromOffset(w - 52, 1), ZIndex = 5 }, frame)
	end
	heading(100, "NEXT LEVEL ADDS")
	pane.rows = {}
	for i = 1, 3 do
		local y = 132 + (i - 1) * 56
		local row = UI.new("Frame", { Name = "Row" .. i, BackgroundColor3 = Color3.fromRGB(18, 10, 32), BackgroundTransparency = 0.45, Position = UDim2.fromOffset(22, y),
			Size = UDim2.fromOffset(w - 44, 48), ZIndex = 5 }, frame)
		UI.corner(row, 10)
		local label = UI.label({ Name = "Label", Position = UDim2.fromOffset(14, 0), Size = UDim2.fromOffset(150, 48), Text = "", FontFace = T.Bold, TextSize = 20,
			TextColor3 = T.Lilac, TextXAlignment = LEFT, ZIndex = 6 }, row, 1.2)
		local before = UI.label({ Name = "Before", Position = UDim2.fromOffset(160, 0), Size = UDim2.fromOffset(104, 48), Text = "", FontFace = T.Heavy, TextSize = 21,
			TextColor3 = T.Muted, TextXAlignment = RIGHT, ZIndex = 6 }, row, 1.2)
		UI.label({ Name = "Arrow", Position = UDim2.fromOffset(266, 0), Size = UDim2.fromOffset(30, 48), Text = "→", FontFace = T.Heavy, TextSize = 22, TextColor3 = T.Gold, ZIndex = 6 }, row, 1.2)
		local after = UI.label({ Name = "After", Position = UDim2.fromOffset(298, 0), Size = UDim2.fromOffset(110, 48), Text = "", FontFace = T.Heavy, TextSize = 24,
			TextColor3 = T.Text, TextXAlignment = LEFT, ZIndex = 6 }, row, 1.5)
		local gain = UI.label({ Name = "Gain", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.fromOffset(80, 48), Text = "", FontFace = T.Heavy,
			TextSize = 21, TextColor3 = GREEN, TextXAlignment = RIGHT, ZIndex = 6 }, row, 1.4)
		pane.rows[i] = { frame = row, label = label, before = before, after = after, gain = gain }
	end
	heading(308, "COST")
	pane.costs = {}
	for i, kind in { "essence", "coins" } do
		local chip = UI.new("Frame", { Name = kind, BackgroundColor3 = Color3.fromRGB(18, 10, 32), BackgroundTransparency = 0.45,
			Position = UDim2.fromOffset(22 + (i - 1) * ((w - 44) / 2 + 6), 340), Size = UDim2.fromOffset((w - 44) / 2 - 6, 62), ZIndex = 5 }, frame)
		UI.corner(chip, 10)
		local icon = UI.new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0),
			Size = UDim2.fromOffset(46, 46), ZIndex = 6 }, chip)
		if kind == "coins" then
			UI.setImage(icon, "icon_coin")
		else
			icon.Image = ShopArt.essence
		end
		local need = UI.title({ Name = "Need", Position = UDim2.fromOffset(64, 4), Size = UDim2.fromOffset(170, 32), Text = "0", TextSize = 28, TextXAlignment = LEFT, ZIndex = 6 }, chip, 2)
		WindowKit.fitText(need, 28)
		local have = UI.label({ Name = "Have", Position = UDim2.fromOffset(64, 36), Size = UDim2.fromOffset(170, 20), Text = "", FontFace = T.Bold, TextSize = 15,
			TextColor3 = T.Muted, TextXAlignment = LEFT, ZIndex = 6 }, chip, 1)
		WindowKit.fitText(have, 15)
		pane.costs[kind] = { chip = chip, need = need, have = have }
	end
	pane.button, pane.buttonText = WindowKit.buyButton(frame, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(w / 2, 422), Size = UDim2.fromOffset(w - 40, 84) }, "ENCHANT")
	WindowKit.fitButton(pane.buttonText, 34)
	pane.button.Activated:Connect(function()
		EnchantPage.enchant()
	end)
	pane.max = UI.title({ Name = "Max", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(w / 2, 430), Size = UDim2.fromOffset(w - 40, 70), Text = "MAX LEVEL",
		TextSize = 52, Visible = false, ZIndex = 6 }, frame, 3)
	pane.hint = UI.label({ Name = "Hint", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(w / 2, 518), Size = UDim2.fromOffset(w - 40, 52), Text = "", FontFace = T.Bold,
		TextSize = 18, TextColor3 = T.Lilac, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 5 }, frame, 1.2)
end

local function paintPane(slot)
	local st = ctx.state
	pane.name.Text = if slot.kind == "weapon" then (slot.item and slot.item.name or "Empty slot") else (slot.cape and slot.cape.name or "No cape")
	pane.sub.Text = string.upper(slot.label) .. (if slot.inHand then "  ·  IN HAND" elseif slot.kind == "weapon" and slot.item then "  ·  WHEN IN HAND" else "")
	local max = slot.level >= Config.Enchant.max
	local rows = GearInfo.preview(st, slot)
	for i, row in pane.rows do
		local r = rows[i]
		row.frame.Visible = r ~= nil
		if r then
			row.label.Text = r.label
			row.before.Text = r.before
			row.after.Text = if max then r.before else r.after
			row.gain.Text = if max then "" else r.gain
		end
	end
	local coins, essence, ok, why = GearInfo.next(st, slot)
	local haveCoins, haveEssence = st.coins or 0, st.essence or 0
	for kind, cost in pane.costs do
		local need = if kind == "coins" then coins else essence
		local have = if kind == "coins" then haveCoins else haveEssence
		cost.chip.Visible = not max
		cost.need.Text = UI.number(need)
		local short = have < need
		local grad = cost.need:FindFirstChildOfClass("UIGradient")
		if grad then
			grad.Color = if short then ColorSequence.new(Color3.fromRGB(255, 170, 170), RED) else ColorSequence.new(T.GoldLight, T.GoldDeep)
		end
		cost.have.Text = "you have " .. UI.number(have)
		cost.have.TextColor3 = if short then RED else T.Muted
	end
	pane.max.Visible = max
	pane.button.Visible = not max
	local busy = os.clock() < waiting
	if busy then
		pane.buttonText.Text = "..."
	elseif ok then
		pane.buttonText.Text = "ENCHANT"
	else
		pane.buttonText.Text = why or "ENCHANT"
	end
	pane.button.ImageTransparency = if ok or busy then 0 else 0.45
	pane.buttonText.TextTransparency = if ok or busy then 0 else 0.25
	if max then
		pane.hint.Text = "This slot is at its strongest."
	elseif not ok and haveEssence < essence then
		pane.hint.Text = "Essence drops from enemies in the Endless Tower and in missions."
	elseif not ok and haveCoins < coins then
		pane.hint.Text = "Coins come from enemies, stages, quests and daily rewards."
	else
		pane.hint.Text = ""
	end
end

---------------------------------------------------------------- the celebration

local function sparkles(count, reach, color)
	for i = 1, count do
		local angle = (i / count) * math.pi * 2 + math.random() * 0.4
		local dist = reach * (0.7 + math.random() * 0.5)
		local size = 18 + math.random() * 20
		local s = UI.image("orn_sparkle", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size),
			ImageColor3 = if i % 3 == 0 then T.GoldLight else color, ZIndex = 12 }, forge.burst)
		tween(s, 0.7 + math.random() * 0.4, { Position = UDim2.new(0.5, math.cos(angle) * dist, 0.5, math.sin(angle) * dist), Rotation = math.random(-180, 180),
			ImageTransparency = 1 }, Enum.EasingStyle.Quart)
		task.delay(1.2, function()
			s:Destroy()
		end)
	end
end

-- The server's "enchanted" event: { slot, level, grade = the new look's name when this level reached one }.
function EnchantPage.celebrate(data)
	waiting = 0
	if not page or not page.Visible or data.slot ~= chosen then
		EnchantPage.refresh()
		return
	end
	local _, color = GearInfo.look(data.level)
	color = color or VIOLET
	-- a flash through the circles, the item jumps, sparkles burst out
	forge.glow.ImageColor3 = color
	forge.glow.ImageTransparency = 0.05
	tween(forge.glow, 0.7, { ImageTransparency = 0.55 })
	forge.rigScale.Scale = 1.12
	tween(forge.rigScale, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	forge.pop.Scale = 1.25
	tween(forge.pop, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	spin = 6 -- the circles whirl, then slow down
	sparkles(if data.grade then 26 else 16, if data.grade then 260 else 190, color)
	local flash = UI.image("glow_round", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(120, 120), ImageColor3 = Color3.new(1, 1, 1),
		ImageTransparency = 0.1, ZIndex = 11 }, forge.burst)
	tween(flash, 0.45, { Size = UDim2.fromOffset(420, 420), ImageTransparency = 1 })
	task.delay(0.5, function()
		flash:Destroy()
	end)
	-- the new numbers glow green a moment
	for _, row in pane.rows do
		row.before.TextColor3 = GREEN
		tween(row.before, 0.9, { TextColor3 = T.Muted })
	end
	if data.grade then
		ctx.sound("enchant_look") -- the sixth sound sheet's (since 2026-12-16)
		local banner = UI.new("Frame", { Name = "Look", BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(10, 10), ZIndex = 13 }, forge.burst)
		local scale = UI.new("UIScale", { Scale = 0.3 }, banner)
		local rays = UI.image("fx_rays", { AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(520, 520), ImageColor3 = color, ImageTransparency = 0.2, ZIndex = 13 }, banner)
		local word = UI.title({ AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(520, 80), Text = string.upper(data.grade) .. "!", TextSize = 70, ZIndex = 15 }, banner, 4)
		local grad = word:FindFirstChildOfClass("UIGradient")
		if grad then
			grad.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.6), color)
		end
		tween(scale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
		tween(rays, 2, { Rotation = 50 }, Enum.EasingStyle.Linear)
		task.delay(1.6, function()
			tween(rays, 0.4, { ImageTransparency = 1 })
			tween(word, 0.4, { TextTransparency = 1 })
			local stroke = word:FindFirstChildOfClass("UIStroke")
			if stroke then
				tween(stroke, 0.4, { Transparency = 1 })
			end
			task.wait(0.45)
			banner:Destroy()
		end)
	else
		ctx.sound("enchant")
	end
	forge.toScale.Scale = 1.35
	tween(forge.toScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
	EnchantPage.refresh()
end

---------------------------------------------------------------- the page

function EnchantPage.enchant()
	local slot = chosen and GearInfo.slot(ctx.state, chosen)
	if not slot or os.clock() < waiting then
		return
	end
	local _, _, ok, why = GearInfo.next(ctx.state, slot)
	if not ok then
		ctx.sound("deny")
		if why and why ~= "MAX" then
			ctx.toast(why, T.GoldLight)
		end
		return
	end
	waiting = os.clock() + 1.5
	ctx.gear("enchant", chosen)
	EnchantPage.refresh()
end

-- Chooses the slot shown (nil: the weapon in hand, or the first live slot).
function EnchantPage.choose(key)
	local st = ctx.state
	if not key then
		key = if st.carried and st.carried[st.active or 1] then "w" .. (st.active or 1) else "cape"
	end
	local slot = GearInfo.slot(st, key)
	if not slot or slot.locked then
		key = "w1"
	end
	chosen = key
	if opts.select then
		opts.select(key)
	end
	forge.pop.Scale = 0.9
	tween(forge.pop, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	EnchantPage.refresh()
end

function EnchantPage.refresh()
	if not page then
		return
	end
	local slots = layoutList()
	if not chosen then
		EnchantPage.choose(nil)
		return
	end
	local slot = GearInfo.slot(ctx.state, chosen)
	if not slot or slot.locked then -- the slot went away (a pass lost, a reset): back to the one in hand
		EnchantPage.choose(nil)
		return
	end
	paintList(slots)
	paintForge(slot)
	paintPane(slot)
end

function EnchantPage.step(dt)
	spin = math.max(0, spin - dt * 9)
	if forge.outer then
		forge.outer.Rotation = (forge.outer.Rotation + dt * (8 + spin * 40)) % 360
		forge.inner.Rotation = (forge.inner.Rotation - dt * (14 + spin * 60)) % 360
	end
	if forge.view then
		forge.view.step(forge.view, dt)
	end
	for _, card in cards do
		if card.view then
			card.view.step(card.view, dt)
		end
	end
	if waiting > 0 and os.clock() >= waiting then
		waiting = 0
		EnchantPage.refresh()
	end
end

-- The window closed: the forge's item is let go (a fresh copy next time).
function EnchantPage.stopped()
	if forge.view then
		forge.view.destroy()
		forge.view = nil
		forge.itemKey = nil
	end
	waiting = 0
end

function EnchantPage.build(parent, context, options)
	ctx, opts, page = context, options, parent
	buildForge()
	buildPane()
end

return EnchantPage
