-- The Coin Shop (wiki/concepts/coin-store.md, since 2026-12-12): packs of coins bought with Robux. A window over the
-- game with the packs of Config.CoinPacks side by side, each on a card: its picture, name, coins, its bonus over the
-- Pouch's rate, what the coins would buy in Wands & Staffs, and a green button with its price in Robux. The tagged
-- packs (MOST POPULAR, BEST VALUE) glow and wear a ribbon. A press asks Roblox for the purchase
-- (MarketplaceService:PromptProductPurchase); the server pays once Roblox confirms it and the save has it
-- (StoreService, ProgressionService.grantPack), and its "purchased" event shows the pack in the item reveal, then flies
-- its coins into the shop's purse, or the HUD's when the shop is shut. Opened from the "+" on the HUD's purse and on
-- the book shops' and Spellbook's purses, and from a shop's "Need N more coins".
--
-- The art was generated with Nano Banana 3 (tools/ui_art/gen_ui.py coins) and uploaded on 2026-12-12.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))
local UI = require(script.Parent.UIKit)
local T = UI.Theme

local CoinStore = {}

local ART = {
	Pouch = "rbxassetid://87447000723913", -- a purple velvet pouch, coins spilling out (512 square)
	Sack = "rbxassetid://117336516249372", -- a leather sack overflowing with coins
	Chest = "rbxassetid://123524521658726", -- an open treasure chest piled high
	Hoard = "rbxassetid://70915809581893", -- a dragon's hoard: a mountain of coins, gems, a crown, a green tail
	Vault = "rbxassetid://117643357639793", -- the archmage's vault: a violet chest with an orb, stacks and rays
	card = "rbxassetid://104417976455355", -- a pack's card: violet velvet in a slim gold frame, 531 x 768
	cardHot = "rbxassetid://78805418333189", -- a tagged pack's card, glowing gold from below, 574 x 768
	ribbon = "rbxassetid://119957789865353", -- the tag's crimson ribbon, 768 x 142
	button = "rbxassetid://139297161886097", -- the green price button, 768 x 176
	title = "rbxassetid://129072835887944", -- "Coin Shop" lettering, 768 x 337
	panel = "rbxassetid://91619256124002", -- the window: starry velvet in a gold frame, 1024 x 554, nine-sliced at 128
}
CoinStore.art = ART

local ROBUX = utf8.char(0xE002) -- Roblox's Robux sign in its fonts
local W, H = 1500, 760 -- the window, in design pixels; a UIScale fits it to the screen
local CARD_W, CARD_H, GAP = 256, 490, 26
local PAD_X, PAD_Y = 36, 34 -- room round the cards inside their scrolling row, for the glows, ribbons and the lift
local ROW_W = 0 -- the cards side by side (build)
local COMPACT_BELOW = 0.62 -- a smaller fit than this (a phone) shows the cards bigger, in a row that scrolls sideways
local CENTER = Vector2.new(0.5, 0.5)
local GREEN = Color3.fromRGB(150, 236, 140)

local player = Players.LocalPlayer
local ctx
local gui, scale, purseText, purseBump
local parts = {} -- the window's pieces that the layout moves: stage, title, subtitle, row, footer
local cards = {}
local shown = 0 -- the purse's number as drawn: it counts up as bought coins land
local held = 0 -- coins bought but not landed yet (they fly in after the reveal)
local pending = nil -- the pack whose Roblox purchase prompt is up
local frame

local function tween(object, seconds, goal, style, direction)
	local t = TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

-- What a pack's coins (with the purse) would buy at Wands & Staffs: the dearest wand or staff not owned that they
-- reach, then the dearest the rest reaches, and so on. "Astral Compass + 4 more", or nil when nothing is left to buy.
local function buys(coinPack)
	local budget = ctx.state.coins + coinPack.coins
	local left = {}
	for _, item in ipairs(Config.Equipment) do
		if not ctx.state.owned[item.id] then
			table.insert(left, item)
		end
	end
	table.sort(left, function(a, b)
		return a.price > b.price
	end)
	local first, more = nil, 0
	for _, item in ipairs(left) do
		if item.price <= budget then
			budget -= item.price
			if first then
				more += 1
			else
				first = item
			end
		end
	end
	if not first then
		return if #left == 0 then "More runes and ready spells" else nil
	end
	return first.name .. (if more > 0 then "  + " .. more .. " more" else "")
end

local function setPurse(value)
	shown = value
	if purseText then
		purseText.Text = UI.number(math.floor(value))
	end
end

local function bump()
	if purseBump then
		purseBump.Scale = 1.18
		tween(purseBump, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end

local function refreshCards()
	for _, card in cards do
		local line = buys(card.pack)
		card.buys.Text = line or ""
		card.buysHeading.Visible = line ~= nil
		local waiting = pending == card.pack.id
		card.price.Text = if waiting then "..." else ROBUX .. " " .. card.pack.robux
	end
end

-- Fits the window to the screen. A screen big enough shows it whole (1500 x 760, every card in view). A smaller one (a
-- phone) gets the compact window: no subtitle or footer, the title smaller, the cards as big as the height allows in a
-- row that scrolls sideways.
local function layout()
	if not gui then
		return
	end
	local view = workspace.CurrentCamera.ViewportSize
	local fit = math.min(view.X / (W + 60), view.Y / (H + 150))
	local compact = fit < COMPACT_BELOW
	local s, w, h, rowY
	if compact then
		h = CARD_H + 2 * PAD_Y + 96
		s = math.clamp((view.Y - 12) / (h + 40), 0.3, 1)
		w = math.min(W, (view.X - 24) / s)
		rowY = 62
	else
		s, w, h, rowY = math.min(fit, 1.5), W, H, 150
	end
	scale.Scale = s
	parts.stage.Size = UDim2.fromOffset(w, h)
	parts.stage.Position = UDim2.new(0.5, 0, 0.5, if compact then 6 else 20)
	parts.subtitle.Visible = not compact
	parts.footer.Visible = not compact
	parts.title.Size = if compact then UDim2.fromOffset(296, 130) else UDim2.fromOffset(456, 200)
	parts.purse.Position = UDim2.new(1, -70, 0, if compact then 4 else 36)
	local rowW = math.min(ROW_W + 2 * PAD_X, w - 40)
	parts.row.Size = UDim2.fromOffset(rowW, CARD_H + 2 * PAD_Y)
	parts.row.Position = UDim2.new(0.5, 0, 0, rowY)
	parts.row.ScrollBarThickness = if rowW < ROW_W + 2 * PAD_X then 8 else 0
end

local function buy(coinPack)
	if pending then
		return
	end
	if coinPack.productId ~= 0 then
		pending = coinPack.id
		refreshCards()
		local ok, problem = pcall(MarketplaceService.PromptProductPurchase, MarketplaceService, player, coinPack.productId)
		if not ok then
			pending = nil
			refreshCards()
			warn("[Spellsmith] coin shop: " .. tostring(problem))
			ctx.toast("The purchase could not start. Try again in a moment.", T.Danger)
		end
	elseif RunService:IsStudio() then
		ctx.studioPack(coinPack.id) -- no product yet: Studio pays it as Roblox's test purchase would (StoreService)
	else
		ctx.toast("Coming soon!", T.GoldLight)
	end
end

-- The Shop's Coins tab shows the packs as its own tiles (Shop.luau, since 2026-12-14) and buys through here.
CoinStore.buy = buy
CoinStore.buys = buys
function CoinStore.pending()
	return pending
end
function CoinStore.held()
	return held
end

local function buildCard(parent, coinPack, index)
	local hot = coinPack.tag ~= nil
	local holder = UI.new("Frame", { Name = coinPack.id, BackgroundTransparency = 1, Position = UDim2.fromOffset(PAD_X + (index - 1) * (CARD_W + GAP), PAD_Y),
		Size = UDim2.fromOffset(CARD_W, CARD_H) }, parent)
	local lift = UI.new("Frame", { Name = "Lift", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, holder)
	if hot then
		local glow = UI.image("glow_soft", { Name = "Glow", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 56, 1, 56),
			ImageColor3 = T.Gold, ImageTransparency = 0.35, ZIndex = 1 }, lift, 40)
		TweenService:Create(glow, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { ImageTransparency = 0.75 }):Play()
	end
	local face = UI.new("ImageButton", { Name = "Card", BackgroundTransparency = 1, AutoButtonColor = false, Image = if hot then ART.cardHot else ART.card,
		Size = UDim2.fromScale(1, 1), ZIndex = 2, Selectable = false }, lift)
	if hot then
		local ribbon = UI.new("ImageLabel", { Name = "Ribbon", BackgroundTransparency = 1, Image = ART.ribbon, AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(CARD_W + 34, 58), ZIndex = 6 }, lift)
		UI.label({ Name = "Tag", AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.new(0.7, 0, 0, 26), Text = coinPack.tag,
			FontFace = T.Heavy, TextSize = 19, TextColor3 = Color3.fromRGB(255, 244, 214), ZIndex = 7 }, ribbon, 2)
	end
	local top = if hot then 40 else 30
	local picture = UI.new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, Image = ART[coinPack.id], AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, top), Size = UDim2.fromOffset(196, 196), ZIndex = 4 }, lift)
	UI.title({ Name = "PackName", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 240), Size = UDim2.new(1, -20, 0, 32),
		Text = coinPack.name, TextSize = 27, ZIndex = 5 }, lift, 2)
	-- the coins: the number with a coin before it, centred together
	local amount = UI.new("Frame", { Name = "Coins", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 276),
		Size = UDim2.fromOffset(CARD_W - 20, 48), ZIndex = 5 }, lift)
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, amount)
	UI.image("icon_coin", { Name = "Coin", LayoutOrder = 1, Size = UDim2.fromOffset(40, 40), ZIndex = 5 }, amount)
	UI.label({ Name = "Amount", LayoutOrder = 2, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 48), Text = UI.number(coinPack.coins),
		FontFace = T.Heavy, TextSize = 42, TextColor3 = T.GoldLight, ZIndex = 5 }, amount, 2.5)
	-- the bonus over the Pouch's rate, a green pill; the Pouch's says it is where to start
	local pill = UI.new("Frame", { Name = "Bonus", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 330), Size = UDim2.fromOffset(164, 32),
		BackgroundColor3 = Color3.fromRGB(36, 112, 52), ZIndex = 5 }, lift)
	UI.corner(pill, UDim.new(0.5, 0))
	if coinPack.bonus > 0 then
		UI.stroke(pill, GREEN, 1.5, 0.1)
		UI.gradient(pill, Color3.fromRGB(64, 160, 72), Color3.fromRGB(28, 96, 44))
	else
		UI.stroke(pill, T.Lilac, 1.5, 0.3)
		UI.gradient(pill, Color3.fromRGB(92, 64, 140), Color3.fromRGB(56, 36, 92))
	end
	UI.label({ Size = UDim2.fromScale(1, 1), Text = if coinPack.bonus > 0 then "+" .. coinPack.bonus .. "% BONUS" else "STARTER",
		FontFace = T.Heavy, TextSize = 19, ZIndex = 6 }, pill, 1.5)
	local buysHeading = UI.label({ Name = "BuysHeading", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 372), Size = UDim2.new(1, -20, 0, 18),
		Text = "ENOUGH FOR", FontFace = T.Heavy, TextSize = 14, TextColor3 = T.Muted, ZIndex = 5 }, lift, 1)
	local buysLine = UI.label({ Name = "Buys", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 390), Size = UDim2.new(1, -20, 0, 24),
		Text = "", FontFace = T.Bold, TextSize = 19, TextColor3 = T.Lilac, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5 }, lift, 1.5)
	-- the price: Roblox's Robux sign and the number, on the green button
	local button = UI.new("ImageButton", { Name = "Buy", BackgroundTransparency = 1, AutoButtonColor = false, Image = ART.button, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(224, 56), ZIndex = 5 }, lift)
	local price = UI.label({ Name = "Price", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, -1), Text = "", FontFace = T.Heavy, TextSize = 30, ZIndex = 6 }, button, 2)
	local pressScale = UI.new("UIScale", {}, button)

	local liftScale = UI.new("UIScale", {}, lift)
	local function hover(on)
		tween(liftScale, 0.18, { Scale = if on then 1.04 else 1 }, Enum.EasingStyle.Back)
		tween(picture, 0.25, { Rotation = if on then -4 else 0, Size = UDim2.fromOffset(if on then 198 else 186, if on then 198 else 186) }, Enum.EasingStyle.Back)
	end
	for _, target in { face, button } do
		target.MouseEnter:Connect(function() hover(true) end)
		target.MouseLeave:Connect(function() hover(false) end)
		target.SelectionGained:Connect(function() hover(true) end)
		target.SelectionLost:Connect(function() hover(false) end)
		target.Activated:Connect(function()
			pressScale.Scale = 0.92
			tween(pressScale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
			buy(coinPack)
		end)
	end
	cards[index] = { pack = coinPack, holder = holder, picture = picture, top = top, price = price, buys = buysLine, buysHeading = buysHeading, button = button }
end

local function build()
	gui = UI.new("ScreenGui", { Name = "SpellsmithCoinStore", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 39,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false }, player:WaitForChild("PlayerGui"))
	-- the dim behind the window: a click on it closes the shop
	local shade = UI.button({ Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 6, 20), BackgroundTransparency = 0.35 }, gui)
	shade.Activated:Connect(function()
		CoinStore.close()
	end)
	local stage = UI.new("Frame", { Name = "Stage", AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.5, 20), Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1 }, gui)
	scale = UI.new("UIScale", {}, stage)
	local panel = UI.new("ImageButton", { Name = "Window", BackgroundTransparency = 1, AutoButtonColor = false, Image = ART.panel, Size = UDim2.fromScale(1, 1),
		ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(128, 128, 1024 - 128, 554 - 128), SliceScale = 0.75, Selectable = false }, stage)
	panel:SetAttribute("Silent", true) -- a click on the window itself is no press (ButtonSounds)
	parts.stage = stage
	parts.title = UI.new("ImageLabel", { Name = "Title", BackgroundTransparency = 1, Image = ART.title, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 2),
		Size = UDim2.fromOffset(456, 200), ZIndex = 8 }, stage)
	parts.subtitle = UI.label({ Name = "Subtitle", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 98), Size = UDim2.fromOffset(900, 26),
		Text = "Fill your purse and claim the wands, staffs and spells you want now.", FontFace = T.Bold, TextSize = 21, TextColor3 = T.GoldLight, ZIndex = 8 }, stage, 1.5)

	-- the purse, top right: the HUD's purse art and the coins it holds
	local purse = UI.image("frame_button_purple", { Name = "Purse", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -70, 0, 36), Size = UDim2.fromOffset(230, 56), ZIndex = 8 }, stage, 24)
	purseBump = UI.new("UIScale", {}, purse)
	UI.image("icon_coin", { Name = "Coin", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(40, 40), ZIndex = 9 }, purse)
	purseText = UI.label({ Name = "Coins", Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -72, 1, 0), Text = "", FontFace = T.Heavy, TextSize = 28,
		TextColor3 = T.GoldLight, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 9 }, purse, 2)
	CoinStore.purse = purse
	parts.purse = purse

	local close = UI.imageButton("frame_close", { Name = "Close", AnchorPoint = CENTER, Position = UDim2.new(1, -18, 0, 18), Size = UDim2.fromOffset(68, 68), ZIndex = 9 }, stage)
	close.Activated:Connect(function()
		CoinStore.close()
	end)

	-- the cards, in a row that scrolls sideways when the window is narrower than they are (a phone)
	ROW_W = #Config.CoinPacks * CARD_W + (#Config.CoinPacks - 1) * GAP
	local row = UI.new("ScrollingFrame", { Name = "Packs", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), ZIndex = 2,
		CanvasSize = UDim2.fromOffset(ROW_W + 2 * PAD_X, CARD_H + 2 * PAD_Y), ScrollingDirection = Enum.ScrollingDirection.X,
		ScrollBarImageColor3 = T.Gold, ScrollBarThickness = 0, ElasticBehavior = Enum.ElasticBehavior.WhenScrollable, Selectable = false }, stage)
	for i, coinPack in ipairs(Config.CoinPacks) do
		buildCard(row, coinPack, i)
	end
	parts.row = row
	parts.footer = UI.label({ Name = "Footer", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -18), Size = UDim2.fromOffset(1200, 40),
		Text = "Coins land in your purse at once and are saved with your progress. Spend them at Wands & Staffs and in the Spells Market.",
		FontFace = T.Regular, TextSize = 17, TextColor3 = T.Muted, TextWrapped = true, ZIndex = 8 }, stage, 1)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
	layout()
end

function CoinStore.isOpen()
	return gui ~= nil and gui.Enabled
end

-- Opens the shop over whatever is on the screen (a book shop stays under it).
function CoinStore.open()
	if not gui then
		build()
	end
	if gui.Enabled then
		return
	end
	setPurse(ctx.state.coins - held)
	refreshCards()
	layout()
	gui.Enabled = true
	ctx.sound("unlock")
	-- in: the window pops up, the cards follow one after another
	local stage = gui.Stage
	local s = UI.new("UIScale", { Scale = 0.85 }, stage.Window)
	tween(s, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(0.35, function() s:Destroy() end)
	parts.row.CanvasPosition = Vector2.zero
	for i, card in cards do
		local x = PAD_X + (i - 1) * (CARD_W + GAP)
		card.holder.Position = UDim2.fromOffset(x, PAD_Y + 40)
		task.delay(0.04 * i, function()
			tween(card.holder, 0.35, { Position = UDim2.fromOffset(x, PAD_Y) }, Enum.EasingStyle.Back)
		end)
	end
	frame = RunService.RenderStepped:Connect(function(dt)
		local target = ctx.state.coins - held
		if shown > target then
			setPurse(target) -- spending shows at once
		elseif shown < target then
			setPurse(math.min(target, shown + math.max(1, (target - shown) * math.min(1, dt * 5))))
		end
	end)
	if UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1 then
		GuiService.SelectedObject = cards[3] and cards[3].button
	end
end

function CoinStore.close()
	if not CoinStore.isOpen() then
		return
	end
	gui.Enabled = false
	if frame then
		frame:Disconnect()
		frame = nil
	end
	if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
		GuiService.SelectedObject = nil
	end
end

-- The game's state changed (the server's snapshot): the purse and the "Enough for" lines follow.
function CoinStore.refresh()
	if CoinStore.isOpen() then
		refreshCards()
	end
end

-- The server paid a pack ({ pack = id, coins = n }): the reveal shows it, then its coins fly into the purse.
function CoinStore.purchased(data)
	local coinPack = Config.coinPack(data.pack)
	local coins = tonumber(data.coins) or 0
	if not coinPack or coins <= 0 then
		return
	end
	pending = nil
	held += coins
	ctx.holdCoins(coins) -- the HUD's purse waits for the coins too
	refreshCards()
	ctx.reveal({
		heading = string.upper(coinPack.name),
		name = "+" .. UI.number(coins) .. " Coins",
		detail = "Thank you for supporting Spellsmith!",
		picture = ART[coinPack.id],
		after = function()
			held -= coins
			ctx.holdCoins(-coins)
			local shop = ctx.shopPurse and ctx.shopPurse() -- the Shop's own purse, while its window is open
			if CoinStore.isOpen() then
				ctx.fly(coins, { wallet = CoinStore.purse, layer = gui, bump = bump, count = 24 })
			elseif shop then
				ctx.fly(coins, { wallet = shop.wallet, layer = shop.layer, bump = shop.bump, count = 24 })
			else
				ctx.fly(coins, { count = 24 })
			end
		end,
	})
end

function CoinStore.init(context)
	ctx = context
	-- Roblox's own prompt closed: bought (the server's "purchased" follows) or not
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, isPurchased)
		if userId ~= player.UserId then
			return
		end
		local coinPack = Config.coinPack(productId)
		if coinPack and pending == coinPack.id then
			pending = nil
			refreshCards()
			if isPurchased then
				ctx.toast("Thank you! Your coins are on their way.", T.GoldLight)
			end
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB and CoinStore.isOpen() then
			CoinStore.close()
		end
	end)
end

return CoinStore
