-- The tutorial's arrows (wiki/concepts/onboarding.md): a trail of gold chevrons flowing along the lobby's paths and
-- a bobbing arrow over the place to go. Step "wand" leads a new player from the spawn circle to Wands & Staffs;
-- step "portal" leads from there, and from the spawn, to the mission portal; "done" shows nothing. Only this
-- player sees them. The trail is beams lying on the ground: no per-part animation, the texture scrolls by itself.
local Images = require(script.Parent:WaitForChild("UIAssets")).Images

local Guide = {}

local SPACING = 4 -- studs between chevrons
local GOLD = Color3.fromRGB(255, 214, 110)
-- Each step: the polylines to walk (x, z on the lobby's ground, in the direction of travel), where the arrow
-- hovers, and what it says. The coordinates follow studio/build_map.luau: the spawn at (0, 58), the bridge and
-- main path along x = 0, the crossroads at (0, -8), the market's path east to its counter, the gate's stairs north.
-- A trail from the spawn starts beside it and curves onto the path: straight ahead of a new player, their own
-- character would hide it from the camera behind them.
local STEPS = {
	wand = {
		paths = { { { 5, 53 }, { 3, 44 }, { 0, 33 }, { 0, -8 }, { 34, -8 } } },
		marker = Vector3.new(39.5, 8.4, -6.5),
		text = "Wands & Staffs",
	},
	portal = {
		paths = { { { 34, -8 }, { 0, -8 }, { 0, -18 } }, { { 5, 53 }, { 3, 44 }, { 0, 33 }, { 0, -1 } } }, -- to the foot of the gate's stairs
		marker = Vector3.new(0, 15.5, -29),
		text = "Mission portal",
	},
}

local holder, marker, beams = nil, nil, {}
local current = nil -- the STEPS entry on show

-- Rounds a polyline's corners (two passes of corner cutting), then steps along it every SPACING studs.
local function sample(points)
	local line = {}
	for _, p in ipairs(points) do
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

local function clear()
	if holder then
		holder:Destroy()
	end
	holder, marker = nil, nil
	table.clear(beams)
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

	-- the trail lies on whatever the path crosses (the bridge's deck, the gate's stairs): each point is dropped
	-- onto the map from above head height, below the market's awning and the gate's arch
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { map }
	for _, path in ipairs(step.paths) do
		local last
		local points = sample(path)
		for i, p in ipairs(points) do
			local hit = workspace:Raycast(Vector3.new(p.X, 13, p.Y), Vector3.new(0, -20, 0), params)
			local along = ((points[i + 1] or p) - (points[i - 1] or p)).Unit
			local dir = Vector3.new(along.X, 0, along.Y)
			local attachment = Instance.new("Attachment")
			-- a beam that does not face the camera is as wide as its attachments' Y axes: with X along the path
			-- and Y across it, it lies on the ground
			attachment.CFrame = CFrame.fromMatrix(Vector3.new(p.X, (hit and hit.Position.Y or 0) + 0.3, p.Y),
				dir, Vector3.yAxis:Cross(dir))
			attachment.Parent = holder
			if last then
				local beam = Instance.new("Beam")
				beam.Attachment0, beam.Attachment1 = attachment, last -- the texture's top, the chevron's tip, is at Attachment0
				beam.Texture = Images.guide_chevron.id
				beam.TextureMode = Enum.TextureMode.Stretch
				beam.TextureLength = 1 -- one chevron a segment
				-- In Stretch mode the speed is in texture lengths a second, and a positive one runs the texture from
				-- Attachment0 to Attachment1: back towards the player. Negative runs it the way the chevrons point.
				beam.TextureSpeed = -2 -- two chevrons a second: 8 studs a second, away from the player
				beam.Width0, beam.Width1 = 4.2, 4.2
				beam.FaceCamera = false -- flat on the ground
				beam.Segments = 1
				beam.Color = ColorSequence.new(GOLD)
				beam.LightEmission = 0.5
				beam.LightInfluence = 0
				beam.Parent = holder
				table.insert(beams, beam)
			end
			last = attachment
		end
	end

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

-- Shows the arrows for a tutorial step: "wand", "portal", or anything else for none.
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

-- Every frame: the arrow bobs, and a wave of light runs down the trail.
function Guide.update()
	if not marker then
		return
	end
	local t = os.clock()
	marker.StudsOffset = Vector3.new(0, 0.7 * math.sin(t * 3.2), 0)
	for i, beam in ipairs(beams) do
		beam.Transparency = NumberSequence.new(0.18 + 0.18 * math.sin(i * 0.7 - t * 4))
	end
end

return Guide
