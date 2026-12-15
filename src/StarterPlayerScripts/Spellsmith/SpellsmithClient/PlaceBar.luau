-- The bar under the minimap on a mission run and in the Battle Arena (since 2026-12-14; wiki/concepts/missions.md,
-- wiki/concepts/battle-arena.md): the place's name and Leave, nothing else, on the goals panel's parchment, as wide as
-- the name needs. Before then both were a tall parchment panel: the mission's with its number, the key and boss
-- objectives and the defeat tally, the arena's with the zone line and the kills and falls (the owner: "make it much
-- more compact ... should be just mission's name and leave button, same in battle arena").
-- Leave takes two clicks within 3 s, so a stray one does not end a run. The bar hangs from a point right under the
-- minimap, at the minimap's scale on a phone and at most PC_SCALE on a computer (as the goals panel in the lobby, which
-- has the same place). MissionController and ArenaController each build one; the mission hangs its key slots under it.
-- TowerController builds one with a Lobby button (since 2026-12-15).
local Players = game:GetService("Players")
local HUDArt = require(game:GetService("ReplicatedStorage"):WaitForChild("Spellsmith"):WaitForChild("HUDArt"))
local UI = require(script.Parent.UIKit)
local T = UI.Theme

local PlaceBar = {}

local INK = Color3.fromRGB(66, 39, 20)
PlaceBar.HEIGHT = 42 -- the bar's height at scale 1
local PC_SCALE = 1.1 -- HUDController's GOALS_PC
local SLICE = 0.1 -- the parchment's corners drawn at 16 px, as in the goals panel's compact style
local ARM_SECONDS = 3
local IDLE, HOVER = Color3.fromRGB(168, 44, 52), Color3.fromRGB(194, 54, 64)
local ARMED, ARMED_HOVER = Color3.fromRGB(205, 36, 46), Color3.fromRGB(224, 48, 58)
local STROKE, STROKE_ARMED = Color3.fromRGB(212, 168, 86), Color3.fromRGB(248, 206, 110)

-- Builds the bar in `parent` (a ScreenGui, or a frame filling the screen). onLeave runs on the confirming click.
-- Returns the anchor (a frame of no size at the bar's top right, scaled with it: hang more from it at y HEIGHT and
-- below, anchored at their top right) and the name's label. opts (optional): { button = its text, "Leave" if none,
-- instant = true: one click does it, no "Confirm?" (the tower's Continue after a fall), colour = the button's }.
function PlaceBar.new(parent, name, onLeave, opts)
	local word = opts and opts.button or "Leave"
	local anchor = UI.new("Frame", { Name = "PlaceBar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(0, 0) }, parent)
	local scale = UI.new("UIScale", {}, anchor)
	local bar = UI.new("ImageLabel", { Name = "Bar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0),
		AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, PlaceBar.HEIGHT), Image = HUDArt.goalsPanel, ScaleType = Enum.ScaleType.Slice,
		SliceCenter = HUDArt.goalsSlice, SliceScale = SLICE }, anchor)
	UI.new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 10) }, bar)
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 14),
		SortOrder = Enum.SortOrder.LayoutOrder }, bar)
	local title = UI.label({ Name = "Title", LayoutOrder = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26), Text = name or "",
		FontFace = T.Title, TextSize = 19, TextColor3 = INK, TextXAlignment = Enum.TextXAlignment.Left }, bar, false)

	local idle, hover = opts and opts.colour or IDLE, opts and opts.colour and opts.colour:Lerp(Color3.new(1, 1, 1), 0.15) or HOVER
	local leave = UI.button({ Name = "Leave", LayoutOrder = 2, Size = UDim2.fromOffset(if opts and opts.instant then 86 else 72, 26), BackgroundColor3 = idle, BackgroundTransparency = 0,
		Text = word, FontFace = T.Heavy, TextSize = 13, TextColor3 = Color3.fromRGB(255, 246, 224) }, bar)
	UI.corner(leave, 5)
	local stroke = UI.stroke(leave, STROKE, 1.4, 0.1)
	local armedUntil, hovered = 0, false
	local function paint()
		local armed = os.clock() < armedUntil
		leave.Text = if armed then "Confirm?" else word
		leave.BackgroundColor3 = if armed then (if hovered then ARMED_HOVER else ARMED) else (if hovered then hover else idle)
		stroke.Color = if armed then STROKE_ARMED else STROKE
	end
	leave.MouseEnter:Connect(function()
		hovered = true
		paint()
	end)
	leave.MouseLeave:Connect(function()
		hovered = false
		paint()
	end)
	leave.Activated:Connect(function()
		if opts and opts.instant then
			onLeave()
			return
		end
		if os.clock() < armedUntil then
			armedUntil = 0
			paint()
			onLeave()
		else
			armedUntil = os.clock() + ARM_SECONDS
			paint()
			task.delay(ARM_SECONDS, paint)
		end
	end)

	local compass = Players.LocalPlayer.PlayerGui:WaitForChild("SpellsmithHUD"):WaitForChild("Minimap")
	local function place()
		local s = compass.UIScale.Scale
		scale.Scale = if UI.phone() then s else math.min(s, PC_SCALE)
		anchor.Position = UDim2.new(1, -12, 0, compass.Position.Y.Offset + compass.AbsoluteSize.Y + 6)
	end
	compass:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	compass:GetPropertyChangedSignal("Position"):Connect(place)
	place()
	return anchor, title
end

return PlaceBar
