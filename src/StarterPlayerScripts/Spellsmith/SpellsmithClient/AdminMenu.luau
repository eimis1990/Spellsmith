-- The admin menu (wiki/concepts/admin-menu.md): the bottom-left Admin button and its panel. Pick any player in this
-- server, then give, take or set their coins, set their level, or unlock the level gates, every spell and rune, or the
-- mission portal for them. Shown in Studio, and on live servers to the accounts in Config.Admins. Showing it decides
-- nothing: the server checks the sender's UserId on every request and ignores everyone else.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UI = require(script.Parent.UIKit)
local T = UI.Theme

return function(player, remotes, config)
	local studio = RunService:IsStudio()
	if not (studio or config.isAdmin(player.UserId)) then
		return
	end
	local gui = UI.new("ScreenGui", { Name = "AdminMenu", ResetOnSpawn = false, DisplayOrder = 38,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
	local function button(parent, name, caption, position, size)
		local b = UI.button({ Name = name, Text = caption, Position = position, Size = size,
			BackgroundTransparency = 0, BackgroundColor3 = T.PanelLight, TextColor3 = T.GoldLight,
			FontFace = T.Bold, TextSize = 15, AutoButtonColor = true }, parent)
		UI.corner(b, 7)
		UI.stroke(b, T.GoldDeep, 1, 0.4)
		return b
	end
	local toggle = button(gui, "Toggle", "Admin", UDim2.new(0, 10, 1, -42), UDim2.fromOffset(82, 34))
	local panel = UI.new("Frame", { Name = "Panel", Visible = false, Active = true,
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -49),
		Size = UDim2.fromOffset(300, 418), BackgroundColor3 = T.Panel }, gui)
	UI.corner(panel, 10)
	UI.stroke(panel, T.GoldDeep)
	local function label(name, caption, y, height, size, color)
		return UI.label({ Name = name, Text = caption, Position = UDim2.fromOffset(12, y),
			Size = UDim2.fromOffset(276, height), TextXAlignment = Enum.TextXAlignment.Left,
			TextSize = size, TextWrapped = true, TextColor3 = color }, panel, false)
	end
	label("Title", "Admin", 6, 25, 19, T.GoldLight)
	label("Scope", if studio then "Studio: changes last for this play session." else "Changes save like normal progress.",
		31, 17, 13, T.Lilac)

	-- the players in this server, the admin first; the one picked is the target of every button below
	local target = player
	local list = UI.new("ScrollingFrame", { Name = "Players", Position = UDim2.fromOffset(12, 52),
		Size = UDim2.fromOffset(276, 86), BackgroundColor3 = T.Ink, ScrollBarThickness = 4,
		ScrollBarImageColor3 = T.GoldDeep, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y }, panel)
	UI.corner(list, 5)
	UI.new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	UI.new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 6) }, list)
	local info = label("Target", "", 142, 19, 14, T.Text)
	local status = label("Feedback", "", 382, 32, 13, T.GoldLight)

	local function send(action, value)
		remotes.Admin:FireServer(action, target, value)
	end
	local function show(who, coins, level)
		if who == target and coins and level then
			info.Text = string.format("%s: %s coins, level %d", who.DisplayName, UI.number(coins), level)
		end
	end
	local function rebuild()
		for _, row in list:GetChildren() do
			if row:IsA("TextButton") then row:Destroy() end
		end
		local everyone = Players:GetPlayers()
		table.sort(everyone, function(a, b)
			if (a == player) ~= (b == player) then return a == player end
			return a.Name:lower() < b.Name:lower()
		end)
		for i, other in everyone do
			local picked = other == target
			local row = UI.button({ Name = other.Name, LayoutOrder = i, Size = UDim2.new(1, 0, 0, 26),
				BackgroundTransparency = if picked then 0 else 1, BackgroundColor3 = T.GoldDeep,
				Text = "  " .. other.DisplayName .. " (@" .. other.Name .. ")" .. (if other == player then "  - you" else ""),
				TextXAlignment = Enum.TextXAlignment.Left, FontFace = T.Bold, TextSize = 14,
				TextColor3 = if picked then T.ButtonInk else T.Text, AutoButtonColor = true }, list)
			UI.corner(row, 4)
			row.Activated:Connect(function()
				target = other
				info.Text, status.Text = other.DisplayName .. ": ...", ""
				rebuild()
				send("look")
			end)
		end
	end

	local function field(name, caption, y, buttons)
		local title = label(name .. "Label", caption, y, 29, 15, T.Text)
		title.Size = UDim2.fromOffset(44, 29)
		local box = UI.new("TextBox", { Name = name, Text = "", PlaceholderText = "Amount",
			ClearTextOnFocus = false, Position = UDim2.fromOffset(58, y), Size = UDim2.fromOffset(88, 29),
			BackgroundColor3 = T.Ink, FontFace = T.Regular, TextSize = 15, TextColor3 = T.Text,
			PlaceholderColor3 = T.Muted }, panel)
		UI.corner(box, 5)
		for i, entry in buttons do -- { action, caption, lowest, highest }
			local function submit()
				local n = tonumber(box.Text)
				if not box.Text:match("^%d+$") or not n or n < entry[3] or n > entry[4] then
					status.Text = "Enter a whole number from " .. UI.number(entry[3]) .. " to " .. UI.number(entry[4]) .. "."
					return
				end
				send(entry[1], n)
				box.Text = ""
			end
			local x = if #buttons == 1 then 246 else 150 + (i - 1) * 48
			button(panel, name .. entry[2], entry[2], UDim2.fromOffset(x, y), UDim2.fromOffset(if x == 246 then 42 else 44, 29))
				.Activated:Connect(submit)
			if i == 1 then
				box.FocusLost:Connect(function(enter) if enter then submit() end end)
			end
		end
		return box
	end
	local most = config.AdminMaxCoins
	field("Coins", "Coins", 166, { { "give", "Give", 1, most }, { "take", "Take", 1, most }, { "coins", "Set", 0, most } })
	local level = field("Level", "Level", 202, { { "level", "Set", 1, config.AdminMaxLevel } })
	level.PlaceholderText = "Level"
	-- since 2026-12-14: the rebirths (wiki/concepts/rebirths.md), 0 to the most
	local rebirths = field("Rebirths", "Reb.", 238, { { "rebirths", "Set", 0, config.Rebirth.max } })
	rebirths.PlaceholderText = "Rebirths"
	for i, entry in { { "shelves", "Unlock all level gates" }, { "spells", "Unlock all spells and runes" },
		{ "portal", "Unlock mission portal" } } do
		local b = button(panel, entry[1], entry[2], UDim2.fromOffset(12, 274 + (i - 1) * 36), UDim2.fromOffset(276, 30))
		b.Activated:Connect(function() send(entry[1]) end)
	end

	remotes.State.OnClientEvent:Connect(function(data)
		show(player, data.coins, data.level)
	end)
	remotes.Fx.OnClientEvent:Connect(function(kind, data)
		if kind == "adminResult" and type(data) == "table" then
			if data.text ~= "" then status.Text = tostring(data.text) end
			show(data.target, data.coins, data.level)
		end
	end)
	Players.PlayerAdded:Connect(rebuild)
	Players.PlayerRemoving:Connect(function(other)
		if other == target then
			target = player
			send("look")
		end
		task.defer(rebuild) -- after the player has left the list
	end)
	rebuild()
	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
		toggle.Text = if panel.Visible then "Close" else "Admin"
		if panel.Visible then
			status.Text = ""
			send("look") -- the target's coins and level now
		end
	end)
end
