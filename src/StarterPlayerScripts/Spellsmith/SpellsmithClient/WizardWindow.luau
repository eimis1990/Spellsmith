-- The Wizard Gear window (wiki/concepts/gear-and-enchanting.md, since 2026-12-16; the menu's Gear button, which was
-- Stats): everything a wizard wears, in the meta windows' frame (WindowKit), on three tabs.
--   Gear     the paper doll after the owner's reference: five slots down each side (Head, Cape, Wings, Robe, Boots;
--            the weapon slots, Grimoire, Amulet, Ring), the wizard turning in the middle with their Power, health and
--            mana, and a pane for the chosen slot: its item, its enchantment, its numbers, Enchant, Change and Hold.
--            Change lists what the wizard owns for the slot; Equip puts it on from anywhere (buying is still at the
--            merchant and in the Cape Hall). Slots that open in later updates are dark, with a padlock.
--   Enchant  the forge (EnchantPage.luau).
--   Stats    Power, every stat and the coins and XP multipliers (StatsWindow.luau, the Wizard Stats window until then).
-- Essence and coins show at the tabs' right end. Nothing here decides anything: the server checks every request.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))
local UI = require(script.Parent.UIKit)
local WindowKit = require(script.Parent.WindowKit)
local ShopArt = require(script.Parent.ShopArt)
local GearInfo = require(script.Parent.GearInfo)
local ItemView = require(script.Parent.ItemView)
local MagicCircles = require(script.Parent.MagicCircles)
local StatsWindow = require(script.Parent.StatsWindow)
local EnchantPage = require(script.Parent.EnchantPage)
local T = UI.Theme

local WizardWindow = {}

local player = Players.LocalPlayer
local W, H, TOP = 1500, 800, 92
local BODY_W, BODY_H = W - 80, H - TOP - 34
local Y0 = 70 -- the pages start under the tabs
local PAGE_H = BODY_H - Y0
local CARD_W, GAP = 290, 12
local LEFT_X, AVATAR_X, RIGHT_X, PANE_X = 0, 306, 742, 1048
local AVATAR_W, PANE_W = 420, BODY_W - 1048
local CENTER = Vector2.new(0.5, 0.5)
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right
local GREEN = Color3.fromRGB(130, 236, 120)
local RED = Color3.fromRGB(255, 120, 120)
local TABS = { "Gear", "Enchant", "Stats" }

local ctx, win, tabs
local pages = {}
local current = "Gear"
local selected = "w1" -- the Gear tab's chosen slot key, or a locked slot's name
local cards = {} -- [slot key or locked name] = card
local purses = {}
local pane = {}
local change = { open = false } -- the pane's Change list
local avatar = { view = nil, dirty = true }
local stepper -- the RenderStepped connection while the window is open

local function tween(object, seconds, goal, style)
	return WindowKit.tween(object, seconds, goal, style)
end

local function rarityColor(name)
	return Config.Rarities[name] or T.Lilac
end

---------------------------------------------------------------- pieces

-- A small rounded tag ("+7", "IN HAND"): a pill of `color` with dark text.
local function pill(parent, props, text, color, textColor)
	local frame = UI.new("Frame", { Name = "Pill", BackgroundColor3 = color or T.Gold, ZIndex = 8 }, parent)
	for k, v in props do
		frame[k] = v
	end
	UI.corner(frame, UDim.new(0.5, 0))
	UI.stroke(frame, Color3.fromRGB(40, 20, 50), 1.5, 0.1)
	local label = UI.label({ Name = "Text", Size = UDim2.fromScale(1, 1), Text = text or "", FontFace = T.Heavy,
		TextSize = math.floor(frame.Size.Y.Offset * 0.68), TextColor3 = textColor or T.Ink, ZIndex = frame.ZIndex + 1 }, frame, false)
	return frame, label
end

-- A purse at the tabs' right end: an icon and a number.
local function purse(parent, x, icon, iconName)
	local box = UI.imageButton("frame_button_purple", { Name = iconName .. "Purse", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, x, 0, 2),
		Size = UDim2.fromOffset(196, 50), ZIndex = 5 }, parent, 22)
	box:SetAttribute("Silent", true)
	local image = UI.new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0),
		Size = UDim2.fromOffset(38, 38), ZIndex = 6 }, box)
	if icon == "coin" then
		UI.setImage(image, "icon_coin")
	else
		image.Image = ShopArt.essence
	end
	local text = UI.label({ Name = "Amount", Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -64, 1, 0), Text = "0", FontFace = T.Heavy, TextSize = 25,
		TextColor3 = if icon == "coin" then T.GoldLight else Color3.fromRGB(236, 200, 255), TextXAlignment = RIGHT, ZIndex = 6 }, box, 2)
	local bump = UI.new("UIScale", {}, box)
	return { frame = box, text = text, bump = bump }
end

-- A picture host inside an icon box: either a generated picture or a viewport made by ItemView.
local function setPicture(card, kind, id)
	local key = (kind or "") .. ":" .. tostring(id)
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
	if kind == "weapon" and id then
		card.view = ItemView.weapon(card.picture, id, "bare", 0, math.rad(-42))
		if not card.view then
			card.picture.Image = ShopArt.slotWeapon
		end
	elseif kind == "cape" and id then
		local cape = Config.cape(id)
		card.picture.Image = ShopArt.capeTint
		card.picture.ImageColor3 = cape and cape.color:Lerp(Color3.new(1, 1, 1), 0.15) or Color3.new(1, 1, 1)
	elseif kind == "emptyWeapon" then
		card.picture.Image = ShopArt.slotWeapon
		card.picture.ImageTransparency = 0.55
	elseif kind == "emptyCape" then
		card.picture.Image = ShopArt.slotCape
		card.picture.ImageTransparency = 0.55
	elseif kind == "locked" then
		card.picture.Image = ShopArt[GearInfo.LOCKED[id] or "slotWeapon"] or ""
		card.picture.ImageColor3 = Color3.fromRGB(58, 50, 78)
		card.picture.ImageTransparency = 0.1
	end
end

-- One slot's card in the paper doll: a plate with the item's picture in a tile, the slot's name, the item's name and
-- kind, its enchantment's badge, and IN HAND on the weapon in hand.
local function makeCard(parent, x, y, w, h, key)
	local holder = UI.new("Frame", { Name = key, BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = 3 }, parent)
	local glow = UI.image("glow_soft", { Name = "Glow", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 34, 1, 34),
		ImageColor3 = T.Gold, ImageTransparency = 1, ZIndex = 2 }, holder, 24)
	local plate = WindowKit.plate(holder, { Size = UDim2.fromScale(1, 1), ZIndex = 3 }, "row", true)
	plate.Size = UDim2.fromOffset(w, h)
	WindowKit.setPlate(plate, "row")
	local box = math.min(88, h - 18)
	local tile = WindowKit.plate(holder, { Name = "Tile", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(box, box), ZIndex = 4 }, "tile")
	local picture = UI.new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.54),
		Size = UDim2.fromScale(0.78, 0.78), ZIndex = 5 }, tile)
	local lock = UI.new("ImageLabel", { Name = "Padlock", BackgroundTransparency = 1, Image = ShopArt.padlock, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.55),
		Size = UDim2.fromScale(0.56, 0.56), ZIndex = 7, Visible = false }, tile)
	-- the enchantment's badge sits on the tile's bottom edge, under the picture
	local badge, badgeText = pill(holder, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(12 + box / 2, (h + box) / 2 - 4), Size = UDim2.fromOffset(50, 24), Visible = false }, "+0")
	local tx = 12 + box + 14
	local label = UI.label({ Name = "Slot", Position = UDim2.fromOffset(tx, h / 2 - 40), Size = UDim2.fromOffset(w - tx - 12, 18), Text = "", FontFace = T.Heavy, TextSize = 15,
		TextColor3 = T.Muted, TextXAlignment = LEFT, ZIndex = 6 }, holder, 1)
	local name = UI.title({ Name = "ItemName", Position = UDim2.new(0, tx, 0.5, -20), Size = UDim2.fromOffset(w - tx - 12, 30), Text = "", TextSize = 24,
		TextXAlignment = LEFT, ZIndex = 6 }, holder, 2)
	WindowKit.fitText(name, 24)
	local sub = UI.label({ Name = "Kind", Position = UDim2.fromOffset(tx, h / 2 + 12), Size = UDim2.fromOffset(w - tx - 12, 20), Text = "", FontFace = T.Bold, TextSize = 16,
		TextColor3 = T.Lilac, TextXAlignment = LEFT, ZIndex = 6 }, holder, 1.2)
	WindowKit.fitText(sub, 16)
	local hand = pill(holder, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), Size = UDim2.fromOffset(78, 20), Visible = false }, "IN HAND", T.Gold)
	local scale = UI.new("UIScale", {}, holder)
	plate.MouseEnter:Connect(function()
		tween(scale, 0.15, { Scale = 1.03 }, Enum.EasingStyle.Back)
	end)
	plate.MouseLeave:Connect(function()
		tween(scale, 0.15, { Scale = 1 })
	end)
	local card = { key = key, holder = holder, plate = plate, tile = tile, picture = picture, lock = lock, badge = badge, badgeText = badgeText,
		label = label, name = name, sub = sub, hand = hand, glow = glow }
	plate.Activated:Connect(function()
		WizardWindow.select(card.key)
	end)
	return card
end

-- Paints a card for a live slot (GearInfo.slots' entry) or a locked one (a name from GearInfo.LOCKED).
local function paintCard(card, slot, lockedName)
	local chosen = selected == card.key
	card.glow.ImageTransparency = if chosen then 0.35 else 1
	card.plate.ImageColor3 = if chosen then Color3.fromRGB(255, 240, 214) else Color3.new(1, 1, 1)
	WindowKit.setPlate(card.tile, if chosen then "hot" else "tile")
	if lockedName or (slot and slot.locked) then
		card.plate.ImageColor3 = if chosen then Color3.fromRGB(190, 176, 206) else Color3.fromRGB(140, 128, 160)
		card.tile.ImageColor3 = Color3.fromRGB(150, 140, 170)
		card.lock.Visible = true
		card.badge.Visible = false
		card.hand.Visible = false
		card.label.Text = if lockedName then "" else string.upper(slot.label)
		card.name.Text = lockedName or slot.label
		card.name.TextTransparency = 0.35
		card.name.Position = UDim2.new(0, card.name.Position.X.Offset, 0.5, if lockedName then -15 else -20)
		card.sub.Text = if slot then slot.lockText else ""
		card.sub.TextColor3 = T.Muted
		setPicture(card, "locked", lockedName or (if slot.kind == "weapon" then "Weapon" else "Cape"))
		if slot and slot.kind == "weapon" then
			card.picture.Image = ShopArt.slotWeapon
		end
		return
	end
	card.tile.ImageColor3 = Color3.new(1, 1, 1)
	card.lock.Visible = false
	card.name.TextTransparency = 0
	card.name.Position = UDim2.new(0, card.name.Position.X.Offset, 0.5, -20)
	card.label.Text = string.upper(slot.label)
	local _, color = GearInfo.look(slot.level)
	card.badge.Visible = slot.level > 0
	card.badge.BackgroundColor3 = color or T.Lilac
	card.badgeText.Text = "+" .. slot.level
	card.hand.Visible = slot.inHand == true
	if slot.kind == "weapon" then
		if slot.item then
			card.name.Text = slot.item.name
			card.sub.Text = slot.item.kind .. " " .. slot.item.tier
			card.sub.TextColor3 = T.Lilac
			setPicture(card, "weapon", slot.id)
		else
			card.name.Text = "Empty"
			card.sub.Text = "Put a wand or staff here"
			card.sub.TextColor3 = T.Muted
			setPicture(card, "emptyWeapon", nil)
		end
	else
		if slot.cape then
			card.name.Text = slot.cape.name
			card.sub.Text = "Cape " .. slot.cape.tier .. "  ·  " .. slot.cape.rarity
			card.sub.TextColor3 = rarityColor(slot.cape.rarity)
			setPicture(card, "cape", slot.id)
		else
			card.name.Text = "No cape"
			card.sub.Text = "Capes are in the Cape Hall"
			card.sub.TextColor3 = T.Muted
			setPicture(card, "emptyCape", nil)
		end
	end
end

---------------------------------------------------------------- the Gear page

local function buildAvatar(page)
	local col = UI.new("Frame", { Name = "Wizard", BackgroundTransparency = 1, Position = UDim2.fromOffset(AVATAR_X, 0), Size = UDim2.fromOffset(AVATAR_W, PAGE_H), ZIndex = 3 }, page)
	avatar.col = col
	avatar.name = UI.title({ Name = "PlayerName", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(AVATAR_W / 2, 0), Size = UDim2.fromOffset(AVATAR_W, 38),
		Text = player.DisplayName, TextSize = 32, ZIndex = 5 }, col, 2.5)
	WindowKit.fitText(avatar.name, 32)
	avatar.sub = UI.label({ Name = "Level", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(AVATAR_W / 2, 38), Size = UDim2.fromOffset(AVATAR_W, 24),
		Text = "", FontFace = T.Heavy, TextSize = 19, TextColor3 = T.Lilac, ZIndex = 5 }, col, 1.5)
	-- a turning circle and a glow behind the wizard
	local cy = 300
	avatar.glow = UI.image("glow_round", { Name = "Glow", AnchorPoint = CENTER, Position = UDim2.fromOffset(AVATAR_W / 2, cy), Size = UDim2.fromOffset(430, 430),
		ImageColor3 = Color3.fromRGB(160, 110, 255), ImageTransparency = 0.6, ZIndex = 3 }, col)
	local d = MagicCircles.DESIGNS.astral
	avatar.ring = UI.new("ImageLabel", { Name = "Circle", BackgroundTransparency = 1, Image = d.outer, AnchorPoint = CENTER, Position = UDim2.fromOffset(AVATAR_W / 2, cy),
		Size = UDim2.fromOffset(392, 392), ImageColor3 = Color3.fromRGB(196, 160, 255), ImageTransparency = 0.62, ZIndex = 3 }, col)
	avatar.host = UI.new("Frame", { Name = "Avatar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(AVATAR_W / 2, 76),
		Size = UDim2.fromOffset(380, 400), ZIndex = 4 }, col)
	-- Power, health and mana under it
	local power = UI.new("Frame", { Name = "Power", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(AVATAR_W / 2, 482),
		Size = UDim2.fromOffset(260, 46), ZIndex = 5 }, col)
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, power)
	UI.new("ImageLabel", { Name = "Icon", LayoutOrder = 1, BackgroundTransparency = 1, Image = ShopArt.power, Size = UDim2.fromOffset(44, 44), ZIndex = 5 }, power)
	avatar.power = UI.title({ Name = "Value", LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 42), Text = "0", TextSize = 36, ZIndex = 5 }, power, 2.5)
	local function bar(y, top, bottom, icon)
		local frame, fill = UI.bar({ Name = icon, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(AVATAR_W / 2 + 14, y), Size = UDim2.fromOffset(330, 28), ZIndex = 5 }, top, bottom, col)
		UI.image(icon, { Name = "Icon", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(0, -4, 0.5, 0), Size = UDim2.fromOffset(30, 30), ZIndex = 6 }, frame)
		local text = UI.label({ Name = "Text", Size = UDim2.fromScale(1, 1), Text = "", FontFace = T.Heavy, TextSize = 17, ZIndex = 7 }, frame, 1.5)
		return fill, text
	end
	avatar.hpFill, avatar.hp = bar(536, T.Health, T.Health2, "icon_heart")
	avatar.manaFill, avatar.mana = bar(572, T.Mana, T.Mana2, "icon_mana")
end

local function paintAvatar()
	local st = ctx.state
	local s = st.stats
	avatar.sub.Text = string.format("Level %d  ·  Rebirth %d", st.level or 1, st.rebirths or 0)
	if s then
		avatar.power.Text = UI.number(s.power)
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		local hp = hum and math.floor(hum.Health + 0.5) or s.health
		avatar.hp.Text = string.format("%s / %s", UI.number(hp), UI.number(s.health))
		avatar.hpFill.Size = UDim2.fromScale(math.clamp(hp / math.max(1, s.health), 0.02, 1), 1)
		local mana = math.floor((ctx.mana and ctx.mana() or s.mana) + 0.5)
		avatar.mana.Text = string.format("%s / %s", UI.number(mana), UI.number(s.mana))
		avatar.manaFill.Size = UDim2.fromScale(math.clamp(mana / math.max(1, s.mana), 0.02, 1), 1)
	end
	if avatar.dirty then
		avatar.dirty = false
		if avatar.view then
			avatar.view.destroy()
		end
		avatar.view = ItemView.avatar(avatar.host)
	end
end

-- The pane's detail view of the chosen slot.
local function buildPane(page)
	local frame = WindowKit.plate(page, { Name = "Pane", Position = UDim2.fromOffset(PANE_X, 0), Size = UDim2.fromOffset(PANE_W, PAGE_H), ZIndex = 3 }, "row")
	pane.frame = frame
	local inner = PANE_W - 44
	local detail = UI.new("Frame", { Name = "Detail", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4 }, frame)
	pane.detail = detail
	pane.label = UI.label({ Name = "Slot", Position = UDim2.fromOffset(22, 22), Size = UDim2.fromOffset(inner, 20), Text = "", FontFace = T.Heavy, TextSize = 16,
		TextColor3 = T.Muted, TextXAlignment = LEFT, ZIndex = 5 }, detail, 1)
	pane.name = UI.title({ Name = "ItemName", Position = UDim2.fromOffset(22, 44), Size = UDim2.fromOffset(inner, 40), Text = "", TextSize = 32, TextXAlignment = LEFT, ZIndex = 5 }, detail, 2.5)
	WindowKit.fitText(pane.name, 32)
	pane.kind = UI.label({ Name = "Kind", Position = UDim2.fromOffset(22, 86), Size = UDim2.fromOffset(inner, 22), Text = "", FontFace = T.Heavy, TextSize = 18,
		TextColor3 = T.Lilac, TextXAlignment = LEFT, ZIndex = 5 }, detail, 1.3)
	-- the enchantment: a big +N in its look's colour, the look's name and when the next comes
	local box = UI.new("Frame", { Name = "Enchant", BackgroundColor3 = Color3.fromRGB(20, 12, 36), BackgroundTransparency = 0.35, Position = UDim2.fromOffset(22, 120),
		Size = UDim2.fromOffset(inner, 78), ZIndex = 5 }, detail)
	UI.corner(box, 12)
	pane.levelStroke = UI.stroke(box, T.Lilac, 1.5, 0.4)
	pane.level = UI.title({ Name = "Level", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.5, 0), Size = UDim2.fromOffset(96, 56), Text = "+0", TextSize = 46,
		TextXAlignment = LEFT, ZIndex = 6 }, box, 2.5)
	pane.grade = UI.label({ Name = "Grade", Position = UDim2.fromOffset(112, 12), Size = UDim2.fromOffset(inner - 124, 26), Text = "", FontFace = T.Heavy, TextSize = 22,
		TextXAlignment = LEFT, ZIndex = 6 }, box, 1.5)
	pane.nextLook = UI.label({ Name = "Next", Position = UDim2.fromOffset(112, 42), Size = UDim2.fromOffset(inner - 124, 22), Text = "", FontFace = T.Bold, TextSize = 16,
		TextColor3 = T.Muted, TextXAlignment = LEFT, ZIndex = 6 }, box, 1)
	WindowKit.fitText(pane.nextLook, 16)
	-- the item's numbers
	pane.lines = {}
	for i = 1, 6 do
		local y = 212 + (i - 1) * 34
		local row = UI.new("Frame", { Name = "Line" .. i, BackgroundTransparency = 1, Position = UDim2.fromOffset(22, y), Size = UDim2.fromOffset(inner, 30), ZIndex = 5 }, detail)
		local label = UI.label({ Name = "Label", Size = UDim2.fromOffset(inner * 0.46, 30), Text = "", FontFace = T.Bold, TextSize = 19, TextColor3 = T.Lilac, TextXAlignment = LEFT, ZIndex = 6 }, row, 1.2)
		local value = UI.label({ Name = "Value", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(inner * 0.62, 30), Text = "", FontFace = T.Heavy,
			TextSize = 20, TextColor3 = T.Text, TextXAlignment = RIGHT, ZIndex = 6 }, row, 1.4)
		WindowKit.fitText(value, 20)
		pane.lines[i] = { frame = row, label = label, value = value }
	end
	-- Enchant (to the forge), then Change and Hold
	pane.enchant, pane.enchantText = WindowKit.buyButton(detail, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(PANE_W / 2, 432), Size = UDim2.fromOffset(inner + 6, 72) }, "Enchant")
	WindowKit.fitButton(pane.enchantText, 32)
	pane.enchantDot = UI.new("Frame", { Name = "Dot", AnchorPoint = CENTER, Position = UDim2.new(1, -26, 0, 14), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = T.Danger,
		Visible = false, ZIndex = 9 }, pane.enchant)
	UI.corner(pane.enchantDot, UDim.new(0.5, 0))
	UI.stroke(pane.enchantDot, Color3.new(1, 1, 1), 2, 0)
	-- the "!" every red dot in the game carries (the menu's, the forge list's)
	UI.label({ Name = "Mark", Size = UDim2.fromScale(1, 1), Text = "!", FontFace = T.Heavy, TextSize = 18, TextColor3 = Color3.new(1, 1, 1), ZIndex = 10 }, pane.enchantDot, false)
	pane.enchant.Activated:Connect(function()
		WizardWindow.show("Enchant", selected)
	end)
	local function purple(x, w, text)
		local b = UI.imageButton("frame_button_purple", { Name = text, Position = UDim2.fromOffset(x, 516), Size = UDim2.fromOffset(w, 56), ZIndex = 6 }, detail, 24)
		local label = UI.label({ Name = "Text", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, -1), Text = text, FontFace = T.Heavy, TextSize = 24,
			TextColor3 = T.GoldLight, ZIndex = 7 }, b, 1.8)
		local s = UI.new("UIScale", {}, b)
		b.Activated:Connect(function()
			s.Scale = 0.92
			tween(s, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		end)
		return b, label
	end
	pane.change, pane.changeText = purple(19, inner + 6, "Change")
	pane.hold = purple(19 + (inner + 6) / 2 + 4, (inner + 6) / 2 - 4, "Hold")
	pane.change.Activated:Connect(function()
		WizardWindow.openChange()
	end)
	pane.hold.Activated:Connect(function()
		local slot = GearInfo.slot(ctx.state, selected)
		if slot and slot.pos then
			ctx.gear("hold", slot.pos)
		end
	end)
	-- a locked slot: its picture, dark, under the padlock, and why
	local locked = UI.new("Frame", { Name = "Locked", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 4 }, frame)
	pane.locked = locked
	UI.image("glow_round", { AnchorPoint = CENTER, Position = UDim2.fromOffset(PANE_W / 2, 250), Size = UDim2.fromOffset(300, 300), ImageColor3 = Color3.fromRGB(120, 90, 200),
		ImageTransparency = 0.7, ZIndex = 4 }, locked)
	pane.lockedPicture = UI.new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromOffset(PANE_W / 2, 250),
		Size = UDim2.fromOffset(210, 210), ImageColor3 = Color3.fromRGB(70, 60, 92), ZIndex = 5 }, locked)
	UI.new("ImageLabel", { Name = "Padlock", BackgroundTransparency = 1, Image = ShopArt.padlock, AnchorPoint = CENTER, Position = UDim2.fromOffset(PANE_W / 2, 262),
		Size = UDim2.fromOffset(104, 104), ZIndex = 6 }, locked)
	pane.lockedName = UI.title({ Name = "SlotName", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(PANE_W / 2, 40), Size = UDim2.fromOffset(inner, 44),
		Text = "", TextSize = 36, ZIndex = 5 }, locked, 2.5)
	pane.lockedWhy = UI.label({ Name = "Why", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(PANE_W / 2, 400), Size = UDim2.fromOffset(inner, 80),
		Text = "", FontFace = T.Bold, TextSize = 21, TextColor3 = T.Lilac, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 5 }, locked, 1.3)
end

local function setLines(list)
	for i, row in pane.lines do
		local line = list[i]
		row.frame.Visible = line ~= nil
		if line then
			row.label.Text = line[1]
			row.value.Text = line[2]
			row.value.TextColor3 = line[3] or T.Text
		end
	end
end

local function paintPane()
	local st = ctx.state
	local slot = GearInfo.slot(st, selected)
	local lockedName = GearInfo.LOCKED[selected] and selected or nil
	if lockedName or (slot and slot.locked) then
		pane.detail.Visible = false
		pane.locked.Visible = true
		if lockedName then
			pane.lockedName.Text = lockedName
			pane.lockedPicture.Image = ShopArt[GearInfo.LOCKED[lockedName]] or ""
			pane.lockedWhy.Text = "This slot opens in a future update."
		else
			pane.lockedName.Text = slot.label
			pane.lockedPicture.Image = ShopArt.slotWeapon
			pane.lockedWhy.Text = if slot.pos == 2 then "Reach level 8 to carry a second wand or staff. Swap between them with R."
				else "The Arcane Holster pass carries a third wand or staff."
		end
		return
	end
	pane.detail.Visible = true
	pane.locked.Visible = false
	if not slot then
		return
	end
	pane.label.Text = string.upper(slot.label) .. (if slot.inHand then "  ·  IN HAND" else "")
	local look, color, nextAt, nextName = GearInfo.look(slot.level)
	pane.level.Text = "+" .. slot.level
	pane.levelStroke.Color = color or T.Lilac
	pane.grade.Text = if slot.level > 0 then look else "Not enchanted"
	pane.grade.TextColor3 = color or T.Muted
	pane.nextLook.Text = if nextAt then string.format("%s at +%d", nextName, nextAt) elseif slot.level >= Config.Enchant.max then "Fully enchanted" else ""
	local lines = {}
	if slot.kind == "weapon" then
		if slot.item then
			pane.name.Text = slot.item.name
			pane.kind.Text = slot.item.kind .. " " .. slot.item.tier
			pane.kind.TextColor3 = T.Lilac
			lines = GearInfo.itemLines(slot.item)
		else
			pane.name.Text = "Empty slot"
			pane.kind.Text = "Put a wand or staff here"
			pane.kind.TextColor3 = T.Muted
		end
	else
		if slot.cape then
			pane.name.Text = slot.cape.name
			pane.kind.Text = "Cape " .. slot.cape.tier .. "  ·  " .. slot.cape.rarity
			pane.kind.TextColor3 = rarityColor(slot.cape.rarity)
			lines = GearInfo.capeLines(slot.cape)
		else
			pane.name.Text = "No cape"
			pane.kind.Text = "Capes are sold in the Cape Hall"
			pane.kind.TextColor3 = T.Muted
		end
	end
	if slot.level > 0 then
		table.insert(lines, math.min(#lines + 1, 5), { "Enchant +" .. slot.level, GearInfo.enchantLine(slot), GREEN })
	end
	setLines(lines)
	local filled = (slot.kind == "weapon" and slot.item) or (slot.kind == "cape" and slot.cape)
	pane.enchant.Visible = filled ~= nil and filled ~= false
	local _, _, ok = GearInfo.next(st, slot)
	pane.enchantDot.Visible = ok
	pane.enchantText.Text = if slot.level >= Config.Enchant.max then "Fully enchanted" else "Enchant"
	-- Change, and beside it Hold for a weapon slot not in hand
	local holdable = slot.kind == "weapon" and slot.item ~= nil and not slot.inHand
	pane.hold.Visible = holdable
	local inner = PANE_W - 44
	pane.change.Size = UDim2.fromOffset(if holdable then (inner + 6) / 2 - 4 else inner + 6, 56)
	pane.changeText.Text = if slot.kind == "cape" and not slot.cape then "Wear a cape" else "Change"
end

---------------------------------------------------------------- the pane's Change list

local function buildChange()
	local frame = UI.new("Frame", { Name = "Change", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 4 }, pane.frame)
	change.frame = frame
	local inner = PANE_W - 44
	change.title = UI.title({ Name = "Heading", Position = UDim2.fromOffset(22, 22), Size = UDim2.fromOffset(inner - 110, 36), Text = "", TextSize = 28,
		TextXAlignment = LEFT, ZIndex = 5 }, frame, 2.2)
	WindowKit.fitText(change.title, 28)
	local back = UI.imageButton("frame_button_purple", { Name = "Back", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 18), Size = UDim2.fromOffset(100, 44), ZIndex = 6 }, frame, 20)
	UI.label({ Size = UDim2.fromScale(1, 1), Text = "Back", FontFace = T.Heavy, TextSize = 20, TextColor3 = T.GoldLight, ZIndex = 7 }, back, 1.6)
	back.Activated:Connect(function()
		WizardWindow.closeChange()
	end)
	change.list = UI.new("ScrollingFrame", { Name = "List", BackgroundTransparency = 1, Position = UDim2.fromOffset(18, 76), Size = UDim2.fromOffset(inner + 8, 440),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = T.Gold, ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 5 }, frame)
	UI.new("UIGridLayout", { CellSize = UDim2.fromOffset(158, 176), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center }, change.list)
	UI.new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 8) }, change.list)
	change.button, change.buttonText = WindowKit.buyButton(frame, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(inner + 6, 64) }, "Equip")
	WindowKit.fitButton(change.buttonText, 26)
	change.button.Activated:Connect(function()
		WizardWindow.applyChange()
	end)
end

local function clearChange()
	for _, cell in change.cells or {} do
		if cell.view then
			cell.view.destroy()
		end
	end
	change.cells = {}
	for _, c in change.list:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

local function paintChangeButton()
	local slot = GearInfo.slot(ctx.state, change.slot)
	local pick = change.pick
	local st = ctx.state
	if not slot or not pick then
		change.buttonText.Text = "Choose one"
		change.button.ImageTransparency = 0.5
		return
	end
	if slot.kind == "weapon" then
		local item = Config.item(pick)
		if st.carried and st.carried[slot.pos] == pick then
			change.buttonText.Text = "Already in " .. slot.label
			change.button.ImageTransparency = 0.5
		else
			change.buttonText.Text = "Equip " .. (item and item.name or pick)
			change.button.ImageTransparency = 0
		end
	else
		local cape = Config.cape(pick)
		if st.cape == pick then
			change.buttonText.Text = "Take off"
		else
			change.buttonText.Text = "Wear " .. (cape and cape.name or pick)
		end
		change.button.ImageTransparency = 0
	end
end

local function paintCells()
	for _, cell in change.cells do
		local on = cell.id == change.pick
		WindowKit.setPlate(cell.plate, if on then "hot" else "tile")
	end
	paintChangeButton()
end

local function fillChange()
	clearChange()
	local st = ctx.state
	local slot = GearInfo.slot(st, change.slot)
	if not slot then
		return
	end
	local entries = {}
	if slot.kind == "weapon" then
		change.title.Text = "Choose a wand or staff"
		local empty = not (st.carried and st.carried[slot.pos])
		for i, item in ipairs(Config.Equipment) do
			local where = st.carried and table.find(st.carried, item.id)
			-- an empty slot takes an item not carried yet (a carried one only trades places with another)
			if st.owned and st.owned[item.id] and not (empty and where) then
				table.insert(entries, { id = item.id, order = -i, name = item.name, line = string.format("x%.2f damage", item.damage),
					tag = if where then (if where == st.active then "In hand" else "Weapon " .. GearInfo.ROMAN[where]) else nil, kind = "weapon" })
			end
		end
	else
		change.title.Text = "Choose a cape"
		for _, id in st.capes or {} do
			local cape = Config.cape(id)
			if cape then
				table.insert(entries, { id = id, order = -cape.n, name = cape.name, line = "+" .. cape.damage .. "% damage", color = rarityColor(cape.rarity),
					tag = if st.cape == id then "Worn" else nil, kind = "cape" })
			end
		end
	end
	table.sort(entries, function(a, b)
		return a.order < b.order -- the best first
	end)
	if #entries == 0 then
		UI.label({ Name = "None", Size = UDim2.fromOffset(PANE_W - 60, 120), Text = if slot.kind == "weapon" then "Buy wands and staffs at Wands & Staffs." else "Buy capes in the Cape Hall.",
			FontFace = T.Bold, TextSize = 20, TextColor3 = T.Lilac, TextWrapped = true, ZIndex = 6 }, change.list, 1.2)
	end
	for i, e in ipairs(entries) do
		local cell = UI.new("Frame", { Name = e.id, LayoutOrder = i, BackgroundTransparency = 1, ZIndex = 5 }, change.list)
		local plate = WindowKit.plate(cell, { Name = "Plate", Size = UDim2.fromOffset(158, 176), ZIndex = 5 }, "tile", true)
		local pic = UI.new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14),
			Size = UDim2.fromOffset(96, 96), ZIndex = 6 }, cell)
		local view
		if e.kind == "weapon" then
			view = ItemView.weapon(pic, e.id, "bare", 0, math.rad(-42))
		else
			local cape = Config.cape(e.id)
			pic.Image = ShopArt.capeTint
			pic.ImageColor3 = cape.color:Lerp(Color3.new(1, 1, 1), 0.15)
		end
		local name = UI.label({ Name = "ItemName", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 112), Size = UDim2.fromOffset(140, 24), Text = e.name,
			FontFace = T.Heavy, TextSize = 18, TextColor3 = e.color or T.GoldLight, ZIndex = 7 }, cell, 1.5)
		WindowKit.fitText(name, 18)
		UI.label({ Name = "Line", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 136), Size = UDim2.fromOffset(140, 20), Text = e.line,
			FontFace = T.Bold, TextSize = 15, TextColor3 = T.Lilac, ZIndex = 7 }, cell, 1)
		if e.tag then
			pill(cell, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(92, 20), ZIndex = 9 }, string.upper(e.tag), T.Gold)
		end
		plate.Activated:Connect(function()
			change.pick = e.id
			paintCells()
		end)
		table.insert(change.cells, { id = e.id, plate = plate, view = view })
	end
	paintCells()
end

function WizardWindow.openChange()
	local slot = GearInfo.slot(ctx.state, selected)
	if not slot or slot.locked then
		return
	end
	change.open = true
	change.slot = selected
	change.pick = if slot.kind == "weapon" then slot.id else slot.id
	pane.detail.Visible = false
	change.frame.Visible = true
	fillChange()
end

function WizardWindow.closeChange()
	change.open = false
	if change.frame then
		change.frame.Visible = false
		clearChange()
	end
	paintPane()
end

function WizardWindow.applyChange()
	local slot = GearInfo.slot(ctx.state, change.slot)
	local pick = change.pick
	if not slot or not pick then
		return
	end
	if slot.kind == "weapon" then
		if ctx.state.carried and ctx.state.carried[slot.pos] == pick then
			return
		end
		ctx.gear("carry", pick, slot.pos)
		ctx.sound("equip")
	else
		if ctx.state.cape == pick then
			ctx.gear("unwear", pick)
		else
			ctx.gear("wear", pick)
		end
		ctx.sound("equip")
	end
	WizardWindow.closeChange()
end

---------------------------------------------------------------- building, showing

local function buildGear(body)
	local page = UI.new("Frame", { Name = "Gear", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, Y0), Size = UDim2.fromOffset(BODY_W, PAGE_H), ZIndex = 3 }, body)
	pages.Gear = page
	local h = math.floor((PAGE_H - 4 * GAP) / 5)
	-- the left side: Head, Cape, Wings, Robe, Boots (the owner's picture)
	for i, name in ipairs({ "Head", "cape", "Wings", "Robe", "Boots" }) do
		cards[name] = makeCard(page, LEFT_X, (i - 1) * (h + GAP), CARD_W, h, name)
	end
	-- the right side is built in WizardWindow.layoutRight: the weapon slots (two, or three with the Holster), then
	-- Grimoire, Amulet and Ring
	local right = UI.new("Frame", { Name = "Right", BackgroundTransparency = 1, Position = UDim2.fromOffset(RIGHT_X, 0), Size = UDim2.fromOffset(CARD_W, PAGE_H), ZIndex = 3 }, page)
	pages.right = right
	buildAvatar(page)
	buildPane(page)
	buildChange()
end

local rightCount = 0
local function layoutRight()
	local st = ctx.state
	local weapons = math.max(2, st.carry or 1)
	local n = weapons + 3
	if n == rightCount then
		return
	end
	rightCount = n
	for _, c in pages.right:GetChildren() do
		if cards[c.Name] and c.Name ~= "cape" then
			local card = cards[c.Name]
			if card.view then
				card.view.destroy()
			end
			cards[c.Name] = nil
		end
		c:Destroy()
	end
	local h = math.floor((PAGE_H - (n - 1) * GAP) / n)
	local keys = {}
	for pos = 1, weapons do
		table.insert(keys, "w" .. pos)
	end
	for _, name in { "Grimoire", "Amulet", "Ring" } do
		table.insert(keys, name)
	end
	for i, key in ipairs(keys) do
		cards[key] = makeCard(pages.right, 0, (i - 1) * (h + GAP), CARD_W, h, key)
	end
end

local function paintGear()
	layoutRight()
	local st = ctx.state
	for _, slot in GearInfo.slots(st) do
		local card = cards[slot.key]
		if card then
			paintCard(card, slot, nil)
		end
	end
	for name in GearInfo.LOCKED do
		if cards[name] then
			paintCard(cards[name], nil, name)
		end
	end
	if change.open then
		fillChange()
	else
		paintPane()
	end
	paintAvatar()
end

local function build()
	win = WindowKit.new({ name = "SpellsmithGear", width = W, height = H, title = if ShopArt.titleGear ~= "" then ShopArt.titleGear else "Wizard Gear",
		titleW = 420, titleH = 158, displayOrder = 37, top = TOP, onClose = function()
			WizardWindow.stopped()
		end })
	local body = win.body
	tabs = WindowKit.tabs(body, TABS, function(name)
		WizardWindow.show(name)
	end, { Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(1010, 54) })
	purses.coins = purse(body, 0, "coin", "Coins")
	purses.essence = purse(body, -206, "essence", "Essence")
	purses.coins.frame.Activated:Connect(function()
		ctx.openCoinStore()
	end)
	purses.essence.frame.Activated:Connect(function()
		ctx.toast("Essence drops from enemies in the Endless Tower and in missions. Enchanting needs it.", Color3.fromRGB(236, 200, 255))
	end)
	buildGear(body)
	-- the Enchant and Stats pages
	local enchant = UI.new("Frame", { Name = "Enchant", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, Y0), Size = UDim2.fromOffset(BODY_W, PAGE_H), Visible = false, ZIndex = 3 }, body)
	pages.Enchant = enchant
	EnchantPage.build(enchant, ctx, { width = BODY_W, height = PAGE_H, select = function(key)
		selected = key
	end })
	local stats = UI.new("Frame", { Name = "Stats", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, Y0), Size = UDim2.fromOffset(BODY_W, PAGE_H), Visible = false, ZIndex = 3 }, body)
	pages.Stats = stats
	StatsWindow.build(stats, BODY_W, PAGE_H, function()
		win.close()
	end)
end

function WizardWindow.refresh()
	if not win or not win.isOpen() then
		return
	end
	local st = ctx.state
	purses.coins.text.Text = UI.number(st.coins or 0)
	purses.essence.text.Text = UI.number(st.essence or 0)
	if current == "Gear" then
		paintGear()
	elseif current == "Enchant" then
		EnchantPage.refresh()
	elseif current == "Stats" then
		StatsWindow.refresh()
	end
end

-- Chooses a slot on the Gear tab (a slot key, or a locked slot's name).
function WizardWindow.select(key)
	if change.open then
		WizardWindow.closeChange()
	end
	selected = key
	ctx.sound("click")
	paintGear()
	-- the pane pops a little when a new slot shows
	local s = pane.frame:FindFirstChild("Pop") or UI.new("UIScale", { Name = "Pop" }, pane.frame)
	s.Scale = 0.96
	tween(s, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- Shows a tab; key (optional) the slot the Enchant tab starts on.
function WizardWindow.show(name, key)
	current = name
	for _, n in TABS do
		pages[n].Visible = n == name
	end
	tabs.set(name)
	if name == "Enchant" then
		EnchantPage.choose(if key and GearInfo.slot(ctx.state, key) then key else nil)
	end
	WizardWindow.refresh()
end

function WizardWindow.isOpen()
	return win ~= nil and win.isOpen()
end

-- Opens on a tab ("Gear" by default).
function WizardWindow.open(tab, key)
	if not win then
		build()
	end
	avatar.dirty = true
	if not change.open then
		local st = ctx.state
		selected = if st.carried and st.carried[st.active or 1] then "w" .. (st.active or 1) else "cape"
	end
	win.show()
	WizardWindow.show(tab or "Gear", key)
	ctx.sound("unlock")
	if not stepper then
		stepper = RunService.RenderStepped:Connect(function(dt)
			if avatar.ring then
				avatar.ring.Rotation = (avatar.ring.Rotation + dt * 6) % 360
			end
			if current == "Gear" then
				if avatar.view then
					avatar.view.step(avatar.view, dt)
				end
				for _, card in cards do
					if card.view then
						card.view.step(card.view, dt)
					end
				end
			elseif current == "Enchant" then
				EnchantPage.step(dt)
			end
		end)
	end
end

-- The window closed: nothing turns while it is shut, and the wizard is copied afresh next time.
function WizardWindow.stopped()
	if stepper then
		stepper:Disconnect()
		stepper = nil
	end
	if avatar.view then
		avatar.view.destroy()
		avatar.view = nil
	end
	avatar.dirty = true
	if change.open then
		WizardWindow.closeChange()
	end
	EnchantPage.stopped()
end

function WizardWindow.close()
	if win then
		win.close()
	end
end

-- The server's "enchanted" event: the forge celebrates.
function WizardWindow.enchanted(data)
	if win and win.isOpen() then
		EnchantPage.celebrate(data)
		purses.essence.bump.Scale = 1.15
		tween(purses.essence.bump, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end

-- The wizard's look changed (a cape, the item in hand): the avatar is copied again once the server has dressed them.
function WizardWindow.looksChanged()
	avatar.dirty = true
	if win and win.isOpen() then
		task.delay(0.35, function()
			if win.isOpen() and current == "Gear" then
				paintAvatar()
			end
		end)
	end
end

function WizardWindow.init(context)
	ctx = context
end

return WizardWindow
