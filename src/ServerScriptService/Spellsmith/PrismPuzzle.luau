-- The Prism Seal (wiki/entities/mission-3-map.md): Mission 3's puzzle in the courtyard of the Ancient Runic Gate. A
-- source crystal shines a beam of light across the floor; three crystal prisms on pedestals turn 45 degrees at each
-- press of E, and each reflects the beam like a mirror standing along its face. Turned right, the three carry the light
-- across the courtyard onto the rune seal on the Crystal Caverns' door, which breaks and lets players through to the
-- third Golden Key. The server traces the beam and draws it, so everyone sees the same light; it is set up afresh, in
-- a random wrong position, at the start of every run.
--
-- The map (studio/build_mission3.luau) holds Map.Mission3.PrismPuzzle: Source (a part, attribute Dir: the beam's
-- direction), Prisms (models with a part Crystal, a prompt, and attributes Turn 0..3 and Tint), Receiver (a part on
-- the door: the beam must reach it), Seal (a model whose Wall blocks the doorway; its other parts fade when it breaks)
-- and Tablet (a stone with a prompt that explains the puzzle).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Puzzle = {}

local BEAM_LENGTH = 220 -- studs a beam may travel before it fades out
local HIT = 2.2 -- studs from a prism's or the receiver's centre that a beam still strikes it
local SOURCE_TINT = Color3.fromRGB(200, 240, 255)

local state = nil -- { folder, solved, beams = Folder, onSolved }
local wired = {} -- [ProximityPrompt] = true

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- The line a prism's mirror stands along, flat: Turn 0 lies east-west, each turn adds 45 degrees.
local function mirrorLine(prism)
	local a = math.rad(45 * (prism:GetAttribute("Turn") or 0))
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

local function crystalCFrame(prism)
	local base = prism:GetAttribute("CrystalAt")
	local line = mirrorLine(prism)
	return CFrame.lookAt(base, base + line) -- the plate's long side (Z) along the mirror's line
end

local function beamPart(a, b, color, width)
	local length = (b - a).Magnitude
	if length < 0.05 then
		return
	end
	local p = Instance.new("Part")
	p.Name = "Beam"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.15
	p.Size = Vector3.new(width, width, length)
	p.CFrame = CFrame.lookAt(a:Lerp(b, 0.5), b)
	p.Parent = state.beams
	local glow = p:Clone()
	glow.Name = "BeamGlow"
	glow.Size = Vector3.new(width * 2.6, width * 2.6, length)
	glow.Transparency = 0.78
	glow.Parent = state.beams
	return p
end

-- Traces the beam from the source and draws it. Returns true when it reaches the receiver.
local function trace()
	local folder = state.folder
	state.beams:ClearAllChildren()
	local source, receiver = folder.Source, folder.Receiver
	local prisms = folder.Prisms:GetChildren()
	-- the seal's own wall stands just behind the receiver: the beam reaches the receiver through it; players and enemies
	-- standing in the light do not stop it
	local skip = { state.beams, folder.Prisms, folder.Source, folder.Receiver, folder:FindFirstChild("Seal"),
		folder:FindFirstChild("Tablet"), workspace:FindFirstChild("Enemies") }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(skip, player.Character)
		end
	end
	params.FilterDescendantsInstances = skip
	local pos = source.Position
	local dir = flat(source:GetAttribute("Dir")).Unit
	local color = SOURCE_TINT
	local lit = {}
	for _ = 1, 8 do
		-- the nearest prism or the receiver ahead of the beam, on its line
		local best, bestT = nil, BEAM_LENGTH
		for _, prism in prisms do
			local at = prism:GetAttribute("CrystalAt")
			local t = flat(at - pos):Dot(dir)
			if t > 1 and t < bestT and (flat(at - pos) - dir * t).Magnitude <= HIT then
				best, bestT = prism, t
			end
		end
		local rt = flat(receiver.Position - pos):Dot(dir)
		local hitsReceiver = rt > 1 and rt < bestT and (flat(receiver.Position - pos) - dir * rt).Magnitude <= HIT * 1.5
		local reach = hitsReceiver and rt or bestT
		local wall = workspace:Raycast(pos, dir * reach, params) -- a wall in between stops it
		if wall then
			beamPart(pos, wall.Position, color, 0.45)
			break
		end
		if hitsReceiver then
			beamPart(pos, pos + dir * rt, color, 0.45)
			return true, lit
		end
		if not best then
			beamPart(pos, pos + dir * BEAM_LENGTH, color, 0.45)
			break
		end
		local at = best:GetAttribute("CrystalAt")
		local into = Vector3.new(at.X, pos.Y, at.Z)
		beamPart(pos, into, color, 0.45)
		lit[best] = true
		-- reflected about the mirror's line: d' = 2 (d . u) u - d; a mirror across the beam sends it back and stops it
		local u = mirrorLine(best)
		local out = u * (2 * dir:Dot(u)) - dir
		if out:Dot(dir) < -0.9 then
			break
		end
		pos, dir = into, flat(out).Unit
		color = best:GetAttribute("Tint") or color
	end
	return false, lit
end

local function glowPrisms(lit)
	for _, prism in state.folder.Prisms:GetChildren() do
		local crystal = prism:FindFirstChild("Crystal")
		local light = crystal and crystal:FindFirstChildWhichIsA("PointLight")
		if crystal then
			crystal.Transparency = lit[prism] and 0.05 or 0.3
		end
		if light then
			light.Enabled = lit[prism] == true
		end
	end
end

local function breakSeal(animate)
	local seal = state.folder:FindFirstChild("Seal")
	if not seal then
		return
	end
	for _, d in seal:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Name == "Wall" then
				d.CanCollide, d.CanQuery = false, false
			elseif animate then
				TweenService:Create(d, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Transparency = 1, Size = d.Size * 1.4,
				}):Play()
			else
				d.Transparency = 1
			end
		elseif d:IsA("PointLight") or d:IsA("ParticleEmitter") then
			d.Enabled = false
		end
	end
end

local function closeSeal()
	local seal = state.folder:FindFirstChild("Seal")
	if not seal then
		return
	end
	for _, d in seal:GetDescendants() do
		if d:IsA("BasePart") then
			if d.Name == "Wall" then
				d.CanCollide, d.CanQuery = true, true
			else
				local size, alpha = d:GetAttribute("BaseSize"), d:GetAttribute("BaseAlpha")
				if size == nil then
					d:SetAttribute("BaseSize", d.Size)
					d:SetAttribute("BaseAlpha", d.Transparency)
					size, alpha = d.Size, d.Transparency
				end
				d.Size, d.Transparency = size, alpha
			end
		elseif d:IsA("PointLight") or d:IsA("ParticleEmitter") then
			d.Enabled = true
		end
	end
end

local function setPrompts(on)
	for _, prism in state.folder.Prisms:GetChildren() do
		local prompt = prism:FindFirstChildWhichIsA("ProximityPrompt", true)
		if prompt then
			prompt.Enabled = on
		end
	end
end

local function refresh(animate)
	local solved, lit = trace()
	glowPrisms(lit)
	if solved and not state.solved then
		state.solved = true
		setPrompts(false)
		breakSeal(animate)
		if state.onSolved then
			state.onSolved(state.folder.Receiver.Position)
		end
	end
end

-- Sets the puzzle up for a new run: every prism in a random position that is not its solution (attribute Solution),
-- the seal closed. folder: Map.Mission3.PrismPuzzle, or nil for a mission without one.
function Puzzle.reset(folder)
	if not folder then
		state = nil
		return
	end
	local beams = folder:FindFirstChild("Beams") or Instance.new("Folder")
	beams.Name = "Beams"
	beams.Parent = folder
	state = { folder = folder, solved = false, beams = beams, onSolved = state and state.onSolved }
	for _, prism in folder.Prisms:GetChildren() do
		local solution = prism:GetAttribute("Solution") or 0
		local turn = (solution + math.random(1, 3)) % 4
		prism:SetAttribute("Turn", turn)
		prism.Crystal.CFrame = crystalCFrame(prism)
	end
	closeSeal()
	setPrompts(true)
	refresh(false)
end

-- Connects the prisms' and the tablet's prompts once. allowed(player): whether this player may play it (on the run).
-- onSolved(pos): the seal broke. notify(player, text): a message to one player.
function Puzzle.wire(folder, allowed, onSolved, notify)
	if not folder then
		return
	end
	if state then
		state.onSolved = onSolved
	else
		state = { folder = folder, solved = false, beams = folder:FindFirstChild("Beams"), onSolved = onSolved }
	end
	for _, prism in folder.Prisms:GetChildren() do
		local prompt = prism:FindFirstChildWhichIsA("ProximityPrompt", true)
		if prompt and not wired[prompt] then
			wired[prompt] = true
			prompt.Triggered:Connect(function(player)
				if not state or state.solved or not allowed(player) then
					return
				end
				prism:SetAttribute("Turn", ((prism:GetAttribute("Turn") or 0) + 1) % 4)
				TweenService:Create(prism.Crystal, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
					CFrame = crystalCFrame(prism),
				}):Play()
				task.delay(0.36, function()
					if state and not state.solved then
						refresh(true)
					end
				end)
			end)
		end
	end
	local tablet = folder:FindFirstChild("Tablet")
	local read = tablet and tablet:FindFirstChildWhichIsA("ProximityPrompt", true)
	if read and not wired[read] then
		wired[read] = true
		read.Triggered:Connect(function(player)
			if allowed(player) then
				notify(player, if state and state.solved
					then "The Prism Seal is broken: the Crystal Caverns lie open to the east."
					else "\"Turn the three prisms (E) and carry the grotto's light to the sealed cavern door.\"")
			end
		end)
	end
end

function Puzzle.solved()
	return state ~= nil and state.solved
end

return Puzzle
