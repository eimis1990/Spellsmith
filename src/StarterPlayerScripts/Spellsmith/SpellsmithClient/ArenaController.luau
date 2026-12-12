-- The Battle Arena on the client (wiki/concepts/battle-arena.md). While the local player has the Arena attribute:
--
-- - the top middle of the screen shows a slot for every wizard in the arena (up to Config.Arena.maxPlayers), in the
--   hotbar's slot art but each slot apart from the others, centred: their avatar, their kills in the round socket, their
--   name and health under it; the most kills first, a crest over the leader, a gold glow round the player's own slot,
--   and a fallen wizard's slot greyed until they are back;
-- - under it, the kill feed: who defeated whom, and who came and went;
-- - under the minimap, the arena panel: whether the player stands in the ring (where they can be hurt) or the safe zone,
--   their kills and falls, and Leave (two clicks), which goes back to the lobby like the portal in the south.
--
-- It also moves the player's own character when a spell pushes or pulls them ("shove": their client owns its physics),
-- and, whenever the arena is near, moves the ring wall's light and runes (Textures with a ScrollU or ScrollV attribute,
-- studs a second), turns its magic circles (ImageLabels with a Spin attribute, degrees a second) and bobs the floating
-- rune cubes (parts with the Bob attribute). studio/build_arena.luau marks them.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Config = require(Shared.Config)
local CastZones = require(Shared.CastZones)
local HUDArt = require(Shared.HUDArt)
local UI = require(script.Parent.UIKit)
local T = UI.Theme

local Arena = {}

local player = Players.LocalPlayer
local SETTINGS = Config.Arena
local SLOT = 74 -- a slot's side at scale 1
local GAP = 12
local SLOT_H = SLOT + 30 -- with the name and the health bar under it
local INK = Color3.fromRGB(66, 39, 20)
local CREAM = Color3.fromRGB(255, 232, 183)
local CENTER = Vector2.new(0.5, 0.5)
local FEED_SECONDS = 5

local ctx
local gui, top, bar, barScale, feed, panel, zoneLine, scoreLine
local slots = {} -- [player] = the slot's parts
local heads = {} -- [userId] = the avatar picture, once fetched
local scrolling = {} -- [texture] = { u, v }
local spinning = {} -- [image] = degrees a second
local bobbing = {} -- [part] = { base CFrame, phase }
local decorReady = false
local wasIn = false

local function inArena()
	return player:GetAttribute("Arena") == true
end

---------------------------------------------------------------- the player slots

local function headshot(userId, image)
	if heads[userId] then
		image.Image = heads[userId]
		return
	end
	task.spawn(function()
		local ok, url = pcall(Players.GetUserThumbnailAsync, Players, userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
		if ok then
			heads[userId] = url
			if image.Parent then
				image.Image = url
			end
		end
	end)
end

local function makeSlot(who)
	local holder = UI.new("Frame", { Name = "Slot_" .. who.Name, BackgroundTransparency = 1, Size = UDim2.fromOffset(SLOT, SLOT_H) }, bar)
	local glow = UI.image("glow_soft", { Name = "Mine", Position = UDim2.fromOffset(-14, -14), Size = UDim2.fromOffset(SLOT + 28, SLOT + 28),
		ImageColor3 = T.Gold, ImageTransparency = 0.25, Visible = who == player, ZIndex = 1 }, holder, 22)
	local frame = UI.image("frame_player_slot", { Name = "Frame", Size = UDim2.fromOffset(SLOT, SLOT), ZIndex = 2 }, holder)
	local avatar = UI.new("ImageLabel", { Name = "Avatar", BackgroundTransparency = 1, AnchorPoint = CENTER, Position = UDim2.fromScale(0.55, 0.55),
		Size = UDim2.fromScale(0.7, 0.7), ZIndex = 3 }, frame)
	headshot(who.UserId, avatar)
	local dim = UI.new("Frame", { Name = "Fallen", AnchorPoint = CENTER, Position = UDim2.fromScale(0.55, 0.55), Size = UDim2.fromScale(0.72, 0.72),
		BackgroundColor3 = Color3.fromRGB(20, 12, 30), BackgroundTransparency = 0.35, Visible = false, ZIndex = 4 }, frame)
	UI.corner(dim, 6)
	-- the kills, in the round socket at the top left (where the hotbar shows a slot's number)
	local kills = UI.label({ Name = "Kills", AnchorPoint = CENTER, Position = UDim2.fromScale(0.172, 0.172), Size = UDim2.fromScale(0.3, 0.3),
		Text = "0", FontFace = T.Heavy, TextScaled = true, TextColor3 = CREAM, ZIndex = 6 }, frame, 2)
	UI.new("UITextSizeConstraint", { MaxTextSize = 22 }, kills)
	local crest = UI.image("orn_crest", { Name = "Leader", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.55, 0, 0, 4), Size = UDim2.fromOffset(30, 30),
		Visible = false, ZIndex = 7 }, frame)
	local name = UI.label({ Name = "PlayerName", Position = UDim2.fromOffset(-8, SLOT + 2), Size = UDim2.fromOffset(SLOT + 16, 15), Text = who.DisplayName,
		FontFace = T.Heavy, TextScaled = true, TextColor3 = who == player and T.Gold or T.Text, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3 }, holder, 1.5)
	UI.new("UITextSizeConstraint", { MaxTextSize = 14 }, name)
	local track = UI.new("Frame", { Name = "Health", Position = UDim2.fromOffset(8, SLOT + 20), Size = UDim2.fromOffset(SLOT - 16, 6),
		BackgroundColor3 = Color3.fromRGB(30, 16, 30), ZIndex = 3 }, holder)
	UI.corner(track, UDim.new(1, 0))
	UI.stroke(track, INK, 1.2)
	local fill = UI.new("Frame", { Name = "Fill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 4 }, track)
	UI.corner(fill, UDim.new(1, 0))
	UI.gradient(fill, Color3.fromRGB(255, 130, 130), Color3.fromRGB(196, 36, 48))
	return { holder = holder, glow = glow, avatar = avatar, dim = dim, kills = kills, crest = crest, fill = fill, health = -1 }
end

-- Who is in the arena, the most kills first.
local function fighters()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p:GetAttribute("Arena") then
			table.insert(list, p)
		end
	end
	table.sort(list, function(a, b)
		local ka, kb = a:GetAttribute("ArenaKills") or 0, b:GetAttribute("ArenaKills") or 0
		if ka ~= kb then
			return ka > kb
		end
		return a.DisplayName < b.DisplayName
	end)
	return list
end

local function refreshSlots()
	if not bar then
		return
	end
	local list = fighters()
	local keep = {}
	local best = list[1] and (list[1]:GetAttribute("ArenaKills") or 0) or 0
	for i, who in ipairs(list) do
		if i > SETTINGS.maxPlayers then
			break
		end
		keep[who] = true
		local slot = slots[who] or makeSlot(who)
		slots[who] = slot
		slot.holder.LayoutOrder = i
		local kills = who:GetAttribute("ArenaKills") or 0
		slot.kills.Text = tostring(kills)
		slot.crest.Visible = best > 0 and kills == best
	end
	for who, slot in pairs(slots) do
		if not keep[who] then
			slot.holder:Destroy()
			slots[who] = nil
		end
	end
end

-- Health bars and fallen slots, from the characters (5 times a second).
local function refreshHealth()
	for who, slot in pairs(slots) do
		local hum = who.Character and who.Character:FindFirstChildOfClass("Humanoid")
		local share = hum and hum.MaxHealth > 0 and math.clamp(hum.Health / hum.MaxHealth, 0, 1) or 0
		if share ~= slot.health then
			slot.health = share
			slot.fill.Size = UDim2.fromScale(share, 1)
			slot.dim.Visible = share <= 0
			slot.avatar.ImageColor3 = share <= 0 and Color3.fromRGB(110, 110, 120) or Color3.new(1, 1, 1)
		end
	end
end

---------------------------------------------------------------- the kill feed

local function feedLine(text, color)
	if not feed then
		return
	end
	local line = UI.label({ Name = "Line", Size = UDim2.new(1, 0, 0, 22), Text = text, FontFace = T.Heavy, TextSize = 17, TextColor3 = color,
		LayoutOrder = math.floor(os.clock() * 100) }, feed, 1.6)
	local lines = {}
	for _, c in ipairs(feed:GetChildren()) do
		if c:IsA("TextLabel") then
			table.insert(lines, c)
		end
	end
	table.sort(lines, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i = 1, #lines - 4 do -- four at most
		lines[i]:Destroy()
	end
	task.delay(FEED_SECONDS, function()
		if line.Parent then
			TweenService:Create(line, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
			local stroke = line:FindFirstChildOfClass("UIStroke")
			if stroke then
				TweenService:Create(stroke, TweenInfo.new(0.5), { Transparency = 1 }):Play()
			end
			task.delay(0.55, function()
				line:Destroy()
			end)
		end
	end)
end

---------------------------------------------------------------- the arena panel (under the minimap)

local function buildPanel(parent)
	panel = UI.new("ImageLabel", { Name = "ArenaPanel", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(324, 150), Visible = false }, parent)
	HUDArt.set(panel, "parchment")
	local scale = UI.new("UIScale", {}, panel)
	local LEFT = Enum.TextXAlignment.Left
	UI.label({ Name = "Header", Position = UDim2.fromOffset(44, 20), Size = UDim2.fromOffset(236, 16), Text = "PLAYER VS PLAYER", FontFace = T.Heavy, TextSize = 12,
		TextColor3 = INK, TextXAlignment = LEFT }, panel, false)
	UI.label({ Name = "Title", Position = UDim2.fromOffset(44, 36), Size = UDim2.fromOffset(236, 26), Text = SETTINGS.name, TextSize = 21, TextColor3 = INK,
		FontFace = T.Title, TextXAlignment = LEFT }, panel, false)
	zoneLine = UI.label({ Name = "Zone", Position = UDim2.fromOffset(44, 66), Size = UDim2.fromOffset(240, 22), Text = "", FontFace = T.Heavy, TextSize = 14,
		TextColor3 = INK, TextXAlignment = LEFT }, panel, false)
	scoreLine = UI.label({ Name = "Score", Position = UDim2.fromOffset(44, 104), Size = UDim2.fromOffset(150, 22), Text = "", FontFace = T.Bold, TextSize = 14,
		TextColor3 = INK, TextXAlignment = LEFT }, panel, false)
	-- leaving takes two clicks, as on a mission's panel
	local leave = UI.button({ Name = "Leave", Position = UDim2.fromOffset(196, 104), Size = UDim2.fromOffset(84, 24), BackgroundColor3 = Color3.fromRGB(168, 44, 52),
		BackgroundTransparency = 0, Text = "Leave", FontFace = T.Heavy, TextSize = 13, TextColor3 = Color3.fromRGB(255, 246, 224) }, panel)
	UI.corner(leave, 5)
	UI.stroke(leave, Color3.fromRGB(212, 168, 86), 1.4, 0.1)
	local armed = 0
	leave.Activated:Connect(function()
		if os.clock() < armed then
			armed = 0
			leave.Text = "Leave"
			ctx.leaveArena()
		else
			armed = os.clock() + 3
			leave.Text = "Confirm?"
			leave.BackgroundColor3 = Color3.fromRGB(205, 36, 46)
			task.delay(3, function()
				if os.clock() >= armed then
					leave.Text = "Leave"
					leave.BackgroundColor3 = Color3.fromRGB(168, 44, 52)
				end
			end)
		end
	end)
	local compass = player.PlayerGui:WaitForChild("SpellsmithHUD"):WaitForChild("Minimap")
	local function place()
		scale.Scale = compass.UIScale.Scale
		panel.Position = UDim2.new(1, -12, 0, compass.Position.Y.Offset + compass.AbsoluteSize.Y + 10)
	end
	compass:GetPropertyChangedSignal("AbsoluteSize"):Connect(place)
	compass:GetPropertyChangedSignal("Position"):Connect(place)
	place()
end

local lastZone = nil
local function refreshPanel()
	if not panel then
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local ring = root ~= nil and CastZones.inRing(root.Position)
	if ring ~= lastZone then
		lastZone = ring
		zoneLine.Text = ring and "●  In the ring: you can be hurt" or "●  Safe zone: nobody can hurt you"
		zoneLine.TextColor3 = ring and Color3.fromRGB(176, 36, 48) or Color3.fromRGB(46, 120, 60)
	end
	scoreLine.Text = string.format("Kills %d  ·  Falls %d", player:GetAttribute("ArenaKills") or 0, player:GetAttribute("ArenaDeaths") or 0)
end

---------------------------------------------------------------- showing and hiding

local function rescale()
	if not barScale then
		return
	end
	local vp = workspace.CurrentCamera.ViewportSize
	local scale = math.clamp(vp.Y / 720, 0.55, 1.4)
	local width = SETTINGS.maxPlayers * (SLOT + GAP) + 20
	barScale.Scale = math.min(scale, (vp.X - 24) / width)
	top.Position = UDim2.new(0.5, 0, 0, GuiService:GetGuiInset().Y + 8)
end

local function setShown(on)
	if gui then
		gui.Enabled = on
	end
	if panel then
		panel.Visible = on
	end
	ctx.setArenaBar(on and bar or nil)
	if on and not wasIn then
		task.delay(3.2, function() -- once the loading screen has lifted
			if inArena() then
				ctx.toast("Step inside the glowing ring to fight. Outside it, you are safe.", T.Gold)
			end
		end)
	end
	wasIn = on
	refreshSlots()
end

---------------------------------------------------------------- the server's arena events

local function shove(d)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then
		return
	end
	local attachment = root:FindFirstChild("RootAttachment") or root:FindFirstChildOfClass("Attachment")
	if not attachment then
		return
	end
	local push = Instance.new("LinearVelocity")
	push.Name = "ArenaShove"
	push.Attachment0 = attachment
	push.RelativeTo = Enum.ActuatorRelativeTo.World
	push.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	push.MaxAxesForce = Vector3.new(1e5, 0, 1e5) -- across the ground only: gravity and jumps carry on
	if typeof(d.dir) == "Vector3" and type(d.distance) == "number" then -- a knockback: thrown back along dir
		local speed = 40
		push.VectorVelocity = Vector3.new(d.dir.X, 0, d.dir.Z).Unit * speed
		push.Parent = root
		task.delay(math.clamp(d.distance / speed, 0.05, 1), function()
			push:Destroy()
		end)
	elseif typeof(d.to) == "Vector3" and type(d.duration) == "number" then -- a vortex or Gravity: dragged to its middle
		push.Parent = root
		local stop = os.clock() + math.clamp(d.duration, 0, 3)
		task.spawn(function()
			while push.Parent and os.clock() < stop and root.Parent do
				local away = Vector3.new(d.to.X - root.Position.X, 0, d.to.Z - root.Position.Z)
				push.VectorVelocity = away.Magnitude > 1.5 and away.Unit * 15 or Vector3.zero
				task.wait()
			end
			push:Destroy()
		end)
	else
		push:Destroy()
	end
end

-- Handles the server's arena events. Returns whether the event was one of them.
function Arena.handle(kind, d)
	if kind == "shove" then
		shove(d)
	elseif kind == "arenaKill" then
		local killer, victim = d.killer, d.victim
		local function name(who)
			return who == player and "You" or (typeof(who) == "Instance" and who.DisplayName or "Someone")
		end
		if killer == player then
			feedLine(string.format("You defeated %s!", name(victim)), T.Gold)
			ctx.sound("unlock")
		elseif victim == player then
			feedLine(killer and string.format("%s defeated you", name(killer)) or "You fell", Color3.fromRGB(255, 120, 120))
		elseif killer then
			feedLine(string.format("%s defeated %s", name(killer), name(victim)), T.Text)
		else
			feedLine(string.format("%s fell", name(victim)), T.Muted)
		end
	elseif kind == "arenaNews" then
		feedLine(tostring(d.text), T.Muted)
	else
		return false
	end
	return true
end

---------------------------------------------------------------- the arena's moving decor

-- With workspace.StreamingEnabled the arena's parts (at x -3000) reach the client only when the player comes near, and
-- may leave again: the moving pieces are kept as they arrive (DescendantAdded) and dropped as they go, not scanned once.
local function addDecor(d)
	if d:IsA("Texture") and (d:GetAttribute("ScrollU") or d:GetAttribute("ScrollV")) then
		scrolling[d] = { d:GetAttribute("ScrollU") or 0, d:GetAttribute("ScrollV") or 0 }
	elseif d:IsA("ImageLabel") and d:GetAttribute("Spin") then
		spinning[d] = d:GetAttribute("Spin")
	elseif d:IsA("BasePart") and d:GetAttribute("Bob") then
		bobbing[d] = { d.CFrame, math.random() * math.pi * 2 } -- the server's place, where it bobs round
	end
end

local function dropDecor(d)
	scrolling[d], spinning[d], bobbing[d] = nil, nil, nil
end

local function collectDecor()
	local map = workspace:WaitForChild("Map")
	local folder = map:WaitForChild("Arena", 30)
	if not folder then
		return
	end
	folder.DescendantAdded:Connect(addDecor)
	folder.DescendantRemoving:Connect(dropDecor)
	for _, d in ipairs(folder:GetDescendants()) do
		addDecor(d)
	end
	decorReady = true
end

local function nearArena()
	if inArena() then
		return true
	end
	local a = CastZones.arena()
	local d = a and CastZones.arenaDistance(workspace.CurrentCamera.CFrame.Position)
	return d ~= nil and d < a.radius + 200
end

---------------------------------------------------------------- lifecycle

function Arena.init(context)
	ctx = context
	gui = UI.new("ScreenGui", { Name = "SpellsmithArena", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 6, Enabled = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, player.PlayerGui)
	-- the slots in a centred row, and the kill feed under it, scaled together
	top = UI.new("Frame", { Name = "Top", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(0, SLOT_H + 110) }, gui)
	barScale = UI.new("UIScale", {}, top)
	bar = UI.new("Frame", { Name = "Players", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, SLOT_H) }, top)
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, GAP), SortOrder = Enum.SortOrder.LayoutOrder }, bar)
	feed = UI.new("Frame", { Name = "Feed", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(0, SLOT_H + 8),
		Size = UDim2.fromOffset(520, 100) }, top)
	UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, HorizontalAlignment = Enum.HorizontalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, feed)
	buildPanel(gui)
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	rescale()

	local function watch(p)
		for _, key in ipairs({ "Arena", "ArenaKills" }) do
			p:GetAttributeChangedSignal(key):Connect(refreshSlots)
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do
		watch(p)
	end
	Players.PlayerAdded:Connect(watch)
	Players.PlayerRemoving:Connect(function(p)
		task.defer(refreshSlots)
		if slots[p] then
			slots[p].holder:Destroy()
			slots[p] = nil
		end
	end)
	player:GetAttributeChangedSignal("Arena"):Connect(function()
		setShown(inArena())
	end)
	setShown(inArena())
	task.spawn(collectDecor)
end

local slow = 0
local clock = 0
function Arena.update(dt)
	slow += dt
	if slow >= 0.2 and gui and gui.Enabled then
		slow = 0
		refreshHealth()
		refreshPanel()
	end
	if not decorReady or not nearArena() then
		return
	end
	clock += dt
	for tex, s in pairs(scrolling) do
		if s[1] ~= 0 then
			tex.OffsetStudsU = (tex.OffsetStudsU + s[1] * dt) % tex.StudsPerTileU
		end
		if s[2] ~= 0 then
			tex.OffsetStudsV = (tex.OffsetStudsV - s[2] * dt) % tex.StudsPerTileV
		end
	end
	for image, speed in pairs(spinning) do
		image.Rotation = (image.Rotation + speed * dt) % 360
	end
	for part, b in pairs(bobbing) do
		part.CFrame = b[1] * CFrame.new(0, math.sin(clock * 0.9 + b[2]) * 1.6, 0) * CFrame.Angles(0, clock * 0.4 + b[2], 0)
	end
end

return Arena
