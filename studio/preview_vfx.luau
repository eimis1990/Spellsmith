-- Contact sheets of the effect library (wiki/entities/vfx-library.md). Run in Studio, Edit mode, through
-- `execute_luau`: lays the stages of one set out on a plate in front of the camera, one row per stage and one column
-- per k in KS, scaled and tinted as the client plays them, and plays the one-shots again every 1.5 s until it is run
-- with CLEAR = true. It returns a camera position and a point to look at, for the MCP's screen_capture.
-- ELEMENT: an element ("Fire"), "Status" or "Modifiers". STAGES: the stages or sets to show, by name (nil: all).
-- TINT: the element whose colours a Tint stage of the Status or Modifiers sets takes. HOLD: seconds after each replay
-- at which the one-shots stop still until the next, so a still catches that moment (nil: they play on). Meshes are
-- shown as they start.
local ELEMENT, STAGES, KS, CLEAR = "Fire", nil, { 0.5, 1, 2 }, false
local TINT, HOLD = "Fire", nil

local RS = game:GetService("ReplicatedStorage")
local old = workspace:FindFirstChild("VFXPreview")
if old then
	old:Destroy()
end
if CLEAR then
	return "cleared"
end

local copy = RS.Spellsmith:Clone() -- Studio caches a module's first require
copy.Parent = game:GetService("ServerStorage")
local loaded, Defs = pcall(require, copy.SpellDefinitions)
copy:Destroy()
assert(loaded, Defs)
local vfx = assert(RS:FindFirstChild("SpellsmithVFX"), "no SpellsmithVFX: run studio/build_vfx.luau")
local set = assert(vfx.Spells:FindFirstChild(ELEMENT) or vfx:FindFirstChild(ELEMENT), "no set " .. ELEMENT)
local tint = Defs.Elements[Defs.Elements[ELEMENT] and ELEMENT or TINT]

-- how far across each stage is drawn at k = 1 (the client's sizes: a burst's radius of 10, a strike's of 4, ...)
local ACROSS = { Cast = 4, Bolt = 3, Impact = 6, Burst = 20, Ground = 20, Vortex = 24, Strike = 8, Beam = 14, Wave = 12, Shards = 8, Gravity = 12, Siphon = 3, DrainWisp = 3 }
local BEAM = 12 -- studs of beam shown
local list = {}
for _, stage in set:GetChildren() do
	if not STAGES or table.find(STAGES, stage.Name) then
		table.insert(list, stage)
	end
end
table.sort(list, function(a, b)
	return a.Name < b.Name
end)

local root = Instance.new("Folder")
root.Name = "VFXPreview"
local function part(props)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.one
	for key, value in props do
		p[key] = value
	end
	p.Parent = root
	return p
end

local function scaled(seq, k)
	local points = {}
	for _, p in seq.Keypoints do
		table.insert(points, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k))
	end
	return NumberSequence.new(points)
end

local shots = {} -- one-shot emitters, played again by the loop below
-- As the client's dress(): children copied into the host, scaled by k, tinted, meshes at the host times their Offset.
local function dress(stage, host, k, only)
	local colors = stage:GetAttribute("Tint") and ColorSequence.new(tint.color2, tint.color)
	for _, child in stage:GetChildren() do
		if not (only and not child:GetAttribute(only)) and not child:IsA("Beam") and not child:IsA("Folder") then
			local c = child:Clone()
			local all = c:GetDescendants()
			table.insert(all, c)
			for _, d in all do
				if d:IsA("Attachment") then
					d.Position *= k
				elseif d:IsA("ParticleEmitter") then
					d.Size = scaled(d.Size, k)
					d.Speed = NumberRange.new(d.Speed.Min * k, d.Speed.Max * k)
					d.Acceleration *= k
					d.Color = colors or d.Color
					if d:GetAttribute("EmitCount") then
						table.insert(shots, d)
					end
				elseif d:IsA("PointLight") then
					d.Range *= k
				end
			end
			if c:IsA("BasePart") then
				local mesh = c:FindFirstChildOfClass("SpecialMesh")
				if mesh and mesh.MeshType == Enum.MeshType.FileMesh then
					mesh.Scale *= k
				else
					c.Size *= k
				end
				c.CFrame = host.CFrame * CFrame.new((c:GetAttribute("Offset") or Vector3.zero) * k) * c.CFrame.Rotation
				c.Color = colors and tint.color or c.Color
			end
			c.Parent = host
		end
	end
end

-- One stage at one k, standing on the plate at `at`.
local function show(stage, at, k)
	local volume = (stage:GetAttribute("Volume") or Vector3.one) * k
	local name = stage.Name
	if name == "Beam" then -- a beam BEAM studs long, k times as wide as its Body is drawn for
		local from, to = at + Vector3.new(-BEAM / 2, 2.5, 0), at + Vector3.new(BEAM / 2, 2.5, 0)
		local a, b = part({ CFrame = CFrame.new(from) }), part({ CFrame = CFrame.lookAt(to, to + Vector3.xAxis) })
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = a, b
		local body = stage.Body:Clone()
		body.Attachment0, body.Attachment1 = a0, a1
		body.Width0 *= k
		body.Width1 *= k
		body.Enabled = true
		body.Parent = a
		-- the client's charge ball, a small hot core inside the Muzzle
		local ball = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * math.max(1.05 * k, 0.5), CFrame = CFrame.new(from), Transparency = 0.5, Material = Enum.Material.Neon, Color = tint and tint.color or Color3.new(1, 1, 1) })
		dress(stage.Muzzle, ball, k)
		local line = stage.Line
		local across = (line:GetAttribute("Volume") or Vector3.one) * k
		local lp = part({ Size = Vector3.new(across.X, across.Y, BEAM), CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -BEAM / 2) })
		dress(line, lp, k)
		for _, e in lp:GetDescendants() do
			if e:IsA("ParticleEmitter") then
				e.Rate *= BEAM / (line:GetAttribute("Length") or 45)
			end
		end
		b.Size = (stage.End:GetAttribute("Volume") or Vector3.one) * k
		dress(stage.End, b, k)
	elseif name == "Wave" then
		local wall = part({ Size = volume, CFrame = CFrame.new(at + Vector3.new(0, volume.Y / 2, 0)), Transparency = stage:GetAttribute("Wall") or 1, Material = Enum.Material.Neon, Color = tint and tint.color or Color3.new(1, 1, 1) })
		dress(stage, wall, k)
	elseif name == "Bolt" or name == "Siphon" or name == "DrainWisp" then
		local ball = part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 0.94 * k, CFrame = CFrame.new(at + Vector3.new(0, 2.5, 0)), Transparency = name == "Bolt" and 0 or 1, Material = Enum.Material.Neon, Color = tint and tint.color:Lerp(Color3.new(1, 1, 1), 0.35) or Color3.new(1, 1, 1) })
		dress(stage, ball, k)
	elseif set.Name == "Status" then -- on an enemy's box
		dress(stage, part({ Size = volume, CFrame = CFrame.new(at + Vector3.new(0, volume.Y / 2, 0)) }), k)
	else -- a stage played at a point on the ground, as play() does (a burst one stud up)
		dress(stage, part({ Size = volume, CFrame = CFrame.new(at + Vector3.new(0, name == "Burst" and 1 or 0.2, 0)) }), k)
	end
end

local cam = workspace.CurrentCamera.CFrame
local ahead = Vector3.new(cam.LookVector.X, 0, cam.LookVector.Z).Unit
local right = ahead:Cross(Vector3.yAxis)
local kmax = math.max(table.unpack(KS))
local widest = 0
for _, stage in list do
	widest = math.max(widest, ACROSS[stage.Name] or 6)
end
local columns, width = {}, 0
for i, k in KS do
	columns[i] = width + (widest * k + 4) / 2
	width += widest * k + 4
end
local rows, depth = {}, 0
for i, stage in list do
	local d = (ACROSS[stage.Name] or 6) * kmax + 4
	rows[i] = depth + d / 2
	depth += d
end
local near = cam.Position + ahead * 16 - Vector3.new(0, 6, 0)
local plate = part({ Transparency = 0, Size = Vector3.new(width + 8, 1, depth + 8), Color = Color3.fromRGB(140, 150, 104), Material = Enum.Material.Grass })
plate.CFrame = CFrame.fromMatrix(near + ahead * (depth / 2) - Vector3.new(0, 0.5, 0), right, Vector3.yAxis)
for r, stage in list do
	for c, k in KS do
		show(stage, near + ahead * rows[r] + right * (columns[c] - width / 2), k)
	end
end
root.Parent = workspace

task.spawn(function()
	while root.Parent do
		for _, e in shots do
			e.TimeScale = 1
			task.delay(e:GetAttribute("EmitDelay") or 0, function()
				if e.Parent then
					e:Emit(e:GetAttribute("EmitCount"))
				end
			end)
		end
		if HOLD then
			task.wait(HOLD)
			for _, e in shots do
				e.TimeScale = 0
			end
		end
		task.wait(1.5 - (HOLD or 0))
	end
end)

local look = near + ahead * (depth / 2)
local eye = near - ahead * (depth * 0.35) + Vector3.new(0, depth * 0.45 + 6, 0)
local function v(p)
	return string.format("[%.1f, %.1f, %.1f]", p.X, p.Y, p.Z)
end
local names = {}
for _, stage in list do
	table.insert(names, stage.Name)
end
return string.format("%s: rows %s (near to far), columns k %s (left to right)\ncamera_position %s look_at_position %s",
	ELEMENT, table.concat(names, ", "), table.concat(KS, ", "), v(eye), v(look))
