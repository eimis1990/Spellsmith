-- The admin menu (wiki/concepts/admin-menu.md): the bottom-left Admin button and its panel. Pick any player in this
-- server, then give, take or set their coins, set their level or rebirths, unlock the level gates, every spell and rune,
-- or the mission portal for them, or reset them to a new player (since 2026-12-16). Shown in Studio, and on live servers
-- to the accounts in Config.Admins. Showing it decides nothing: the server checks the sender's UserId on every request
-- and ignores everyone else.
--
-- The panel (since 2026-12-16 twice the old 300 x 418, laid out in two columns): the players and the picked player's
-- coins, level and rebirths on the left; cards for Coins, Level and rebirths, Unlocks and the Danger zone (the reset,
-- which asks for a second click) on the right; the server's answer in a strip at the bottom. It stands in the middle of
-- the screen and shrinks to fit a smaller one.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UI = require(script.Parent.UIKit)
local T = UI.Theme

local W, H = 700, 600 -- the panel at full size
local CARD = Color3.fromRGB(44, 31, 68)
local BUTTON = Color3.fromRGB(74, 55, 110)
local DANGER_DEEP = Color3.fromRGB(120, 30, 40)
local CONFIRM_FOR = 4 -- seconds the reset waits for its second click

return function(player, remotes, config)
	local studio = RunService:IsStudio()
	if not (studio or config.isAdmin(player.UserId)) then
		return
	end
	local gui = UI.new("ScreenGui", { Name = "AdminMenu", ResetOnSpawn = false, DisplayOrder = 38,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)

	local function button(parent, name, caption, position, size, color, textColor)
		local b = UI.button({ Name = name, Text = caption, Position = position, Size = size,
			BackgroundTransparency = 0, BackgroundColor3 = color or BUTTON, TextColor3 = textColor or T.GoldLight,
			FontFace = T.Bold, TextSize = 18, TextWrapped = true, AutoButtonColor = true }, parent)
		UI.corner(b, 8)
		UI.stroke(b, T.GoldDeep, 1, 0.55)
		return b
	end
	local function text(parent, name, caption, position, size, textSize, color, font)
		return UI.label({ Name = name, Text = caption, Position = position, Size = size,
			TextXAlignment = Enum.TextXAlignment.Left, TextSize = textSize, TextWrapped = true, TextColor3 = color,
			FontFace = font or T.Bold }, parent, false)
	end
	local function heading(parent, caption, position, width, color)
		return text(parent, caption .. "Heading", caption:upper(), position, UDim2.new(width or 1, 0, 0, 18), 14,
			color or T.Muted, T.Heavy)
	end
	local function card(parent, name, height, order, danger)
		local f = UI.new("Frame", { Name = name, LayoutOrder = order, Size = UDim2.new(1, 0, 0, height),
			BackgroundColor3 = CARD }, parent)
		UI.corner(f, 10)
		UI.stroke(f, if danger then T.Danger else T.GoldDeep, 1, if danger then 0.25 else 0.7)
		UI.new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12),
			PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }, f)
		return f
	end

	local toggle = button(gui, "Toggle", "Admin", UDim2.new(0, 10, 1, -54), UDim2.fromOffset(120, 44))
	toggle.TextSize = 20
	local panel = UI.new("Frame", { Name = "Panel", Visible = false, Active = true,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(W, H), BackgroundColor3 = T.Panel }, gui)
	UI.corner(panel, 14)
	UI.stroke(panel, T.GoldDeep, 2, 0.1)
	local scale = UI.new("UIScale", {}, panel)
	local function fit() -- the whole panel on a smaller screen, with a margin
		local view = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
		scale.Scale = math.min(1, (view.X - 24) / W, (view.Y - 24) / H)
	end

	-- the header: the title, where edits last, and the close button
	UI.title({ Name = "Title", Text = "Admin", Position = UDim2.fromOffset(22, 12), Size = UDim2.fromOffset(200, 38),
		TextSize = 32, TextXAlignment = Enum.TextXAlignment.Left }, panel)
	text(panel, "Scope", if studio then "Studio playtest: changes last for this play session only."
		else "Live server: changes save like normal progress.", UDim2.fromOffset(150, 20), UDim2.fromOffset(460, 24),
		16, if studio then T.Lilac else T.Gold)
	local close = button(panel, "Close", "X", UDim2.new(1, -54, 0, 14), UDim2.fromOffset(38, 38))
	UI.new("Frame", { Name = "Rule", Position = UDim2.fromOffset(20, 62), Size = UDim2.new(1, -40, 0, 1),
		BackgroundColor3 = T.GoldDeep, BackgroundTransparency = 0.6 }, panel)

	-- the left column: the players in this server, the admin first; the one picked is the target of every button
	local left = UI.new("Frame", { Name = "Left", Position = UDim2.fromOffset(20, 76), Size = UDim2.fromOffset(280, 442),
		BackgroundTransparency = 1 }, panel)
	local count = heading(left, "Players", UDim2.new(), 1)
	local target = player
	local list = UI.new("ScrollingFrame", { Name = "Players", Position = UDim2.fromOffset(0, 24),
		Size = UDim2.fromOffset(280, 250), BackgroundColor3 = CARD, ScrollBarThickness = 5,
		ScrollBarImageColor3 = T.GoldDeep, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, left)
	UI.corner(list, 10)
	UI.stroke(list, T.GoldDeep, 1, 0.7)
	UI.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	UI.new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 10) }, list)

	-- the picked player: name, and their coins, level and rebirths
	local who = card(left, "Target", 156, 0)
	who.Position = UDim2.fromOffset(0, 286)
	heading(who, "Selected", UDim2.new())
	local name = text(who, "Name", "", UDim2.fromOffset(0, 20), UDim2.new(1, 0, 0, 26), 22, T.Text, T.Heavy)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	local values = {}
	for i, key in { "Coins", "Level", "Rebirths" } do
		local y = 52 + (i - 1) * 24
		text(who, key .. "Label", key, UDim2.fromOffset(0, y), UDim2.new(0.5, 0, 0, 22), 17, T.Muted)
		local v = text(who, key, "-", UDim2.new(0.5, 0, 0, y), UDim2.new(0.5, 0, 0, 22), 18, T.GoldLight, T.Heavy)
		v.TextXAlignment = Enum.TextXAlignment.Right
		values[key] = v
	end

	-- the server's answer, along the bottom
	local strip = UI.new("Frame", { Name = "FeedbackStrip", Position = UDim2.new(0, 20, 1, -66),
		Size = UDim2.new(1, -40, 0, 48), BackgroundColor3 = T.Ink }, panel)
	UI.corner(strip, 10)
	local status = text(strip, "Feedback", "", UDim2.fromOffset(14, 0), UDim2.new(1, -28, 1, 0), 16, T.GoldLight)
	local function say(message, bad)
		status.Text = message
		status.TextColor3 = if bad then Color3.fromRGB(255, 150, 150) else T.GoldLight
	end

	local function send(action, value)
		remotes.Admin:FireServer(action, target, value)
	end
	local function show(other, coins, level, rebirths)
		if other == target and coins and level then
			values.Coins.Text = UI.number(coins)
			values.Level.Text = tostring(level)
			if rebirths then values.Rebirths.Text = tostring(rebirths) end
		end
	end
	local disarm -- set below: the reset button back to its first click
	local function rebuild()
		for _, row in list:GetChildren() do
			if row:IsA("TextButton") then row:Destroy() end
		end
		local everyone = Players:GetPlayers()
		table.sort(everyone, function(a, b)
			if (a == player) ~= (b == player) then return a == player end
			return a.Name:lower() < b.Name:lower()
		end)
		count.Text = "PLAYERS IN THIS SERVER (" .. #everyone .. ")"
		name.Text = target.DisplayName .. (if target == player then "  (you)" else "")
		for i, other in everyone do
			local picked = other == target
			local row = UI.button({ Name = other.Name, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 48),
				BackgroundTransparency = if picked then 0 else 1, BackgroundColor3 = T.GoldDeep,
				AutoButtonColor = true }, list)
			UI.corner(row, 7)
			text(row, "DisplayName", other.DisplayName .. (if other == player then "  (you)" else ""),
				UDim2.fromOffset(12, 4), UDim2.new(1, -16, 0, 22), 18, if picked then T.ButtonInk else T.Text, T.Heavy)
			text(row, "UserName", "@" .. other.Name, UDim2.fromOffset(12, 25), UDim2.new(1, -16, 0, 18), 14,
				if picked then T.ButtonInk else T.Muted)
			row.Activated:Connect(function()
				if target == other then return end
				target = other
				for _, v in values do v.Text = "..." end
				say("")
				disarm()
				rebuild()
				send("look")
			end)
		end
	end

	-- the right column: the cards
	local right = UI.new("Frame", { Name = "Right", Position = UDim2.fromOffset(316, 76), Size = UDim2.fromOffset(364, 442),
		BackgroundTransparency = 1 }, panel)
	UI.new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, right)

	-- a number box and its buttons: { action, caption, lowest, highest }; Enter presses the first
	local function field(parent, name, placeholder, position, boxWidth, buttons, buttonWidth)
		local box = UI.new("TextBox", { Name = name, Text = "", PlaceholderText = placeholder, ClearTextOnFocus = false,
			Position = position, Size = UDim2.fromOffset(boxWidth, 40), BackgroundColor3 = T.Ink, FontFace = T.Bold,
			TextSize = 18, TextColor3 = T.Text, PlaceholderColor3 = T.Muted }, parent)
		UI.corner(box, 8)
		UI.stroke(box, T.GoldDeep, 1, 0.6)
		for i, entry in buttons do
			local function submit()
				local n = tonumber(box.Text)
				if not box.Text:match("^%d+$") or not n or n < entry[3] or n > entry[4] then
					say("Enter a whole number from " .. UI.number(entry[3]) .. " to " .. UI.number(entry[4]) .. ".", true)
					return
				end
				say("...")
				send(entry[1], n)
				box.Text = ""
			end
			local x = position.X.Offset + boxWidth + 8 + (i - 1) * (buttonWidth + 8)
			button(parent, name .. entry[2], entry[2], UDim2.fromOffset(x, position.Y.Offset),
				UDim2.fromOffset(buttonWidth, 40)).Activated:Connect(submit)
			if i == 1 then
				box.FocusLost:Connect(function(enter) if enter then submit() end end)
			end
		end
		return box
	end
	local most = config.AdminMaxCoins

	local coins = card(right, "CoinsCard", 90, 1)
	heading(coins, "Coins", UDim2.new())
	field(coins, "Coins", "Amount", UDim2.fromOffset(0, 26), 112,
		{ { "give", "Give", 1, most }, { "take", "Take", 1, most }, { "coins", "Set", 0, most } }, 66)

	local levels = card(right, "LevelCard", 90, 2)
	heading(levels, "Level", UDim2.new(), 0.5)
	heading(levels, "Rebirths", UDim2.new(0.5, 4, 0, 0), 0.5)
	field(levels, "Level", "1 - " .. config.AdminMaxLevel, UDim2.fromOffset(0, 26), 100,
		{ { "level", "Set", 1, config.AdminMaxLevel } }, 56)
	-- since 2026-12-14: the rebirths (wiki/concepts/rebirths.md), 0 to the most
	field(levels, "Rebirths", "0 - " .. config.Rebirth.max, UDim2.fromOffset(172, 26), 100,
		{ { "rebirths", "Set", 0, config.Rebirth.max } }, 56)

	local unlocks = card(right, "UnlockCard", 104, 3)
	heading(unlocks, "Unlock", UDim2.new())
	for i, entry in { { "shelves", "All level gates" }, { "spells", "All spells and runes" }, { "portal", "Mission portal" } } do
		local b = button(unlocks, entry[1], entry[2], UDim2.fromOffset((i - 1) * 115, 26), UDim2.fromOffset(106, 52))
		b.TextSize = 16
		b.Activated:Connect(function()
			say("...")
			send(entry[1])
		end)
	end

	-- the reset (since 2026-12-16): back to a first-time player; the first click arms it, the second sends it
	local danger = card(right, "DangerCard", 128, 4, true)
	heading(danger, "Danger zone", UDim2.new(), 1, T.Danger)
	local reset = button(danger, "reset", "Reset to new player", UDim2.fromOffset(0, 24), UDim2.new(1, 0, 0, 44),
		DANGER_DEEP, T.Text)
	reset.FontFace = T.Heavy
	text(danger, "ResetNote", "No coins, Set Spark with Fireball, the tutorial from Stage 1, back at the lobby spawn. "
		.. (if studio then "Lasts for this play session." else "Saved: it cannot be undone."),
		UDim2.fromOffset(0, 72), UDim2.new(1, 0, 0, 32), 14, T.Muted)
	local armed = nil -- the player the reset is armed for, and until when
	function disarm()
		armed = nil
		reset.Text = "Reset to new player"
		reset.BackgroundColor3 = DANGER_DEEP
	end
	reset.Activated:Connect(function()
		if armed and armed.target == target and os.clock() < armed.untilT then
			disarm()
			say("Resetting " .. target.DisplayName .. "...")
			send("reset")
			return
		end
		local token = {}
		armed = { target = target, untilT = os.clock() + CONFIRM_FOR, token = token }
		reset.Text = "Click again to reset " .. target.DisplayName
		reset.BackgroundColor3 = T.Danger
		task.delay(CONFIRM_FOR, function()
			if armed and armed.token == token then disarm() end
		end)
	end)

	remotes.State.OnClientEvent:Connect(function(data)
		show(player, data.coins, data.level, data.rebirths)
	end)
	remotes.Fx.OnClientEvent:Connect(function(kind, data)
		if kind == "adminResult" and type(data) == "table" then
			if data.text ~= "" then say(tostring(data.text)) elseif status.Text == "..." then say("") end
			show(data.target, data.coins, data.level, data.rebirths)
		end
	end)
	Players.PlayerAdded:Connect(rebuild)
	Players.PlayerRemoving:Connect(function(other)
		if other == target then
			target = player
			disarm()
			send("look")
		end
		task.defer(rebuild) -- after the player has left the list
	end)
	rebuild()
	local function setOpen(open)
		panel.Visible = open
		toggle.Text = if open then "Close" else "Admin"
		disarm()
		if open then
			fit()
			say("")
			send("look") -- the target's coins, level and rebirths now
		end
	end
	toggle.Activated:Connect(function() setOpen(not panel.Visible) end)
	close.Activated:Connect(function() setOpen(false) end)
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	end
end
