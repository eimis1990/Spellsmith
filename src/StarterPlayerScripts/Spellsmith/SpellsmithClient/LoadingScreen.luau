-- The loading screen (wiki/concepts/missions.md): a painted wallpaper of the place being loaded, its name, a tip
-- and a gold progress line. It covers the view when the game is joined, while the portal takes a player into a
-- mission and while they come back to the lobby. During a real teleport the engine keeps it up (SetTeleportGui).
-- Every screen stays up at least Config.LoadingMinSeconds (5 s since 2026-12-12), and longer until the world round the
-- player has streamed in (the caller's ready()); the wallpaper drifts slowly closer meanwhile.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local UserInputService = game:GetService("UserInputService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Spellsmith"):WaitForChild("Config"))
local UI = require(script.Parent.UIKit)
local T = UI.Theme

local Loading = {}

local FADE_IN, FADE_OUT = 0.35, 0.5
local DRIFT = 1.07 -- the wallpaper grows to this over the least time the screen stays up, a slow push in
local MAX_WAIT = 15 -- seconds at most that the line waits for ready() (the world streaming in) after the least time
local LOBBY = {
	image = "wallpaper_lobby", sub = "SPELLSMITH", title = "The Lobby",
	tips = {
		"Buy wands and staffs at Wands & Staffs. A staff holds a fourth spell.",
		-- no "(B)" on a touch screen, as in the HUD's banner
		"Learn runes at the Spells Market, then forge them into spells in your Spellbook" .. (if UserInputService.TouchEnabled then "." else " (B)."),
		"Try a new spell on the training dummy before you take it into a mission.",
	},
}
local ARENA = {
	image = "wallpaper_arena", sub = "PLAYER VS PLAYER", title = Config.Arena.name,
	tips = {
		"Inside the glowing ring every wizard is fair game. Outside it, in the safe zone, nobody can hurt you.",
		"Fall, and you come back on a spawn pad in the safe zone, ready for another round.",
		"Teleport (Q) out of a meteor's circle, and raise your shield (G) when a spell is coming.",
		"Each slot at the top of the screen counts that wizard's kills.",
	},
}
local MISSION_TIPS = {
	"Enemies you defeat stay defeated for the whole run.",
	"If you fall, you return to the trail head and keep your progress.",
	if UserInputService.TouchEnabled then "Tap a spell to cast it, and hold it to keep casting. Teleport out of a slam's circle."
		else "Press 1 to 4 to cast a spell, and hold the key to keep casting. Teleport (Q) out of a slam's circle.",
	"Click or tap an enemy to lock on: every spell you cast goes to it until it falls.",
}

local gui, group, wallpaper, drift, sub, title, tip, fill, percent
local tips = LOBBY.tips -- the lines the tip cycles through while the screen is up
local shownAt = 0
local active = false

local function build()
	gui = UI.new("ScreenGui", { Name = "SpellsmithLoading", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 100, Enabled = false }, Players.LocalPlayer:WaitForChild("PlayerGui"))
	-- one group, so the whole screen fades as one
	group = UI.new("CanvasGroup", { Name = "Screen", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(12, 8, 22), Active = true }, gui)
	wallpaper = UI.new("ImageLabel", { Name = "Wallpaper", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop }, group)
	drift = UI.new("UIScale", { Name = "Drift" }, wallpaper)
	local shade = UI.new("Frame", { Name = "Shade", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.55), BackgroundColor3 = Color3.fromRGB(12, 6, 24) }, group)
	UI.new("UIGradient", { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.35), NumberSequenceKeypoint.new(1, 0.05) }) }, shade)

	-- the text and the line sit in the bottom left, scaled with the screen's height like the HUD
	local box = UI.new("Frame", { Name = "Text", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.fromOffset(1280, 220), BackgroundTransparency = 1 }, group)
	local scale = UI.new("UIScale", {}, box)
	sub = UI.label({ Name = "Sub", Position = UDim2.fromOffset(64, 16), Size = UDim2.fromOffset(700, 22), FontFace = T.Heavy, TextSize = 18, TextColor3 = T.Lilac, TextXAlignment = Enum.TextXAlignment.Left }, box, 2)
	title = UI.title({ Name = "Title", Position = UDim2.fromOffset(62, 38), Size = UDim2.fromOffset(900, 70), TextSize = 58, TextXAlignment = Enum.TextXAlignment.Left }, box, 3)
	tip = UI.label({ Name = "Tip", Position = UDim2.fromOffset(64, 112), Size = UDim2.fromOffset(900, 26), FontFace = T.Regular, TextSize = 19, TextColor3 = T.GoldLight, TextXAlignment = Enum.TextXAlignment.Left }, box, 2)
	local track = UI.new("Frame", { Name = "Progress", Position = UDim2.fromOffset(64, 160), Size = UDim2.new(1, -128, 0, 6), BackgroundColor3 = Color3.fromRGB(30, 20, 50), BackgroundTransparency = 0.25 }, box)
	UI.corner(track, UDim.new(1, 0))
	fill = UI.new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, track)
	UI.corner(fill, UDim.new(1, 0))
	UI.gradient(fill, T.GoldLight, T.GoldDeep, 0)
	percent = UI.label({ Name = "Percent", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -64, 0, 132), Size = UDim2.fromOffset(220, 22), FontFace = T.Heavy, TextSize = 16, TextColor3 = T.Lilac, TextXAlignment = Enum.TextXAlignment.Right }, box, 2)

	local camera = workspace.CurrentCamera
	local function rescale()
		local size = camera.ViewportSize
		scale.Scale = math.clamp(size.Y / 720, 0.5, 1.7)
		box.Size = UDim2.fromOffset(size.X / scale.Scale, 220)
	end
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	rescale()
end

local function setProgress(fraction)
	fill.Size = UDim2.fromScale(math.clamp(fraction, 0, 1), 1)
	percent.Text = string.format("Loading  %d%%", math.floor(math.clamp(fraction, 0, 1) * 100 + 0.5))
end

function Loading.active()
	return active
end

-- The ScreenGui, for TeleportService:SetTeleportGui.
function Loading.gui()
	return gui
end

-- Covers the view with the screen of a place: "lobby", "arena", or "mission" with the mission's id. Yields until the
-- view is covered, unless instant.
function Loading.cover(place, missionId, instant)
	if not gui then
		build()
	end
	local mission = place == "mission" and Config.Missions[missionId]
	local info = place == "arena" and ARENA or LOBBY
	if mission then
		info = { image = "wallpaper_mission" .. mission.id, sub = "MISSION " .. mission.id, title = mission.name, tips = MISSION_TIPS }
		tip.Text = "Goal:  " .. mission.objective
	else
		tip.Text = info.tips[math.random(#info.tips)]
	end
	UI.setImage(wallpaper, if UI.Images[info.image] then info.image else LOBBY.image) -- a mission without its own picture yet
	wallpaper.ScaleType = Enum.ScaleType.Crop
	drift.Scale = 1
	sub.Text, title.Text = info.sub, info.title
	tips = info.tips
	setProgress(0)
	active = true
	shownAt = os.clock()
	gui.Enabled = true
	if instant then
		group.GroupTransparency = 0
	else
		group.GroupTransparency = 1
		TweenService:Create(group, TweenInfo.new(FADE_IN), { GroupTransparency = 0 }):Play()
		task.wait(FADE_IN)
	end
end

-- Fills the line while the game's images load, for at least minSeconds (Config.LoadingMinSeconds when nil) since the
-- view was covered and until ready() is true (or MAX_WAIT more seconds have passed: the world round the player may
-- never finish streaming on a weak device). Yields until the line is full; the caller then calls Loading.hide.
-- minSeconds 0 (since 2026-12-15: joining a lobby server, and a move inside the tower) is no least time at all: the line
-- is full the moment ready() holds, waiting for no image (they go on loading behind the game). stop (optional): when it
-- returns true the fill gives up at once (a newer trip has taken the screen over: MissionController's travel).
function Loading.fill(minSeconds, ready, stop)
	local quick = minSeconds == 0
	minSeconds = if quick then 0.05 else math.max(minSeconds or 0, Config.LoadingMinSeconds)
	TweenService:Create(drift, TweenInfo.new(minSeconds + 1, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Scale = DRIFT }):Play()
	local ids = {}
	for _, image in pairs(UI.Images) do
		table.insert(ids, image.id)
	end
	local loaded = 0
	task.spawn(function()
		ContentProvider:PreloadAsync(ids, function()
			loaded += 1
		end)
		loaded = #ids
	end)
	local nextTip = os.clock() + 2.2
	while true do
		if stop and stop() then
			return
		end
		local elapsed = os.clock() - shownAt
		-- the line shows whichever is further behind: the images, or the least time the screen stays up
		local fraction = if quick then 1 else math.min(loaded / #ids, elapsed / minSeconds)
		if ready and not ready() and elapsed < minSeconds + MAX_WAIT then
			fraction = math.min(fraction, 0.95)
		end
		setProgress(fraction)
		if fraction >= 1 then
			break
		end
		if os.clock() >= nextTip then
			nextTip = os.clock() + 2.2
			tip.Text = tips[math.random(#tips)]
		end
		RunService.RenderStepped:Wait()
	end
end

-- The engine is teleporting and reports no progress: the line creeps towards full until the place changes.
function Loading.creep()
	task.spawn(function()
		local start = os.clock()
		while active do
			setProgress(0.9 * (1 - math.exp(-(os.clock() - start) / 3)))
			RunService.RenderStepped:Wait()
		end
	end)
end

-- Uncovers the view. Yields until it has.
function Loading.hide()
	if not active then
		return
	end
	TweenService:Create(group, TweenInfo.new(FADE_OUT), { GroupTransparency = 1 }):Play()
	task.wait(FADE_OUT)
	active = false
	gui.Enabled = false
end

return Loading
