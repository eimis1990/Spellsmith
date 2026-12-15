-- The Daily Rewards window (wiki/concepts/daily-rewards.md, since 2026-12-14), three tabs:
--   Login   the seven days of Config.Daily as tiles: six squares, three across, and day 7 as one large tile beside
--           them. A claimed day is dimmed under a check, today's glows with CLAIM (the whole tile is the button), the
--           rest say when they come; a missed day starts again at day 1. It opens by itself after the loading screen
--           when today's is waiting.
--   Quests  today's three quests on their plates with their progress, a CLAIM on each done one, and the bonus for all
--   Gifts   this visit's playtime gifts as tiles, four and three: each counts down, then glows with CLAIM
-- The server pays (RewardsService); its "claimed" event pops the reward here.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))
local UI = require(script.Parent.UIKit)
local WindowKit = require(script.Parent.WindowKit)
local ShopArt = require(script.Parent.ShopArt)
local CoinStore = require(script.Parent.CoinStore)
local T = UI.Theme

local Daily = {}

local W, H = 1160, 668
local BODY_W = W - 80
local CENTER = Vector2.new(0.5, 0.5)
local LEFT = Enum.TextXAlignment.Left
local GREEN = Color3.fromRGB(150, 236, 140)
local ctx, win, tabs
local pages, days, quests, gifts = {}, {}, {}, {}
local current = "Login"

local function rewardText(r, double)
	if r.coins then
		return UI.number(r.coins * (if double then 2 else 1)) .. " coins"
	end
	local minutes = r.minutes or r.boostMinutes or 0
	return string.format("2x %s %dm", if r.boost == "xp" then "XP" else "Coins", minutes)
end

-- A reward's picture: the potion it is, or the Coin Shop's pouch, sack or chest by how many coins it holds.
local function rewardPicture(r)
	if r.boost then
		return if r.boost == "xp" then ShopArt.XP30 else ShopArt.Coins30
	end
	return if r.coins >= 1500 then CoinStore.art.Chest elseif r.coins >= 500 then CoinStore.art.Sack else CoinStore.art.Pouch
end

-- One reward tile, `size` square: a heading, the picture, the amount, and a foot that is a CLAIM chip, a green
-- "Claimed" or a line of text. The whole tile is the button. Returns its parts and set(state, text):
-- state "ready" (glowing, CLAIM), "done" (dimmed under a check), "wait" (the text in the foot).
local function rewardTile(parent, x, y, size, heading, reward, tag, onClick)
	local k = size / 178
	local holder = UI.new("Frame", { BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromOffset(x + size / 2, y + size / 2),
		Size = UDim2.fromOffset(size, size), ZIndex = 3 }, parent)
	local scale = UI.new("UIScale", {}, holder)
	local glow = UI.image("glow_soft", { Name = "Glow", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 44, 1, 44),
		ImageColor3 = T.Gold, ImageTransparency = 0.4, Visible = false, ZIndex = 2 }, holder, 34)
	TweenService:Create(glow, TweenInfo.new(1.0, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { ImageTransparency = 0.8 }):Play()
	local plate = WindowKit.plate(holder, { Size = UDim2.fromOffset(size, size), ZIndex = 3 }, "tile", true)
	local top = if tag then 30 * k else 12 * k
	UI.label({ Name = "Heading", Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 0, 24 * k), Text = heading, FontFace = T.Heavy, TextSize = math.floor(20 * k),
		TextColor3 = T.GoldLight, ZIndex = 5 }, holder, 2)
	local pic = math.floor((if tag then 78 else 80) * k)
	local picture = UI.new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, Image = rewardPicture(reward), AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, top + 24 * k), Size = UDim2.fromOffset(pic, pic), ZIndex = 5 }, holder)
	local check = UI.image("icon_check", { Name = "Check", AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0, top + 24 * k + pic / 2), Size = UDim2.fromOffset(pic * 0.62, pic * 0.62),
		Visible = false, ZIndex = 6 }, holder)
	local amount = UI.label({ Name = "Amount", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -44 * k), Size = UDim2.new(1, -16, 0, 24 * k), Text = rewardText(reward),
		FontFace = T.Heavy, TextSize = math.floor(19 * k), ZIndex = 5 }, holder, 1.8)
	local chip, chipText = WindowKit.chip(holder, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -11 * k),
		Size = UDim2.fromOffset(math.floor(132 * k), math.floor(31 * k)), Visible = false }, "CLAIM")
	local foot = UI.label({ Name = "Foot", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -13 * k), Size = UDim2.new(1, -16, 0, 26 * k), Text = "",
		FontFace = T.Heavy, TextSize = math.floor(16 * k), TextColor3 = T.Lilac, ZIndex = 5 }, holder, 1.5)
	if tag then
		WindowKit.ribbon(holder, tag, size, 6)
	end
	plate.Activated:Connect(function()
		scale.Scale = 0.95
		WindowKit.tween(scale, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		onClick()
	end)
	local tile = { amount = amount, picture = picture }
	function tile.set(state, text)
		local ready, done = state == "ready", state == "done"
		WindowKit.setPlate(plate, if ready then "hot" else "tile")
		glow.Visible = ready
		chip.Visible = ready
		chipText.Text = "CLAIM"
		foot.Visible = not ready
		foot.Text = if done then "Claimed" else text or ""
		foot.TextColor3 = if done then GREEN else T.Lilac
		check.Visible = done
		picture.ImageTransparency = if done then 0.55 else 0
		amount.TextTransparency = if done then 0.4 else 0
	end
	return tile
end

local function claimButton(parent, props, onClick)
	local b, label = WindowKit.buyButton(parent, props, "CLAIM")
	b.Activated:Connect(onClick)
	return b, label
end

local function build()
	win = WindowKit.new({ name = "SpellsmithDaily", width = W, height = H, title = if ShopArt.titleDaily ~= "" then ShopArt.titleDaily else "Daily Rewards",
		titleW = 520, titleH = 182, displayOrder = 37, top = 96 })
	tabs = WindowKit.tabs(win.body, { "Login", "Quests", "Gifts" }, function(name)
		Daily.show(name)
	end)
	local function page(name)
		local p = UI.new("Frame", { Name = name, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 1, -62), Visible = false, ZIndex = 3 }, win.body)
		pages[name] = p
		return p
	end
	local function note(parent, y, text, color)
		return UI.label({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 26), Text = text or "", FontFace = T.Bold, TextSize = 19, TextColor3 = color or T.Lilac, ZIndex = 4 }, parent, 1.5)
	end

	-- Login: days 1 to 6 as squares, three across, and day 7 large beside them
	local login = page("Login")
	Daily.loginNote = note(login, 0)
	local S, GAP = 178, 14
	local BIG = 2 * S + GAP
	local x0 = (BODY_W - (3 * S + 2 * GAP + GAP + BIG)) / 2
	for i, r in ipairs(Config.Daily) do
		local claim = function()
			local d = ctx.state.daily
			if d and not d.claimed and d.index == i then
				ctx.meta("daily")
			end
		end
		if i < 7 then
			days[i] = rewardTile(login, x0 + ((i - 1) % 3) * (S + GAP), 40 + ((i - 1) // 3) * (S + GAP), S, "Day " .. i, r, nil, claim)
		else
			days[i] = rewardTile(login, x0 + 3 * (S + GAP), 40, BIG, "Day 7", r, "BIG REWARD", claim)
		end
	end
	Daily.vipNote = note(login, 40 + BIG + 16, "", T.Gold)

	-- Quests: three plates and the bonus. The text column runs from the icon to TEXT_R, clear of the CLAIM button (210
	-- wide, 22 from the right edge: it starts at 728); the count sits at the right end of the title's line, over the end
	-- of the bar (since 2026-12-14: it stood right of the bar before, under the button).
	local qp = page("Quests")
	note(qp, 0, "New quests every day. Finish all three for a bonus!")
	local RW = BODY_W - 120
	local TEXT_X, TEXT_R = 104, 704
	for i = 1, Config.QuestsPerDay do
		local r = WindowKit.plate(qp, { Name = "Quest" .. i, Position = UDim2.fromOffset(60, 40 + (i - 1) * 112), Size = UDim2.fromOffset(RW, 100), ZIndex = 4 }, "row")
		UI.new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Image = ShopArt.btnQuests, Position = UDim2.fromOffset(20, 16), Size = UDim2.fromOffset(68, 68), ZIndex = 5 }, r)
		local text = UI.label({ Position = UDim2.fromOffset(TEXT_X, 12), Size = UDim2.fromOffset(TEXT_R - TEXT_X - 170, 30), Text = "", FontFace = T.Heavy, TextSize = 25,
			TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5 }, r, 1.5)
		local reward = UI.label({ Position = UDim2.fromOffset(TEXT_X, 42), Size = UDim2.fromOffset(TEXT_R - TEXT_X, 22), Text = "", FontFace = T.Bold, TextSize = 18,
			TextColor3 = T.Gold, TextXAlignment = LEFT, ZIndex = 5 }, r, 1.2)
		local bar, fill = UI.bar({ Position = UDim2.fromOffset(TEXT_X, 67), Size = UDim2.fromOffset(TEXT_R - TEXT_X, 22) }, Color3.fromRGB(140, 236, 120), Color3.fromRGB(60, 170, 60), r)
		bar.ZIndex = 5
		local count = UI.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromOffset(TEXT_R, 14), Size = UDim2.fromOffset(160, 28), Text = "", FontFace = T.Heavy, TextSize = 21,
			TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5 }, r, 1.5)
		local b, label = claimButton(r, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), Size = UDim2.fromOffset(210, 58) }, function()
			ctx.meta("quest", i)
		end)
		local done = UI.label({ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), Size = UDim2.fromOffset(210, 58), Text = "Claimed", FontFace = T.Heavy,
			TextSize = 22, TextColor3 = GREEN, Visible = false, ZIndex = 5 }, r, 1.5)
		quests[i] = { text = text, reward = reward, fill = fill, count = count, button = b, label = label, done = done }
	end
	local bonus = WindowKit.plate(qp, { Name = "Bonus", Position = UDim2.fromOffset(60, 40 + Config.QuestsPerDay * 112), Size = UDim2.fromOffset(RW, 92),
		ImageColor3 = Color3.fromRGB(255, 222, 160), ZIndex = 4 }, "row")
	UI.new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Image = CoinStore.art.Chest, Position = UDim2.fromOffset(22, 10), Size = UDim2.fromOffset(72, 72), ZIndex = 5 }, bonus)
	Daily.bonusText = UI.label({ Position = UDim2.fromOffset(TEXT_X, 0), Size = UDim2.fromOffset(TEXT_R - TEXT_X, 92), Text = "", FontFace = T.Heavy, TextSize = 24, TextColor3 = T.GoldLight,
		TextXAlignment = LEFT, ZIndex = 5 }, bonus, 1.5)
	Daily.bonusButton, Daily.bonusLabel = claimButton(bonus, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -22, 0.5, 0), Size = UDim2.fromOffset(210, 58) }, function()
		ctx.meta("quest", "bonus")
	end)

	-- Gifts: a tile for each, four and then the rest, their timers counting down
	local gp = page("Gifts")
	note(gp, 0, "Gifts open as you play. They start again on every visit!")
	local GS, GG = 200, 16
	local n = #Config.Gifts
	local firstRow = math.ceil(n / 2)
	for i, g in ipairs(Config.Gifts) do
		local r = if i <= firstRow then 0 else 1
		local inRow = if r == 0 then firstRow else n - firstRow
		local c = if r == 0 then i - 1 else i - firstRow - 1
		local gx0 = (BODY_W - (inRow * GS + (inRow - 1) * GG)) / 2
		gifts[i] = rewardTile(gp, gx0 + c * (GS + GG), 42 + r * (GS + GG), GS, string.format("After %d min", g.minutes), g, nil, function()
			ctx.meta("gift", i)
		end)
	end
end

local function refreshLogin()
	local st = ctx.state
	local d = st.daily
	if not d then
		return
	end
	local vip = table.find(st.passes or {}, "VIP") ~= nil
	Daily.loginNote.Text = if d.claimed then string.format("Come back tomorrow for day %d!  Next reward in %s", (d.index % 7) + 1, WindowKit.clock(d.resetsIn - (os.clock() - (st.snapT or os.clock()))))
		else string.format("Day %d is ready! Log in every day: miss one and the streak starts over.", d.index)
	Daily.vipNote.Text = if vip then "VIP: your daily coins are doubled!" else "VIP doubles every daily reward's coins (Shop › Passes)."
	for i, tile in days do
		local done = (d.claimed and i <= d.index) or (not d.claimed and i < d.index)
		local today = not d.claimed and i == d.index
		local away = i - d.index -- days from today (d.index is today's day, claimed or not)
		tile.amount.Text = rewardText(Config.Daily[i], vip)
		tile.set(if today then "ready" elseif done then "done" else "wait", if away == 1 then "Tomorrow" else string.format("In %d days", away))
	end
end

local function refreshQuests()
	local st = ctx.state
	local list = st.quests and st.quests.list or {}
	local allClaimed = #list > 0
	for i, row in quests do
		local q = list[i]
		local def = nil
		for _, d in Config.Quests do
			if q and d.id == q.id then
				def = d
			end
		end
		if q and def then
			row.text.Text = string.format(def.text, q.goal)
			row.reward.Text = string.format("Reward: %s coins, %s XP (your multipliers apply)", UI.number(def.coins), UI.number(def.xp))
			row.fill.Size = UDim2.fromScale(math.clamp(q.progress / q.goal, 0, 1), 1)
			row.count.Text = string.format("%d / %d", math.min(q.progress, q.goal), q.goal)
			local done = q.progress >= q.goal
			row.button.Visible = not q.claimed
			row.done.Visible = q.claimed
			row.label.Text = if done then "CLAIM" else "IN PROGRESS"
			row.button.ImageTransparency = if done then 0 else 0.5
			if not q.claimed then
				allClaimed = false
			end
		else
			row.text.Text = "…"
			row.button.Visible = false
			row.done.Visible = false
			allClaimed = false
		end
	end
	local bonusTaken = st.quests and st.quests.bonus
	Daily.bonusText.Text = if bonusTaken then "Bonus claimed. New quests tomorrow!" else string.format("All three done: +%s coins and %s XP",
		UI.number(Config.QuestBonus.coins), UI.number(Config.QuestBonus.xp))
	Daily.bonusButton.Visible = not bonusTaken
	Daily.bonusButton.ImageTransparency = if allClaimed then 0 else 0.5
	Daily.bonusLabel.Text = if allClaimed then "CLAIM" else "LOCKED"
end

local function refreshGifts()
	local st = ctx.state
	local g = st.gifts
	if not g then
		return
	end
	local elapsed = g.elapsed + (os.clock() - (st.snapT or os.clock()))
	for i, tile in gifts do
		local gift = Config.Gifts[i]
		local claimed = table.find(g.claimed, i) ~= nil
		local left = gift.minutes * 60 - elapsed
		tile.set(if claimed then "done" elseif left <= 0 then "ready" else "wait", WindowKit.clock(left))
	end
end

function Daily.refresh()
	if not win or not win.isOpen() then
		return
	end
	refreshLogin()
	refreshQuests()
	refreshGifts()
	local st = ctx.state
	tabs.badge("Login", st.daily and not st.daily.claimed)
	tabs.badge("Quests", Daily.questReady())
	tabs.badge("Gifts", Daily.giftReady())
end

function Daily.show(name)
	current = name
	for n, p in pages do
		p.Visible = n == name
	end
	tabs.set(name)
	Daily.refresh()
end

function Daily.isOpen()
	return win ~= nil and win.isOpen()
end

function Daily.open(tab)
	if not win then
		build()
	end
	win.show()
	Daily.show(tab or current)
	ctx.sound("unlock")
end

-- Whether a done quest (or the bonus) waits to be claimed.
function Daily.questReady()
	local st = ctx.state
	local list = st.quests and st.quests.list or {}
	local all = #list > 0
	for _, q in list do
		if not q.claimed then
			all = false
			if q.progress >= q.goal then
				return true
			end
		end
	end
	return all and not st.quests.bonus
end

-- Whether a playtime gift is ready, and the seconds to the next one (nil when none is left this visit).
function Daily.giftReady()
	local st = ctx.state
	local g = st.gifts
	if not g then
		return false, nil
	end
	local elapsed = g.elapsed + (os.clock() - (st.snapT or os.clock()))
	local nextIn
	for i, gift in Config.Gifts do
		if not table.find(g.claimed, i) then
			local left = gift.minutes * 60 - elapsed
			if left <= 0 then
				return true, 0
			end
			nextIn = math.min(nextIn or math.huge, left)
		end
	end
	return false, nextIn
end

function Daily.init(context)
	ctx = context
	task.spawn(function()
		while true do
			task.wait(1)
			if Daily.isOpen() then
				if current == "Gifts" then
					refreshGifts()
				elseif current == "Login" then
					refreshLogin()
				end
			end
		end
	end)
end

return Daily
