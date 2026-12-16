-- The HUD's menu (wiki/concepts/hud-and-spellbook.md). Since 2026-12-14 all ten of its buttons are one family of round
-- pictures, laid out here:
--   desktop   two rows of five under the player panel: Spellbook, Runes, Quests, Gear (Stats until 2026-12-16),
--             Rebirth (the wizard) over
--             Shop, Daily, Gifts, Codes, Invite (the shop and the rewards), each with its caption
--   phones    the left 40% of a landscape screen below its top third belongs to Roblox's thumbstick, so nothing of
--             the menu stands there: Spellbook, Shop, Daily and Menu sit in Roblox's top bar, right of Roblox's own
--             buttons and as large as they are (44 px), and Menu opens all ten as a grid of large buttons over the
--             game. Where the bar has no room (portrait) the short row goes under the player panel instead, which is
--             above the thumbstick there.
-- A red dot with a white exclamation mark marks a button with something waiting, and the button rocks gently from
-- side to side over a gold rim that breathes round it (a turn and a transparency, which both move smoothly; until
-- the evening of 2026-12-14 the button's size beat, which at 44 px moved a whole pixel at a time and looked jerky): Daily (today's reward or a quest to claim), Gifts
-- (a gift ready; otherwise the time to the next under it), Rebirth (the level reached), Gear (an enchantment that can be
-- paid for, after the tutorial; since 2026-12-16); on phones Menu carries the dot of the buttons it holds. During the tutorial's forge step the Spellbook glows and bobs.
-- Also here: pills for running potions with their time left, beside the player panel, and the server's announcements
-- (a rebirth, a top cape) as a banner and a chat line. The Power view is the HUD's own since 2026-12-14, in the player
-- panel where the name plaque was (HUDController.luau).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local TextChatService = game:GetService("TextChatService")
local SocialService = game:GetService("SocialService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))
local UI = require(script.Parent.UIKit)
local WindowKit = require(script.Parent.WindowKit)
local ShopArt = require(script.Parent.ShopArt)
local T = UI.Theme

local MetaHUD = {}

local player = Players.LocalPlayer
local ctx
local gui, grid, gridScale, row, boostRow, banner, bannerText
local drawer, drawerScale -- the phone's Menu: every button, large, over the game
local drawerToken = {} -- its mark in WindowKit.open, so the game does not cast under it
local forgeOpen = false
local entries = {} -- [name] = { each copy of that button: { holder, button, dot, timer, scale, glow, home } }
local BTN = 64 -- a button of the two rows, at the HUD's scale 1
local GAP = 8
local CAPTION = 18
local COLS = 5
local GRID_W = COLS * BTN + (COLS - 1) * GAP
local GRID_H = 2 * (BTN + CAPTION) + 6
local BAR = 44 -- a button in Roblox's top bar: Roblox's own are 44 px, at any screen size
local BAR_GAP = 8
local BIG = 84 -- a button in the phone's Menu
local CENTER = Vector2.new(0.5, 0.5)

local function tween(o, t, goal, style)
	TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

local function invite()
	local ok, can = pcall(SocialService.CanSendGameInviteAsync, SocialService, player)
	if ok and can then
		local options = Instance.new("ExperienceInviteOptions")
		options.PromptMessage = string.format("Invite friends to Spellsmith! You get %d coins for each friend who joins for the first time.",
			Config.Social.inviteReward)
		pcall(SocialService.PromptGameInvite, SocialService, player, options)
	else
		ctx.toast("Invites aren't available right now. Playing with friends gives +10% coins and XP each!", T.GoldLight)
	end
end

-- In the two rows' order. art: the picture in ShopArt; icon: the HUD's old icon, shown until that picture is uploaded.
local BUTTONS = {
	{ name = "Spellbook", art = "btnSpellbook", icon = "icon_spellbook", caption = "Spellbook", run = function() ctx.toggleSpellbook() end },
	{ name = "Runes", art = "btnRunes", icon = "icon_runes", caption = "Runes", run = function() ctx.toggleRunes() end },
	{ name = "Quests", art = "btnQuests", icon = "icon_quests", caption = "Quests", run = function() ctx.toggleGoals() end },
	-- Gear (Stats until 2026-12-16): the Wizard Gear window, its dot lit while an enchantment can be paid for
	{ name = "Gear", art = "btnStats", caption = "Gear", run = function() ctx.openGear("Gear") end },
	{ name = "Rebirth", art = "btnRebirth", caption = "Rebirth", run = function() ctx.openRebirth() end },
	{ name = "Shop", art = "btnShop", caption = "Shop", run = function() ctx.openShop() end },
	{ name = "Daily", art = "btnDaily", caption = "Daily", run = function() ctx.openDaily("Login") end },
	{ name = "Gift", art = "btnGift", caption = "Gifts", run = function() ctx.openDaily("Gifts") end },
	{ name = "Codes", art = "btnCodes", caption = "Codes", run = function() ctx.openCodes() end },
	{ name = "Invite", art = "btnInvite", caption = "Invite", run = invite },
}
local MENU = { name = "Menu", art = "btnMenu", icon = "icon_runes", caption = "Menu", run = function() MetaHUD.openMenu() end }
local BAR_ROW = { "Spellbook", "Shop", "Daily" } -- the phone's short row, before Menu
local IN_MENU = { "Gift", "Rebirth", "Gear" } -- buttons with a dot that the phone shows only inside Menu

local function def(name)
	for _, d in BUTTONS do
		if d.name == name then
			return d
		end
	end
	return nil
end

-- One copy of a button: its picture (pressing and hovering move a UIScale about its middle), a caption under it where
-- there is room, the red dot, and the line under the caption for a countdown.
local function makeButton(parent, d, size, captioned, order, onClick)
	local holder = UI.new("Frame", { Name = d.name, BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size + (if captioned then CAPTION else 0)),
		LayoutOrder = order }, parent)
	local home = UDim2.fromOffset(size / 2, size / 2)
	local glow
	if d.name == "Spellbook" then -- the tutorial's forge step lights it (MetaHUD.refresh)
		glow = UI.image("glow_round", { Name = "SpellbookGlow", AnchorPoint = CENTER, Position = home, Size = UDim2.fromOffset(size * 1.7, size * 1.7),
			ImageColor3 = T.Gold, ImageTransparency = 0.1, Visible = false }, holder)
	end
	-- a gold rim that shows round the button, lit while something waits there (the soft glow image was too faint to see
	-- over the bright lobby)
	local halo = UI.new("Frame", { Name = "Halo", AnchorPoint = CENTER, Position = home, Size = UDim2.fromOffset(size * 1.14, size * 1.14),
		BackgroundColor3 = Color3.fromRGB(255, 214, 96), BackgroundTransparency = 1, Visible = false }, holder)
	UI.corner(halo, UDim.new(0.5, 0))
	local b = UI.new("ImageButton", { Name = "Button", BackgroundTransparency = 1, AutoButtonColor = false, AnchorPoint = CENTER, Position = home,
		Size = UDim2.fromOffset(size, size), ZIndex = 2 }, holder)
	local image = ShopArt[d.art]
	if image and image ~= "" then
		b.Image = image
	else
		UI.setImage(b, d.icon)
	end
	local s = UI.new("UIScale", {}, b)
	b.MouseEnter:Connect(function() tween(s, 0.15, { Scale = 1.08 }, Enum.EasingStyle.Back) end)
	b.MouseLeave:Connect(function() tween(s, 0.15, { Scale = 1 }) end)
	b.Activated:Connect(function()
		s.Scale = 0.88
		tween(s, 0.2, { Scale = 1 }, Enum.EasingStyle.Back)
		onClick()
	end)
	if captioned then
		UI.label({ Name = "Caption", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, size - 5), Size = UDim2.fromOffset(size + 22, 20),
			Text = d.caption, FontFace = T.Heavy, TextSize = if size >= BIG then 17 else 14, TextColor3 = T.GoldLight, ZIndex = 3 }, holder, 1.8)
	end
	local dotSize = math.max(14, math.round(size * 0.3))
	local dot = UI.new("Frame", { Name = "Dot", AnchorPoint = CENTER, Position = UDim2.fromOffset(size - dotSize * 0.4, dotSize * 0.4),
		Size = UDim2.fromOffset(dotSize, dotSize), BackgroundColor3 = T.Danger, Visible = false, ZIndex = 4 }, holder)
	UI.corner(dot, UDim.new(0.5, 0))
	UI.stroke(dot, Color3.new(1, 1, 1), 2, 0)
	UI.label({ Name = "Mark", Size = UDim2.fromScale(1, 1), Text = "!", FontFace = T.Heavy, TextSize = math.round(dotSize * 0.82), TextColor3 = Color3.new(1, 1, 1), ZIndex = 5 }, dot, false)
	local timer = UI.label({ Name = "Timer", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, size + 11), Size = UDim2.fromOffset(size + 22, 16),
		Text = "", FontFace = T.Heavy, TextSize = 13, TextColor3 = T.Lilac, Visible = false, ZIndex = 3 }, holder, 1.5)
	local entry = { holder = holder, button = b, dot = dot, timer = timer, scale = s, glow = glow, halo = halo, home = home, captioned = captioned }
	entries[d.name] = entries[d.name] or {}
	table.insert(entries[d.name], entry)
	return entry
end

-- The red dot on every copy of a button, with its halo breathing behind the button while it shows.
local function pulse(name, on)
	for _, entry in entries[name] or {} do
		entry.dot.Visible = on
		if on and not entry.beat then
			entry.halo.Visible = true
			entry.halo.BackgroundTransparency = 0.95
			entry.beat = TweenService:Create(entry.halo, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { BackgroundTransparency = 0.1 })
			entry.beat:Play()
			entry.button.Rotation = -7
			entry.rock = TweenService:Create(entry.button, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Rotation = 7 })
			entry.rock:Play()
		elseif not on and entry.beat then
			entry.beat:Cancel()
			entry.rock:Cancel()
			entry.beat, entry.rock = nil, nil
			entry.halo.Visible = false
			entry.button.Rotation = 0
		end
	end
end

-- The tutorial's forge step: the Spellbook glows and bobs until a spell is forged.
local nudged = false
local function nudge(on)
	if on == nudged then
		return
	end
	nudged = on
	for _, entry in entries.Spellbook or {} do
		entry.glow.Visible = on
		if entry.bob then
			for _, t in entry.bob do
				t:Cancel()
			end
			entry.bob = nil
		end
		entry.button.Position = entry.home
		entry.glow.ImageTransparency = 0.1
		if on then
			local beat = TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)
			entry.bob = { TweenService:Create(entry.button, beat, { Position = entry.home - UDim2.fromOffset(0, 7) }),
				TweenService:Create(entry.glow, beat, { ImageTransparency = 0.6 }) }
			for _, t in entry.bob do
				t:Play()
			end
		end
	end
end

---------------------------------------------------------------- the phone's Menu

local DRAWER_W, DRAWER_H = 5 * BIG + 4 * 22 + 2 * 52, 2 * (BIG + CAPTION + 18) + 14 + 84 + 34

local function layoutDrawer()
	if drawerScale then
		local view = workspace.CurrentCamera.ViewportSize
		drawerScale.Scale = math.clamp(math.min((view.X - 16) / DRAWER_W, (view.Y - 16) / DRAWER_H), 0.4, 1.4)
	end
end

function MetaHUD.closeMenu()
	if drawer and drawer.Enabled then
		drawer.Enabled = false
		WindowKit.open[drawerToken] = nil
	end
end

local function buildDrawer()
	drawer = UI.new("ScreenGui", { Name = "SpellsmithMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 34,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false }, player:WaitForChild("PlayerGui"))
	local shade = UI.button({ Name = "Shade", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(10, 6, 20), BackgroundTransparency = 0.35 }, drawer)
	shade:SetAttribute("Silent", true)
	shade.Activated:Connect(MetaHUD.closeMenu)
	local stage = UI.new("Frame", { Name = "Stage", AnchorPoint = CENTER, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(DRAWER_W, DRAWER_H),
		BackgroundTransparency = 1 }, drawer)
	drawerScale = UI.new("UIScale", {}, stage)
	local panel = WindowKit.panel(stage, { Name = "Window", Size = UDim2.fromScale(1, 1) }, 0.55)
	panel.Active = true -- a tap between the buttons does not fall through to the shade
	UI.title({ Name = "Title", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 22), Size = UDim2.fromOffset(300, 44), Text = "Menu",
		TextSize = 38, ZIndex = 3 }, stage, 3)
	local close = UI.imageButton("frame_close", { Name = "Close", AnchorPoint = CENTER, Position = UDim2.new(1, -16, 0, 16), Size = UDim2.fromOffset(62, 62), ZIndex = 5 }, stage)
	close.Activated:Connect(MetaHUD.closeMenu)
	local cells = UI.new("Frame", { Name = "Buttons", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 84),
		Size = UDim2.fromOffset(5 * BIG + 4 * 22, 2 * (BIG + CAPTION + 18) + 14), ZIndex = 2 }, stage)
	UI.new("UIGridLayout", { CellSize = UDim2.fromOffset(BIG, BIG + CAPTION + 18), CellPadding = UDim2.fromOffset(22, 14), SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirectionMaxCells = COLS }, cells)
	for i, d in ipairs(BUTTONS) do
		makeButton(cells, d, BIG, true, i, function()
			MetaHUD.closeMenu()
			d.run()
		end)
	end
	layoutDrawer()
end

function MetaHUD.openMenu()
	if not drawer then
		buildDrawer()
		MetaHUD.refresh() -- the new copies take their dots and the Spellbook's glow
	end
	if drawer.Enabled then
		MetaHUD.closeMenu()
		return
	end
	layoutDrawer()
	drawer.Enabled = true
	WindowKit.open[drawerToken] = true
	local pop = UI.new("UIScale", { Scale = 0.86 }, drawer.Stage.Window)
	tween(pop, 0.24, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(0.28, function()
		pop:Destroy()
	end)
end

---------------------------------------------------------------- the HUD's pieces

function MetaHUD.build(context)
	ctx = context
	gui = UI.new("ScreenGui", { Name = "SpellsmithMetaHUD", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player:WaitForChild("PlayerGui"))
	-- two rows of five, under the player panel
	grid = UI.new("Frame", { Name = "Grid", BackgroundTransparency = 1, Size = UDim2.fromOffset(GRID_W, GRID_H) }, gui)
	gridScale = UI.new("UIScale", {}, grid)
	UI.new("UIGridLayout", { CellSize = UDim2.fromOffset(BTN, BTN + CAPTION), CellPadding = UDim2.fromOffset(GAP, 6), SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirectionMaxCells = COLS }, grid)
	for i, d in ipairs(BUTTONS) do
		makeButton(grid, d, BTN, true, i, d.run)
	end
	-- the phone's short row
	row = UI.new("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.fromOffset((#BAR_ROW + 1) * BAR + #BAR_ROW * BAR_GAP, BAR), Visible = false }, gui)
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, BAR_GAP), SortOrder = Enum.SortOrder.LayoutOrder }, row)
	for i, name in ipairs(BAR_ROW) do
		local d = def(name)
		makeButton(row, d, BAR, false, i, d.run)
	end
	makeButton(row, MENU, BAR, false, #BAR_ROW + 1, MENU.run)
	-- the shop's button shines now and then, to be seen
	task.spawn(function()
		while gui.Parent do
			task.wait(7)
			for _, entry in entries.Shop do
				if not entry.beat then -- its halo glows up and fades
					entry.halo.Visible = true
					entry.halo.BackgroundTransparency = 1
					tween(entry.halo, 0.45, { BackgroundTransparency = 0.2 }, Enum.EasingStyle.Sine)
					task.delay(0.5, function()
						if not entry.beat then
							tween(entry.halo, 0.8, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
						end
					end)
				end
			end
		end
	end)

	-- running potions, beside the player panel
	boostRow = UI.new("Frame", { Name = "Boosts", BackgroundTransparency = 1, Size = UDim2.fromOffset(300, 34) }, gui)
	UI.new("UIScale", { Name = "UIScale" }, boostRow)
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, boostRow)
	for i, kind in { "coins", "xp" } do
		local pill = UI.new("Frame", { Name = kind, LayoutOrder = i, BackgroundColor3 = if kind == "coins" then Color3.fromRGB(94, 62, 14) else Color3.fromRGB(40, 40, 110),
			BackgroundTransparency = 0.1, Size = UDim2.fromOffset(140, 34), Visible = false }, boostRow)
		UI.corner(pill, UDim.new(0.5, 0))
		UI.stroke(pill, if kind == "coins" then T.Gold else Color3.fromRGB(150, 170, 255), 1.5, 0.1)
		UI.new("ImageLabel", { BackgroundTransparency = 1, Image = if kind == "coins" then ShopArt.Coins30 else ShopArt.XP30, Position = UDim2.fromOffset(2, -3),
			Size = UDim2.fromOffset(38, 38) }, pill)
		UI.label({ Name = "Text", Position = UDim2.fromOffset(40, 0), Size = UDim2.fromOffset(96, 34), Text = "", FontFace = T.Heavy, TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Left }, pill, 1.5)
	end

	-- the announcement banner, top middle
	banner = UI.new("Frame", { Name = "Announce", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, -80), Size = UDim2.fromOffset(640, 50),
		BackgroundColor3 = Color3.fromRGB(40, 22, 70), BackgroundTransparency = 0.08 }, gui)
	UI.corner(banner, UDim.new(0.5, 0))
	UI.stroke(banner, T.Gold, 2.5, 0)
	UI.gradient(banner, Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 170, 220))
	bannerText = UI.label({ Size = UDim2.fromScale(1, 1), Text = "", FontFace = T.Heavy, TextSize = 22, TextColor3 = T.GoldLight }, banner, 2)
	MetaHUD.layout()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(MetaHUD.layout)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(MetaHUD.layout) -- Roblox's own buttons come and go
end

-- Places the buttons: the two rows under the player panel at the HUD's scale, or on phones the short row in Roblox's
-- top bar (under the player panel where the bar has no room for it). Then tells the HUD where its popover and
-- notification go: under whatever stands below the panel.
function MetaHUD.layout()
	if not grid then
		return
	end
	local box = ctx.menuBox() -- { x, y, right, bottom, scale, phone, compassLeft }, in pixels
	if not box then
		return
	end
	local inset = GuiService:GetGuiInset().Y
	local s = box.scale
	local below = box.bottom + 6 * s -- where the HUD's popover and notification start
	grid.Visible = not box.phone and not forgeOpen
	row.Visible = box.phone and not forgeOpen
	if box.phone then
		-- Roblox says what its own buttons leave free of the bar (TopbarInset); the minimap has the bar's right end
		local free = GuiService.TopbarInset
		local left = (if free.Width > 0 then free.Min.X else 190) + 10
		local width = row.Size.X.Offset
		-- in the middle of the screen where that is clear of Roblox's buttons and the minimap, else as near to it as fits
		left = math.max(left, math.min((workspace.CurrentCamera.ViewportSize.X - width) / 2, box.compassLeft - 8 - width))
		if inset >= BAR + 8 and left + width <= box.compassLeft - 8 then
			row.Position = UDim2.fromOffset(math.round(left), inset - 2 - BAR) -- level with Roblox's buttons, which end 2 px above the bar's bottom
		else
			row.Position = UDim2.fromOffset(math.round(box.x + 6), math.round(below))
			below += BAR + 8
		end
		layoutDrawer()
	else
		gridScale.Scale = s
		grid.Position = UDim2.fromOffset(math.round(box.x + 10 * s), math.round(below))
		below += (GRID_H + 8) * s
		MetaHUD.closeMenu() -- the Menu is the phone's
	end
	ctx.setMenuTop(box.x + 10 * s, below)
	boostRow.UIScale.Scale = s
	boostRow.Position = UDim2.fromOffset(box.right + 8 * s, inset + 12 * s)
end

function MetaHUD.refresh()
	if not gui then
		return
	end
	local st = ctx.state
	pulse("Daily", st.daily ~= nil and not st.daily.claimed or ctx.questReady())
	pulse("Rebirth", st.rebirthLevel ~= nil and (st.level or 1) >= st.rebirthLevel)
	pulse("Gear", ctx.gearReady())
	nudge(st.tutorial == "forge")
	MetaHUD.tick()
end

-- Every second: the potions' time left, the next gift's countdown, and the Menu's dot.
function MetaHUD.tick()
	if not gui then
		return
	end
	MetaHUD.layout() -- cheap, and it follows any late change of the HUD's layout
	local st = ctx.state
	for _, kind in { "coins", "xp" } do
		local pill = boostRow:FindFirstChild(kind)
		local left = st.boostLeft and st.boostLeft(kind) or 0
		pill.Visible = left > 0
		if left > 0 then
			pill.Text.Text = string.format("2x %s %s", if kind == "coins" then "Coins" else "XP", WindowKit.clock(left))
		end
	end
	local ready, nextIn = ctx.giftReady()
	pulse("Gift", ready)
	for _, gift in entries.Gift do
		gift.timer.Visible = gift.captioned and not ready and nextIn ~= nil
		gift.timer.Text = if nextIn then WindowKit.clock(nextIn) else ""
	end
	local waiting = false
	for _, name in IN_MENU do
		waiting = waiting or entries[name][1].dot.Visible
	end
	pulse("Menu", waiting)
end

-- A copy of a button that is on the screen now, for the tutorial's pointer ("Spellbook").
function MetaHUD.target(name)
	if not gui or not gui.Enabled or forgeOpen then
		return nil
	end
	for _, entry in entries[name] or {} do
		local parent = entry.holder.Parent
		if parent.Visible and (parent == grid or parent == row) then
			return entry.button
		end
	end
	return nil
end

-- A line every player in the server sees: a banner that drops in and out, and a line in the chat.
function MetaHUD.announce(text)
	if not gui then
		return
	end
	bannerText.Text = text
	banner.Position = UDim2.new(0.5, 0, 0, -80)
	tween(banner, 0.45, { Position = UDim2.new(0.5, 0, 0, GuiService:GetGuiInset().Y + 70) }, Enum.EasingStyle.Back)
	task.delay(4.5, function()
		if bannerText.Text == text then
			tween(banner, 0.4, { Position = UDim2.new(0.5, 0, 0, -80) })
		end
	end)
	pcall(function()
		local channel = TextChatService:FindFirstChild("TextChannels") and TextChatService.TextChannels:FindFirstChild("RBXGeneral")
		if channel then
			channel:DisplaySystemMessage(string.format('<font color="#FFD36A">✦ %s</font>', text))
		end
	end)
end

function MetaHUD.setVisible(on)
	if gui then
		gui.Enabled = on
		if not on then
			MetaHUD.closeMenu()
		end
	end
end

-- While the Spell Forge is open the menu's buttons step out with the rest of the HUD.
function MetaHUD.setForge(open)
	forgeOpen = open
	if gui then
		boostRow.Visible = not open
		MetaHUD.closeMenu()
		MetaHUD.layout()
	end
end

return MetaHUD
