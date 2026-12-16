-- The Wizard Gear window's Stats tab (wiki/concepts/player-stats.md; the Wizard Stats window of its own from 2026-12-14
-- until 2026-12-16, when it moved into the Wizard Gear window, WizardWindow.luau): the player's Power, and every stat
-- behind it (health, mana and its refill, spell damage, defense, resistances), where each comes from (level, rebirths,
-- the item in hand, the cape worn, the enchantments), and the coins and XP multipliers with what makes them (passes,
-- potions, VIP, rebirths, friends, Premium, the group). The numbers are the server's (its snapshot's stats, worked out
-- by Stats.luau).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))
local UI = require(script.Parent.UIKit)
local WindowKit = require(script.Parent.WindowKit)
local ShopArt = require(script.Parent.ShopArt)
local T = UI.Theme

local StatsWindow = {}

local ctx, page, close
local refs = {}

local function row(parent, y, label, color)
	local r = UI.new("Frame", { Name = label, BackgroundColor3 = Color3.fromRGB(255, 255, 255), BackgroundTransparency = 0.95, Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, 44), ZIndex = 4 }, parent)
	UI.corner(r, 10)
	UI.label({ Name = "Label", Position = UDim2.fromOffset(14, 0), Size = UDim2.new(0.5, 0, 1, 0), Text = label, FontFace = T.Bold, TextSize = 21,
		TextColor3 = color or T.Lilac, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 }, r, 1.5)
	local value = UI.label({ Name = "Value", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0.5, 0, 1, 0), Text = "",
		FontFace = T.Heavy, TextSize = 23, TextColor3 = T.GoldLight, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5 }, r, 1.5)
	local note = UI.label({ Name = "Note", Position = UDim2.fromOffset(14, 26), Size = UDim2.new(1, -28, 0, 16), Text = "", FontFace = T.Regular, TextSize = 13,
		TextColor3 = T.Muted, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5, Visible = false }, r, 1)
	return { value = value, note = note, frame = r }
end

-- Builds the tab in `parent` (width x height design pixels; the content is 1100 x 620, centred and fitted);
-- closeWindow closes the window it is in (its buttons lead to the Shop and the Rebirth window).
function StatsWindow.build(parent, width, height, closeWindow)
	close = closeWindow
	local body = UI.new("Frame", { Name = "Content", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0),
		Size = UDim2.fromOffset(1100, 620), ZIndex = 3 }, parent)
	UI.new("UIScale", { Scale = math.min(1, (height - 2) / 620, width / 1100) }, body)
	page = body
	-- Power, large, with its badge
	local power = UI.new("Frame", { Name = "Power", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 0), Size = UDim2.fromOffset(500, 140), ZIndex = 4 }, body)
	UI.new("ImageLabel", { BackgroundTransparency = 1, Image = ShopArt.power, Size = UDim2.fromOffset(120, 120), Position = UDim2.fromOffset(0, 8), ZIndex = 5 }, power)
	UI.label({ Position = UDim2.fromOffset(132, 14), Size = UDim2.fromOffset(360, 30), Text = "POWER", FontFace = T.Heavy, TextSize = 26, TextColor3 = T.Lilac,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 }, power, 1.5)
	refs.power = UI.title({ Position = UDim2.fromOffset(130, 44), Size = UDim2.fromOffset(360, 74), Text = "0", TextSize = 72,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 }, power, 3.5)
	refs.rank = UI.label({ Position = UDim2.fromOffset(132, 112), Size = UDim2.fromOffset(380, 36), Text = "", FontFace = T.Bold, TextSize = 15, TextColor3 = T.Muted,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, ZIndex = 5 }, power, 1)

	local left = UI.new("Frame", { Name = "Stats", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 150), Size = UDim2.fromOffset(520, 470), ZIndex = 4 }, body)
	refs.level = row(left, 0, "Level & rebirths")
	refs.health = row(left, 52, "Health", Color3.fromRGB(140, 236, 110))
	refs.mana = row(left, 104, "Mana", Color3.fromRGB(110, 170, 255))
	refs.regen = row(left, 156, "Mana a second", Color3.fromRGB(110, 170, 255))
	refs.damage = row(left, 208, "Spell damage", Color3.fromRGB(255, 160, 90))
	refs.defense = row(left, 260, "Defense", Color3.fromRGB(220, 200, 150))
	refs.resist = row(left, 312, "Resistance (average)", Color3.fromRGB(200, 160, 255))
	refs.cape = row(left, 364, "Cape")
	refs.item = row(left, 416, "In hand")

	-- multipliers on the right
	local right = UI.new("Frame", { Name = "Earning", BackgroundTransparency = 1, Position = UDim2.fromOffset(570, 0), Size = UDim2.fromOffset(530, 620), ZIndex = 4 }, body)
	UI.title({ Size = UDim2.fromOffset(530, 40), Text = "Earning", TextSize = 34, ZIndex = 5 }, right, 2.5)
	refs.coinMult = row(right, 54, "Coins", T.Gold)
	refs.xpMult = row(right, 106, "XP", Color3.fromRGB(150, 200, 255))
	refs.bonuses = UI.new("Frame", { Name = "Bonuses", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 166), Size = UDim2.fromOffset(530, 270), ZIndex = 4 }, right)
	UI.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, refs.bonuses)
	refs.tip = UI.label({ Position = UDim2.fromOffset(0, 446), Size = UDim2.fromOffset(530, 50), Text = "", FontFace = T.Bold, TextSize = 17, TextColor3 = T.Muted,
		TextWrapped = true, ZIndex = 5 }, right, 1)
	local shop = WindowKit.buyButton(right, { Position = UDim2.fromOffset(0, 520), Size = UDim2.fromOffset(250, 62) }, "Boost in the Shop")
	shop.Activated:Connect(function()
		close()
		ctx.openShop("Passes")
	end)
	local reb = WindowKit.buyButton(right, { Position = UDim2.fromOffset(276, 520), Size = UDim2.fromOffset(250, 62), ImageColor3 = Color3.fromRGB(255, 220, 160) }, "Rebirth")
	reb.Activated:Connect(function()
		close()
		ctx.openRebirth()
	end)
end

local function refresh()
	local st = ctx.state
	local s = st.stats
	if not s then
		return
	end
	refs.power.Text = UI.number(s.power)
	refs.rank.Text = "All your stats in one number. It shows over your head and on the lobby's leaderboard."
	local R = st.rebirths or 0
	refs.level.value.Text = string.format("Lv %d  ·  Rebirth %d", st.level or 1, R)
	refs.health.value.Text = UI.number(s.health)
	refs.mana.value.Text = UI.number(s.mana)
	refs.regen.value.Text = string.format("%.1f", s.regen)
	refs.damage.value.Text = string.format("x%.2f", s.damage)
	refs.defense.value.Text = string.format("%d%%", math.floor(s.defense + 0.5))
	refs.resist.value.Text = string.format("%d%%", math.floor(s.resist + 0.5))
	local cape = Config.cape(st.cape)
	local enchant = st.enchant or {}
	local function plus(level)
		return if (level or 0) > 0 then "  +" .. level else ""
	end
	refs.cape.value.Text = if cape then cape.name .. plus(enchant.cape) else "none"
	refs.item.value.Text = if st.item then st.item.name .. plus(enchant.w and enchant.w[st.active or 1]) else "none"
	refs.coinMult.value.Text = string.format("x%.2f", s.coinMult)
	refs.xpMult.value.Text = string.format("x%.2f", s.xpMult)
	for _, c in refs.bonuses:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local lines = st.bonusLines or {}
	if #lines == 0 then
		table.insert(lines, { "No bonuses yet", "passes, potions, rebirths and friends add them" })
	end
	for i, line in ipairs(lines) do
		local r = UI.new("Frame", { LayoutOrder = i, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 28), ZIndex = 5 }, refs.bonuses)
		UI.label({ Size = UDim2.new(0.45, 0, 1, 0), Text = "• " .. line[1], FontFace = T.Bold, TextSize = 18, TextColor3 = T.Text,
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 6 }, r, 1)
		UI.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0.55, 0, 1, 0), Text = line[2], FontFace = T.Heavy,
			TextSize = 18, TextColor3 = Color3.fromRGB(150, 236, 140), TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 6 }, r, 1)
	end
	local need = st.rebirthLevel
	refs.tip.Text = if need then string.format("Next rebirth at level %d: +%d%% damage, +%d%% coins, +%d%% XP, +%d health, for good.", need,
		Config.Rebirth.damage, Config.Rebirth.coins, Config.Rebirth.xp, Config.Stats.healthPerRebirth) else "You have reached the highest rebirth."
end

function StatsWindow.refresh()
	if page and page.Parent and page.Parent.Visible then
		refresh()
	end
end

function StatsWindow.init(context)
	ctx = context
end

return StatsWindow
