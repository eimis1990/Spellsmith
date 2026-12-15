-- The cape viewer (wiki/entities/wizard-capes.md, since 2026-12-14): E at a stand in the Cape Hall, or a click or tap on
-- a floating cape, opens it full screen. On the left the cape itself, large, in a glow of its rarity's colour (drag to
-- turn it; it sways gently, it does not spin); on the right its tier, rarity and name, what it gives (spell damage,
-- health, levitation, its trail, its resistances) with bars against the strongest cape, what it changes over the cape
-- worn, what it needs (level, rebirths) and its price, and one button: Buy, Wear, Take off, or what is missing (more
-- coins opens the Coin Shop, a rebirth the Rebirth window). Arrows (and the arrow keys) step through all twenty.
-- The server decides every purchase (CapeService.request).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))
local Stats = require(ReplicatedStorage.Spellsmith:WaitForChild("Stats"))
local UI = require(script.Parent.UIKit)
local WindowKit = require(script.Parent.WindowKit)
local T = UI.Theme

local Viewer = {}

local player = Players.LocalPlayer
local W, H = 1500, 820
local CENTER = Vector2.new(0.5, 0.5)
local MAX_DAMAGE, MAX_HEALTH = Config.Capes[#Config.Capes].damage, Config.Capes[#Config.Capes].health
local GREEN, RED = Color3.fromRGB(140, 236, 130), Color3.fromRGB(255, 120, 120)

local ctx
local win
local refs = {}
local index = 1
local model, camera, yaw, dragging, lastX = nil, nil, 0, false, 0
local frameConn

local function capeAt(i)
	return Config.Capes[i]
end

local function owns(id)
	return table.find(ctx.state.capes or {}, id) ~= nil
end

local function statBar(parent, y, label)
	local row = UI.new("Frame", { Name = label, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 40), ZIndex = 4 }, parent)
	UI.label({ Name = "Label", Size = UDim2.fromOffset(250, 22), Text = label, FontFace = T.Bold, TextSize = 19, TextColor3 = T.Lilac,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 }, row, 1.5)
	local value = UI.label({ Name = "Value", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(260, 22), Text = "",
		FontFace = T.Heavy, TextSize = 21, TextColor3 = T.GoldLight, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5 }, row, 1.5)
	local track = UI.new("Frame", { Name = "Track", Position = UDim2.fromOffset(0, 26), Size = UDim2.new(1, 0, 0, 10), BackgroundColor3 = Color3.fromRGB(20, 12, 36), ZIndex = 5 }, row)
	UI.corner(track, UDim.new(1, 0))
	UI.stroke(track, T.Gold, 1, 0.6)
	local fill = UI.new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Gold, ZIndex = 6 }, track)
	UI.corner(fill, UDim.new(1, 0))
	local grad = UI.gradient(fill, T.GoldLight, T.GoldDeep, 0)
	return { value = value, fill = fill, grad = grad }
end

local function build()
	win = WindowKit.new({ name = "SpellsmithCapeViewer", width = W, height = H, title = "", displayOrder = 37, top = 40 })
	win.title.Visible = false
	local body = win.body

	-- the stage: a glow in the rarity's colour, a magic floor ring, the cape in a viewport
	local stage = UI.new("Frame", { Name = "Showcase", BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 20), Size = UDim2.fromOffset(700, 720), ZIndex = 2 }, body)
	refs.glow = UI.image("glow_round", { Name = "Glow", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.46), Size = UDim2.fromOffset(760, 760),
		ImageTransparency = 0.25, ZIndex = 2 }, stage)
	refs.ring = UI.image("glow_round", { Name = "Floor", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.88), Size = UDim2.fromOffset(460, 90),
		ImageTransparency = 0.35, ZIndex = 2 }, stage) -- a pool of the cape's colour under it
	local vp = UI.new("ViewportFrame", { Name = "View", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3,
		Ambient = Color3.fromRGB(190, 180, 210), LightColor = Color3.fromRGB(255, 246, 230), LightDirection = Vector3.new(-0.4, -0.6, -1) }, stage)
	refs.vp = vp
	camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = vp
	vp.CurrentCamera = camera
	refs.loading = UI.label({ Name = "Loading", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(500, 40),
		Text = "Walk into the Cape Hall to see this cape", FontFace = T.Bold, TextSize = 22, TextColor3 = T.Muted, ZIndex = 4, Visible = false }, stage, 1.5)
	UI.label({ Name = "Hint", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.fromOffset(500, 22),
		Text = "Drag to turn", FontFace = T.Regular, TextSize = 16, TextColor3 = T.Muted, ZIndex = 4 }, stage, 1)
	-- drag to turn
	local drag = UI.button({ Name = "Drag", Size = UDim2.fromScale(1, 1), ZIndex = 5 }, stage)
	drag:SetAttribute("Silent", true)
	drag.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, lastX = true, input.Position.X
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			yaw += (input.Position.X - lastX) * 0.012
			lastX = input.Position.X
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	-- the arrows
	for dir, x in { [-1] = 18, [1] = 682 } do
		local b = UI.button({ Name = if dir < 0 then "Prev" else "Next", AnchorPoint = CENTER, Position = UDim2.fromOffset(x, 380), Size = UDim2.fromOffset(64, 64),
			BackgroundColor3 = T.PanelLight, BackgroundTransparency = 0.1, ZIndex = 6 }, stage)
		UI.corner(b, UDim.new(0.5, 0))
		UI.stroke(b, T.Gold, 2.5, 0.1)
		UI.label({ Size = UDim2.fromScale(1, 1), Text = if dir < 0 then "<" else ">", FontFace = T.Heavy, TextSize = 38, TextColor3 = T.GoldLight, ZIndex = 7 }, b, 2)
		b.Activated:Connect(function()
			Viewer.step(dir)
		end)
	end
	refs.counter = UI.label({ Name = "Counter", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0), Size = UDim2.fromOffset(300, 26),
		Text = "", FontFace = T.Heavy, TextSize = 19, TextColor3 = T.Lilac, ZIndex = 6 }, stage, 1.5)

	-- the information
	local info = UI.new("Frame", { Name = "Info", BackgroundTransparency = 1, Position = UDim2.fromOffset(750, 24), Size = UDim2.fromOffset(640, 720), ZIndex = 3 }, body)
	refs.rarity = UI.label({ Name = "Rarity", Size = UDim2.fromOffset(640, 28), Text = "", FontFace = T.Heavy, TextSize = 24,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, info, 2)
	refs.name = UI.title({ Name = "CapeName", Position = UDim2.fromOffset(0, 30), Size = UDim2.fromOffset(640, 64), Text = "", TextSize = 52,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, info, 3)
	refs.blurb = UI.label({ Name = "Blurb", Position = UDim2.fromOffset(0, 96), Size = UDim2.fromOffset(640, 24), Text = "", FontFace = T.Bold, TextSize = 18,
		TextColor3 = T.Lilac, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, info, 1.5)
	local stats = UI.new("Frame", { Name = "Stats", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 134), Size = UDim2.fromOffset(640, 300), ZIndex = 4 }, info)
	refs.damage = statBar(stats, 0, "Spell damage")
	refs.health = statBar(stats, 48, "Health")
	refs.float = statBar(stats, 96, "Levitation")
	refs.speed = statBar(stats, 144, "Speed afloat")
	refs.resistLabel = UI.label({ Name = "ResistLabel", Position = UDim2.fromOffset(0, 196), Size = UDim2.fromOffset(640, 22), Text = "Resists",
		FontFace = T.Bold, TextSize = 19, TextColor3 = T.Lilac, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 5 }, stats, 1.5)
	refs.resist = UI.new("Frame", { Name = "Chips", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 224), Size = UDim2.fromOffset(640, 64), ZIndex = 5 }, stats)
	UI.new("UIGridLayout", { CellSize = UDim2.fromOffset(150, 28), CellPadding = UDim2.fromOffset(8, 6), SortOrder = Enum.SortOrder.LayoutOrder }, refs.resist)
	refs.compare = UI.label({ Name = "Compare", Position = UDim2.fromOffset(0, 446), Size = UDim2.fromOffset(640, 48), Text = "", FontFace = T.Bold, TextSize = 19,
		TextColor3 = GREEN, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, RichText = true, ZIndex = 4 }, info, 1.5)
	refs.needs = UI.label({ Name = "Needs", Position = UDim2.fromOffset(0, 498), Size = UDim2.fromOffset(640, 26), Text = "", FontFace = T.Heavy, TextSize = 21,
		TextXAlignment = Enum.TextXAlignment.Left, RichText = true, ZIndex = 4 }, info, 1.5)
	-- the price and the button
	local price = UI.new("Frame", { Name = "Price", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 540), Size = UDim2.fromOffset(640, 56), ZIndex = 4 }, info)
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8) }, price)
	refs.coin = UI.image("icon_coin", { Name = "Coin", Size = UDim2.fromOffset(46, 46), ZIndex = 5 }, price)
	refs.price = UI.label({ Name = "Amount", AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 56), Text = "", FontFace = T.Heavy, TextSize = 44,
		TextColor3 = T.GoldLight, ZIndex = 5 }, price, 2.5)
	local action, label = WindowKit.buyButton(info, { Position = UDim2.fromOffset(0, 616), Size = UDim2.fromOffset(420, 84) }, "")
	label.TextSize = 32
	refs.action, refs.actionLabel = action, label
	action.Activated:Connect(function()
		Viewer.press()
	end)
end

-- Shows cape i in the viewport: its mesh, from the one floating in the hall (the hall must have streamed in), without its
-- bones (a skinned mesh with bones does not draw in a viewport; WandPreview does the same), at the cape's own origin.
local function showModel(cape)
	if model then
		model:Destroy()
		model = nil
	end
	local source = ctx.displayModel(cape.id)
	refs.loading.Visible = source == nil
	if not source then
		return
	end
	local origin = source:GetPivot()
	local copy = Instance.new("Model")
	copy.Name = cape.id
	for _, part in source:GetDescendants() do
		if part:IsA("MeshPart") then
			local mesh = part:Clone()
			for _, child in mesh:GetChildren() do
				if not child:IsA("SurfaceAppearance") then
					child:Destroy()
				end
			end
			mesh.Anchored = true
			mesh.CFrame = origin:ToObjectSpace(part.CFrame)
			mesh.Parent = copy
		end
	end
	source:Destroy()
	copy.Parent = refs.vp
	model = copy
	local cf, size = copy:GetBoundingBox()
	local centre = cf.Position
	local dist = (math.max(size.Y, size.X) * 0.62) / math.tan(math.rad(camera.FieldOfView / 2))
	refs.centre, refs.dist = centre, dist
	yaw = 0
end

local function setBar(bar, share, text, color)
	bar.value.Text = text
	bar.fill.Size = UDim2.fromScale(math.clamp(share, 0.02, 1), 1)
	if color then
		bar.grad.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.35), color)
	end
end

local function refresh()
	local cape = capeAt(index)
	local st = ctx.state
	local rarityColor = Config.Rarities[cape.rarity] or T.Gold
	refs.rarity.Text = string.format("%s  ·  TIER %s", string.upper(cape.rarity), cape.tier)
	refs.rarity.TextColor3 = rarityColor
	refs.name.Text = cape.name
	refs.counter.Text = string.format("%d / %d", index, #Config.Capes)
	refs.glow.ImageColor3 = rarityColor
	refs.ring.ImageColor3 = cape.color
	local float, cooldown, speed = Config.levitation(cape, false)
	refs.blurb.Text = string.format("Double-tap Jump to levitate  ·  trail strength %d%%", math.floor(cape.trail * 100 + 0.5))
	setBar(refs.damage, cape.damage / MAX_DAMAGE, string.format("+%d%%", cape.damage), rarityColor)
	setBar(refs.health, cape.health / MAX_HEALTH, string.format("+%d", cape.health), Color3.fromRGB(120, 220, 90))
	setBar(refs.float, (float / cooldown) / (10 / 3.2), string.format("%gs afloat, every %gs", float, cooldown), Color3.fromRGB(110, 190, 255))
	setBar(refs.speed, (speed - 0.9) / 0.9, string.format("x%.2f", speed), Color3.fromRGB(180, 140, 255))
	-- resistances as chips
	for _, c in refs.resist:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local named = {}
	for _, element in Stats.ELEMENTS do
		local pct = math.floor(Config.capeResist(cape, element) * 100 + 0.5)
		if pct > 0 then
			table.insert(named, { element, pct })
		end
	end
	table.sort(named, function(a, b)
		return a[2] > b[2]
	end)
	refs.resistLabel.Text = if #named == 0 then "Resists nothing" elseif cape.resistAll and #named == #Stats.ELEMENTS then
		string.format("Resists every element (at least %d%%)", cape.resistAll) else "Resists"
	for i, e in ipairs(named) do
		if i > 8 then
			break
		end
		local chip = UI.new("Frame", { LayoutOrder = i, BackgroundColor3 = Color3.fromRGB(40, 26, 66), ZIndex = 6 }, refs.resist)
		UI.corner(chip, UDim.new(0.5, 0))
		UI.stroke(chip, cape.accent, 1.5, 0.3)
		UI.label({ Size = UDim2.fromScale(1, 1), Text = string.format("%s %d%%", e[1], e[2]), FontFace = T.Heavy, TextSize = 16, ZIndex = 7 }, chip, 1.5)
	end
	-- what it changes over the cape worn
	local worn = Config.cape(st.cape)
	if worn and worn.id ~= cape.id then
		local dd, dh = cape.damage - worn.damage, cape.health - worn.health
		local function signed(v, unit)
			local color = if v >= 0 then "#8CEC82" else "#FF7878"
			return string.format('<font color="%s">%s%d%s</font>', color, if v >= 0 then "+" else "", v, unit)
		end
		refs.compare.Text = string.format("Over your %s: %s spell damage, %s health", worn.name, signed(dd, "%"), signed(dh, ""))
	elseif worn then
		refs.compare.Text = "You are wearing this cape."
	else
		refs.compare.Text = "You are wearing no cape."
	end
	-- needs, price, button
	local level, rebirths, coins = st.level or 1, st.rebirths or 0, st.coins or 0
	local have = owns(cape.id)
	local function tick(ok, text) -- green when reached, red when not (the font has no tick or cross)
		return string.format('<font color="%s">%s</font>', if ok then "#8CEC82" else "#FF7878", text)
	end
	local parts = { tick(level >= cape.level, "Level " .. cape.level) }
	if (cape.rebirths or 0) > 0 then
		table.insert(parts, tick(rebirths >= cape.rebirths, string.format("%d rebirth%s", cape.rebirths, if cape.rebirths == 1 then "" else "s")))
	end
	refs.needs.Text = if have then '<font color="#8CEC82">OWNED</font>' else "Needs  " .. table.concat(parts, "  ·  ")
	refs.price.Text = if cape.price == 0 then "FREE" else UI.number(cape.price)
	refs.coin.Visible = cape.price > 0
	local label, enabled = "", true
	refs.mode = nil
	if st.cape == cape.id then
		label, refs.mode = "TAKE OFF", "off"
	elseif have then
		label, refs.mode = "WEAR", "wear"
	elseif rebirths < (cape.rebirths or 0) then
		label, refs.mode = string.format("NEEDS %d REBIRTH%s", cape.rebirths, if cape.rebirths == 1 then "" else "S"), "rebirth"
	elseif level < cape.level then
		label, enabled = "REACH LEVEL " .. cape.level, false
	elseif coins < cape.price then
		label, refs.mode = "NEED " .. UI.number(cape.price - coins) .. " MORE", "coins"
	else
		label, refs.mode = if cape.price == 0 then "TAKE (FREE)" else "BUY", "buy"
	end
	refs.actionLabel.Text = label
	refs.action.ImageTransparency = if enabled then 0 else 0.5
	refs.action.ImageColor3 = if refs.mode == "off" then Color3.fromRGB(200, 170, 255) elseif refs.mode == "rebirth" or refs.mode == "coins" then
		Color3.fromRGB(255, 220, 160) else Color3.new(1, 1, 1)
end

function Viewer.press()
	local cape = capeAt(index)
	if refs.mode == "buy" or refs.mode == "wear" or refs.mode == "off" then
		ctx.meta("cape", refs.mode, cape.id)
	elseif refs.mode == "coins" then
		ctx.openCoinStore()
	elseif refs.mode == "rebirth" then
		ctx.openRebirth()
	end
end

function Viewer.step(dir)
	index = (index - 1 + dir) % #Config.Capes + 1
	showModel(capeAt(index))
	refresh()
	ctx.sound("swap")
end

function Viewer.isOpen()
	return win ~= nil and win.isOpen()
end

function Viewer.open(id)
	if not win then
		build()
	end
	index = Config.capeIndex(id)
	if index == 0 then
		index = 1
	end
	win.show()
	showModel(capeAt(index))
	refresh()
	ctx.sound("unlock")
	if frameConn then
		frameConn:Disconnect()
	end
	frameConn = RunService.RenderStepped:Connect(function()
		if not win.isOpen() then
			frameConn:Disconnect()
			frameConn = nil
			if model then
				model:Destroy()
				model = nil
			end
			return
		end
		if model and refs.centre then
			local t = os.clock()
			local sway = if dragging then 0 else math.sin(t * 0.7) * 0.32
			local angle = yaw + sway -- the camera on the cape's +Z side: its outside (cape space) faces the viewer
			local eye = refs.centre + Vector3.new(math.sin(angle) * refs.dist, refs.dist * 0.08, math.cos(angle) * refs.dist)
			camera.CFrame = CFrame.lookAt(eye, refs.centre + Vector3.new(0, math.sin(t * 1.3) * 0.04, 0))
		end
	end)
end

function Viewer.close()
	if win then
		win.close()
	end
end

-- The state changed (bought, worn, coins): the information follows.
function Viewer.refresh()
	if Viewer.isOpen() then
		refresh()
	end
end

function Viewer.init(context)
	ctx = context
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not Viewer.isOpen() then
			return
		end
		if input.KeyCode == Enum.KeyCode.Left or input.KeyCode == Enum.KeyCode.DPadLeft then
			Viewer.step(-1)
		elseif input.KeyCode == Enum.KeyCode.Right or input.KeyCode == Enum.KeyCode.DPadRight then
			Viewer.step(1)
		end
	end)
end

return Viewer
