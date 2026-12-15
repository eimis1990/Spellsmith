-- The Cape Hall's floating presentations (wiki/entities/lobby.md, since 2026-12-14), all this client's own:
--   * over each shop plinth (tagged SpellsmithShopDisplay, its ShopTab and ShopItem attributes; CapeHall.luau places
--     them) the item's picture floats and bobs in a soft glow with sparkles, under its name and price (OWNED once
--     bought); E at it (a prompt made here) opens the Shop on its tab
--   * over the Rebirth Altar's bowl (AltarCore) the phoenix sigil stands as a two-sided medallion and turns about its
--     upright axis like a spinning coin, in a soft glow with rising sparks; a magic circle turns on the dais, and E
--     opens the Rebirth window
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Config"))
local UI = require(script.Parent.UIKit)
local ShopArt = require(script.Parent.ShopArt)
local MagicCircles = require(script.Parent.MagicCircles)
local T = UI.Theme

local Displays = {}

local player = Players.LocalPlayer
local ROBUX = utf8.char(0xE002)
local SPARKLES = "rbxasset://textures/particles/sparkles_main.dds"
local ctx
local shown = {} -- [plinth] = { gui, picture, price, offset, kind, entry }
local altar = nil -- { core, model, rim, plate, anchor, glow, circle, status, prompt }

local function entryOf(tab, item)
	if tab == "Passes" then
		return "pass", Config.pass(item)
	elseif tab == "Potions" then
		return "boost", Config.boost(item)
	end
	return "bundle", Config.bundle(item)
end

local function owned(kind, entry)
	local st = ctx.state
	if kind == "pass" then
		return table.find(st.passes or {}, entry.id) ~= nil
	elseif kind == "bundle" then
		return table.find(st.bundles or {}, entry.id) ~= nil
	end
	return false
end

local function setUp(plinth)
	if shown[plinth] then
		return
	end
	local top = plinth:FindFirstChild("Display", true)
	local tab, item = plinth:GetAttribute("ShopTab"), plinth:GetAttribute("ShopItem")
	local kind, entry = entryOf(tab, item)
	if not top or not entry then
		return
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "ShopDisplay"
	gui.Size = UDim2.fromOffset(170, 210)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0)
	gui.MaxDistance = 70
	gui.LightInfluence = 0
	gui.Adornee = top
	local glow = UI.image("glow_round", { Name = "Glow", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36),
		Size = UDim2.fromOffset(180, 180), ImageColor3 = if entry.tag then T.Gold else Color3.fromRGB(190, 140, 255), ImageTransparency = 0.35 }, gui)
	local picture = UI.new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, Image = ShopArt[entry.id] or "", AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromOffset(126, 126), ZIndex = 2 }, gui)
	UI.label({ Name = "ItemName", Position = UDim2.new(0, 0, 0, 142), Size = UDim2.new(1, 0, 0, 26), Text = entry.name, FontFace = T.Title, TextSize = 20,
		TextColor3 = T.GoldLight, ZIndex = 3 }, gui, 2)
	local price = UI.label({ Name = "Price", Position = UDim2.new(0, 0, 0, 168), Size = UDim2.new(1, 0, 0, 24), Text = "", FontFace = T.Heavy, TextSize = 19,
		TextColor3 = Color3.fromRGB(150, 236, 140), ZIndex = 3 }, gui, 2)
	if entry.tag then
		UI.label({ Name = "Tag", Position = UDim2.fromOffset(0, -2), Size = UDim2.new(1, 0, 0, 20), Text = entry.tag, FontFace = T.Heavy, TextSize = 15,
			TextColor3 = Color3.fromRGB(255, 120, 120), ZIndex = 3 }, gui, 2)
	end
	gui.Parent = top
	-- sparkles drifting up from the plinth
	local sparkle = Instance.new("ParticleEmitter")
	sparkle.Texture = SPARKLES
	sparkle.Rate = 4
	sparkle.Lifetime = NumberRange.new(1.2, 2)
	sparkle.Speed = NumberRange.new(0.6, 1.4)
	sparkle.SpreadAngle = Vector2.new(25, 25)
	sparkle.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.32), NumberSequenceKeypoint.new(1, 0) })
	sparkle.Color = ColorSequence.new(if entry.tag then T.Gold else Color3.fromRGB(210, 170, 255))
	sparkle.LightEmission = 1
	sparkle.LightInfluence = 0
	sparkle.Parent = top
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ShopPrompt"
	prompt.ActionText = "View"
	prompt.ObjectText = entry.name
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("ShopTab", tab)
	prompt.Parent = top
	CollectionService:AddTag(prompt, "SpellsmithShopPrompt")
	shown[plinth] = { gui = gui, picture = picture, glow = glow, price = price, offset = math.random() * 6, kind = kind, entry = entry, top = top }
	Displays.refresh()
end

-- The altar's medallion: a thin gold disc (its edge is what shows side-on) inside a clear plate that carries the sigil
-- on both faces, so it reads the same from either side as it turns. Until 2026-12-14 the sigil was a BillboardGui that
-- turned like a clock's hand, and its StudsOffsetWorldSpace, which is measured in the adornee's own axes, put it 4.6
-- studs to the side of the bowl (a cylinder lying on its side) instead of over it.
local SIGIL = 4.4 -- the sigil's picture across, in studs (the bowl's top is at 5.1; the sign stands 8.5 studs behind)
local SIGIL_UP = 2.75 -- the medallion's centre above the bowl's centre: it clears the bowl by a quarter stud
local function setUpAltar(core)
	if altar or not core then
		return
	end
	local model = Instance.new("Model")
	model.Name = "AltarSigil"
	local function part(name, size, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size
		p.Shape = shape or Enum.PartType.Block
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = model
		return p
	end
	local rim = part("Rim", Vector3.new(0.22, SIGIL * 0.7, SIGIL * 0.7), Enum.PartType.Cylinder) -- under the sigil's gold ring
	rim.Color = Color3.fromRGB(240, 178, 62)
	rim.Material = Enum.Material.Metal
	local plate = part("Plate", Vector3.new(0.26, SIGIL, SIGIL))
	plate.Transparency = 1
	for _, face in { Enum.NormalId.Right, Enum.NormalId.Left } do
		local surface = Instance.new("SurfaceGui")
		surface.Name = "Sigil" .. face.Name
		surface.Face = face
		surface.CanvasSize = Vector2.new(512, 512)
		surface.LightInfluence = 0
		surface.Brightness = 1.15
		surface.Parent = plate
		UI.new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, Image = ShopArt.sigil, Size = UDim2.fromScale(1, 1) }, surface)
	end
	local anchor = part("Anchor", Vector3.new(0.2, 0.2, 0.2)) -- does not turn: the glow, the sparks and the line of text hang on it
	anchor.Transparency = 1
	local glowGui = Instance.new("BillboardGui")
	glowGui.Name = "Glow"
	glowGui.Size = UDim2.fromScale(SIGIL * 1.9, SIGIL * 1.9) -- in studs, so it keeps its size against the medallion
	glowGui.StudsOffset = Vector3.new(0, 0, -1.6) -- behind the medallion, from wherever it is seen
	glowGui.MaxDistance = 220
	glowGui.LightInfluence = 0
	glowGui.Adornee = anchor
	local glow = UI.image("glow_round", { Size = UDim2.fromScale(1, 1), ImageColor3 = Color3.fromRGB(255, 200, 110), ImageTransparency = 0.4 }, glowGui)
	glowGui.Parent = anchor
	local gui = Instance.new("BillboardGui")
	gui.Name = "AltarStatus"
	gui.Size = UDim2.fromOffset(260, 30)
	gui.StudsOffset = Vector3.new(0, -(SIGIL_UP + 0.5), 2.4) -- in front of the bowl, towards whoever looks
	gui.MaxDistance = 90
	gui.LightInfluence = 0
	gui.Adornee = anchor
	local status = UI.label({ Size = UDim2.fromScale(1, 1), Text = "", FontFace = T.Heavy, TextSize = 20 }, gui, 2.5)
	gui.Parent = anchor
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = SPARKLES
	sparks.Rate = 7
	sparks.Lifetime = NumberRange.new(1.2, 2.2)
	sparks.Speed = NumberRange.new(0.8, 1.8)
	sparks.SpreadAngle = Vector2.new(40, 40)
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.4), NumberSequenceKeypoint.new(1, 0) })
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 214, 120), Color3.fromRGB(230, 170, 255))
	sparks.LightEmission = 1
	sparks.LightInfluence = 0
	sparks.Parent = anchor
	model.Parent = workspace
	local circle = MagicCircles.new("dawn")
	circle:paint(Color3.fromRGB(255, 200, 100), Color3.fromRGB(220, 160, 255), 0.15)
	circle:show(core)
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "RebirthPrompt"
	prompt.ActionText = "Rebirth"
	prompt.ObjectText = "Rebirth Altar"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt.Parent = core
	CollectionService:AddTag(prompt, "SpellsmithRebirthPrompt")
	altar = { core = core, model = model, rim = rim, plate = plate, anchor = anchor, glow = glow, circle = circle, status = status, prompt = prompt }
	Displays.refresh()
end

-- The state changed: the prices say OWNED, the altar says whether a rebirth is ready.
function Displays.refresh()
	if not ctx then
		return
	end
	for _, d in shown do
		local own = owned(d.kind, d.entry)
		d.price.Text = if own then "OWNED" else ROBUX .. " " .. d.entry.robux
		d.price.TextColor3 = if own then T.Lilac else Color3.fromRGB(150, 236, 140)
	end
	if altar then
		local st = ctx.state
		local need = st.rebirthLevel
		if not need then
			altar.status.Text, altar.status.TextColor3 = "The highest rebirth", T.Lilac
		elseif (st.level or 1) >= need then
			altar.status.Text, altar.status.TextColor3 = "READY! Press E", Color3.fromRGB(150, 236, 140)
		else
			altar.status.Text, altar.status.TextColor3 = string.format("Level %d / %d", st.level or 1, need), Color3.fromRGB(255, 200, 150)
		end
	end
end

function Displays.start(context)
	ctx = context
	CollectionService:GetInstanceAddedSignal("SpellsmithShopDisplay"):Connect(setUp)
	for _, plinth in CollectionService:GetTagged("SpellsmithShopDisplay") do
		setUp(plinth)
	end
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if CollectionService:HasTag(prompt, "SpellsmithShopPrompt") then
			ctx.openShop(prompt:GetAttribute("ShopTab"))
		elseif CollectionService:HasTag(prompt, "SpellsmithRebirthPrompt") then
			ctx.openRebirth()
		end
	end)
	local retry = 0
	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		if now > retry then -- the hall streams in: look for what has not arrived yet
			retry = now + 1
			for _, plinth in CollectionService:GetTagged("SpellsmithShopDisplay") do
				if not shown[plinth] then
					setUp(plinth)
				end
			end
			if not altar then
				local lobby = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Lobby")
				local hall = lobby and lobby:FindFirstChild("CapeHall")
				local core = hall and hall:FindFirstChild("AltarCore", true)
				if core then
					setUpAltar(core)
				end
			end
		end
		for plinth, d in shown do
			if not plinth.Parent then
				shown[plinth] = nil
			else
				local t = now + d.offset
				d.gui.StudsOffsetWorldSpace = Vector3.new(0, 3.4 + 0.25 * math.sin(t * 1.4), 0)
				d.picture.Rotation = 4 * math.sin(t * 0.9)
				d.glow.ImageTransparency = 0.35 + 0.15 * math.sin(t * 2.1)
			end
		end
		if altar then
			if not altar.core.Parent then
				altar.circle:destroy()
				altar.model:Destroy()
				altar = nil
			else
				-- one turn about the upright axis every 4 s, like a coin spun on a table, bobbing a little over the bowl
				local at = altar.core.Position + Vector3.new(0, SIGIL_UP + 0.14 * math.sin(now * 1.3), 0)
				local turn = CFrame.new(at) * CFrame.Angles(0, (now * math.pi / 2) % (2 * math.pi), 0)
				altar.rim.CFrame = turn
				altar.plate.CFrame = turn
				altar.anchor.CFrame = CFrame.new(at)
				altar.glow.ImageTransparency = 0.4 + 0.15 * math.sin(now * 1.7)
				altar.circle:place(altar.core.Position + Vector3.new(0, -2.98, 0), 11) -- on the dais's top step (1.8 up), round the pedestal
				altar.circle:step(dt)
			end
		end
	end)
end

return Displays
