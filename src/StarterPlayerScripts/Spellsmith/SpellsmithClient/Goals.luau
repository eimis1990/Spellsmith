-- The goals panel (wiki/concepts/hud-and-spellbook.md, since 2026-12-12): what the player is working towards, always
-- on screen under the minimap in the lobby, on the HUD's parchment. Three rows, each with a picture, a title and a bar:
--
--   NOW   the next thing to do, and how far along it is: the tutorial's step ("Hit the training dummy  2 / 5"), then an
--         upgrade the purse can pay for, the next mission to clear, or the next defeats milestone.
--   NEXT  the next upgrade to save for (the next wand or staff, its price against the purse), or once every one is
--         owned, the next level and what it brings.
--   GOAL  the long run, turning every few seconds through what is still out of reach: the legendary staff, the
--         strongest ready spell not owned yet, the next area, the whole rune collection.
--
-- On its own generated parchment (since 2026-12-12 the same evening; the HUD sheet's parchment sprite before), 330 wide.
-- In a mission the mission's own panel has this place (MissionController), and in the Battle Arena its slots: the panel
-- steps out there. The HUD builds it, places it and redraws it (HUDController); the Quests button folds it to its first
-- row and back. Where the full panel would reach the ability buttons (phones), the HUD switches it to a compact style of
-- one line a row. Nothing here decides anything: it only reads the player's state.
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local player = game:GetService("Players").LocalPlayer
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Config = require(Shared.Config)
local Defs = require(Shared.SpellDefinitions)
local HUDArt = require(Shared.HUDArt)
local UI = require(script.Parent.UIKit)
local RuneArt = require(script.Parent.RuneArt)
local T = UI.Theme

local Goals = {}

local INK = Color3.fromRGB(66, 39, 20)
local PLUM = Color3.fromRGB(120, 58, 112)
local DONE = Color3.fromRGB(58, 118, 56)
local LEFT = Enum.TextXAlignment.Left
local RIGHT = Enum.TextXAlignment.Right
-- The panel's own art since 2026-12-12 (tools/ui_art/gen_ui.py goals, Nano Banana 3 at 2K, 1024 x 654): cream
-- parchment in a slim brass frame with a filigree bracket in each corner, nine-sliced so it fits one row or three. The
-- brackets reach 155 px into the picture: the slice keeps 160 of each corner, drawn at SLICE (45 px at scale 1).
local PANEL_ART = HUDArt.goalsPanel
local SLICE_CENTER = HUDArt.goalsSlice
local SLICE = 0.2 -- tighter since the evening of 2026-12-14 (the owner: "could be more compact"): 0.28, 400 wide, rows of 64 and margins of 30 before
-- the panel's width, a row's height, the margins above and below the rows: tighter again late on 2026-12-14 (the owner:
-- "should be smaller and more compact"; 360 wide, rows of 54, margins of 14 that evening)
local W, ROW, TOP, BOTTOM = 330, 46, 11, 11
local TILE_X, TILE = 44, 36 -- the icon's tile: its middle and its size
local TEXT_X, TEXT_R = 72, 296 -- the text column: right of the icon, and clear of the right-hand brackets
-- The compact style (since 2026-12-12, for phones: the HUD picks it when the full panel would reach the ability
-- buttons): one line a row, the heading's first word as a tag ("NOW"), the title and the numbers, a slim bar under
-- them; the same art with its corners drawn at a third of the size (16 px at scale 1).
local CW, CROW, CTOP, CBOTTOM, CSLICE = 340, 26, 9, 9, 0.1
local C_TEXT_X, C_TITLE_X, C_TEXT_R = 44, 84, 322 -- the tag, the title, the right end of the numbers and the bar
local BAR_GOLD = Color3.fromRGB(226, 164, 46)
local TURN = 7 -- seconds each long-term goal shows before the next
local STEPS = { "stage1", "rune", "forge" } -- the tutorial's steps, for "Step n of 3" (since 2026-12-15; five before: wand, rune, forge, train, portal)

local panel, rows = nil, {}
local state
local folded = false -- the Quests button folds it to its first row (phones started folded until the compact style came)
local compact = false
local longGoals, longIndex, longAt = {}, 1, 0
local nowKey = nil -- what the first row showed last, to celebrate when it changes

---------------------------------------------------------------- what the goals are

local function stepIndex(step)
	return table.find(STEPS, step) or #STEPS
end

local function cleared(id)
	return (state.missions and state.missions[tostring(id)] or 0) > 0
end

-- The upgrades: the wands and staffs after the best one owned, in shop order (a weaker one is no goal).
local function upgrades()
	local best = 0
	for i, item in ipairs(Config.Equipment) do
		if state.owned[item.id] then
			best = i
		end
	end
	return { table.unpack(Config.Equipment, best + 1) }
end

-- The first row: the tutorial's step, then whatever comes next.
local function nowGoal()
	local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	local step = state.tutorial
	if step ~= "done" then
		local n = stepIndex(step)
		local goal = { key = "tutorial:" .. step, head = "NOW  ·  STEP " .. n .. " OF " .. #STEPS, have = n - 1, need = #STEPS }
		if step == "stage1" then
			goal.title, goal.icon = "Clear Stage 1", { ui = "icon_play" }
			local left = player:GetAttribute("TowerStage") == 1 and player:GetAttribute("TowerLeft")
			goal.value = if type(left) == "number" then left .. " left" else "Over the bridge"
		elseif step == "rune" then
			goal.title, goal.icon = "Pick a rune", { ui = "icon_runes" }
			goal.value = "Walk into one"
		else
			goal.title, goal.icon = "Forge a new spell", { ui = "icon_spellbook" }
			goal.value = touch and "Spellbook" or "Press B"
		end
		return goal
	end
	for _, item in ipairs(upgrades()) do -- an upgrade the purse already pays for: go and get it
		if state.coins >= item.price then
			return { key = "afford:" .. item.id, head = "NOW  ·  READY TO BUY", title = "Buy " .. item.name, icon = { ui = "icon_wand" },
				have = item.price, need = item.price, value = "Ready!" }
		end
	end
	for _, mission in ipairs(Config.Missions) do
		if not cleared(mission.id) then
			local done = 0
			for _, m in ipairs(Config.Missions) do
				done += if cleared(m.id) then 1 else 0
			end
			return { key = "mission:" .. mission.id, head = "NOW  ·  MISSION " .. mission.id, title = "Clear " .. mission.name,
				icon = { ui = "icon_quests" }, have = done, need = #Config.Missions }
		end
	end
	local need = (math.floor((state.defeats or 0) / 50) + 1) * 50
	return { key = "defeats:" .. need, head = "NOW", title = "Defeat enemies", icon = { ui = "icon_quests" }, have = state.defeats or 0, need = need }
end

-- What the next level puts on the Spells Market's shelves, for the second row once the shop is bought out.
local function levelNews(level)
	local names = {}
	for _, kind in ipairs({ "Element", "Behavior", "Modifier", "Spell" }) do
		for _, def in Defs.byKind(kind) do
			if def.level == level then
				table.insert(names, def.name)
			end
		end
	end
	return names
end

-- The second row: the next upgrade (after the one the first row offers to buy).
local function nextGoal(now)
	for i, item in ipairs(upgrades()) do
		if now.key ~= "afford:" .. item.id and not (now.key == "tutorial:wand" and i == 1) then -- not the one the first row is about
			return { key = "save:" .. item.id, head = "NEXT  ·  " .. string.upper(item.kind) .. " " .. item.tier, title = item.name,
				icon = { ui = "icon_wand" }, have = state.coins, need = item.price, coins = true }
		end
	end
	local news = levelNews(state.level + 1)
	return { key = "level:" .. (state.level + 1), head = "NEXT  ·  LEVEL " .. (state.level + 1),
		title = if #news > 0 then "Unlocks " .. table.concat(news, ", ") else "Reach level " .. (state.level + 1),
		icon = { hud = "Runes" }, have = state.xp, need = state.xpNeed, xp = true }
end

-- The third row's turn: everything long-term still out of reach. Showcases what is locked, rare and powerful.
local function longTerm()
	local list = {}
	local legend = Config.Equipment[#Config.Equipment]
	if not state.owned[legend.id] and state.coins < legend.price then -- affordable, it is the first row's
		table.insert(list, { key = "legend", head = string.format("GOAL  ·  LEGENDARY %s  ·  ×%.2f", string.upper(legend.kind), legend.damage),
			title = legend.name, icon = { ui = "icon_wand", gold = true }, have = state.coins, need = legend.price, coins = true })
	end
	local best -- the strongest ready spell not owned: the highest level
	for _, def in Defs.byKind("Spell") do
		if not table.find(state.readySpells or {}, def.id) and (not best or def.level > best.level) then
			best = def
		end
	end
	if best then
		local icon = "icon_" .. string.lower(best.id)
		table.insert(list, { key = "spell:" .. best.id, head = "GOAL  ·  ULTIMATE SPELL", title = best.name,
			icon = { ui = if UI.Images[icon] then icon else "icon_spellbook" }, have = math.min(state.level, best.level), need = best.level,
			value = "Lv " .. math.min(state.level, best.level) .. "/" .. best.level })
	end
	local cleared_, area = 0, nil
	for _, m in ipairs(Config.Missions) do
		if cleared(m.id) then
			cleared_ += 1
		end
	end
	for i = #Config.Missions, 1, -1 do -- the furthest area not cleared yet
		if not cleared(Config.Missions[i].id) then
			area = Config.Missions[i]
			break
		end
	end
	if area then
		local picture = "wallpaper_mission" .. area.id
		table.insert(list, { key = "area:" .. area.id, head = "GOAL  ·  NEW AREA", title = area.name,
			icon = { ui = if UI.Images[picture] then picture else "icon_quests", crop = true }, have = cleared_, need = #Config.Missions,
			value = cleared_ .. " / " .. #Config.Missions })
	end
	local have, total = 0, 0
	for _, category in ipairs(Defs.Categories) do
		for id in pairs(category.defs) do
			total += 1
			have += if state.unlocked[id] then 1 else 0
		end
	end
	if have < total then
		table.insert(list, { key = "runes", head = "GOAL  ·  COLLECTION", title = "Every rune", icon = { ui = "icon_runes" }, have = have, need = total })
	end
	return list
end

---------------------------------------------------------------- the look

local function gauge(parent, x, y, w, h)
	local empty = UI.new("ImageLabel", { Name = "Bar", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h) }, parent)
	HUDArt.set(empty, "XPEmpty")
	local inset = math.round(w * 0.05)
	local channel = UI.new("Frame", { Name = "Channel", BackgroundTransparency = 1, Position = UDim2.fromOffset(inset, 0), Size = UDim2.fromOffset(w - 2 * inset, h) }, empty)
	local clip = UI.new("Frame", { Name = "Fill", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromScale(0, 1) }, channel)
	local full = UI.new("ImageLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(-inset, 0), Size = UDim2.fromOffset(w, h) }, clip)
	HUDArt.set(full, "XPFull")
	return empty, clip
end

-- The compact style's bar: a faint ink groove with a gold fill (the XP bar's art is unreadable this thin).
local function slimBar(parent)
	local track = UI.new("Frame", { Name = "Slim", BackgroundColor3 = INK, BackgroundTransparency = 0.8, BorderSizePixel = 0, Visible = false, ZIndex = 3 }, parent)
	UI.corner(track, UDim.new(0.5, 0))
	local fill = UI.new("Frame", { Name = "Fill", BackgroundColor3 = BAR_GOLD, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), ZIndex = 4 }, track)
	UI.corner(fill, UDim.new(0.5, 0))
	UI.gradient(fill, Color3.fromRGB(255, 214, 110), BAR_GOLD)
	return track, fill
end

-- A row: the icon in its tile; the heading and, at the right of the same line, the numbers; the title; a bar across the
-- whole text column; a faint line under it, between rows. Places and sizes come from style(), for the full or compact look.
local function buildRow(index)
	local row = UI.new("Frame", { Name = "Row" .. index, BackgroundTransparency = 1 }, panel)
	local flash = UI.image("glow_soft", { Name = "Flash", ImageColor3 = T.Gold, ImageTransparency = 1, ZIndex = 1 }, row, 12)
	local tile = UI.image("frame_octagon", { Name = "Tile", AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 3 }, row)
	local pop = UI.new("UIScale", {}, tile)
	local icon = UI.new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.7, 0.7), ZIndex = 4 }, tile)
	local picture = UI.new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.78, 0.78), ScaleType = Enum.ScaleType.Crop, Visible = false, ZIndex = 4 }, tile)
	UI.corner(picture, UDim.new(0.5, 0))
	local value = UI.label({ Name = "Value", AnchorPoint = Vector2.new(1, 0), FontFace = T.Heavy, TextColor3 = INK, TextXAlignment = RIGHT, ZIndex = 3 }, row, false)
	local head = UI.label({ Name = "Head", FontFace = T.Heavy, TextSize = 12, TextColor3 = PLUM, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 3 }, row, false)
	local tag = UI.label({ Name = "Tag", FontFace = T.Heavy, TextSize = 12, TextColor3 = PLUM, TextXAlignment = LEFT, Visible = false, ZIndex = 3 }, row, false)
	local title = UI.label({ Name = "Title", FontFace = T.Title, TextColor3 = INK, TextXAlignment = LEFT, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 }, row, false)
	local gaugeFrame, fill = gauge(row, TEXT_X, 33, TEXT_R - TEXT_X, 9)
	local slim, slimFill = slimBar(row)
	local rule = UI.new("Frame", { Name = "Rule", BackgroundColor3 = INK, BackgroundTransparency = 0.85, BorderSizePixel = 0, ZIndex = 2 }, row)
	rows[index] = { index = index, frame = row, rule = rule, flash = flash, tile = tile, pop = pop, icon = icon, picture = picture, head = head, tag = tag,
		title = title, gauge = gaugeFrame, fill = fill, slim = slim, slimFill = slimFill, value = value }
end

-- Lays a row out in the full or the compact style.
local function style(r)
	local w, h = if compact then CW else W, if compact then CROW else ROW
	r.frame.Position = UDim2.fromOffset(0, (if compact then CTOP else TOP) + (r.index - 1) * h)
	r.frame.Size = UDim2.fromOffset(w, h)
	r.flash.Position, r.flash.Size = UDim2.fromOffset(if compact then 10 else 24, 1), UDim2.fromOffset(w - (if compact then 20 else 48), h - 2)
	r.rule.Position, r.rule.Size = UDim2.fromOffset(if compact then 16 else 32, h - 1), UDim2.fromOffset(w - (if compact then 32 else 64), 1)
	r.head.Visible, r.gauge.Visible = not compact, not compact
	r.tag.Visible, r.slim.Visible = compact, compact
	if compact then
		r.tile.Position, r.tile.Size = UDim2.fromOffset(27, h / 2), UDim2.fromOffset(24, 24)
		r.tag.Position, r.tag.Size = UDim2.fromOffset(C_TEXT_X, 1), UDim2.fromOffset(C_TITLE_X - C_TEXT_X, 15)
		r.title.Position, r.title.Size, r.title.TextSize = UDim2.fromOffset(C_TITLE_X, 0), UDim2.fromOffset(C_TEXT_R - C_TITLE_X - 74, 17), 15
		r.value.Position, r.value.Size, r.value.TextSize = UDim2.fromOffset(C_TEXT_R, 1), UDim2.fromOffset(72, 15), 12
		r.slim.Position, r.slim.Size = UDim2.fromOffset(C_TEXT_X, 18), UDim2.fromOffset(C_TEXT_R - C_TEXT_X, 5)
	else
		r.tile.Position, r.tile.Size = UDim2.fromOffset(TILE_X, h / 2), UDim2.fromOffset(TILE, TILE)
		r.head.Position, r.head.Size, r.head.TextSize = UDim2.fromOffset(TEXT_X, 2), UDim2.fromOffset(TEXT_R - TEXT_X - 92, 13), 11
		r.title.Position, r.title.Size, r.title.TextSize = UDim2.fromOffset(TEXT_X, 14), UDim2.fromOffset(TEXT_R - TEXT_X, 19), 15
		r.value.Position, r.value.Size, r.value.TextSize = UDim2.fromOffset(TEXT_R, 1), UDim2.fromOffset(92, 15), 12
	end
end

local function show(index, goal)
	local r = rows[index]
	r.head.Text = goal.head
	r.tag.Text = string.match(goal.head, "^%u+") or ""
	r.title.Text = goal.title
	local share = if goal.need > 0 then math.clamp(goal.have / goal.need, 0, 1) else 1
	local ease = TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(r.fill, ease, { Size = UDim2.fromScale(share, 1) }):Play()
	TweenService:Create(r.slimFill, ease, { Size = UDim2.fromScale(share, 1) }):Play()
	r.value.Text = goal.value or (if goal.coins then UI.number(math.min(goal.have, goal.need)) .. " / " .. UI.number(goal.need)
		else math.min(goal.have, goal.need) .. " / " .. goal.need)
	r.value.TextColor3 = if share >= 1 then DONE else INK
	local spec = goal.icon
	r.icon.ImageRectOffset, r.icon.ImageRectSize = Vector2.zero, Vector2.zero -- a HUD sprite before it cut a rectangle
	r.picture.Visible = spec.crop == true
	r.icon.Visible = not spec.crop
	if spec.crop then
		UI.setImage(r.picture, spec.ui)
		r.picture.ScaleType = Enum.ScaleType.Crop
	elseif spec.rune then
		RuneArt.apply(r.icon, spec.rune)
	elseif spec.hud then
		HUDArt.set(r.icon, spec.hud)
	else
		UI.setImage(r.icon, spec.ui)
	end
	r.icon.ImageColor3 = if spec.gold then Color3.fromRGB(255, 220, 120) else Color3.new(1, 1, 1)
end

-- A goal turned up: the row flashes gold and its picture pops.
local function celebrate(index)
	local r = rows[index]
	r.flash.ImageTransparency = 0.2
	TweenService:Create(r.flash, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 1 }):Play()
	r.pop.Scale = 1.35
	TweenService:Create(r.pop, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

-- The panel's size at scale 1, in either style, for the rows on show.
local function sizeOf(compactStyle)
	local count = if folded then 1 else 3
	return if compactStyle then Vector2.new(CW, CTOP + CBOTTOM + CROW * count) else Vector2.new(W, TOP + BOTTOM + ROW * count)
end

local function layout()
	local count = if folded then 1 else 3
	panel.Size = UDim2.fromOffset(sizeOf(compact).X, sizeOf(compact).Y)
	panel.SliceScale = if compact then CSLICE else SLICE
	for i, r in ipairs(rows) do
		style(r)
		r.frame.Visible = i <= count
		r.rule.Visible = i < count -- a line between rows, none under the last
	end
end

---------------------------------------------------------------- the HUD's side

-- Builds the panel in the HUD's ScreenGui; the HUD places and scales it (its UIScale).
function Goals.build(parent, context)
	state = context.state
	panel = UI.new("ImageLabel", { Name = "Goals", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(W, TOP + BOTTOM + ROW * 3),
		Image = PANEL_ART, ScaleType = Enum.ScaleType.Slice, SliceCenter = SLICE_CENTER, SliceScale = SLICE }, parent)
	UI.new("UIScale", {}, panel)
	for i = 1, 3 do
		buildRow(i)
	end
	layout()
	return panel
end

-- Redraws from the player's state (the HUD calls it with every snapshot). Returns the first row's goal.
function Goals.refresh()
	if not panel then
		return nil
	end
	local now = nowGoal()
	show(1, now)
	show(2, nextGoal(now))
	longGoals = longTerm()
	if #longGoals == 0 then
		longGoals = { { key = "all", head = "GOAL", title = "Master of every spell", icon = { ui = "icon_check" }, have = 1, need = 1, value = "Done!" } }
	end
	longIndex = math.clamp(longIndex, 1, #longGoals)
	show(3, longGoals[longIndex])
	if nowKey and now.key ~= nowKey then
		celebrate(1)
	end
	nowKey = now.key
	return now
end

-- Every few seconds the third row turns to the next long-term goal (the HUD calls it from its slow update).
function Goals.tick()
	if not panel or #longGoals < 2 or os.clock() - longAt < TURN then
		return
	end
	longAt = os.clock()
	longIndex = longIndex % #longGoals + 1
	show(3, longGoals[longIndex])
	if not folded then
		celebrate(3)
	end
end

-- The Quests button: folds the panel to its first row, or opens it out.
function Goals.toggle()
	folded = not folded
	layout()
end

-- The panel's size at scale 1 in the full style and in the compact one, for the HUD to choose where it fits.
function Goals.sizes()
	return sizeOf(false), sizeOf(true)
end

-- Switches between the full style and the compact one (the HUD decides, from the room it has).
function Goals.setCompact(on)
	if panel and on ~= compact then
		compact = on
		layout()
	end
end

-- What the first row says: its head, title and value (for the checks in studio/check_casts.luau).
function Goals.nowText()
	local r = rows[1]
	return r and (r.head.Text .. " | " .. r.title.Text .. " | " .. r.value.Text) or ""
end

return Goals
