-- The tutorial's arrows (wiki/concepts/onboarding.md): a line of gold chevrons that starts at the player, floats
-- at waist height along the lobby's paths to the place a new player should go, and flows that way; a bobbing
-- arrow hovers over the place itself. Step "wand" leads to Wands & Staffs, step "rune" to the Spells Market, step
-- "train" to the training ground's dummy, step "portal" to the mission portal; "forge" (the HUD's Spellbook button shows
-- the way) and "done" show nothing. Only this player sees them.
--
-- The line is one beam of chevrons, straight from the player's waist to the place, the shortest way, redrawn every
-- frame as they move (since 2026-12-11, at the owner's request: a fixed route along the paths broke up into odd bends
-- when the player strayed from it). Near the place the line goes and the hovering arrow takes over.
--
-- Since 2026-12-12 the hovering arrow shows at once, but the line only when the player needs it: after
-- Config.LineDelay seconds in which they have not come closer to the place (standing still, or walking off). A player
-- who heads there on their own never sees it. Once shown it stays until they arrive or the step changes. A step with
-- noLine (a contextual introduction, Tutorial.luau) only ever shows the hovering arrow.
local Players = game:GetService("Players")
local Images = require(script.Parent:WaitForChild("UIAssets")).Images
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Spellsmith"):WaitForChild("Config"))

local Guide = {}
local player = Players.LocalPlayer

local SPACING = 4 -- studs: the length of one chevron
local HEIGHT = 2.6 -- the line floats this far above the ground: about waist height
local GOLD = Color3.fromRGB(255, 214, 110)
local MARKER_W, MARKER_H = 150, 104 -- the hovering arrow and its label, in pixels on screen
-- Each step: where the line leads (the last point of `route`, x and z on the lobby's ground; the earlier points are
-- the walk it used to follow, kept for reference), where the arrow hovers, and what it says. The coordinates follow studio/build_map.luau: the spawn at (24, 64) on the loam ground east of the
-- training wing, the bridge and main path along x = 0, the crossroads at (0, -8), the markets' paths east to Wands &
-- Staffs and west to the Spells Market, the gate's stairs north, and the first of the wing's four training grounds,
-- centred at (-48.5, 64), whose gate in its south fence (x -54.2 to -42.8, z 86.5) opens onto the training lane (z 96)
-- that runs west from the spawn ground.
local STEPS = {
	wand = {
		route = { { 16, 54 }, { 0, 38 }, { 0, -8 }, { 34, -8 } },
		marker = Vector3.new(39.5, 8.4, -6.5),
		text = "Wands & Staffs",
	},
	rune = { -- the wand's way, left at the crossroads; the arrow hovers over the Spell Merchant (x -43.3, z -8)
		route = { { 16, 54 }, { 0, 38 }, { 0, -8 }, { -34, -8 } },
		marker = Vector3.new(-39.5, 8.4, -8),
		text = "Spells Market",
	},
	train = { -- from the Spells Market, where the forge step usually ends
		route = { { -34, -8 }, { 0, -8 }, { 0, 36 }, { -8, 92 }, { -48.5, 92 }, { -48.5, 80 } }, -- in through the gate, onto the lawn
		marker = Vector3.new(-48.5, 10, 64),
		text = "Training dummy",
	},
	portal = {
		route = { { -48.5, 80 }, { -48.5, 92 }, { -8, 92 }, { 0, 36 }, { 0, -8 }, { 0, -18 } }, -- to the foot of the gate's stairs
		marker = Vector3.new(0, 15.5, -29),
		text = "Mission portal",
	},
}

local holder, marker, lead = nil, nil, nil
local points, beams = {}, {} -- the route's attachments, and beams[i] from points[i] to points[i + 1]
local first = 0 -- the route point the lead beam runs to; the chain before it is off
local current = nil -- the STEPS entry on show
local custom = false -- a step shown by Guide.show (Tutorial.luau's own places): the lobby tutorial's steps wait
local tutorialStep = nil -- the lobby tutorial's step, kept while a place of Guide.show's is up, to come back to
local closest, progressAt, lineOn = math.huge, 0, false -- the nearest the player has come, when, and the line's state
local GETTING_CLOSER = 3 -- studs nearer than the closest so far that count as heading there
local grounded = false -- the line's far end has found the ground under it
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include

-- A beam of chevrons from behind to ahead. The texture's top, the chevron's tip, is at Attachment0, so that is the
-- end ahead; a negative speed runs the texture from Attachment1 to Attachment0, the way the chevrons point.
local function chevrons(behind, ahead)
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = ahead, behind
	beam.Texture = Images.guide_chevron.id
	beam.TextureMode = Enum.TextureMode.Wrap -- one chevron every TextureLength studs, however long the beam is
	beam.TextureLength = SPACING
	beam.TextureSpeed = -2 -- chevrons a second: 8 studs a second
	beam.Width0, beam.Width1 = 2.8, 2.8
	beam.FaceCamera = true -- a floating line is seen from every side
	beam.Segments = 1
	beam.Color = ColorSequence.new(GOLD)
	beam.Transparency = NumberSequence.new(0.08)
	beam.LightEmission = 0.5
	beam.LightInfluence = 0
	beam.Parent = holder
	return beam
end

local function clear()
	if holder then
		holder:Destroy()
	end
	holder, marker, lead = nil, nil, nil
	table.clear(points)
	table.clear(beams)
	first = 0
	closest, progressAt, lineOn = math.huge, os.clock(), false
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local start = root and root:FindFirstChild("GuideStart")
	if start then
		start:Destroy()
	end
end

local function build(step)
	local map = workspace:WaitForChild("Map") -- may wait on a slow join
	if current ~= step then
		return -- the step changed meanwhile
	end
	holder = Instance.new("Part")
	holder.Name = "GuideArrows"
	holder.Anchored = true
	holder.Transparency = 1
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Size = Vector3.one
	holder.CFrame = CFrame.identity

	-- the line floats over whatever the path crosses (the bridge's deck): each point is dropped onto the map from
	-- above head height, below the market's awning and the gate's arch
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { map }
	local goal = step.route[#step.route]
	local top = step.rayFrom or 13 -- under the lobby's awnings and arches; a place of Tutorial.luau's says its own
	local hit = workspace:Raycast(Vector3.new(goal[1], top, goal[2]), Vector3.new(0, -40, 0), params)
	local attachment = Instance.new("Attachment")
	attachment.Position = Vector3.new(goal[1], (hit and hit.Position.Y or 0) + HEIGHT, goal[2])
	grounded = hit ~= nil -- the ground there may not have streamed in yet: Guide.update tries again
	attachment.Parent = holder
	points[1] = attachment
	lead = chevrons(attachment, attachment) -- Guide.update ties its far end to the player
	lead.Enabled = false

	local anchor = holder:Clone() -- an invisible part of its own for the arrow to hover on
	anchor:ClearAllChildren()
	anchor.Name = "MarkerAnchor"
	anchor.Position = step.marker
	anchor.Parent = holder
	marker = Instance.new("BillboardGui")
	marker.Name = "Marker"
	marker.Size = UDim2.fromOffset(MARKER_W, MARKER_H)
	marker.AlwaysOnTop = true -- seen from the spawn, through the trees and the stall's awning; never over the player (placeMarker)
	marker.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.new(1, 0, 0, 30)
	label.Font = Enum.Font.GothamBlack
	label.TextSize = 20
	label.Text = step.text
	label.TextColor3 = GOLD
	label.TextStrokeColor3 = Color3.fromRGB(36, 18, 52)
	label.TextStrokeTransparency = 0
	label.Parent = marker
	local arrow = Instance.new("ImageLabel")
	arrow.BackgroundTransparency = 1
	arrow.Image = Images.icon_arrow.id
	arrow.AnchorPoint = Vector2.new(0.5, 0)
	arrow.Position = UDim2.new(0.5, 0, 0, 32)
	arrow.Size = UDim2.fromOffset(70, 70)
	arrow.Parent = marker
	marker.Parent = anchor
	holder.Parent = workspace
end

-- Shows the arrows for a tutorial step: "wand", "rune", "train", "portal", or anything else for none.
function Guide.set(stepName)
	local step = STEPS[stepName]
	tutorialStep = step
	if custom then
		return
	end
	if step == current then
		return
	end
	current = step
	clear()
	if step then
		task.spawn(build, step)
	end
end

-- Shows a route of one's own, { route = { {x, z}, ... }, marker = Vector3, text = "...", noLine = true?, rayFrom = the
-- height to look down for the ground from? }, in place of
-- the tutorial's (Tutorial.luau: Mission 1's chests and gate, a shop worth a visit); nil takes it away and lets the
-- tutorial's steps show again.
function Guide.show(step)
	if step == current then
		return
	end
	custom = step ~= nil
	step = step or tutorialStep -- taken away: the tutorial's step, if any, shows again
	current = step
	clear()
	if step then
		task.spawn(build, step)
	end
end

-- The hovering arrow is never drawn over the player (since 2026-12-12: before, always on top, it covered the
-- character standing in front of it). While it is farther from the camera than the player, it is drawn in the world,
-- depth-tested, but slid along the camera's line of sight to just behind the player: the same place and size on screen,
-- in front of everything behind the player (the trees and awnings it must show through), behind the player. Nearer
-- than the player, it shows through everything as before.
local function placeMarker(char, bob)
	local camera = workspace.CurrentCamera
	local eye, look = camera.CFrame.Position, camera.CFrame.LookVector
	local point = marker.Parent.Position + Vector3.new(0, bob, 0)
	local depth = (point - eye):Dot(look)
	local frame, size = char:GetBoundingBox()
	-- the character's farthest point from the camera, along the line of sight
	local far = (frame.Position - eye):Dot(look) + math.abs(frame.RightVector:Dot(look)) * size.X / 2
		+ math.abs(frame.UpVector:Dot(look)) * size.Y / 2 + math.abs(frame.LookVector:Dot(look)) * size.Z / 2
	local behind = depth > far + 1
	if marker.AlwaysOnTop == behind then
		marker.AlwaysOnTop = not behind
	end
	if behind then
		local pulled = eye + (point - eye) * ((far + 1) / depth) -- the same ray from the eye, at the new depth
		marker.StudsOffsetWorldSpace = pulled - marker.Parent.Position
	else
		marker.StudsOffsetWorldSpace = Vector3.new(0, bob, 0)
	end
end

-- Every frame: the arrow bobs, and the line is tied to the player's waist and shown once they need it (above).
function Guide.update()
	if not marker then
		return
	end
	local bob = 0.7 * math.sin(os.clock() * 3.2)

	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		marker.AlwaysOnTop = true
		marker.StudsOffsetWorldSpace = Vector3.new(0, bob, 0)
		lead.Enabled = false
		return
	end
	placeMarker(player.Character, bob)
	local start = root:FindFirstChild("GuideStart")
	if not start then
		start = Instance.new("Attachment")
		start.Name = "GuideStart"
		start.Position = Vector3.new(0, -0.4, 0)
		start.Parent = root
	end
	if lead.Attachment1 ~= start then -- a new character, or a new step's lead beam
		lead.Attachment1 = start
	end

	if not grounded and current.route then -- the place's ground has streamed in since: the far end settles on it
		local goal = current.route[#current.route]
		groundParams.FilterDescendantsInstances = { workspace:FindFirstChild("Map") }
		local hit = workspace:Raycast(Vector3.new(goal[1], current.rayFrom or 13, goal[2]), Vector3.new(0, -40, 0), groundParams)
		if hit then
			grounded = true
			points[1].Position = Vector3.new(goal[1], hit.Position.Y + HEIGHT, goal[2])
		end
	end
	local offset = points[1].WorldPosition - root.Position
	lead.Attachment0 = points[1]
	local distance = math.sqrt(offset.X * offset.X + offset.Z * offset.Z)
	local now = os.clock()
	if distance < closest - GETTING_CLOSER or closest == math.huge then
		closest, progressAt = distance, now
	end
	if not lineOn and not current.noLine and now - progressAt >= Config.LineDelay then
		lineOn = true
	end
	-- close to the place there is nothing left to point along: the hovering arrow takes over
	lead.Enabled = lineOn and distance > 9
end

-- Whether the line of arrows is on show (for the checks in studio/check_casts.luau).
function Guide.lineShown()
	return lead ~= nil and lead.Enabled
end

return Guide
