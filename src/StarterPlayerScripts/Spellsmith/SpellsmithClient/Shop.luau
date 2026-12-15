-- The Shop (wiki/concepts/shop.md, since 2026-12-14): everything sold for Robux, in one window with four tabs.
--   Featured  the bundles (Config.Bundles): the Starter Pack first, each bought once; coins, a cape and potions
--   Passes    the game passes (Config.Passes): VIP, 2x Coins, 2x XP, Arcane Holster, Sky Walker; owned ones say so
--   Potions   2x coins or XP for a time (Config.Boosts); a running potion's time left shows on its tile
--   Coins     the Coin Shop's five packs (Config.CoinPacks), bought through CoinStore.luau
-- Each tab shows what it sells on the left and one pane on the right for the one that is chosen: its picture large,
-- what it gives line by line in text large enough to read, and the one buy button. A tab of more than three is a grid
-- of square tiles, three across (a picture, a name, a price); a tab of three or fewer is a banner each, one above the
-- other (the picture, the name, a line of what is inside, the price). Until that evening every item was a
-- tall card with small lines at its top, its price at its foot and nothing between.
-- A press on the pane's button asks Roblox for the purchase (PromptGamePassPurchase / PromptProductPurchase); the
-- server pays it once Roblox confirms it (StoreService) and its "purchased" event shows it in the item reveal. A pass or
-- product whose id is still 0 is granted by Studio for testing and says "Coming soon!" on a live server. Opened from
-- the HUD's Shop button, the lobby's floating displays and anything that names a tab (Shop.open("Passes")).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))
local UI = require(script.Parent.UIKit)
local WindowKit = require(script.Parent.WindowKit)
local ShopArt = require(script.Parent.ShopArt)
local CoinStore = require(script.Parent.CoinStore)
local T = UI.Theme

local Shop = {}

local player = Players.LocalPlayer
local ROBUX = WindowKit.ROBUX
local W, H = 1500, 800
local TOP = 68 -- the content's top in the window's body, under the tabs
local AREA_H = 576 -- its height, above the footer
local GRID_W = 850 -- the tiles' side
local TILE, GAP = 262, 22
local BANNER_W, BANNER_H = 830, 176 -- a tab of three or fewer: a banner each, in the row plate's own shape
local PANE_X, PANE_W = 874, 546
local CENTER = Vector2.new(0.5, 0.5)
local LEFT = Enum.TextXAlignment.Left
local GREEN = Color3.fromRGB(150, 236, 140)
local TABS = { "Featured", "Passes", "Potions", "Coins" }

local ctx
local win, tabs, current
local pages = {} -- [tab] = Frame
local tiles = {} -- [tab] = { { item, plate, chip, chipText, scale } }
local chosen = {} -- [tab] = index
local pane = {} -- the right side's parts
local purse = {} -- the window's purse: frame, text, bump
local pending = nil

local function duration(minutes)
	return if minutes >= 60 then string.format("%d hour%s", minutes // 60, if minutes >= 120 then "s" else "") else minutes .. " minutes"
end

-- What each tab sells, as the tiles and the pane read it: kind ("pass" | "boost" | "bundle" | "coins"), entry (its
-- Config row), picture, heading (the small line under the name), lines() (what it gives) and short (a tall tile's line).
local function catalogue(tab)
	local out = {}
	if tab == "Featured" then
		for _, b in ipairs(Config.Bundles) do
			local cape = Config.cape(b.cape)
			table.insert(out, { kind = "bundle", entry = b, picture = ShopArt[b.id], heading = "BUNDLE  ·  ONCE PER WIZARD",
				short = string.format("%s coins, a cape and %s of 2x", UI.number(b.coins), duration(b.boost)),
				lines = function()
					return {
						string.format("%s coins", UI.number(b.coins)),
						if cape then string.format("%s (cape %s), yours at once", cape.name, cape.tier) else nil,
						string.format("%s of 2x coins and 2x XP", duration(b.boost)),
						string.format("Worth %s %d bought apart", ROBUX, b.worth),
					}
				end })
		end
	elseif tab == "Passes" then
		for _, pass in ipairs(Config.Passes) do
			table.insert(out, { kind = "pass", entry = pass, picture = ShopArt[pass.id], heading = "GAME PASS  ·  YOURS FOR GOOD", short = pass.perks[1],
				lines = function()
					return pass.perks
				end })
		end
	elseif tab == "Potions" then
		for _, boost in ipairs(Config.Boosts) do
			local what = if boost.kind == "both" then "2x coins and 2x XP" elseif boost.kind == "xp" then "2x XP" else "2x coins"
			table.insert(out, { kind = "boost", entry = boost, picture = ShopArt[boost.id], heading = "POTION  ·  BUY AS MANY AS YOU LIKE",
				short = string.format("%s for %s", what, duration(boost.minutes)),
				lines = function()
					return { what .. " from everything", "For " .. duration(boost.minutes) .. " of play", "The time runs only while you play",
						"Stacks with passes: up to 4x" }
				end })
		end
	else
		for _, pack in ipairs(Config.CoinPacks) do
			table.insert(out, { kind = "coins", entry = pack, picture = CoinStore.art[pack.id], heading = "COIN PACK  ·  IN YOUR PURSE AT ONCE",
				short = UI.number(pack.coins) .. " coins",
				lines = function()
					local buys = CoinStore.buys(pack)
					return {
						UI.number(pack.coins) .. " coins",
						if pack.bonus > 0 then string.format("+%d%% bonus coins over the Coin Pouch", pack.bonus) else "The place to start",
						if buys then "Enough for " .. buys else nil,
					}
				end })
		end
	end
	return out
end

local function owned(item)
	local st = ctx.state
	if item.kind == "pass" then
		return table.find(st.passes or {}, item.entry.id) ~= nil
	elseif item.kind == "bundle" then
		return table.find(st.bundles or {}, item.entry.id) ~= nil
	end
	return false
end

local function waiting(item)
	if item.kind == "coins" then
		return CoinStore.pending() == item.entry.id
	end
	return pending == item.entry.id
end

-- A running potion's seconds left for a potion's tile (0 for anything else).
local function running(item)
	if item.kind ~= "boost" then
		return 0
	end
	local left = ctx.state.boostLeft
	if not left then
		return 0
	end
	if item.entry.kind == "both" then
		return math.min(left("coins"), left("xp"))
	end
	return left(item.entry.kind)
end

local function buy(item)
	if owned(item) then
		return
	end
	if item.kind == "coins" then
		CoinStore.buy(item.entry) -- its own prompt, "purchased" event and reveal (CoinStore.luau)
		Shop.refresh()
		return
	end
	if pending then
		return
	end
	local entry = item.entry
	local id = if item.kind == "pass" then entry.passId else entry.productId
	if id ~= 0 then
		pending = entry.id
		Shop.refresh()
		local ok, problem = pcall(function()
			if item.kind == "pass" then
				MarketplaceService:PromptGamePassPurchase(player, id)
			else
				MarketplaceService:PromptProductPurchase(player, id)
			end
		end)
		if not ok then
			pending = nil
			Shop.refresh()
			warn("[Spellsmith] shop: " .. tostring(problem))
			ctx.toast("The purchase could not start. Try again in a moment.", T.Danger)
		end
	elseif RunService:IsStudio() then
		ctx.meta("devBuy", item.kind, entry.id) -- not on Roblox yet: Studio grants it as a test purchase (StoreService)
	else
		ctx.toast("Coming soon!", T.GoldLight)
	end
end

---------------------------------------------------------------- the pane

local function buildPane(body)
	local frame = WindowKit.plate(body, { Name = "Pane", Position = UDim2.fromOffset(PANE_X, TOP), Size = UDim2.fromOffset(PANE_W, AREA_H), ZIndex = 3 }, "row")
	pane.frame = frame
	local mid = PANE_W / 2
	pane.rays = UI.image("fx_rays", { Name = "Rays", AnchorPoint = CENTER, Position = UDim2.fromOffset(mid, 138), Size = UDim2.fromOffset(330, 330),
		ImageColor3 = T.Gold, ImageTransparency = 0.8, ZIndex = 4 }, frame)
	TweenService:Create(pane.rays, TweenInfo.new(40, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()
	UI.image("glow_round", { Name = "Glow", AnchorPoint = CENTER, Position = UDim2.fromOffset(mid, 138), Size = UDim2.fromOffset(300, 300),
		ImageColor3 = Color3.fromRGB(200, 150, 255), ImageTransparency = 0.5, ZIndex = 4 }, frame)
	pane.picture = UI.new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromOffset(mid, 136),
		Size = UDim2.fromOffset(216, 216), ZIndex = 5 }, frame)
	pane.pop = UI.new("UIScale", {}, pane.picture)
	pane.name = UI.title({ Name = "ItemName", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(mid, 248), Size = UDim2.fromOffset(PANE_W - 40, 44),
		Text = "", TextSize = 36, ZIndex = 5 }, frame, 3)
	pane.heading = UI.label({ Name = "Heading", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(mid, 293), Size = UDim2.fromOffset(PANE_W - 40, 20),
		Text = "", FontFace = T.Heavy, TextSize = 15, TextColor3 = T.Muted, ZIndex = 5 }, frame, 1)
	pane.lines = {}
	for i = 1, 4 do
		local line = UI.new("Frame", { Name = "Line" .. i, BackgroundTransparency = 1, Position = UDim2.fromOffset(50, 326 + (i - 1) * 34), Size = UDim2.fromOffset(PANE_W - 90, 30), ZIndex = 5 }, frame)
		UI.image("orn_gem", { Name = "Bullet", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.fromOffset(22, 22), ZIndex = 5 }, line)
		local text = UI.label({ Name = "Text", Position = UDim2.fromOffset(32, 0), Size = UDim2.fromOffset(PANE_W - 122, 30), Text = "", FontFace = T.Bold,
			TextColor3 = T.Text, TextXAlignment = LEFT, ZIndex = 5 }, line, 1.5)
		WindowKit.fitText(text, 23) -- a long line shrinks to stay on one
		pane.lines[i] = { frame = line, text = text }
	end
	pane.state = UI.label({ Name = "State", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(mid, 464), Size = UDim2.fromOffset(PANE_W - 40, 24),
		Text = "", FontFace = T.Heavy, TextSize = 19, TextColor3 = GREEN, ZIndex = 5 }, frame, 1.5)
	pane.button, pane.price = WindowKit.buyButton(frame, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(380, 70) })
	pane.price.TextSize = 34
	pane.button.Activated:Connect(function()
		local list = current and tiles[current]
		local tile = list and list[chosen[current] or 1]
		if tile then
			buy(tile.item)
		end
	end)
end

local function fillPane(item)
	pane.picture.Image = item.picture or ""
	pane.name.Text = item.entry.name
	pane.heading.Text = item.heading
	local lines = {}
	for _, line in item.lines() do -- a row may be left out (nil): the rest close up
		table.insert(lines, line)
	end
	for i, row in pane.lines do
		row.frame.Visible = lines[i] ~= nil
		row.text.Text = lines[i] or ""
		row.text.TextColor3 = if i == 1 then T.GoldLight else T.Text
	end
	local own, left = owned(item), running(item)
	pane.state.Text = if own then (if item.kind == "pass" then "Yours for good" else "Claimed")
		elseif left > 0 then "RUNNING  ·  " .. WindowKit.clock(left) .. " left"
		else ""
	pane.price.Text = if own then "OWNED" elseif waiting(item) then "..." else ROBUX .. " " .. item.entry.robux
	pane.button.ImageTransparency = if own then 0.5 else 0
end

---------------------------------------------------------------- the tiles

local function choose(tab, index, quiet)
	chosen[tab] = index
	for i, tile in tiles[tab] do
		WindowKit.setPlate(tile.plate, if tile.banner then (if i == index then "rowHot" else "row") else (if i == index then "hot" else "tile"))
	end
	if tab == current then
		fillPane(tiles[tab][index].item)
		if not quiet then
			pane.pop.Scale = 0.86
			WindowKit.tween(pane.pop, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
		end
	end
end

local function buildTab(body, tab)
	local page = UI.new("Frame", { Name = tab, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, TOP), Size = UDim2.fromOffset(GRID_W, AREA_H), Visible = false, ZIndex = 3 }, body)
	pages[tab] = page
	tiles[tab] = {}
	local items = catalogue(tab)
	local banner = #items <= 3
	local w, h = if banner then BANNER_W else TILE, if banner then BANNER_H else TILE
	local across = if banner then 1 else 3
	local rows = math.ceil(#items / across)
	local y0 = (AREA_H - (rows * h + (rows - 1) * GAP)) / 2
	for i, item in ipairs(items) do
		local r, c = (i - 1) // across, (i - 1) % across
		local inRow = math.min(across, #items - r * across)
		local x0 = (GRID_W - (inRow * w + (inRow - 1) * GAP)) / 2
		local holder = UI.new("Frame", { Name = item.entry.id, BackgroundTransparency = 1, Position = UDim2.fromOffset(x0 + c * (w + GAP) + w / 2, y0 + r * (h + GAP) + h / 2),
			AnchorPoint = CENTER, Size = UDim2.fromOffset(w, h), ZIndex = 3 }, page)
		local scale = UI.new("UIScale", {}, holder)
		local plate = WindowKit.plate(holder, { Size = UDim2.fromOffset(w, h), ZIndex = 3 }, if banner then "row" else "tile", true)
		local glowColor = if item.entry.tag then T.Gold else Color3.fromRGB(190, 140, 255)
		local chip, chipText
		if banner then
			-- the picture at the left, the name and what is inside beside it, the price at the right
			UI.image("glow_round", { Name = "Glow", AnchorPoint = CENTER, Position = UDim2.fromOffset(104, h / 2), Size = UDim2.fromOffset(190, 190),
				ImageColor3 = glowColor, ImageTransparency = 0.6, ZIndex = 4 }, holder)
			UI.new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, Image = item.picture or "", AnchorPoint = CENTER,
				Position = UDim2.fromOffset(104, h / 2), Size = UDim2.fromOffset(154, 154), ZIndex = 5 }, holder)
			UI.title({ Name = "ItemName", Position = UDim2.fromOffset(200, 38), Size = UDim2.fromOffset(380, 40), Text = item.entry.name, TextSize = 32,
				TextXAlignment = LEFT, ZIndex = 5 }, holder, 2.5)
			UI.label({ Name = "Short", Position = UDim2.fromOffset(200, 84), Size = UDim2.fromOffset(380, 52), Text = item.short, FontFace = T.Bold, TextSize = 20,
				TextColor3 = T.Lilac, TextWrapped = true, TextXAlignment = LEFT, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 5 }, holder, 1.3)
			chip, chipText = WindowKit.chip(holder, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -30, 0.5, if item.entry.tag then 12 else 0), Size = UDim2.fromOffset(204, 50) })
			if item.entry.tag then -- its ribbon over the price, on the banner's top edge
				local ribbon = WindowKit.ribbon(holder, item.entry.tag, 196, 6)
				ribbon.Position = UDim2.new(1, -132, 0, 16)
			end
		else
			local top = if item.entry.tag then 28 else 20
			UI.image("glow_round", { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, top - 14), Size = UDim2.fromOffset(178, 178),
				ImageColor3 = glowColor, ImageTransparency = 0.62, ZIndex = 4 }, holder)
			UI.new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, Image = item.picture or "", AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.new(0.5, 0, 0, top), Size = UDim2.fromOffset(150, 150), ZIndex = 5 }, holder)
			local name = UI.title({ Name = "ItemName", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -54), Size = UDim2.fromOffset(TILE - 30, 30),
				Text = item.entry.name, ZIndex = 5 }, holder, 2.2)
			WindowKit.fitText(name, 25)
			chip, chipText = WindowKit.chip(holder, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(172, 36) })
			if item.entry.tag then
				WindowKit.ribbon(holder, item.entry.tag, TILE, 6)
			end
		end
		plate.MouseEnter:Connect(function() WindowKit.tween(scale, 0.15, { Scale = if banner then 1.02 else 1.04 }, Enum.EasingStyle.Back) end)
		plate.MouseLeave:Connect(function() WindowKit.tween(scale, 0.15, { Scale = 1 }) end)
		plate.Activated:Connect(function()
			choose(tab, i)
		end)
		tiles[tab][i] = { item = item, plate = plate, chip = chip, chipText = chipText, scale = scale, banner = banner }
	end
end

local function build()
	win = WindowKit.new({ name = "SpellsmithShop", width = W, height = H, title = if ShopArt.titleShop ~= "" then ShopArt.titleShop else "Shop",
		titleW = 380, titleH = 163, displayOrder = 37, top = 92 })
	local body = win.body
	tabs = WindowKit.tabs(body, TABS, function(name)
		Shop.show(name)
	end)
	-- the purse, at the tabs' right end: what the wizard holds; a press shows the coin packs
	local box = UI.imageButton("frame_button_purple", { Name = "Purse", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 2), Size = UDim2.fromOffset(214, 50), ZIndex = 5 }, body, 22)
	purse.frame = box
	purse.bump = UI.new("UIScale", {}, box)
	UI.image("icon_coin", { Name = "Coin", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(36, 36), ZIndex = 6 }, box)
	purse.text = UI.label({ Name = "Coins", Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -66, 1, 0), Text = "", FontFace = T.Heavy, TextSize = 25,
		TextColor3 = T.GoldLight, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 6 }, box, 2)
	box.Activated:Connect(function()
		Shop.show("Coins")
	end)
	for _, tab in TABS do
		buildTab(body, tab)
	end
	buildPane(body)
	UI.label({ Name = "Footer", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 6), Size = UDim2.fromOffset(1200, 24),
		Text = "Purchases are saved with your progress. Everything here can also be earned in play, only slower.",
		FontFace = T.Regular, TextSize = 17, TextColor3 = T.Muted, ZIndex = 4 }, body, 1)
end

function Shop.refresh()
	if not win or not win.isOpen() then
		return
	end
	purse.text.Text = UI.number(math.max(0, (ctx.state.coins or 0) - CoinStore.held()))
	for _, list in tiles do
		for _, tile in list do
			local item = tile.item
			local own, left = owned(item), running(item)
			tile.chipText.Text = if own then "OWNED" elseif waiting(item) then "..." elseif left > 0 then WindowKit.clock(left) else ROBUX .. " " .. item.entry.robux
			tile.chip.ImageTransparency = if own then 0.55 else 0
			tile.chipText.TextColor3 = if own then T.Lilac else T.Text
		end
	end
	local tile = current and tiles[current][chosen[current] or 1]
	if tile then
		fillPane(tile.item)
	end
end

function Shop.show(name)
	current = name
	for n, page in pages do
		page.Visible = n == name
	end
	tabs.set(name)
	-- the first time a tab shows, it chooses what is still to buy: the first tile not owned
	if not chosen[name] then
		local pick = 1
		for i, tile in tiles[name] do
			if not owned(tile.item) then
				pick = i
				break
			end
		end
		chosen[name] = pick
	end
	choose(name, chosen[name], true)
	Shop.refresh()
end

function Shop.isOpen()
	return win ~= nil and win.isOpen()
end

-- Opens on a tab ("Featured" by default; a new wizard who has not bought the Starter Pack sees it first).
function Shop.open(tab)
	if not win then
		build()
	end
	win.show()
	Shop.show(tab or current or "Featured")
	ctx.sound("unlock")
end

function Shop.close()
	if win then
		win.close()
	end
end

-- Where bought coins fly to while this window is open (CoinStore.purchased): its purse.
function Shop.purse()
	if not Shop.isOpen() then
		return nil
	end
	return {
		wallet = purse.frame,
		layer = win.gui,
		bump = function()
			purse.bump.Scale = 1.18
			WindowKit.tween(purse.bump, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
			Shop.refresh()
		end,
	}
end

-- The server paid something ({ pass = id } | { boost = id } | { bundle = id, coins }): the reveal shows it.
function Shop.purchased(data)
	pending = nil
	if data.pass then
		local pass = Config.pass(data.pass)
		if pass then
			ctx.reveal({ heading = "GAME PASS", name = pass.name, detail = pass.perks[1], picture = ShopArt[pass.id] ~= "" and ShopArt[pass.id] or nil })
		end
	elseif data.boost then
		local boost = Config.boost(data.boost)
		if boost then
			ctx.reveal({ heading = "POTION", name = boost.name, detail = string.format("%s for %d minutes of play",
				if boost.kind == "both" then "2x coins and XP" elseif boost.kind == "xp" then "2x XP" else "2x coins", boost.minutes),
				picture = ShopArt[boost.id] ~= "" and ShopArt[boost.id] or nil })
		end
	elseif data.bundle then
		local b = Config.bundle(data.bundle)
		if b then
			local cape = Config.cape(b.cape)
			ctx.reveal({ heading = "BUNDLE UNLOCKED", name = b.name, detail = string.format("+%s coins%s", UI.number(data.coins or b.coins),
				if cape then "  ·  " .. cape.name else ""), picture = ShopArt[b.id] ~= "" and ShopArt[b.id] or nil })
		end
	end
	Shop.refresh()
end

function Shop.init(context)
	ctx = context
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(who, _, purchased)
		if who == player then
			pending = nil
			Shop.refresh()
			if purchased then
				ctx.toast("Thank you! Your pass is active.", T.GoldLight)
			end
		end
	end)
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, purchased)
		if userId ~= player.UserId then
			return
		end
		if Config.boost(productId) or Config.bundle(productId) then
			pending = nil
			if purchased then
				ctx.toast("Thank you! Your purchase is on its way.", T.GoldLight)
			end
		end
		task.defer(Shop.refresh) -- a coin pack's prompt too: CoinStore has let go of it by now
	end)
	-- the potions' timers tick on their tiles and in the pane while the shop is open
	task.spawn(function()
		while true do
			task.wait(1)
			if Shop.isOpen() and current == "Potions" then
				Shop.refresh()
			end
		end
	end)
end

return Shop
