-- The Rebirth window (wiki/concepts/rebirths.md, since 2026-12-14): on the left the phoenix sigil, how many times the
-- player has been reborn and the level the next rebirth needs (with a bar); on the right what a rebirth gives as five
-- tiles (each with what the wizard will have in all once reborn), what it keeps and what starts over on two plates, and
-- the REBIRTH button, which asks once more before it goes. The server decides (Progression.rebirth); its "reborn" event
-- plays the celebration here: the screen flares gold, the phoenix sigil rises and turns, "REBIRTH N" and the bonuses.
-- Opened from the HUD's Rebirth button, the lobby's Rebirth Altar, the stats window and the cape viewer.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))
local UI = require(script.Parent.UIKit)
local WindowKit = require(script.Parent.WindowKit)
local ShopArt = require(script.Parent.ShopArt)
local T = UI.Theme

local Rebirth = {}

local player = Players.LocalPlayer
local W, H = 1180, 760
local CENTER = Vector2.new(0.5, 0.5)
local GREEN = Color3.fromRGB(150, 236, 140)
local ctx, win
local refs = {}
local confirming = false

local function roman(n)
	local out, map = "", { { 10, "X" }, { 9, "IX" }, { 5, "V" }, { 4, "IV" }, { 1, "I" } }
	for _, pair in map do
		while n >= pair[1] do
			out ..= pair[2]
			n -= pair[1]
		end
	end
	return if out == "" then "0" else out
end
Rebirth.roman = roman

-- What a rebirth gives, as the tiles show it: the picture, the gain of one rebirth, and what to call it.
local function gains()
	local Rb, S = Config.Rebirth, Config.Stats
	return {
		{ image = ShopArt.power, each = Rb.damage, unit = "%", label = "Spell damage" },
		{ icon = "icon_coin", each = Rb.coins, unit = "%", label = "Coins" },
		{ image = ShopArt.XP2x, each = Rb.xp, unit = "%", label = "XP" },
		{ icon = "icon_heart", each = S.healthPerRebirth, unit = "", label = "Health" },
		{ icon = "icon_mana", each = S.manaPerRebirth, unit = "", label = "Mana" },
	}
end

local function build()
	win = WindowKit.new({ name = "SpellsmithRebirth", width = W, height = H, title = if ShopArt.titleRebirth ~= "" then ShopArt.titleRebirth else "Rebirth",
		titleW = 440, titleH = 200, displayOrder = 37, top = 104, onClose = function()
			confirming = false
		end })
	local body = win.body
	-- left: the sigil over its rays, the count, and the level the next rebirth needs
	local LX = 190
	local rays = UI.image("fx_rays", { Name = "Rays", AnchorPoint = CENTER, Position = UDim2.fromOffset(LX, 168), Size = UDim2.fromOffset(430, 430), ImageColor3 = T.Gold,
		ImageTransparency = 0.82, ZIndex = 3 }, body)
	TweenService:Create(rays, TweenInfo.new(50, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = -360 }):Play()
	local sigil = UI.new("ImageLabel", { Name = "Sigil", BackgroundTransparency = 1, Image = ShopArt.sigil, AnchorPoint = CENTER,
		Position = UDim2.fromOffset(LX, 168), Size = UDim2.fromOffset(310, 310), ZIndex = 4 }, body)
	refs.sigil = sigil
	refs.count = UI.title({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(LX, 330), Size = UDim2.fromOffset(380, 60), Text = "",
		TextSize = 48, ZIndex = 5 }, body, 3)
	refs.countNote = UI.label({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(LX, 390), Size = UDim2.fromOffset(380, 24), Text = "",
		FontFace = T.Bold, TextSize = 18, TextColor3 = T.Lilac, ZIndex = 5 }, body, 1.5)
	local need = WindowKit.plate(body, { Name = "Need", Position = UDim2.fromOffset(0, 432), Size = UDim2.fromOffset(380, 96), ZIndex = 4 }, "row")
	refs.need = UI.label({ Position = UDim2.fromOffset(0, 12), Size = UDim2.new(1, 0, 0, 26), Text = "", FontFace = T.Heavy, TextSize = 21,
		TextColor3 = T.GoldLight, ZIndex = 5 }, need, 1.5)
	local bar, fill = UI.bar({ Position = UDim2.fromOffset(24, 46), Size = UDim2.fromOffset(332, 30) }, Color3.fromRGB(255, 214, 110), Color3.fromRGB(230, 140, 40), need)
	bar.ZIndex = 5
	refs.fill = fill

	-- right: what a rebirth gives (a tile each), what stays and what starts over (a plate each), and the button
	local RX, RW = 430, 670
	local info = UI.new("Frame", { Name = "Info", BackgroundTransparency = 1, Position = UDim2.fromOffset(RX, 0), Size = UDim2.fromOffset(RW, 620), ZIndex = 4 }, body)
	UI.title({ Size = UDim2.fromOffset(RW, 40), Text = "Be reborn stronger", TextSize = 34, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 }, info, 2.5)
	UI.label({ Position = UDim2.fromOffset(0, 44), Size = UDim2.fromOffset(RW, 24), Text = "Every rebirth gives you, for good", FontFace = T.Heavy, TextSize = 20, TextColor3 = GREEN,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 }, info, 1.5)
	local TW, TH, TG = 126, 130, 10 -- the tile art's own shape: it is drawn whole
	refs.gains = {}
	for i, gain in ipairs(gains()) do
		local tile = WindowKit.plate(info, { Name = "Gain" .. i, Position = UDim2.fromOffset((i - 1) * (TW + TG), 76), Size = UDim2.fromOffset(TW, TH), ZIndex = 4 }, "tile")
		if gain.image then
			UI.new("ImageLabel", { BackgroundTransparency = 1, Image = gain.image, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 13), Size = UDim2.fromOffset(44, 44), ZIndex = 5 }, tile)
		else
			UI.image(gain.icon, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 13), Size = UDim2.fromOffset(44, 44), ZIndex = 5 }, tile)
		end
		UI.label({ Position = UDim2.fromOffset(0, 56), Size = UDim2.new(1, 0, 0, 28), Text = string.format("+%d%s", gain.each, gain.unit), FontFace = T.Heavy, TextSize = 26,
			TextColor3 = T.GoldLight, ZIndex = 5 }, tile, 2)
		UI.label({ Position = UDim2.fromOffset(0, 82), Size = UDim2.new(1, 0, 0, 20), Text = gain.label, FontFace = T.Bold, TextSize = 17, TextColor3 = T.Lilac, ZIndex = 5 }, tile, 1.2)
		refs.gains[i] = UI.label({ Position = UDim2.fromOffset(0, 101), Size = UDim2.new(1, 0, 0, 20), Text = "", FontFace = T.Heavy, TextSize = 16, TextColor3 = GREEN, ZIndex = 5 }, tile, 1.2)
	end
	local function list(x, w, head, color, icon, lines)
		local plate = WindowKit.plate(info, { Position = UDim2.fromOffset(x, 224), Size = UDim2.fromOffset(w, 200), ZIndex = 4 }, "row")
		UI.label({ Position = UDim2.fromOffset(22, 14), Size = UDim2.new(1, -44, 0, 26), Text = head, FontFace = T.Heavy, TextSize = 21, TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 }, plate, 1.5)
		for i, line in ipairs(lines) do
			local y = 48 + (i - 1) * 35
			UI.image(icon, { Position = UDim2.fromOffset(22, y + 3), Size = UDim2.fromOffset(24, 24), ZIndex = 5 }, plate)
			UI.label({ Position = UDim2.fromOffset(54, y), Size = UDim2.new(1, -72, 0, 30), Text = line, FontFace = T.Bold, TextSize = 19, TextColor3 = T.Text,
				TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 }, plate, 1.2)
		end
	end
	list(0, 328, "You keep", Color3.fromRGB(150, 200, 255), "icon_check",
		{ "Coins, wands and staffs", "Runes and spells", "Capes, passes and potions", "Quests and two carried items" })
	list(342, 328, "Back to the start", Color3.fromRGB(255, 160, 140), "orn_gem",
		{ "Your level goes back to 1", "Health and mana from levels", "Next rebirth: 5 levels higher" })
	refs.after = UI.label({ Position = UDim2.fromOffset(0, 436), Size = UDim2.fromOffset(RW, 46), Text = "", FontFace = T.Bold, TextSize = 18,
		TextColor3 = T.Lilac, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true, ZIndex = 5 }, info, 1)

	local button, label = WindowKit.buyButton(info, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.fromOffset(470, 82) }, "REBIRTH")
	label.TextSize = 34
	refs.button, refs.buttonLabel = button, label
	button.Activated:Connect(function()
		local st = ctx.state
		local need = st.rebirthLevel
		if not need or (st.level or 1) < need then
			ctx.sound("deny")
			return
		end
		if not confirming then
			confirming = true
			label.Text = "TAP AGAIN TO BE REBORN"
			task.delay(4, function()
				if confirming then
					confirming = false
					Rebirth.refresh()
				end
			end)
			return
		end
		confirming = false
		ctx.meta("rebirth")
	end)
	-- the sigil breathes: it does not turn (a phoenix lying on its side reads as broken)
	local breathe = UI.new("UIScale", {}, sigil)
	TweenService:Create(breathe, TweenInfo.new(2.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.05 }):Play()
end

local function refresh()
	local st = ctx.state
	local R = st.rebirths or 0
	local need = st.rebirthLevel
	refs.count.Text = "Rebirth " .. roman(R)
	refs.countNote.Text = if R == 0 then "You have not been reborn yet" else string.format("Reborn %d time%s", R, if R == 1 then "" else "s")
	if need then
		local level = st.level or 1
		refs.need.Text = string.format("Level %d / %d", level, need)
		refs.fill.Size = UDim2.fromScale(math.clamp(level / need, 0, 1), 1)
		refs.buttonLabel.Text = if confirming then "TAP AGAIN TO BE REBORN" elseif level >= need then "REBIRTH" else "REACH LEVEL " .. need
		refs.buttonLabel.TextSize = if confirming then 26 else 34
		refs.button.ImageTransparency = if level >= need then 0 else 0.45
	else
		refs.need.Text = "The highest rebirth"
		refs.fill.Size = UDim2.fromScale(1, 1)
		refs.buttonLabel.Text = "MAX REBIRTH"
		refs.button.ImageTransparency = 0.45
	end
	-- under each gain, what the wizard will have in all once reborn
	local nr = R + 1
	for i, gain in ipairs(gains()) do
		refs.gains[i].Text = if need then string.format("+%d%s in all", gain.each * nr, gain.unit) else string.format("+%d%s now", gain.each * R, gain.unit)
	end
	local nextLevel = Config.rebirthLevel(nr)
	refs.after.Text = string.format("The top capes (XIV to XX) need rebirths.%s",
		if need and nextLevel then string.format(" After Rebirth %s, the next one opens at level %d.", roman(nr), nextLevel) else "")
end
Rebirth.refreshNow = refresh

function Rebirth.refresh()
	if win and win.isOpen() then
		refresh()
	end
end

function Rebirth.isOpen()
	return win ~= nil and win.isOpen()
end

function Rebirth.open()
	if not win then
		build()
	end
	confirming = false
	refresh()
	win.show()
	ctx.sound("unlock")
end

-- The server's "reborn": the celebration over everything.
function Rebirth.celebrate(count)
	if win then
		win.close()
	end
	local gui = UI.new("ScreenGui", { Name = "SpellsmithReborn", IgnoreGuiInset = true, DisplayOrder = 60, ResetOnSpawn = false }, player:WaitForChild("PlayerGui"))
	local flash = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(255, 236, 180), BackgroundTransparency = 0 }, gui)
	local sigil = UI.new("ImageLabel", { BackgroundTransparency = 1, Image = ShopArt.sigil, AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.42),
		Size = UDim2.fromOffset(80, 80), ImageTransparency = 0, ZIndex = 2 }, gui)
	local title = UI.title({ AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.72), Size = UDim2.fromOffset(900, 90), Text = "REBIRTH " .. roman(count),
		TextSize = 84, TextTransparency = 1, ZIndex = 3 }, gui, 4)
	local line = UI.label({ AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.8), Size = UDim2.fromOffset(1000, 34),
		Text = string.format("+%d%% damage  ·  +%d%% coins  ·  +%d%% XP  ·  +%d health, for good", Config.Rebirth.damage * count,
			Config.Rebirth.coins * count, Config.Rebirth.xp * count, Config.Stats.healthPerRebirth * count),
		FontFace = T.Heavy, TextSize = 28, TextColor3 = T.GoldLight, TextTransparency = 1, ZIndex = 3 }, gui, 2)
	ctx.sound("levelup")
	ctx.sound("unlock")
	TweenService:Create(flash, TweenInfo.new(1.4, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(sigil, TweenInfo.new(1.2, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(420, 420), Rotation = 180 }):Play()
	task.delay(0.5, function()
		TweenService:Create(title, TweenInfo.new(0.5), { TextTransparency = 0 }):Play()
		TweenService:Create(line, TweenInfo.new(0.5), { TextTransparency = 0 }):Play()
	end)
	task.delay(4.2, function()
		for _, o in { sigil } do
			TweenService:Create(o, TweenInfo.new(0.8), { ImageTransparency = 1 }):Play()
		end
		TweenService:Create(title, TweenInfo.new(0.8), { TextTransparency = 1 }):Play()
		TweenService:Create(line, TweenInfo.new(0.8), { TextTransparency = 1 }):Play()
		task.wait(0.9)
		gui:Destroy()
	end)
end

function Rebirth.init(context)
	ctx = context
end

return Rebirth
