local UI = require(script.Parent.UIKit)
local T = UI.Theme

return function(player, remotes)
	local gui = UI.new("ScreenGui", { Name = "StudioAdmin", ResetOnSpawn = false, DisplayOrder = 38,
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
		Size = UDim2.fromOffset(270, 279), BackgroundColor3 = T.Panel }, gui)
	UI.corner(panel, 10)
	UI.stroke(panel, T.GoldDeep)
	local function label(name, caption, y, height, size, color)
		return UI.label({ Name = name, Text = caption, Position = UDim2.fromOffset(12, y),
			Size = UDim2.fromOffset(246, height), TextXAlignment = Enum.TextXAlignment.Left,
			TextSize = size, TextWrapped = true, TextColor3 = color }, panel, false)
	end
	label("Title", "Playtest controls", 6, 25, 19, T.GoldLight)
	label("Scope", "Changes last for this play session.", 31, 19, 13, T.Lilac)
	local status = label("Feedback", "", 244, 30, 13, T.GoldLight)
	local function send(action, value)
		remotes.Market:FireServer("studioAdmin", action, value)
	end
	local function field(name, caption, y, minimum)
		local title = label(name .. "Label", caption, y, 29, 15, T.Text)
		title.Size = UDim2.fromOffset(50, 29)
		local box = UI.new("TextBox", { Name = name, Text = "", PlaceholderText = "Amount",
			ClearTextOnFocus = false, Position = UDim2.fromOffset(67, y), Size = UDim2.fromOffset(128, 29),
			BackgroundColor3 = T.Ink, FontFace = T.Regular, TextSize = 15, TextColor3 = T.Text,
			PlaceholderColor3 = T.Muted }, panel)
		UI.corner(box, 5)
		local function submit()
			local n = tonumber(box.Text)
			if not box.Text:match("^%d+$") or not n or n < minimum or n > 2147483647 then
				status.Text = "Enter a whole number from " .. minimum .. " to 2,147,483,647."
				return
			end
			send(name, n)
			box.Text = ""
		end
		button(panel, "Set" .. name, "Set", UDim2.fromOffset(201, y), UDim2.fromOffset(57, 29)).Activated:Connect(submit)
		box.FocusLost:Connect(function(enter) if enter then submit() end end)
		return box
	end
	local coins = field("coins", "Coins", 54, 0)
	local level = field("level", "Level", 90, 1)
	for i, entry in { { "shelves", "Unlock all level gates" }, { "spells", "Unlock all spells and runes" },
		{ "portal", "Unlock mission portal" } } do
		local b = button(panel, entry[1], entry[2], UDim2.fromOffset(12, 127 + (i - 1) * 39), UDim2.fromOffset(246, 32))
		b.Activated:Connect(function() send(entry[1]) end)
	end
	local snapshot
	remotes.State.OnClientEvent:Connect(function(data)
		snapshot = data
		coins.PlaceholderText = tostring(data.coins)
		level.PlaceholderText = tostring(data.level)
	end)
	remotes.Fx.OnClientEvent:Connect(function(kind, data)
		if kind == "adminResult" then status.Text = data.text end
	end)
	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
		toggle.Text = if panel.Visible then "Close" else "Admin"
		if panel.Visible and snapshot then
			coins.Text, level.Text = "", ""
			status.Text = ""
		end
	end)
end
