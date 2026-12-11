-- Tidies Mission 1's map (Map.Mission1B, made in Studio) at the owner's request of 2026-12-11 (wiki/concepts/missions.md):
--   1. the path pieces (Map.Ground.Mission1B.Paths) lose their loose stones and boards: on the dirt and snow paths
--      every part under 4 studs across, as the lobby's paths did; on the cobble paths, whose surface is cobblestones
--      1.8 across, only the pebbles under 1.5;
--   2. the low stone walls along the near bank of the river in front of the Boss Gate (the two rows of "Stone Wall
--      16" at z -3179.2) move 2.9 studs south onto the line of the crystal lamps at the Rune Bridge's corners, and each
--      row gets a short piece so it runs into its lamp: wall, lamp and bridge in one line;
--   3. the gaps between the cliff walls and the Boss Gate's towers (x 2984 to 2987.5 and 3012.5 to 3016) are closed
--      with pieces of cliff wall, so the gate stands in the wall.
-- The short pieces are copies of a neighbouring wall cut to length on the world's x axis (whole parts outside the
-- span go; straight parts crossing its ends are shortened; turned parts stay only if their centre is inside), taken
-- from the middle of the copy so no end cap doubles up. Run in Studio, Edit mode. Run it once: it checks where the
-- walls stand and refuses to move them a second time.
local map = workspace.Map
local m1 = map.Mission1B
local log = {}

-- 1. paths
local removed = 0
for _, piece in ipairs(map.Ground.Mission1B.Paths:GetChildren()) do
	local loose = piece.Name:find("Cobble") and 1.5 or 4 -- cobblestones are the cobble path's surface
	for _, p in ipairs(piece:GetDescendants()) do
		if p:IsA("BasePart") and math.max(p.Size.X, p.Size.Z) < loose then
			p:Destroy()
			removed += 1
		end
	end
end
table.insert(log, "path parts removed: " .. removed)

-- a copy of `model` moved by `offset` and cut to world x from x0 to x1
local function cutCopy(model, offset, x0, x1, name)
	local copy = model:Clone()
	copy:PivotTo(model:GetPivot() + offset)
	for _, p in ipairs(copy:GetDescendants()) do
		if p:IsA("BasePart") then
			local cf, s = p.CFrame, p.Size
			local straight = math.abs(cf.RightVector.X) > 0.999 or math.abs(cf.LookVector.X) > 0.999 or math.abs(cf.UpVector.X) > 0.999
			local ex = (math.abs(cf.RightVector.X) * s.X + math.abs(cf.UpVector.X) * s.Y + math.abs(cf.LookVector.X) * s.Z) / 2
			local a, b = cf.X - ex, cf.X + ex
			if b <= x0 or a >= x1 then
				p:Destroy()
			elseif a < x0 or b > x1 then
				if straight then
					local na, nb = math.max(a, x0), math.min(b, x1)
					local scale = (nb - na) / (b - a)
					-- shrink the size along whichever local axis lies on world x, and re-centre
					local size = s
					if math.abs(cf.RightVector.X) > 0.999 then
						size = Vector3.new(s.X * scale, s.Y, s.Z)
					elseif math.abs(cf.LookVector.X) > 0.999 then
						size = Vector3.new(s.X, s.Y, s.Z * scale)
					else
						size = Vector3.new(s.X, s.Y * scale, s.Z)
					end
					p.Size = size
					p.CFrame = cf.Rotation + Vector3.new((na + nb) / 2, cf.Y, cf.Z)
				elseif cf.X < x0 or cf.X > x1 then
					p:Destroy()
				end
			end
		end
	end
	copy.Name = name or copy.Name
	copy.Parent = model.Parent
	return copy
end

local function find(name, x0, x1, z)
	for _, m in ipairs(m1.Structures:GetChildren()) do
		if m.Name == name and m:IsA("Model") then
			local cf, size = m:GetBoundingBox()
			if math.abs(cf.X - size.X / 2 - x0) < 0.2 and math.abs(cf.X + size.X / 2 - x1) < 0.2 and math.abs(cf.Z - z) < 0.3 then
				return m
			end
		end
	end
	return nil
end

-- 2. the near-bank walls by the Rune Bridge
local SHIFT = Vector3.new(0, 0, -2.9)
local moved = 0
for _, m in ipairs(m1.Structures:GetChildren()) do
	if m.Name == "Stone Wall 16" and m:IsA("Model") then
		local cf, size = m:GetBoundingBox()
		if math.abs(cf.Z - (-3179.2)) < 0.3 and cf.X > 2930 and cf.X < 3150 then
			m:PivotTo(m:GetPivot() + SHIFT)
			moved += 1
		end
	end
end
assert(moved > 0, "the near-bank walls are not at z -3179.2: already tidied?")
table.insert(log, "near-bank wall pieces moved onto the lamps' line: " .. moved)
local westInner = find("Stone Wall 16", 2972, 2988, -3182.1)
local eastInner = find("Stone Wall 16", 3012, 3028, -3182.1)
assert(westInner and eastInner, "the inner wall pieces by the bridge were not found")
cutCopy(westInner, Vector3.new(8, 0, 0), 2988, 2989.5, "Stone Wall Joint")
cutCopy(eastInner, Vector3.new(-8, 0, 0), 3010.5, 3012, "Stone Wall Joint")
table.insert(log, "wall joints to the bridge lamps: 2")

-- 3. the cliff walls up to the Boss Gate's towers
local westCliff = find("Cliff Wall 16", 2968, 2984, -3206.9)
local eastCliff = find("Cliff Wall 16", 3016, 3032, -3206.9)
assert(westCliff and eastCliff, "the cliff walls beside the Boss Gate were not found")
cutCopy(westCliff, Vector3.new(8, 0, 0), 2984, 2987.5, "Cliff Wall Joint")
cutCopy(eastCliff, Vector3.new(-8, 0, 0), 3012.5, 3016, "Cliff Wall Joint")
table.insert(log, "cliff wall joints to the gate towers: 2")

return table.concat(log, "\n")
