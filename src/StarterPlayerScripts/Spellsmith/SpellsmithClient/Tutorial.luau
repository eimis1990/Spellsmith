-- The adaptive tutorial (wiki/concepts/onboarding.md, since 2026-12-12; it replaces Mission 1's first-run guide and the
-- first forge's walkthrough of 2026-12-11, which stopped the game and explained each step on a card).
--
-- It never stops the game and hardly speaks. It shows one thing at a time, and only when the player seems to need it:
--
--   * Pointers: a pulsing gold ring round a button or a row, a bouncing arrow over it and, where a key does it, a key
--     cap ("B", "Q", "1"). One shows only when the player has not done the expected thing within
--     Config.HintDelay seconds, and goes the moment they do it. A player who knows what to do never sees one.
--   * Places: the hovering arrow over where to go (GuideArrows), whose line of arrows comes only after
--     Config.LineDelay seconds without getting closer.
--   * Contextual introductions: a feature is shown when it first matters, once (the server saves which: the
--     "hint" action of the Mission remote, ProgressionService.hintSeen): the teleport when an enemy first hurts the
--     player, the shield when their health first runs low, the swap button when they first carry two wands or staffs,
--     a staff's fourth slot when they first hold one, Wands & Staffs when the purse first pays for an upgrade, the
--     Spells Market when a new rune first comes within reach, the next area when Mission 1 is first cleared, and
--     (since 2026-12-16) the Gear button the first time an enchantment can be paid for, after the tutorial and out of a
--     fight (on phones the Menu, which holds it).
--
-- The lobby tutorial's steps (wand, rune, forge, train, portal) are the server's (ProgressionService); this only
-- points. On Mission 1 runs until it is first cleared (the saved guideM1), the hovering arrow leads to the next Golden
-- Key's chest, then the Boss Gate.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Config = require(Shared.Config)
local Defs = require(Shared.SpellDefinitions)
local UI = require(script.Parent.UIKit)
local Guide = require(script.Parent.GuideArrows) -- the lobby's places (Guide.PLACES)

local Tutorial = {}

local player = Players.LocalPlayer
local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
local GOLD = Color3.fromRGB(255, 214, 110)
local CHIP_TEXT = Color3.fromRGB(255, 236, 190)
local CHIP_ART = "rbxassetid://99425166800103" -- the plum key cap with a gold rim (tools/ui_art/gen_ui.py guide), nine-sliced
local SHOW_AT_MOST = 9 -- seconds a contextual introduction stays when the player does not take it up
local LOW_HEALTH = 0.6 -- the share of health under which the shield is introduced
local NEAR_CHEST = 40 -- studs: closer than this to a guarded chest, its arrow says to beat the guards

-- ctx: state, target(name) -> GuiObject (the HUD's buttons), bookOpen(), bookTargets(name), marketOpen(),
-- marketBuy() -> GuiObject, spellMarketOpen(), spellMarketBuy() -> GuiObject, busy(), canCast(), arrows(step|nil),
-- seen(id), notify(entry), bossGate(missionId) -> Vector3, menuRow() (the HUD's Spellbook, Runes and Quests stand in a row),
-- gearReady() (an enchantment can be paid for)
local ctx
local ringGui, ring, arrow, chip
-- The focus (since 2026-12-15, the owner: "a dark overlay during the tutorial so all screen apart the button and the
-- arrow with shortcut would be kinda covered"): while a tutorial step's pointer shows, the rest of the screen dims, four
-- dark panes round a clear box about the ring; the ring, the arrow and the key cap stand over it (their layer is above).
-- Not in a fight (a tower stage not yet cleared, a mission run, the Battle Arena): there the player must see the world.
local focusGui, panes
local focusRect = nil -- { top left, bottom right } in screen pixels while the focus is wanted
local focusLevel = 1 -- the panes' transparency now: eased towards FOCUS_DIM, or back to 1
local FOCUS_DIM = 0.3 -- the panes' transparency: the rest of the screen at 70% dark
local FOCUS_PAD = 10 -- pixels of clear space round the ring
local pointing = nil -- { id, def, since, shownAt }
local last = {} -- [kind] = os.clock() of the player's last "cast", "teleport", "shield", "swap", "pick", "hurt", ...
local picked = {} -- the forge's rows clicked since the book opened: [row key] = true
local triggered = {} -- contextual introductions whose moment came this session: [id] = os.clock()
local place = nil -- the place shown with GuideArrows.show, by its key

---------------------------------------------------------------- the pointer

local function build()
	ringGui = UI.new("ScreenGui", { Name = "SpellsmithHint", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 41, Enabled = false }, player.PlayerGui) -- above the Spellbook (35, 36)
	ring = UI.new("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(100, 100) }, ringGui)
	UI.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, ring)
	UI.new("UIStroke", { Color = GOLD, Thickness = 5 }, ring)
	local halo = UI.image("glow_soft", { Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 36, 1, 36), ImageColor3 = GOLD, ImageTransparency = 0.55, ZIndex = 0 }, ring, 18)
	halo.Name = "Halo"
	arrow = UI.image("icon_arrow", { Name = "Arrow", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(56, 56) }, ringGui)
	chip = UI.new("ImageLabel", { Name = "Key", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(0, 40), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1, Image = CHIP_ART, ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(70, 70, 314, 191), SliceScale = 0.18 }, ringGui)
	UI.new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }, chip)
	UI.new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center }, chip)
	UI.new("UISizeConstraint", { MinSize = Vector2.new(52, 40) }, chip)
	UI.label({ Name = "Text", Size = UDim2.new(0, 0, 1, -2), AutomaticSize = Enum.AutomaticSize.X, Text = "", FontFace = UI.Theme.Heavy,
		TextSize = 20, TextColor3 = CHIP_TEXT }, chip, false)
	-- the focus's panes, under the pointer's layer and over everything else (the Spellbook 35 and 36, the shops); they
	-- take no input, so the world and the button in the clear box still answer
	focusGui = UI.new("ScreenGui", { Name = "SpellsmithFocus", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 39 }, player.PlayerGui)
	panes = {}
	for _, name in { "Top", "Bottom", "Left", "Right" } do
		panes[name] = UI.new("Frame", { Name = name, BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
			Active = false, Visible = false }, focusGui)
	end
end

-- Whether the player is fighting: then no focus darkens the screen.
local function fighting()
	local stage = player:GetAttribute("TowerStage")
	return (stage ~= nil and player:GetAttribute("TowerCleared") ~= true) or player:GetAttribute("Mission") ~= nil
		or player:GetAttribute("Arena") == true
end

-- Every frame: the panes ease towards the focus wanted (FOCUS_DIM round focusRect) or away (clear), and frame the box.
local function updateFocus(dt)
	local want = if focusRect and ringGui.Enabled then FOCUS_DIM else 1
	focusLevel += (want - focusLevel) * math.min(1, dt * 9)
	local shown = focusLevel < 0.985
	for _, pane in panes do
		pane.Visible = shown
		pane.BackgroundTransparency = focusLevel
	end
	if not shown or not focusRect then
		return
	end
	local view = workspace.CurrentCamera.ViewportSize
	local a, b = focusRect[1], focusRect[2]
	local x0, y0 = math.clamp(a.X, 0, view.X), math.clamp(a.Y, 0, view.Y)
	local x1, y1 = math.clamp(b.X, x0, view.X), math.clamp(b.Y, y0, view.Y)
	panes.Top.Position, panes.Top.Size = UDim2.fromOffset(0, 0), UDim2.fromOffset(view.X, y0)
	panes.Bottom.Position, panes.Bottom.Size = UDim2.fromOffset(0, y1), UDim2.fromOffset(view.X, view.Y - y1)
	panes.Left.Position, panes.Left.Size = UDim2.fromOffset(0, y0), UDim2.fromOffset(x0, y1 - y0)
	panes.Right.Position, panes.Right.Size = UDim2.fromOffset(x1, y0), UDim2.fromOffset(view.X - x1, y1 - y0)
end

-- The box on screen round a GUI object or a list of them, or nil when none is showing.
local function box(target)
	if typeof(target) == "Instance" then
		if target.Parent and target.AbsoluteSize.X > 0 then
			local visible = target:IsA("GuiObject") and target.Visible
			local layer = target:FindFirstAncestorWhichIsA("ScreenGui")
			if visible and (not layer or layer.Enabled) then
				return target.AbsolutePosition, target.AbsoluteSize
			end
		end
		return nil
	elseif type(target) == "table" then
		local lo, hi = nil, nil
		for _, g in ipairs(target) do
			local p, s = box(g)
			if p then
				lo = if lo then Vector2.new(math.min(lo.X, p.X), math.min(lo.Y, p.Y)) else p
				hi = if hi then Vector2.new(math.max(hi.X, p.X + s.X), math.max(hi.Y, p.Y + s.Y)) else p + s
			end
		end
		return lo, lo and hi - lo
	end
	return nil
end

-- Every frame while a pointer shows: the ring follows its target and breathes, the arrow bobs over it, the key cap
-- sits above the arrow on the lower half of the screen and under the target on the upper half; a target at the left
-- edge is pointed at from its right instead, or from below where the HUD's menu buttons stand in rows (always, since
-- 2026-12-14), and so is a target at the very top of the screen (the phone's Spellbook in Roblox's top bar).
local function drawPointer(p)
	local pos, size = box(p.def.target())
	if not pos then
		ringGui.Enabled = false
		focusRect = nil
		return
	end
	ringGui.Enabled = true
	local inset = GuiService:GetGuiInset().Y
	local t = os.clock()
	local beat = 0.5 + 0.5 * math.sin(t * 6)
	local grow = 1 + 0.08 * beat
	local round = p.def.round ~= false
	ring.UICorner.CornerRadius = if round then UDim.new(0.5, 0) else UDim.new(0, 14)
	local w = (math.max(size.X, size.Y) + 18) * grow
	ring.Size = if round then UDim2.fromOffset(w, w) else UDim2.fromOffset((size.X + 18) * grow, (size.Y + 18) * grow)
	local centre = pos + size / 2 + Vector2.new(0, inset)
	ring.Position = UDim2.fromOffset(centre.X, centre.Y)
	ring.UIStroke.Transparency = 0.2 * beat
	local view = workspace.CurrentCamera.ViewportSize
	local bob = 12 * math.abs(math.sin(t * 4))
	chip.Visible = p.def.key ~= nil
	chip.Text.Text = p.def.key or ""
	if centre.Y - ring.Size.Y.Offset / 2 < 90 or (centre.X < view.X * 0.2 and ctx.menuRow and ctx.menuRow()) then
		-- the Spellbook in the menu's rows, or in the top bar where nothing fits above it: the arrow points up at it from
		-- below, the key cap under the arrow
		local bottom = centre.Y + ring.Size.Y.Offset / 2
		arrow.Rotation, arrow.AnchorPoint = 180, Vector2.new(0.5, 0) -- the image points down; turned, it points up
		arrow.Position = UDim2.fromOffset(centre.X, bottom + 4 + bob)
		chip.AnchorPoint = Vector2.new(0.5, 0)
		chip.Position = UDim2.fromOffset(centre.X, bottom + 76)
	elseif centre.X < view.X * 0.2 then
		-- a button at the left edge (the Spellbook): the arrow points at it from its right, the key cap beyond the arrow,
		-- so neither covers the player panel above or the buttons below
		local right = centre.X + ring.Size.X.Offset / 2
		arrow.Rotation, arrow.AnchorPoint = 90, Vector2.new(0, 0.5) -- the image points down; turned, it points left
		arrow.Position = UDim2.fromOffset(right + 4 + bob, centre.Y)
		chip.AnchorPoint = Vector2.new(0, 0.5)
		chip.Position = UDim2.fromOffset(right + 70, centre.Y)
	else
		local top = centre.Y - ring.Size.Y.Offset / 2
		arrow.Rotation, arrow.AnchorPoint = 0, Vector2.new(0.5, 1)
		arrow.Position = UDim2.fromOffset(centre.X, top - 4 - bob)
		if centre.X > view.X * 0.8 then -- at the right edge (the ability buttons): the key cap left of the arrow, clear of
			-- the mission's key slots above
			chip.AnchorPoint = Vector2.new(1, 0.5)
			chip.Position = UDim2.fromOffset(centre.X - 36, top - 32)
		else
			chip.AnchorPoint = Vector2.new(0.5, 0.5)
			chip.Position = if centre.Y < view.Y * 0.5 then UDim2.fromOffset(centre.X, centre.Y + ring.Size.Y.Offset / 2 + 28)
				else UDim2.fromOffset(centre.X, top - 86)
		end
	end
	-- a tutorial step's pointer dims the rest of the screen, out of a fight
	if p.def.dim and not fighting() then
		local half = Vector2.new(ring.Size.X.Offset, ring.Size.Y.Offset) / 2 + Vector2.new(FOCUS_PAD, FOCUS_PAD)
		focusRect = { centre - half, centre + half }
	else
		focusRect = nil
	end
end

---------------------------------------------------------------- what to point at

local function inLobby()
	return player:GetAttribute("Mission") == nil and not player:GetAttribute("Arena")
end

local function seenBefore(id)
	return ctx.state.hints and ctx.state.hints[id] == true
end

local function markSeen(id)
	if not seenBefore(id) then
		ctx.state.hints = ctx.state.hints or {}
		ctx.state.hints[id] = true
		ctx.seen(id)
	end
end

-- the cast pointer's key cap: the lit slot's key, which casts it (quick cast, since 2026-12-16; "CLICK" before), or
-- "TAP" on touch, where a tap on the slot does
local function castKey()
	return if touch then "TAP" else tostring(ctx.state.slot or 1)
end

-- The pointer that applies now, or nil. Each has an id (a new id starts its clock again), a target, a delay, and
-- optionally `after` (the kind of action that restarts its clock: the player is busy with it) and `once` (a contextual
-- introduction: it goes after SHOW_AT_MOST seconds, and once it has been on screen, or the player did the thing on their
-- own, it is saved as had and never comes again).
local function choosePointer()
	local state = ctx.state
	if ctx.busy() then
		return nil
	end
	local now = os.clock()
	local covered = ctx.bookOpen() or ctx.marketOpen() or ctx.spellMarketOpen() -- a window over the HUD and the world
	-- contextual introductions whose moment has come: they show at once
	if not covered and triggered.teleport and not seenBefore("teleport") then -- seen: only once it has gone (stopPointer)
		return { id = "teleport", target = function() return ctx.target("teleport") end, key = if touch then nil else "Q", delay = 0, once = true,
			done = function() return (last.teleport or 0) > triggered.teleport end }
	end
	if not covered and triggered.shield and not seenBefore("shield") then
		return { id = "shield", target = function() return ctx.target("shield") end, key = if touch then nil else "G", delay = 0, once = true,
			done = function() return (last.shield or 0) > triggered.shield end }
	end
	if not covered and #state.carried >= 2 and not seenBefore("swap") then
		triggered.swap = triggered.swap or now
		return { id = "swap", target = function() return ctx.target("swap") end, key = if touch then nil else "R", delay = 1.5, once = true,
			done = function() return (last.swap or 0) > triggered.swap end }
	end
	if not covered and state.tutorial == "done" and not seenBefore("enchant") and inLobby() and not fighting() and ctx.gearReady and ctx.gearReady() then
		triggered.enchant = triggered.enchant or now
		return { id = "enchant", target = function() return ctx.target("gear") end, key = "ENCHANT", delay = 1, once = true,
			done = function() return (last.gear or 0) > triggered.enchant end }
	end
	if not covered and state.item and state.item.slots == 4 and not state.spells[4] and not seenBefore("staff") and inLobby() then
		return { id = "staff", target = function() return ctx.target("slot4") end, key = "NEW SLOT", delay = 1.5, once = true, round = false,
			done = function() return state.spells[4] ~= false and state.spells[4] ~= nil end }
	end

	-- the tutorial's steps (since 2026-12-15): casting in Stage 1, then the forge in the Spellbook
	local step = state.tutorial
	if step == "stage1" and player:GetAttribute("TowerStage") == 1 and state.item and ctx.canCast() and not covered then
		return { id = "stage1:cast", target = function() return ctx.target("cast") end, key = castKey(), delay = Config.HintDelay,
			round = false, after = "cast" }
	elseif step == "forge" then
		if not ctx.bookOpen() then
			return { id = "forge:open", target = function() return ctx.target("spellbook") end, key = if touch then nil else "B",
				delay = Config.HintDelay, round = false, dim = true }
		end
		-- in the book: Element, Behavior, Modifier, then Forge & Equip, each only after a pause
		for _, row in ipairs({ "Element", "Behavior", "Modifier" }) do
			if not picked[row .. "Id"] then
				return { id = "forge:" .. row, target = function() return ctx.bookTargets(row) end, key = string.upper(row),
					delay = Config.HintDelay, round = false, after = "pick", dim = true }
			end
		end
		return { id = "forge:create", target = function() return ctx.bookTargets("forge") end, key = "FORGE", delay = Config.HintDelay,
			round = false, after = "pick", dim = true }
	end

	-- the first casts of a mission run, until the player has cast once there
	if player:GetAttribute("Mission") and triggered.run and not covered and state.guideM1 ~= "done" and state.item and (last.cast or 0) < triggered.run then
		return { id = "mission:cast", target = function() return ctx.target("cast") end, key = castKey(), delay = Config.HintDelay,
			round = false, after = "cast" }
	end
	return nil
end

-- Takes the pointer away. A contextual introduction that was on screen counts as had (saved), however it ended.
local function stopPointer()
	if pointing and pointing.def.once and pointing.shownAt then
		markSeen(pointing.id)
	end
	pointing = nil
	ringGui.Enabled = false
	focusRect = nil
end

local function updatePointer()
	local want = choosePointer()
	if not want then
		if pointing then
			stopPointer()
		end
		return
	end
	local now = os.clock()
	if not pointing or pointing.id ~= want.id then
		stopPointer()
		pointing = { id = want.id, def = want, since = now }
	else
		pointing.def = want -- the same pointer, its target looked up again
	end
	local p = pointing
	if want.done and want.done() then
		if want.once then
			markSeen(want.id)
		end
		stopPointer()
		return
	end
	-- the player busy with the thing the pointer is about: hide it and start its clock again
	local busySince = want.after and last[want.after] or 0
	local start = math.max(p.since, busySince)
	if p.shownAt and busySince > p.shownAt then
		p.shownAt = nil
		ringGui.Enabled = false
	end
	if not p.shownAt and now - start >= want.delay then
		p.shownAt = now
		if want.once then
			ctx.sound("pop") -- shown once is enough: when it goes, it is saved as had (stopPointer)
		end
	end
	if p.shownAt then
		if want.once and now - p.shownAt > SHOW_AT_MOST then
			triggered[want.id] = nil
			stopPointer()
			return
		end
		drawPointer(p)
	end
end

---------------------------------------------------------------- where to go

local function chests(missionId)
	local mission = Config.Missions[missionId]
	local folder = mission and workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild(mission.folder)
	local boxes = folder and folder:FindFirstChild("KeyBoxes")
	local list = {}
	for _, chest in ipairs(boxes and boxes:GetChildren() or {}) do
		if chest:GetAttribute("KeyIndex") then
			table.insert(list, chest)
		end
	end
	table.sort(list, function(a, b)
		return a:GetAttribute("KeyIndex") < b:GetAttribute("KeyIndex")
	end)
	return list
end

-- A place to show over the world: on Mission 1 until it is cleared, the next chest and then the Boss Gate; in the lobby
-- after the tutorial, a shop or the portal worth a visit (contextual, once).
local function choosePlace()
	local state = ctx.state
	local mission = player:GetAttribute("Mission")
	if mission == 1 and state.guideM1 ~= "done" then
		for _, chest in ipairs(chests(1)) do
			if not chest:GetAttribute("Opened") then
				local at = chest:GetPivot().Position
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				local fight = chest:GetAttribute("Guarded") == true and root ~= nil and (root.Position - at).Magnitude < NEAR_CHEST
				return { key = "chest:" .. chest:GetAttribute("KeyIndex") .. tostring(fight), route = { { at.X, at.Z } }, rayFrom = at.Y + 6,
					marker = at + Vector3.new(0, 7, 0), text = if fight then "Defeat the guards" else "Golden Key" }
			end
		end
		local gate = workspace:GetAttribute("BossGateState") or "locked"
		if gate == "locked" then
			local at = ctx.bossGate(1)
			if at then
				return { key = "gate", route = { { at.X, at.Z } }, rayFrom = at.Y + 6, marker = at + Vector3.new(0, 9, 0), text = "Boss Gate" }
			end
		end
		return nil
	end
	if state.tutorial ~= "done" or not inLobby() then
		return nil
	end
	-- an upgrade the purse pays for, the first time: the hovering arrow over Wands & Staffs (only one better than the
	-- best owned: a weaker wand is no upgrade)
	local best = 0
	for i, item in ipairs(Config.Equipment) do
		if state.owned[item.id] then
			best = i
		end
	end
	for i, item in ipairs(Config.Equipment) do
		if i > best and state.coins >= item.price then
			local id = "afford:" .. item.id
			if not seenBefore(id) then
				return { key = id, hint = id, noLine = true, route = Guide.PLACES.wands.route, marker = Guide.PLACES.wands.marker, text = "New: " .. item.name,
					news = { header = "UPGRADE READY", name = item.name, blurb = "You can afford it at Wands & Staffs", icon = "icon_wand" } }
			end
			break
		end
	end
	-- a rune or ready spell newly within reach, once
	if not seenBefore("runes") then
		for _, kind in ipairs({ "Element", "Behavior", "Modifier", "Spell" }) do
			for _, def in Defs.byKind(kind) do
				local owned = if kind == "Spell" then table.find(state.readySpells or {}, def.id) ~= nil else state.unlocked[def.id]
				if not owned and def.level <= state.level and def.price <= state.coins then
					return { key = "runes", hint = "runes", noLine = true, route = Guide.PLACES.spells.route, marker = Guide.PLACES.spells.marker,
						text = "New: " .. def.name, news = { header = "NEW MAGIC IN REACH", name = def.name, blurb = "Learn it at the Spells Market",
						icon = "icon_runes" } }
				end
			end
		end
	end
	-- the next area, once Mission 1 is cleared
	local second = Config.Missions[2]
	if second and (state.missions["1"] or 0) > 0 and (state.missions[tostring(second.id)] or 0) == 0 and not seenBefore("area:" .. second.id) then
		local id = "area:" .. second.id
		return { key = id, hint = id, noLine = true, route = Guide.PLACES.portal.route, marker = Guide.PLACES.portal.marker, text = "New: " .. second.name,
			news = { header = "NEW AREA", name = second.name, blurb = "Through the portal, in Mission Select", icon = "icon_quests" } }
	end
	return nil
end

local function updatePlace()
	local want = choosePlace()
	-- a shop's introduction is taken up when the shop opens; the area's, when the player sets off on a mission
	if place and place.hint then
		local taken = (place.hint == "runes" and ctx.spellMarketOpen()) or (string.sub(place.hint, 1, 7) == "afford:" and ctx.marketOpen())
			or (string.sub(place.hint, 1, 5) == "area:" and not inLobby())
		if taken then
			markSeen(place.hint)
			want = nil
		end
	end
	if (want and want.key) == (place and place.key) then
		return
	end
	place = want
	ctx.arrows(want)
	if want and want.news then
		ctx.notify(want.news)
		ctx.sound("pop")
	end
end

---------------------------------------------------------------- hooks

function Tutorial.init(context)
	ctx = context
	build()
	local slow = 0
	RunService.RenderStepped:Connect(function(dt)
		updatePointer()
		updateFocus(dt)
		slow += dt
		if slow >= 0.5 then
			slow = 0
			updatePlace()
		end
	end)
	local function runStarted() -- a mission run's start, for its first cast
		triggered.run = if player:GetAttribute("Mission") then os.clock() else nil
	end
	player:GetAttributeChangedSignal("Mission"):Connect(runStarted)
	runStarted()
	local function watchHealth(char)
		local hum = char:WaitForChild("Humanoid", 10)
		if not hum then
			return
		end
		local before = hum.Health
		hum.HealthChanged:Connect(function(health)
			local hurt = health < before - 0.5
			before = health
			if not hurt or inLobby() or ctx.state.tutorial ~= "done" then
				return
			end
			if not seenBefore("teleport") and not triggered.teleport and (last.teleport or 0) == 0 then
				triggered.teleport = os.clock() -- the first hit: show the way out
			elseif not seenBefore("shield") and not triggered.shield and health < hum.MaxHealth * LOW_HEALTH and (last.shield or 0) == 0 then
				triggered.shield = os.clock() -- low: show the shield
			end
		end)
	end
	player.CharacterAdded:Connect(watchHealth)
	if player.Character then
		task.spawn(watchHealth, player.Character)
	end
end

-- What the player did ("cast", "teleport", "shield", "swap"), or what the Spellbook reported ("bookOpen",
-- "bookClosed", "pick" with the row's key, "slot", "forged"), for the pointers' clocks.
function Tutorial.on(kind, data)
	last[kind] = os.clock()
	if kind == "bookOpen" or kind == "bookClosed" then
		table.clear(picked)
	elseif kind == "pick" and type(data) == "string" then
		picked[data] = true
	end
end

-- Whether a pointer is on screen, and its id (for the checks in studio/check_casts.luau).
function Tutorial.pointing()
	return pointing ~= nil and pointing.shownAt ~= nil and ringGui.Enabled, pointing and pointing.id
end

return Tutorial
