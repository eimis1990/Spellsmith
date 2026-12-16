-- The meta windows' common frame (since 2026-12-14): the Shop, the cape viewer, the stats, rebirth, daily rewards and
-- codes windows all sit in the Coin Shop's window (CoinStore's art: starry violet velvet in a gold frame), with their
-- title lettering over its top edge, a close button, a dim behind that closes it when clicked, a pop-in, and a UIScale
-- that fits the window to the screen (phones get it as large as their height allows). Gamepad B closes it.
-- What goes in them is built from the pieces below, generated for them that evening (ShopArt's "meta" set): tabs, the
-- square tile and its glowing twin, the wide row plate, the tag ribbon, the green button and its small chip.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local UI = require(script.Parent.UIKit)
local CoinStore = require(script.Parent.CoinStore)
local ShopArt = require(script.Parent.ShopArt)
local T = UI.Theme

local WindowKit = {}
WindowKit.open = {} -- [window] = true while shown, so the game knows a window has the screen

local player = Players.LocalPlayer
local CENTER = Vector2.new(0.5, 0.5)
WindowKit.ROBUX = utf8.char(0xE002) -- Roblox's Robux sign in its fonts

local function tween(object, seconds, goal, style)
	local t = TweenService:Create(object, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end
WindowKit.tween = tween

-- opts: name, width, height (design pixels), title (an image id, or text), displayOrder, onClose
function WindowKit.new(opts)
	local w = { opts = opts }
	local gui = UI.new("ScreenGui", { Name = opts.name, ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = opts.displayOrder or 38,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false }, player:WaitForChild("PlayerGui"))
	w.gui = gui
	local shade = UI.button({ Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 6, 20), BackgroundTransparency = 0.35 }, gui)
	shade:SetAttribute("Silent", true)
	shade.Activated:Connect(function()
		w.close()
	end)
	local stage = UI.new("Frame", { Name = "Stage", AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.5, 18), Size = UDim2.fromOffset(opts.width, opts.height),
		BackgroundTransparency = 1 }, gui)
	w.stage = stage
	w.scale = UI.new("UIScale", {}, stage)
	local panel = WindowKit.panel(stage, { Name = "Window", Size = UDim2.fromScale(1, 1) })
	w.panel = panel
	if type(opts.title) == "string" and string.find(opts.title, "rbxassetid://") then
		w.title = UI.new("ImageLabel", { Name = "Title", BackgroundTransparency = 1, Image = opts.title, AnchorPoint = CENTER,
			Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(opts.titleW or 420, opts.titleH or 180), ZIndex = 8 }, stage)
	else
		w.title = UI.title({ Name = "Title", AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(600, 70),
			Text = opts.title or "", TextSize = 54, ZIndex = 8 }, stage, 3)
	end
	local close = UI.imageButton("frame_close", { Name = "Close", AnchorPoint = CENTER, Position = UDim2.new(1, -18, 0, 18), Size = UDim2.fromOffset(68, 68), ZIndex = 9 }, stage)
	close.Activated:Connect(function()
		w.close()
	end)
	w.closeButton = close
	-- the content goes in body: the window less a margin for the frame
	w.body = UI.new("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(40, opts.top or 96),
		Size = UDim2.new(1, -80, 1, -(opts.top or 96) - 34), ZIndex = 2 }, stage)

	function w.layout()
		local view = workspace.CurrentCamera.ViewportSize
		local phone = UI.phone()
		-- a phone gets the window as large as it fits (the Coin Shop's compact window is about as large), its title smaller;
		-- the title's lettering stands over the top edge, so the window leaves it 48 design pixels above and 12 below
		-- (until 2026-12-14 it left none, and the lettering's top was cut off by the screen's edge)
		local fit = if phone then math.min(view.X / (opts.width + 10), view.Y / (opts.height + 60))
			else math.min(view.X / (opts.width + 40), view.Y / (opts.height + 110))
		w.scale.Scale = math.clamp(fit, 0.3, 1.25)
		w.stage.Position = UDim2.new(0.5, 0, 0.5, if phone then 18 * w.scale.Scale else 18)
		if w.title:IsA("ImageLabel") then
			local k = if phone then 0.62 else 1
			w.title.Size = UDim2.fromOffset((opts.titleW or 420) * k, (opts.titleH or 180) * k)
			w.title.Position = UDim2.new(0.5, 0, 0, if phone then 16 else 2)
		end
	end
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(w.layout)
	w.layout()

	function w.isOpen()
		return gui.Enabled
	end
	function w.show()
		if gui.Enabled then
			return
		end
		w.layout()
		gui.Enabled = true
		WindowKit.open[w] = true
		local s = UI.new("UIScale", { Scale = 0.86 }, panel)
		tween(s, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
		task.delay(0.32, function()
			s:Destroy()
		end)
	end
	function w.close()
		if not gui.Enabled then
			return
		end
		gui.Enabled = false
		WindowKit.open[w] = nil
		if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
			GuiService.SelectedObject = nil
		end
		if opts.onClose then
			opts.onClose()
		end
	end
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonB and gui.Enabled then
			w.close()
		end
	end)
	return w
end

-- Whether any meta window has the screen (the game stops casting under it).
function WindowKit.anyOpen()
	return next(WindowKit.open) ~= nil
end

-- A green buy button with a Robux price (CoinStore's art); returns the button and its text label.
function WindowKit.buyButton(parent, props, text)
	local button = UI.new("ImageButton", { Name = "Buy", BackgroundTransparency = 1, AutoButtonColor = false, Image = CoinStore.art.button,
		ZIndex = 5 }, parent)
	for k, v in props do
		button[k] = v
	end
	local label = UI.label({ Name = "Price", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, -1), Text = text or "", FontFace = T.Heavy,
		TextSize = 28, ZIndex = button.ZIndex + 1 }, button, 2)
	local press = UI.new("UIScale", {}, button)
	button.Activated:Connect(function()
		press.Scale = 0.92
		tween(press, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	return button, label
end

-- A buyButton's text that shrinks to stay on one line inside it (a long "Need 10 more essence"), at most `size`.
function WindowKit.fitButton(label, size)
	local button = label.Parent
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.new(0.5, 0, 0.5, -1)
	label.Size = UDim2.fromOffset(math.max(10, button.Size.X.Offset - 76), math.max(10, button.Size.Y.Offset - 22))
	return WindowKit.fitText(label, size)
end

-- Text that shrinks to stay on one line, at most `size` design pixels tall: a TextScaled label's size limit is in
-- screen pixels whatever the window's scale, so it follows the label's height as drawn (the HUD's captions do the same).
function WindowKit.fitText(label, size)
	label.TextScaled = true
	local height = label.Size.Y.Offset
	local cap = UI.new("UITextSizeConstraint", { MinTextSize = 5, MaxTextSize = size }, label)
	local function fit()
		cap.MaxTextSize = math.max(5, math.round(size * label.AbsoluteSize.Y / height))
	end
	label:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return label
end

-- The same button small, for a tile: a price, CLAIM, OWNED. Not a button itself (the tile is): returns the image and
-- its text label.
function WindowKit.chip(parent, props, text)
	local chip = UI.new("ImageLabel", { Name = "Chip", BackgroundTransparency = 1, Image = CoinStore.art.button, ZIndex = 5 }, parent)
	for k, v in props do
		chip[k] = v
	end
	local label = UI.label({ Name = "Text", Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(0, -1), Text = text or "", FontFace = T.Heavy,
		TextSize = math.floor(chip.Size.Y.Offset * 0.56), ZIndex = chip.ZIndex + 1 }, chip, 2)
	return chip, label
end

-- The windows' velvet plates in their gold frames, at the size given in props (design pixels):
--   "tile"    the square tile, a purple gem on its top edge: for squares, or close to one
--   "hot"     its glowing twin, for the chosen or best one
--   "row"     the wide plate, no gem: for rows, banners and panes of any shape
--   "rowHot"  its glowing twin, for the chosen banner (near the art's own shape only)
-- The tiles are drawn whole, never nine-sliced: with its corners scaled down, a sliced image's middle is drawn cropped
-- at its own size, not shrunk (seen in Studio on 2026-12-14), which threw the gem off the middle of the top edge and
-- cut the glow into bands. A row near its art's shape is drawn whole too; any other is sliced, which the plain row
-- survives (corner brackets, even edges, plain velvet).
local PLATES = {
	tile = { image = "tile", w = 497, h = 512 },
	hot = { image = "tileHot", w = 497, h = 512 },
	row = { image = "row", w = 1024, h = 221, edge = 70 },
	rowHot = { image = "rowHot", w = 1024, h = 221 },
}
function WindowKit.setPlate(plate, kind)
	local art = PLATES[kind]
	local w, h = plate.Size.X.Offset, plate.Size.Y.Offset
	plate.Image = ShopArt[art.image]
	if art.edge and math.abs((w / h) / (art.w / art.h) - 1) > 0.12 then
		plate.ScaleType = Enum.ScaleType.Slice
		plate.SliceCenter = Rect.new(art.edge, art.edge, art.w - art.edge, art.h - art.edge)
		plate.SliceScale = math.min(0.62, h / art.h, w / art.w)
	else
		plate.ScaleType = Enum.ScaleType.Stretch
	end
end
function WindowKit.plate(parent, props, kind, clickable)
	local plate = UI.new(if clickable then "ImageButton" else "ImageLabel", { Name = "Plate", BackgroundTransparency = 1 }, parent)
	if clickable then
		plate.AutoButtonColor = false
	end
	for k, v in props do
		plate[k] = v
	end
	WindowKit.setPlate(plate, kind or "tile")
	return plate
end

-- The crimson tag ribbon across the top edge of a tile `width` wide ("MOST POPULAR", "BIG REWARD").
function WindowKit.ribbon(parent, text, width, z)
	local ribbon = UI.new("ImageLabel", { Name = "Ribbon", BackgroundTransparency = 1, Image = CoinStore.art.ribbon, AnchorPoint = CENTER,
		Position = UDim2.new(0.5, 0, 0, 5), Size = UDim2.fromOffset(width + 26, math.clamp(width * 0.2, 36, 52)), ZIndex = z or 6 }, parent)
	UI.label({ Name = "Tag", AnchorPoint = CENTER, Position = UDim2.new(0.5, 0, 0.5, -3), Size = UDim2.new(0.72, 0, 0.6, 0), Text = text,
		FontFace = T.Heavy, TextScaled = true, TextColor3 = Color3.fromRGB(255, 244, 214), ZIndex = (z or 6) + 1 }, ribbon, 2)
	return ribbon
end

-- The window's own panel (starry velvet in the gold frame), for anything that wants the same frame smaller: a click
-- on it is no press.
function WindowKit.panel(parent, props, sliceScale)
	local panel = UI.new("ImageButton", { Name = "Window", BackgroundTransparency = 1, AutoButtonColor = false, Image = CoinStore.art.panel,
		ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(128, 128, 1024 - 128, 554 - 128), SliceScale = sliceScale or 0.75, Selectable = false }, parent)
	for k, v in props do
		panel[k] = v
	end
	panel:SetAttribute("Silent", true)
	return panel
end

-- A tab strip in the tabs' own art: names in order; onPick(name). Returns { set(name), badge(name, on) }.
function WindowKit.tabs(parent, names, onPick, props)
	local strip = UI.new("Frame", { Name = "Tabs", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 54), ZIndex = 4 }, parent)
	for k, v in props or {} do
		strip[k] = v
	end
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, strip)
	local buttons = {}
	local api = {}
	for i, name in ipairs(names) do
		local b = UI.new("ImageButton", { Name = name, LayoutOrder = i, Size = UDim2.fromOffset(200, 46), BackgroundTransparency = 1, AutoButtonColor = false,
			Image = ShopArt.tab, ZIndex = 4 }, strip)
		local label = UI.label({ Size = UDim2.fromScale(1, 1), Text = name, FontFace = T.Heavy, TextSize = 22, ZIndex = 5 }, b, 1.8)
		local badge = UI.new("Frame", { Name = "Badge", AnchorPoint = CENTER, Position = UDim2.new(1, -8, 0, 8), Size = UDim2.fromOffset(20, 20),
			BackgroundColor3 = T.Danger, Visible = false, ZIndex = 6 }, b)
		UI.corner(badge, UDim.new(0.5, 0))
		UI.stroke(badge, Color3.new(1, 1, 1), 1.5, 0)
		UI.label({ Name = "Mark", Size = UDim2.fromScale(1, 1), Text = "!", FontFace = T.Heavy, TextSize = 16, TextColor3 = Color3.new(1, 1, 1), ZIndex = 7 }, badge, false)
		buttons[name] = { button = b, label = label, badge = badge }
		b.Activated:Connect(function()
			api.set(name)
			onPick(name)
		end)
	end
	function api.set(name)
		for n, parts in buttons do
			local on = n == name
			parts.button.Image = if on then ShopArt.tabOn else ShopArt.tab
			parts.button.Size = if on then UDim2.fromOffset(208, 52) else UDim2.fromOffset(200, 46) -- the chosen one's art carries a gem over its edge
			parts.label.TextColor3 = if on then T.GoldLight else T.Lilac
			parts.label.Position = UDim2.fromOffset(0, if on then 2 else 0)
		end
	end
	function api.badge(name, on)
		if buttons[name] then
			buttons[name].badge.Visible = on
		end
	end
	return api
end

-- 90 -> "1:30", 3725 -> "1:02:05"
function WindowKit.clock(seconds)
	seconds = math.max(0, math.floor(seconds))
	local h, m, s = seconds // 3600, (seconds // 60) % 60, seconds % 60
	if h > 0 then
		return string.format("%d:%02d:%02d", h, m, s)
	end
	return string.format("%d:%02d", m, s)
end

return WindowKit
