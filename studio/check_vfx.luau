-- Checks the effect library ReplicatedStorage.SpellsmithVFX, built by studio/build_vfx.luau, against its stage format
-- (wiki/entities/vfx-library.md). Run in Studio, Edit mode, through `execute_luau`; it changes nothing. Returns
-- "ok: vfx library" or one line per problem, then notes: a stage of 2026-12-08 over a daylight cap or a budget keeps
-- the look it was tuned to by eye then, and is noted rather than failed (ruling R5).
-- ONLY = nil checks the whole library; a list of set names checks only those sets: an element's set of stages
-- (Spells.<element>), a Status set or a Modifiers set, such as { "Fire", "Knock", "Shards" }.
local ONLY = nil

local RS = game:GetService("ReplicatedStorage")
local copy = RS.Spellsmith:Clone() -- Studio caches a module's first require: the element list must be fresh
copy.Parent = game:GetService("ServerStorage")
local loaded, Defs = pcall(require, copy.SpellDefinitions)
copy:Destroy()
assert(loaded, Defs)

local STAGES = { "Cast", "Bolt", "Impact", "Burst", "Ground", "Vortex", "Strike", "Beam", "Wave" }
local STATUS = { "Burn", "Chill", "Shock", "Crack", "Soak", "Poison", "Daze", "DrainWisp", "Knock" }
local MODIFIERS = { "Shards", "Gravity", "Siphon" }
-- the most particles a stage may have alive at k = 1: Σ Rate × Lifetime.Max of its running emitters plus Σ EmitCount
-- of its one-shots (a Beam counts its Muzzle, Line and End together)
local BUDGET = { Cast = 80, Impact = 80, Ground = 80, Strike = 80, Bolt = 60, Burst = 300, Vortex = 300, Beam = 300, Wave = 300, Status = 40, Modifiers = 80 }
local OLD = { ["Spells.Lightning.Strike"] = true, ["Status.Burn"] = true, ["Status.Chill"] = true, ["Status.Shock"] = true }
for _, element in { "Fire", "Frost", "Lightning" } do
	for _, name in { "Cast", "Bolt", "Impact", "Burst", "Ground", "Vortex" } do
		OLD["Spells." .. element .. "." .. name] = true
	end
end

local vfx = RS:FindFirstChild("SpellsmithVFX")
if not vfx then
	return "ReplicatedStorage.SpellsmithVFX is missing: run studio/build_vfx.luau"
end
local problems, notes = {}, {}
local function fail(fmt, ...)
	table.insert(problems, string.format(fmt, ...))
end
local function path(inst)
	return string.sub(inst:GetFullName(), #vfx:GetFullName() + 2)
end
local function selected(name)
	return ONLY == nil or table.find(ONLY, name) ~= nil
end

-- What anything in the library must be: no script, a texture on every emitter, parts nothing can hit, and a Volume on
-- a folder whose own emitters fill a part (the format sizes that part from it).
local function sound(list)
	for _, d in list do
		if d:IsA("LuaSourceContainer") then
			fail("%s: a script", path(d))
		elseif d:IsA("ParticleEmitter") and d.Texture == "" then
			fail("%s: an emitter without a texture", path(d))
		elseif d:IsA("BasePart") and (d.CanCollide or d.CanQuery or d.CanTouch) then
			fail("%s: a part that collides, queries or touches", path(d))
		elseif d:IsA("Folder") and d:FindFirstChildOfClass("ParticleEmitter") and typeof(d:GetAttribute("Volume")) ~= "Vector3" then
			fail("%s: emitters at its root but no Volume", path(d))
		end
	end
end

local function withSelf(inst)
	local list = inst:GetDescendants()
	table.insert(list, 1, inst)
	return list
end

-- The daylight caps and the particle budget of one stage or set; `kind` picks the budget.
local function judge(stage, kind)
	local where = path(stage)
	local say = fail
	if OLD[where] then
		say = function(fmt, ...)
			table.insert(notes, "note: " .. string.format(fmt, ...) .. " (a stage of 2026-12-08, R5)")
		end
	end
	local alive = 0
	for _, d in withSelf(stage) do
		if d:IsA("ParticleEmitter") then
			local biggest = 0
			for _, p in d.Size.Keypoints do
				biggest = math.max(biggest, p.Value + p.Envelope)
			end
			local cap = biggest >= 4 and 2.5 or 4 -- big sprites wash the daylit screen out first
			if d.Brightness > cap then
				say("%s: Brightness %.1f over %.1f (particles up to %.1f studs)", path(d), d.Brightness, cap, biggest)
			end
			alive += d:GetAttribute("EmitCount") or d.Rate * d.Lifetime.Max
		elseif d:IsA("PointLight") and d.Brightness > 2 then
			say("%s: Brightness %.1f over 2", path(d), d.Brightness)
		end
	end
	if alive > BUDGET[kind] then
		say("%s: %d particles alive at k = 1, over %d", where, math.round(alive), BUDGET[kind])
	end
end

if ONLY == nil then
	sound(vfx:GetDescendants())
end
local spells, status, modifiers = vfx:FindFirstChild("Spells"), vfx:FindFirstChild("Status"), vfx:FindFirstChild("Modifiers")

for _, element in Defs.sorted(Defs.Elements) do
	local set = selected(element.id) and (spells and spells:FindFirstChild(element.id))
	if selected(element.id) and not set then
		fail("Spells.%s: missing", element.id)
	elseif set then
		if ONLY then
			sound(set:GetDescendants())
		end
		for _, name in STAGES do
			local stage = set:FindFirstChild(name)
			if stage then
				judge(stage, name)
			else
				fail("Spells.%s.%s: missing", element.id, name)
			end
		end
		local beam = set:FindFirstChild("Beam")
		if beam then
			local body = beam:FindFirstChild("Body")
			if not (body and body:IsA("Beam")) then
				fail("%s: no Body (a Beam)", path(beam))
			end
			for _, part in { "Muzzle", "Line", "End" } do
				if not beam:FindFirstChild(part) then
					fail("%s: no %s", path(beam), part)
				end
			end
		end
		local vortex = set:FindFirstChild("Vortex")
		if vortex then
			local floor = false
			for _, child in vortex:GetChildren() do
				floor = floor or child:GetAttribute("Floor") == true
			end
			if not floor then
				fail("%s: no child with Floor = true (a Lingering pool draws those)", path(vortex))
			end
		end
	end
end

for _, group in { { "Status", status, STATUS }, { "Modifiers", modifiers, MODIFIERS } } do
	local kind, holder, names = group[1], group[2], group[3]
	for _, name in names do
		local set = holder and holder:FindFirstChild(name)
		if selected(name) and not set then
			fail("%s.%s: missing", kind, name)
		elseif selected(name) then
			if ONLY then
				sound(withSelf(set))
			end
			judge(set, kind)
		end
	end
end

local out = #problems == 0 and { "ok: vfx library" } or problems
table.move(notes, 1, #notes, #out + 1, out)
return table.concat(out, "\n")
