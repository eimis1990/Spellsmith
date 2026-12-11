-- The tutorial's arrows (wiki/concepts/onboarding.md): a line of gold chevrons that starts at the player, floats
-- at waist height along the lobby's paths to the place a new player should go, and flows that way; a bobbing
-- arrow hovers over the place itself. Step "wand" leads to Wands & Staffs, step "rune" to the Spells Market, step
-- "train" to the training ground's dummy, step "portal" to the mission portal; "forge" (the HUD's Spellbook button shows
-- the way) and "done" show nothing. Only this player sees them.
--
-- The line is beams. A fixed chain of them follows the route; one more, the lead, runs from the player to the
-- route just ahead of them, and the chain behind that point is switched off, so the line always begins at the
-- player and shortens as they walk.
local Players = game:GetService("Players")
local Images = require(script.Parent:WaitForChild("UIAssets")).Images

local Guide = {}
local player = Players.LocalPlayer

local SPACING = 4 -- studs between the route's points, and the length of one chevron
local HEIGHT = 2.6 -- the line floats this far above the ground: about waist height
local GOLD = Color3.fromRGB(255, 214, 110)
-- Each step: the route to walk (x, z on the lobby's ground, in the direction of travel), where the arrow hovers,
-- and what it says. The coordinates follow studio/build_map.luau: the spawn at (24, 64) on the loam ground east of the
-- training ground, the bridge and main path along x = 0, the crossroads at (0, -8), the markets' paths east to Wands &
-- Staffs and west to the Spells Market, the gate's stairs north, and the square training ground at (-36.5, 64), whose
-- gap in its east fence (x -14, z 58.5 to 69.5) faces the spawn.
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
		route = { { -34, -8 }, { 0, -8 }, { 0, 36 }, { -6, 56 }, { -13, 64 }, { -26, 64 } }, -- in through the gap, onto the lawn
		marker = Vector3.new(-36.5, 10, 64),
		text = "Training dummy",
	},
	portal = {
		route = { { -26, 64 }, { -13, 64 }, { -6, 56 }, { 0, 36 }, { 0, -8 }, { 0, -18 } }, -- to the foot of the gate's stairs
		marker = Vector3.new(0, 15.5, -29),
		text = "Mission portal",
	},
}

local holder, marker, lead = nil, nil, nil
local points, beams = {}, {} -- the route's attachments, and beams[i] from points[i] to points[i + 1]
local first = 0 -- the route point the lead beam runs to; the chain before it is off
local current = nil -- the STEPS entry on show

-- Rounds a polyline's corners (two passes of corner cutting), then steps along it every SPACING studs.
local function sample(route)
	local line = {}
	for _, p in ipairs(route) do
		table.insert(line, Vector2.new(p[1], p[2]))
	end
	for _ = 1, 2 do
		local cut = { line[1] }
		for i = 1, #line - 1 do
			local a, b = line[i], line[i + 1]
			if i > 1 then
				table.insert(cut, a:Lerp(b, 0.25))
			end
			if i < #line - 1 then
				table.insert(cut, a:Lerp(b, 0.75))
			end
		end
		table.insert(cut, line[#line])
		line = cut
	end
	local out, carry = { line[1] }, 0
	for i = 1, #line - 1 do
		local a, b = line[i], line[i + 1]
		local length = (b - a).Magnitude
		local at = SPACING - carry
		while at <= length do
			table.insert(out, a:Lerp(b, at / length))
			at += SPACING
		end
		carry = length - (at - SPACING)
	end
	return out
end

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
	for i, p in ipairs(sample(step.route)) do
		local hit = workspace:Raycast(Vector3.new(p.X, 13, p.Y), Vector3.new(0, -20, 0), params)
		local attachment = Instance.new("Attachment")
		attachment.Position = Vector3.new(p.X, (hit and hit.Position.Y or 0) + HEIGHT, p.Y)
		attachment.Parent = holder
		points[i] = attachment
		if i > 1 then
			beams[i - 1] = chevrons(points[i - 1], attachment)
		end
	end
	lead = chevrons(points[1], points[1]) -- Guide.update ties its ends to the player and the route
	lead.Enabled = false

	local anchor = holder:Clone() -- an invisible part of its own for the arrow to hover on
	anchor:ClearAllChildren()
	anchor.Name = "MarkerAnchor"
	anchor.Position = step.marker
	anchor.Parent = holder
	marker = Instance.new("BillboardGui")
	marker.Name = "Marker"
	marker.Size = UDim2.fromOffset(150, 104)
	marker.AlwaysOnTop = true -- seen from the spawn, through the trees and the stall's awning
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
	if step == current then
		return
	end
	current = step
	clear()
	if step then
		task.spawn(build, step)
	end
end

-- Every frame: the arrow bobs, and the line is tied to the player. The lead beam runs from the player's waist to
-- the route point after the one nearest to them; the route before that point is switched off.
function Guide.update()
	if not marker then
		return
	end
	marker.StudsOffset = Vector3.new(0, 0.7 * math.sin(os.clock() * 3.2), 0)

	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		lead.Enabled = false
		return
	end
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

	local nearest, best = 1, math.huge
	for i, point in ipairs(points) do
		local offset = point.Position - root.Position
		local distance = offset.X * offset.X + offset.Z * offset.Z
		if distance < best then
			nearest, best = i, distance
		end
	end
	local ahead = math.min(nearest + 1, #points)
	if ahead ~= first then
		first = ahead
		lead.Attachment0 = points[ahead]
		for i, beam in ipairs(beams) do
			beam.Enabled = i >= ahead
		end
	end
	-- at the very end of the route there is nothing left to point along: the hovering arrow takes over
	lead.Enabled = not (nearest == #points and best < 9)
end

return Guide
