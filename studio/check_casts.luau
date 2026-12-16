-- Cast checks for the Spells Market: casts through Test Spell at the training dummy and reads the Fx events and the
-- dummy's attributes. Run in the Client datamodel of a playtest, through `execute_luau`, with saving switched off in the
-- Studio copy of ProgressionService (AGENTS.md; the checks unlock every rune, and the progression section replaces the
-- player's progress). Returns a pass/fail summary.
-- Add a section by appending { name, function } to `checks`; inside, cast(element, behavior) returns the damage of the
-- cast's first direct hit, wait(seconds) lets statuses expire, and `seen` holds the Fx events since it was last reset, by
-- kind, each stamped with the client's clock on arrival (`_t`). Set ONLY to run just the checks whose name contains it.
-- Checks marked `alone` run only when ONLY selects them: the Mission 1 section (it ends with the player in the mission),
-- the tutorial section (it needs tools/run_checks.py for its clicks and key presses; see that section), the vfx
-- section (it wants two more training dummies; see that section) and the sound section (a minute of casts, for when the
-- sounds change).
local ONLY = nil -- such as "behavior", "progression", "tutorial:", "forge:", "hud:", "vfx:", "sound:", "tier:", "gear:", "quick cast:" or "mission" (nil runs all but alone)

-- A client cannot read the server's log: run this file once more from the Server datamodel after the checks. There it
-- returns the errors and warnings in the server's log that mention Spellsmith.
if game:GetService("RunService"):IsServer() then
	local problems = {}
	for _, m in game:GetService("LogService"):GetLogHistory() do
		local bad = m.messageType == Enum.MessageType.MessageError or m.messageType == Enum.MessageType.MessageWarning
		if bad and string.find(m.message, "Spellsmith", 1, true) and not table.find(problems, m.message) then
			table.insert(problems, m.message)
		end
	end
	return #problems == 0 and "PASS no server errors mention Spellsmith" or "FAIL server log:\n" .. table.concat(problems, "\n")
end

local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Remotes = RS.Spellsmith.Remotes

local player = Players.LocalPlayer
-- The dummy of the first training ground, the one nearest the spawn (each of the lobby's four has one; the vfx section's
-- patch to Main.server.luau spawns two more beside it). Test Spell aims at the dummy nearest the player, which is this
-- one wherever standAt puts the player.
local dummy
local marker
for _, m in workspace.EnemySpawns:GetChildren() do
	if m.Name == "Dummy" and (not marker or (m.Position - workspace.SpawnLocation.Position).Magnitude < (marker - workspace.SpawnLocation.Position).Magnitude) then
		marker = m.Position
	end
end
for _, d in workspace:GetDescendants() do
	if d.Name == "Stats" and d:IsA("BillboardGui") and (not dummy or (d.Parent.Position - marker).Magnitude < (dummy:GetPivot().Position - marker).Magnitude) then
		dummy = d.Parent.Parent
	end
end
assert(dummy, "no training dummy")

local lastHit -- damage of the newest direct (non-dot) hit
local dots = {} -- damage of each dot tick since the last reset
Remotes.Fx.OnClientEvent:Connect(function(kind, data)
	if kind ~= "hits" or not data.hits[1] then
		return
	end
	if data.dot then
		table.insert(dots, { element = data.element, dmg = data.hits[1].dmg })
	else
		lastHit = data.hits[1].dmg
	end
end)

local function cast(element, behavior)
	lastHit = nil
	Remotes.TestSpell:FireServer({ ElementId = element, BehaviorId = behavior or "Burst", ModifierId = "None" })
	local t = os.clock()
	while not lastHit and os.clock() - t < 3 do
		task.wait(0.05)
	end
	return lastHit
end

local function near(got, want, what) -- damage rounds once on the server: allow 1 either way
	assert(got and math.abs(got - want) <= 1, what .. ": got " .. tostring(got) .. ", want " .. want)
end

local function attr(name)
	return dummy:GetAttribute(name) == true
end

local char = player.Character or player.CharacterAdded:Wait()
local checks = {}

-- status section (Task 2)
-- First, because it needs the player hurt: run `Players:GetPlayers()[1].Character.Humanoid.Health = 50` from the Server
-- datamodel just before this script (a client cannot change its own health).
table.insert(checks, { "drain: Shadow heals the caster by 15% of the damage", function()
	local hum = char.Humanoid
	local before = hum.Health
	assert(before < 80, "hurt the player first (health " .. before .. ")")
	local dmg = cast("Shadow")
	task.wait(0.3)
	local healed = hum.Health - before -- Roblox's natural regeneration may add 1 on top
	assert(healed >= dmg * 0.15 - 1 and healed <= dmg * 0.15 + 2, "drain heal: got " .. healed .. ", want " .. dmg * 0.15)
end })

table.insert(checks, { "crack: Earth makes the next Fire hit 1.2x", function()
	local base = cast("Fire") -- 38 x item damage
	task.wait(0.7)
	assert(not attr("Cracked"), "cracked before any Earth hit")
	cast("Earth")
	task.wait(0.3) -- the server sets it on its next step, then it replicates
	assert(attr("Cracked"), "Cracked attribute not set")
	task.wait(0.7)
	near(cast("Fire"), base * 1.2, "cracked Fire hit")
end })

table.insert(checks, { "soak: Water makes the next Lightning hit 1.5x", function()
	task.wait(4.5) -- crack and burn from the last check have run out
	assert(not attr("Cracked"), "crack did not expire")
	local base = cast("Lightning") -- 49 x item damage
	task.wait(0.7)
	assert(not attr("Soaked"), "soaked before any Water hit")
	cast("Water")
	task.wait(0.3) -- the server sets it on its next step, then it replicates
	assert(attr("Soaked"), "Soaked attribute not set")
	task.wait(0.7)
	near(cast("Lightning"), base * 1.5, "soaked Lightning hit")
end })

table.insert(checks, { "poison ticks 20% of the hit per second for 5 s", function()
	task.wait(4) -- Shadow/soak/burn from earlier checks have run out
	dots = {}
	local hit = cast("Nature")
	task.wait(6)
	local n, total = 0, 0
	for _, d in dots do
		if d.element == "Nature" then
			n += 1
			near(d.dmg, hit * 0.2 * 0.5, "poison tick") -- ticks every 0.5 s for half the per-second damage
			total += d.dmg
		end
	end
	-- the ticks keep a 0.5 s schedule (the 0.15 s AI step only catches them up), the last one due as the poison ends
	assert(n == 10, n .. " poison ticks, want 10")
	assert(math.abs(total - hit) <= n, "poison total " .. total .. ", want " .. hit) -- 5 s x 20%
end })

table.insert(checks, { "poison and daze set their attributes and expire", function()
	task.wait(3.5)
	assert(not attr("Soaked"), "soak did not expire")
	cast("Nature")
	task.wait(0.3) -- the server sets it on its next step, then it replicates
	assert(attr("Poisoned"), "Poisoned attribute not set")
	task.wait(0.7)
	cast("Light")
	task.wait(0.3) -- the server sets it on its next step, then it replicates
	assert(attr("Dazed"), "Dazed attribute not set")
	task.wait(2.3)
	assert(not attr("Dazed"), "Dazed did not expire after 2 s")
end })

-- behaviors section (Task 3): each behavior's Fx events and a damaging hit, cast as Fire|<behavior>|None from 25 studs
local seen = {} -- [kind] = { data of each Fx event since the last reset }
Remotes.Fx.OnClientEvent:Connect(function(kind, data)
	seen[kind] = seen[kind] or {}
	data._t = os.clock()
	table.insert(seen[kind], data)
end)

local function fire(behavior, modifier)
	Remotes.TestSpell:FireServer({ ElementId = "Fire", BehaviorId = behavior, ModifierId = modifier or "None" })
end

local function count(kind)
	return #(seen[kind] or {})
end

local function directHits() -- hits events that did damage, not counting burn ticks
	local n = 0
	for _, d in seen.hits or {} do
		if not d.dot and d.hits[1] and d.hits[1].dmg > 0 then
			n += 1
		end
	end
	return n
end

-- Moves the character and returns once the server sees it there. The server sees a client's move late, later still
-- when Studio throttles the window, so a fixed wait flaked: ask it (Market "devWhere", Studio only) until it agrees.
local function moveTo(cf)
	char:PivotTo(cf)
	local t = os.clock()
	while os.clock() - t < 5 do
		seen.where = nil
		Remotes.Market:FireServer("devWhere")
		repeat
			task.wait(0.05)
		until seen.where or os.clock() - t > 5
		local at, here = seen.where and seen.where[1].pos, char:GetPivot().Position
		if at and Vector3.new(at.X - here.X, 0, at.Z - here.Z).Magnitude < 1 then
			return
		end
	end
	error("the server did not see the character move within 5 s")
end

local function standAt(distance) -- from the dummy, toward +Z
	moveTo(CFrame.new(dummy:GetPivot().Position + Vector3.new(0, 0, distance)))
end

-- { behavior, its event, the event's fields besides element and player, what else must hold }
local behaviors = {
	{ "Barrage", "projectile", { "id", "origin", "dir", "speed", "range" }, function()
		assert(count("projectile") == 5 and count("projectileEnd") == 5, count("projectile") .. " bolts, " .. count("projectileEnd") .. " ends, want 5")
	end },
	{ "Nova", "nova", { "pos", "radius" }, function()
		assert(directHits() == 1, "the ring hit the dummy " .. directHits() .. " times, want once")
	end },
	{ "Wave", "wave", { "id", "origin", "dir", "width", "length", "speed" }, function()
		assert(directHits() == 1, "the wave hit the dummy " .. directHits() .. " times, want once")
	end },
	{ "Orb", "orb", { "id", "origin", "dir", "speed", "range", "radius", "pulse" }, function()
		local e = seen.orbEnd and seen.orbEnd[1]
		assert(e and e.id == seen.orb[1].id and e.pos, "no orbEnd with the orb's id and a pos")
	end },
	{ "Beam", "beam", { "id", "dir", "length", "width", "charge", "duration", "tick" }, function()
		assert(directHits() == 5, directHits() .. " beam ticks hit, want 5")
		local e = seen.beamEnd and seen.beamEnd[1]
		assert(e and e.id == seen.beam[1].id, "no beamEnd with the beam's id")
	end },
	{ "Meteor", "meteor", { "pos", "radius", "delay" }, function()
		local b = seen.burst and seen.burst[1]
		assert(count("burst") == 1 and b.meteor and b.element == "Fire", "no meteor burst")
		assert(directHits() == 1, "the meteor hit the dummy " .. directHits() .. " times, want once")
	end },
	{ "Rain", "rain", { "id", "pos", "radius", "duration", "drops" }, function()
		assert(count("drop") == 15, count("drop") .. " drops, want 15")
		local rain = seen.rain[1]
		for _, d in seen.drop do
			assert(d.pos and d.radius == 3.2 and d.element == "Fire" and d.player == player, "a drop lacks pos, radius 3.2, element or player")
			assert(Vector3.new(d.pos.X - rain.pos.X, 0, d.pos.Z - rain.pos.Z).Magnitude <= rain.radius + 0.01, "a drop fell outside the circle")
		end
	end, tries = 2 }, -- drops fall at random: about 1 rain in 75 misses the dummy at its centre
}
for _, b in behaviors do
	table.insert(checks, { "behavior " .. b[1] .. ": " .. b[2] .. " event and a damaging hit", function()
		if b[1] == "Nova" then
			standAt(6) -- the ring is centred on the caster
		end
		for _ = 1, b.tries or 1 do
			seen = {}
			fire(b[1])
			task.wait(5)
			if directHits() > 0 then
				break
			end
		end
		if b[1] == "Nova" then
			standAt(25)
		end
		local d = seen[b[2]] and seen[b[2]][1]
		assert(d, "no " .. b[2] .. " event")
		for _, field in b[3] do
			assert(d[field] ~= nil, b[2] .. " lacks " .. field)
		end
		assert(d.element == "Fire" and d.player == player, b[2] .. " lacks element or player")
		assert(directHits() >= 1, "no damaging hit")
		b[4]()
	end })
end

table.insert(checks, { "behavior spam: 6 beams and 3 rains end cleanly", function()
	seen = {}
	for _ = 1, 6 do
		fire("Beam")
		task.wait(0.7)
	end
	for _ = 1, 3 do
		fire("Rain")
		task.wait(0.7)
	end
	task.wait(3.5)
	assert(count("beam") == 6 and count("rain") == 3, count("beam") .. " beams and " .. count("rain") .. " rains, want 6 and 3")
	local ended = {}
	for _, d in seen.beamEnd or {} do
		ended[d.id] = (ended[d.id] or 0) + 1
	end
	for _, d in seen.beam do
		assert(ended[d.id] == 1, "beam " .. d.id .. " ended " .. (ended[d.id] or 0) .. " times, want once")
	end
	-- one rain at a time: each new rain stops the last after about 3 drops, so only the third drops all 15
	assert(count("drop") >= 15 and count("drop") <= 23, count("drop") .. " drops, want 15-23")
	local rained = {} -- every rain, cut short or not, ends with one rainEnd
	for _, d in seen.rainEnd or {} do
		rained[d.id] = (rained[d.id] or 0) + 1
	end
	for _, d in seen.rain do
		assert(rained[d.id] == 1, "rain " .. d.id .. " ended " .. (rained[d.id] or 0) .. " times, want once")
	end
end })

-- drawn effects section (Task 6): every event kind draws something (a part added to workspace.Effects), and 6 s after
-- the cast nothing is left but the permanent children: the effects' Anchor, PortalEffects, and since 2026-12-13 the
-- capes' own folders (CapeTendrils, CapeFX_<cape>), which stay while a cape is worn (until 2026-12-14 this section
-- counted two children, and so failed for any wearer). Earth and Fire both draw with the library's stages (since
-- checkpoint 2); the plain looks of a place without the library are checked by "vfx: bare".
local effects = workspace:WaitForChild("Effects")
local drawn = {} -- [part name] = parts of that name added to Effects since the last reset
effects.ChildAdded:Connect(function(c)
	drawn[c.Name] = (drawn[c.Name] or 0) + 1
end)
-- { behavior, modifier, the event kind that must draw, the name of the part its handler adds (the base Burst adds
-- others, so a modifier's own part must show up by name) }
local drawnCases = {
	{ "Nova", "None", "nova", "Nova" }, { "Wave", "None", "wave", "Wave" }, { "Orb", "None", "orb", "Orb" },
	{ "Beam", "None", "beam", "BeamBall" }, { "Meteor", "None", "meteor", "Meteor" }, { "Rain", "None", "rain", "RainCircle" },
	{ "Burst", "Shards", "shards", "Shard" }, { "Burst", "Siphon", "siphon", "SiphonWisp" },
	{ "Burst", "Gravity", "gravity", "GravitySwirl" }, { "Burst", "Lingering", "pool", "Pool" },
}
for _, element in { "Earth", "Fire" } do
	for _, c in drawnCases do
		table.insert(checks, { "drawn " .. element .. " " .. c[1] .. "|" .. c[2] .. ": a " .. c[3] .. " event draws and leaves nothing", function()
			if c[1] == "Nova" then
				standAt(6) -- the ring is centred on the caster
			end
			task.wait(c[1] == "Rain" and 0 or 0.7)
			seen, drawn = {}, {}
			Remotes.TestSpell:FireServer({ ElementId = element, BehaviorId = c[1], ModifierId = c[2] })
			task.wait(6)
			if c[1] == "Nova" then
				standAt(25)
			end
			assert(count(c[3]) >= 1, "no " .. c[3] .. " event")
			assert((drawn[c[4]] or 0) > 0, "the " .. c[3] .. " event added no part named " .. c[4])
			local left = {}
			for _, e in effects:GetChildren() do
				-- not a spell's: the capes' and portals' own folders, and the aim's circle, which lies there for as long as
				-- a spell that is aimed with one (a Meteor, a Burst) is the one in hand
				if e.Name ~= "Anchor" and e.Name ~= "PortalEffects" and e.Name ~= "AimCircle" and string.sub(e.Name, 1, 4) ~= "Cape" then
					table.insert(left, e.Name)
				end
			end
			assert(#left == 0, #left .. " children left in Effects: " .. table.concat(left, ", "))
		end })
	end
end

-- Alone: the caster dies mid-beam. A real beam would also end through the server's beamEnd, so the server sends a
-- beam that never ends and kills the caster. Run this once in the Server datamodel first (it answers an Arcane|Burst
-- test cast):
--   local Remotes = game.ReplicatedStorage.Spellsmith.Remotes
--   Remotes.TestSpell.OnServerEvent:Connect(function(pl, s)
--     if s.ElementId == "Arcane" and s.BehaviorId == "Burst" then
--       Remotes.Fx:FireClient(pl, "beam", { id = 7777, dir = Vector3.new(0, 0, -1), length = 30, width = 2, charge = 0.2,
--         duration = 60, tick = 0.5, element = "Arcane", player = pl })
--       task.wait(1) pl.Character.Humanoid.Health = 0 end end)
-- It leaves the player respawning, so it runs only when ONLY selects it.
table.insert(checks, { "drawn: a beam ends on the client when its caster dies (dead caster)", function()
	seen = {}
	Remotes.TestSpell:FireServer({ ElementId = "Arcane", BehaviorId = "Burst", ModifierId = "None" })
	task.wait(0.7)
	assert(effects:FindFirstChild("BeamBall"), "no beam ball while the caster lives")
	local t = os.clock()
	while char.Humanoid.Health > 0 and os.clock() - t < 3 do
		task.wait(0.03)
	end
	assert(char.Humanoid.Health <= 0, "the caster did not die: run the Server snippet first")
	t = os.clock()
	while effects:FindFirstChild("BeamBall") and os.clock() - t < 1 do
		task.wait(0.03)
	end
	assert(not effects:FindFirstChild("BeamBall"), "the beam is still drawn 1 s after the caster died")
	assert(count("beamEnd") == 0, "a beamEnd arrived: this check must end the beam without one")
end, alone = true })

-- modifiers section (Task 4): the executors that act after an impact, cast as Fire|<behavior>|<modifier> at the dummy
local slot = 0
local function castAt(element, behavior, modifier, target) -- a real cast (Remotes.Cast) from the item in hand
	slot = slot % 3 + 1 -- every item has 3 slots or more, and each slot keeps its own cooldown
	Remotes.SaveSpell:FireServer(slot, { ElementId = element, BehaviorId = behavior, ModifierId = modifier })
	local since = os.clock()
	Remotes.Cast:FireServer(slot, typeof(target) == "Vector3" and target or target:GetPivot().Position)
	return since
end

table.insert(checks, { "modifier Siphon: a hit on one enemy gives back 2 mana", function()
	-- a real cast spends mana, so the 2 back shows past regeneration; the event is what counts (R6)
	standAt(12) -- inside the training ground's cast circle
	seen = {}
	local sent = {} -- { mana, server time } each time the server sends the mana
	local conn = player:GetAttributeChangedSignal("ManaT"):Connect(function()
		table.insert(sent, { player:GetAttribute("Mana"), player:GetAttribute("ManaT") })
	end)
	castAt("Fire", "Projectile", "Siphon", dummy)
	task.wait(1.5)
	conn:Disconnect()
	standAt(25)
	assert(count("siphon") == 1, count("siphon") .. " siphon events, want 1")
	local s = seen.siphon[1]
	assert(s.amount == 2 and s.from and s.element == "Fire" and s.player == player, "siphon lacks amount 2, from, element or player")
	assert(#sent == 2, #sent .. " mana updates, want 2 (the cast, then the siphon)")
	local want = sent[1][1] + 12 * (sent[2][2] - sent[1][2]) + 2 -- Config.ManaRegen is 12 a second
	assert(math.abs(sent[2][1] - want) < 0.3, string.format("mana %.2f after the siphon, want %.2f", sent[2][1], want))
end })

table.insert(checks, { "modifier Siphon: at most 10 mana a cast", function()
	seen = {}
	fire("Vortex", "Siphon") -- 8 ticks on the dummy, 2 mana each
	task.wait(5)
	local total = 0
	for _, s in seen.siphon or {} do
		total += s.amount
	end
	assert(total == 10 and count("siphon") == 5, count("siphon") .. " siphons for " .. total .. " mana, want 5 for 10")
end })

table.insert(checks, { "modifier Lingering: a pool hits for 3 s, then ends", function()
	seen = {}
	fire("Burst", "Lingering")
	task.wait(4)
	local p = seen.pool and seen.pool[1]
	assert(p, "no pool event")
	assert(p.id and p.pos and p.radius == 5 and p.duration == 3 and p.element == "Fire" and p.player == player, "pool lacks id, pos, radius 5, duration 3, element or player")
	local e = seen.poolEnd and seen.poolEnd[1]
	assert(e and e.id == p.id, "no poolEnd with the pool's id")
	assert(math.abs(e._t - p._t - 3) < 0.4, string.format("poolEnd came %.2f s after the pool, want 3", e._t - p._t))
	assert(directHits() >= 5, (directHits() - 1) .. " pool hits, want at least 4") -- after the burst's own hit
end })

table.insert(checks, { "modifier Gravity: a gravity event where the burst lands", function()
	seen = {}
	fire("Burst", "Gravity")
	task.wait(1)
	local g, b = seen.gravity and seen.gravity[1], seen.burst and seen.burst[1]
	assert(g and b, "no gravity event")
	assert(g.radius == 10 and g.element == "Fire" and g.player == player, "gravity lacks radius 10, element or player")
	assert((g.pos - b.pos).Magnitude < 0.1, "the gravity is not where the burst landed")
end })

table.insert(checks, { "modifier Echo on a Rain echoes one drop (radius 3.2)", function()
	for _ = 1, 2 do -- drops fall at random: about 1 rain in 75 misses the dummy
		seen = {}
		fire("Rain", "Echo")
		task.wait(4.5)
		if count("burst") > 0 then
			break
		end
	end
	assert(count("burst") > 0, "no echo")
	for _, b in seen.burst do
		assert(b.echo and b.radius == 3.2, "an echo of radius " .. tostring(b.radius) .. ", want 3.2")
	end
end })

table.insert(checks, { "modifier Lingering spam: at most 4 pools at once, each ends once", function()
	seen = {}
	local alive, most = 0, 0
	local conn = Remotes.Fx.OnClientEvent:Connect(function(kind)
		if kind == "pool" then
			alive += 1
			most = math.max(most, alive)
		elseif kind == "poolEnd" then
			alive -= 1
		end
	end)
	for _ = 1, 6 do
		fire("Burst", "Lingering")
		task.wait(0.7) -- Test Spell allows a cast every 0.6 s
	end
	fire("Beam", "Lingering") -- a pool on each of its 5 ticks within a second: the fifth must end an older one early
	task.wait(5)
	conn:Disconnect()
	assert(count("pool") == 11, count("pool") .. " pools, want 11 (6 bursts, 5 beam ticks)")
	local ended, early = {}, 0
	for _, d in seen.poolEnd or {} do
		ended[d.id] = (ended[d.id] or 0) + 1
	end
	for _, p in seen.pool do
		assert(ended[p.id] == 1, "pool " .. p.id .. " ended " .. (ended[p.id] or 0) .. " times, want once")
		for _, e in seen.poolEnd do
			if e.id == p.id and e._t - p._t < 2.8 then
				early += 1
			end
		end
	end
	assert(most <= 4, most .. " pools at once, want at most 4")
	assert(early >= 1, "no pool was cut short: the limit was never reached")
end })

-- progression section (Task 5): ownership, buying, saved progress and the tutorial's new steps, through the Market
-- remote. Each check starts from a saved table that the server restores as a join would (Market "devRestore"), so the
-- section leaves the player with test progress: saving must be off. The server answers every request with a State.
local snapshot, snapshots = nil, 0 -- the newest State, and how many have come
Remotes.State.OnClientEvent:Connect(function(s)
	snapshot = s
	snapshots += 1
end)

local function answered(send, replies) -- sends requests, waits for the server's State replies, returns the last
	local n = snapshots
	send()
	local t = os.clock()
	repeat
		task.wait(0.03)
	until snapshots >= n + (replies or 1) or os.clock() - t > 3
	assert(snapshots >= n + (replies or 1), (snapshots - n) .. " State replies, want " .. (replies or 1))
	return snapshot
end

local function market(...) -- one Market request; returns the State the server answers with
	local args = table.pack(...)
	return answered(function()
		Remotes.Market:FireServer(table.unpack(args, 1, args.n))
	end)
end

-- The State after restoring a save (v = 1): a Set Spark carried, level 1, past the tower's Stage 1 and its rune (so no
-- slimes stand waiting for the test player: TowerService), and fields. bare: a save from before the tower (no `tower`).
local function restored(fields, bare)
	local saved = { v = 1, unlocked = { "Fire", "Projectile", "None" }, defeats = 0, level = 1, xp = 0, coins = 0,
		owned = { Wand01 = { spells = { { ElementId = "Fire", BehaviorId = "Projectile", ModifierId = "None" }, false, false } } },
		carried = { "Wand01" }, active = 1, tutorial = "done", missions = {}, tower = if bare then nil else { best = 1, rune = "taken" } }
	for k, v in fields do
		saved[k] = v
	end
	return market("devRestore", saved)
end

local function slotOf(s, i) -- slot i of the Set Spark in a State
	local record = s.owned.Wand01
	return record and record.spells[i]
end

local function sorted(set)
	local ids = {}
	for id in set do
		table.insert(ids, id)
	end
	table.sort(ids)
	return table.concat(ids, " ")
end

local function learned()
	return seen.learned or {}
end

local function standBy(name, distance) -- `distance` studs in front of a salesman, on the floor
	local root = workspace.Salesmen[name].HumanoidRootPart
	local spot = root.Position + root.CFrame.LookVector * distance
	moveTo(CFrame.new(spot.X, 4, spot.Z))
end

table.insert(checks, { "progression: the Spell Merchant has a Browse spells prompt (E, 13 studs)", function()
	local p = workspace.Salesmen["Spell Merchant"].HumanoidRootPart:FindFirstChild("SpellMarketPrompt")
	assert(p and p.ActionText == "Browse spells" and p.ObjectText == "Spells Market", "no SpellMarketPrompt saying Browse spells")
	assert(p.KeyboardKeyCode == Enum.KeyCode.E and p.MaxActivationDistance == 13, "the prompt is not E within 13 studs")
end })

table.insert(checks, { "progression: an old save keeps its runes, slots, numbers and tutorial step", function()
	local s = restored({
		unlocked = { "Fire", "Projectile", "None", "Frost", "Burst", "Nope" }, tutorial = "portal",
		level = 4, xp = 12, defeats = 9, coins = 37, missions = { ["1"] = 2 },
		owned = { Wand01 = { spells = {
			{ ElementId = "Frost", BehaviorId = "Burst", ModifierId = "None" },
			{ ElementId = "Nope", BehaviorId = "Projectile", ModifierId = "None" }, -- a rune that does not exist
			{ ElementId = "Lightning", BehaviorId = "Projectile", ModifierId = "None" }, -- a rune not owned
		} } },
	}, true)
	assert(sorted(s.unlocked) == "Burst Fire Frost None Projectile", "unlocked: " .. sorted(s.unlocked))
	local first = slotOf(s, 1)
	assert(first and first.ElementId == "Frost" and first.BehaviorId == "Burst" and first.ModifierId == "None", "slot 1 (Frost|Burst|None) lost")
	assert(not slotOf(s, 2), "slot 2 (an unknown rune) kept")
	assert(not slotOf(s, 3), "slot 3 (Lightning, not owned) kept")
	assert(s.tutorial == "done", "tutorial " .. tostring(s.tutorial) .. ", want done (a save from before the tower is past it)")
	assert(s.level == 4 and s.xp == 12 and s.defeats == 9 and s.coins == 37 and s.missions["1"] == 2, "a number changed")
	assert(s.tower and s.tower.best == 0, "a save without the tower does not start at stage 0")
	assert(s.carried[1] == "Wand01" and s.spells and #s.spells == 0, "carried or ready spells wrong")
end })

table.insert(checks, { "progression: a save keeps the ready spells that exist, in slots only when owned", function()
	local s = restored({
		level = 5, spells = { "BoulderCrash", "Nope" },
		owned = { Wand01 = { spells = { { SpellId = "BoulderCrash" }, { SpellId = "TidalBarrage" }, { SpellId = "Nope" } } } },
	})
	assert(s.spells and #s.spells == 1 and s.spells[1] == "BoulderCrash", "ready spells: " .. table.concat(s.spells or {}, " ") .. ", want BoulderCrash")
	local first = slotOf(s, 1)
	assert(first and first.SpellId == "BoulderCrash", "slot 1 (Boulder Crash, owned) lost")
	assert(not slotOf(s, 2) and not slotOf(s, 3), "a slot with a ready spell not owned, or unknown, kept")
end })

table.insert(checks, { "progression: a save keeps its tutorial step; one from before the tower is past it; one at the wand step starts Stage 1", function()
	for _, step in { "stage1", "rune", "forge", "done" } do
		local got = restored({ tutorial = step }).tutorial
		assert(got == step, "step " .. step .. " came back as " .. tostring(got))
	end
	local got = restored({ tutorial = "banana" }).tutorial
	assert(got == "done", "an unknown step came back as " .. tostring(got) .. ", want done")
	for _, step in { "rune", "forge", "train", "portal" } do -- the old steps, from a save before the tower
		got = restored({ tutorial = step }, true).tutorial
		assert(got == "done", "a save from before the tower at " .. step .. " came back as " .. tostring(got) .. ", want done")
	end
	local s = restored({ owned = {}, carried = {}, coins = 40, tutorial = "wand" }, true) -- never bought a wand
	assert(s.tutorial == "stage1" and s.carried[1] == "Wand01" and s.coins == 40, string.format("a wand-step save: %s, %s, %d coins",
		tostring(s.tutorial), tostring(s.carried[1]), s.coins))
end })

table.insert(checks, { "progression: DEV unlock all owns every rune and ready spell; DEV reset is a new player", function()
	local s = answered(function()
		Remotes.DevUnlockAll:FireServer()
	end)
	local runes = 0
	for _ in s.unlocked do
		runes += 1
	end
	assert(runes == 30 and s.spells and #s.spells == 20, runes .. " runes and " .. #(s.spells or {}) .. " ready spells, want 30 and 20")
	s = market("devReset")
	assert(sorted(s.unlocked) == "Fire None Projectile" and #s.spells == 0, "a new player owns " .. sorted(s.unlocked) .. " and " .. #s.spells .. " ready spells")
	assert(s.coins == 0 and s.carried[1] == "Wand01" and slotOf(s, 1) and slotOf(s, 1).ElementId == "Fire" and s.tutorial == "stage1"
		and s.tower and s.tower.best == 0, "a new player has coins, no Set Spark with Fireball, or is not at Stage 1")
end })

table.insert(checks, { "progression: refused purchases cost nothing (coins, level, unknown id, wrong kind)", function()
	standBy("Spell Merchant", 8)
	restored({ coins = 100 })
	seen = {}
	local s = market("buy", "Element", "Frost") -- 150 coins
	assert(s.coins == 100 and not s.unlocked.Frost, "bought Frost with 100 coins")
	s = market("devCoins")
	assert(s.coins == 1100, "DEV coins gave " .. s.coins .. ", want 1100")
	-- Lightning needs level 3; then ids that do not exist, a rune of another kind, kinds that do not exist, nothing
	for _, ask in { { "Element", "Lightning" }, { "Element", "Nope" }, { "Spell", "Nope" }, { "Behavior", "Frost" }, { "Rune", "Frost" }, { 5, {} }, {} } do
		s = market("buy", ask[1], ask[2])
		assert(s.coins == 1100, string.format("buy %s %s took coins", tostring(ask[1]), tostring(ask[2])))
	end
	assert(sorted(s.unlocked) == "Fire None Projectile" and #learned() == 0, "a refused purchase granted " .. sorted(s.unlocked))
end })

table.insert(checks, { "progression: a purchase by the Spell Merchant takes the price once, never from 30 studs", function()
	restored({ coins = 1000 })
	seen = {}
	standBy("Spell Merchant", 30)
	local s = market("buy", "Element", "Frost")
	assert(s.coins == 1000 and not s.unlocked.Frost, "bought from 30 studs")
	assert(count("notice") == 1 and seen.notice[1].text == "Walk back to the Spell Merchant", "the refusal from 30 studs said nothing")
	standBy("Spell Merchant", 8)
	s = market("buy", "Element", "Frost")
	assert(s.coins == 850 and s.unlocked.Frost, "Frost not bought by the merchant: " .. s.coins .. " coins")
	local l = learned()[1]
	assert(#learned() == 1 and l.kind == "Element" and l.id == "Frost", "no learned event for Frost")
	s = market("buy", "Element", "Frost")
	assert(s.coins == 850 and #learned() == 1, "Frost bought twice")
	task.wait(0.4) -- past the 0.3 s between two purchases
	seen = {}
	s = answered(function() -- in one frame: two buys (one repeated) make one purchase
		Remotes.Market:FireServer("buy", "Behavior", "Burst")
		Remotes.Market:FireServer("buy", "Behavior", "Burst")
		Remotes.Market:FireServer("buy", "Modifier", "Chain")
	end, 3)
	assert(s.coins == 700 and #learned() == 1, string.format("%d coins and %d purchases after one frame of buys, want 700 and 1", s.coins, #learned()))
	task.wait(0.4)
	s = market("buy", "Modifier", "Chain")
	assert(s.coins == 550 and s.unlocked.Chain, "the next purchase, 0.4 s later, was refused")
end })

table.insert(checks, { "progression: a ready spell bought goes into the first empty slot of the item in hand", function()
	standBy("Spell Merchant", 8)
	restored({ level = 5, coins = 1600 })
	seen = {}
	local s = market("buy", "Spell", "TidalBarrage") -- level 6
	assert(s.coins == 1600, "bought a level 6 spell at level 5")
	s = market("buy", "Spell", "BoulderCrash")
	local l = learned()[1]
	assert(s.coins == 100 and l and l.kind == "Spell" and l.id == "BoulderCrash", "Boulder Crash not bought: " .. s.coins .. " coins")
	assert(table.find(s.spells, "BoulderCrash"), "Boulder Crash missing from the ready spells")
	local first, second = slotOf(s, 1), slotOf(s, 2)
	assert(first and first.ElementId == "Fire" and second and second.SpellId == "BoulderCrash" and not slotOf(s, 3), "Boulder Crash is not in slot 2 alone")
end })

table.insert(checks, { "progression: equip puts an owned ready spell in a slot, and it casts", function()
	local s = restored({ level = 5, spells = { "BoulderCrash" } })
	-- a spell not owned, one that does not exist, slots 0, 4 (a wand has 3), 1.5 and none
	for _, ask in { { "TidalBarrage", 2 }, { "Nope", 2 }, { "BoulderCrash", 0 }, { "BoulderCrash", 4 }, { "BoulderCrash", 1.5 }, { "BoulderCrash" } } do
		s = market("equip", ask[1], ask[2])
		assert(not slotOf(s, 2) and not slotOf(s, 3) and slotOf(s, 1).ElementId == "Fire", "equip " .. tostring(ask[1]) .. " to " .. tostring(ask[2]) .. " went through")
	end
	s = market("equip", "BoulderCrash", 3)
	assert(slotOf(s, 3) and slotOf(s, 3).SpellId == "BoulderCrash", "Boulder Crash not equipped to slot 3")
	standAt(12) -- inside the training ground's cast circle
	seen = {}
	Remotes.Cast:FireServer(3, dummy:GetPivot().Position)
	task.wait(1)
	local c = seen.cast and seen.cast[1]
	assert(c and c.spell == "BoulderCrash" and c.player == player, "the equipped Boulder Crash did not cast")
	seen = {}
	Remotes.TestSpell:FireServer({ SpellId = "TidalBarrage" }) -- not owned
	task.wait(0.8)
	Remotes.TestSpell:FireServer({ SpellId = "BoulderCrash" })
	task.wait(1)
	assert(count("cast") == 1 and seen.cast[1].spell == "BoulderCrash", count("cast") .. " Test Spell casts, want Boulder Crash's only")
	standAt(25)
end })

table.insert(checks, { "progression: a slot whose runes are not owned is dropped on restore and casts nothing (R7)", function()
	local s = restored({ owned = { Wand01 = { spells = {
		{ ElementId = "Fire", BehaviorId = "Projectile", ModifierId = "None" },
		{ ElementId = "Frost", BehaviorId = "Projectile", ModifierId = "None" }, -- Frost is not in unlocked
		false,
	} } } })
	assert(not s.unlocked.Frost and not slotOf(s, 2), "the Frost slot was kept")
	standAt(12)
	seen = {}
	Remotes.Cast:FireServer(2, dummy:GetPivot().Position)
	task.wait(1)
	assert(count("cast") == 0, "the dropped slot cast")
	Remotes.Cast:FireServer(1, dummy:GetPivot().Position) -- the control: the owned slot casts from the same spot
	task.wait(1)
	assert(count("cast") == 1 and seen.cast[1].element == "Fire", "control: slot 1 did not cast")
	standAt(25)
end })

table.insert(checks, { "progression: a restored test save never saves (Unsaved attribute)", function()
	restored({})
	assert(player:GetAttribute("Unsaved") == true, "after devRestore the session still saves")
end })

table.insert(checks, { "progression: devRestore without a saved table changes nothing (a plain reset would save)", function()
	restored({ coins = 37 })
	Remotes.Market:FireServer("devRestore")
	local s = answered(function() -- the server takes remote calls in order: this answer comes after the devRestore
		Remotes.Ready:FireServer()
	end)
	assert(s.coins == 37 and s.carried[1] == "Wand01", string.format("devRestore without a table reset the player (%d coins)", s.coins))
end })

table.insert(checks, { "progression: a rune bought at the rune step moves on to the forge; the forge ends the tutorial", function()
	local s = restored({ coins = 150, tutorial = "rune", tower = { best = 1, rune = "owed" } })
	standBy("Spell Merchant", 8)
	s = market("buy", "Element", "Frost")
	assert(s.tutorial == "forge" and s.coins == 0 and s.tower.rune == "owed", "after buying a rune: " .. tostring(s.tutorial) .. ", want forge with the tower's rune still owed")
	s = answered(function()
		Remotes.SaveSpell:FireServer(2, { ElementId = "Lightning", BehaviorId = "Projectile", ModifierId = "None" }) -- not owned
	end)
	assert(s.tutorial == "forge" and not slotOf(s, 2), "a refused save ended the forge step")
	s = answered(function()
		Remotes.SaveSpell:FireServer(2, { ElementId = "Frost", BehaviorId = "Projectile", ModifierId = "None" })
	end)
	assert(s.tutorial == "done" and slotOf(s, 2) and slotOf(s, 2).ElementId == "Frost", "after the save: " .. tostring(s.tutorial) .. ", want done")
	standAt(25)
end })

-- tutorial section (Task 9): a new player's way from the first wand to the training ground (wand, rune, forge, train)
-- and what the client shows on it: the goals panel's first row, the arrows, the shop, the forge and the HUD's nudges ("tutorial:"); the
-- Spellbook's rune rows and ready spells ("forge:"); the Runes popover and a level-up's news ("hud:"). A script cannot click or press a key, so a
-- check asks for each in the player's CheckInput attribute ("key B", or "click <path under LocalPlayer.PlayerGui>") and
-- waits until it is cleared. Run it with `python3 tools/run_checks.py <studio id> "tutorial:"`, which polls the attribute
-- and does each with the Studio MCP's user_keyboard_input or user_mouse_input (the MCP serves those while this script
-- waits). Every check starts from a test save: saving must be off.
local pg = player.PlayerGui
local Defs = require(RS.Spellsmith.SpellDefinitions)
-- what the goals panel's first row says at each step (since 2026-12-12 it holds what the banner said: Goals.luau)
local STAGE1 = { "STEP 1 OF 3", "Clear Stage 1" }
local RUNE = { "STEP 2 OF 3", "Pick a rune" }
local FORGE = { "STEP 3 OF 3", "Forge a new spell" }
-- The Spellbook since its restyle of 2026-12-11 (SpellbookController.luau). SpellsmithSpellbook is the library behind
-- the book, enabled while the book is open; the book itself is in SpellsmithSpellbookControls, under BOOK: the Header
-- (ForgeTab, SpellsTab, Close), the left page's ForgePane (a holder per rune named by its id, holding its Tile button
-- with Shade and Lock) and SpellsPane (SpellsScroll: a row per spell, "S:<ready spell id>" or "F:<element>|<behavior>|
-- <modifier>"), and the right page's RightPane (SpellName, SlotRow.SlotWrap<n>.Slot<n> for the target slot cards,
-- Primary for Forge & Equip or Equip, PrimaryGlow behind it). A path under BOOK is what a "click" asks for.
local BOOK = "SpellsmithSpellbookControls.SafeArea.BookShell"
local function book()
	return pg.SpellsmithSpellbookControls.SafeArea.BookShell
end

local function ask(what)
	player:SetAttribute("CheckInput", what)
	local t = os.clock()
	repeat
		task.wait(0.1)
	until player:GetAttribute("CheckInput") == nil or os.clock() - t > 30
	local done = player:GetAttribute("CheckInput") == nil
	player:SetAttribute("CheckInput", nil)
	assert(done, "the runner did not do: " .. what)
	task.wait(0.5) -- what it does, and the server's answer
end

local function waitFor(test, seconds) -- test() until it holds or the time is up; returns its last result
	local t, ok = os.clock(), test()
	while not ok and os.clock() - t < (seconds or 3) do
		task.wait(0.1)
		ok = test()
	end
	return ok
end

local function texts(gui) -- what a GUI says: the text of every label in it, joined
	local all = {}
	for _, d in gui:GetDescendants() do
		if d:IsA("TextLabel") then
			table.insert(all, d.Text)
		end
	end
	return table.concat(all, " | ")
end

local function goalNow() -- what the goals panel's first row says while the panel is in sight, "" while it is not
	local goals = pg.SpellsmithHUD:FindFirstChild("Goals")
	return if goals and goals.Visible then texts(goals.Row1) else ""
end

local function expectGoal(head, title)
	assert(waitFor(function()
		return string.find(goalNow(), head, 1, true) ~= nil and string.find(goalNow(), title, 1, true) ~= nil
	end), "the goals panel says '" .. goalNow() .. "', want " .. head .. " · " .. title)
end

local function arrows() -- the label over the place the arrows lead to, and where it hovers; nil without arrows
	local holder = workspace:FindFirstChild("GuideArrows")
	local anchor = holder and holder:FindFirstChild("MarkerAnchor")
	local label = anchor and anchor:FindFirstChild("TextLabel", true)
	return label and label.Text, anchor and anchor.Position
end

local function progress() -- the server's view of the player's progress: a refused purchase answers with it
	return market("buy", "Element", "Nope")
end

local function calm() -- no reveal up, the shop and the Spellbook closed, out of the tower: where every check starts
	if player:GetAttribute("TowerStage") ~= nil then
		Remotes.Tower:FireServer("leave")
		waitFor(function()
			return player:GetAttribute("TowerStage") == nil and Vector3.new(char:GetPivot().Position.X, 0, char:GetPivot().Position.Z - 36).Magnitude < 6
		end, 10)
	end
	waitFor(function()
		return pg:FindFirstChild("SpellsmithReveal") == nil
	end, 8)
	if pg:FindFirstChild("WandMarketControls") then
		ask("click WandMarketControls.SafeArea.Shop.Header.Close")
	end
	if pg.SpellsmithSpellbook.Enabled then
		ask("click " .. BOOK .. ".Header.Close")
		assert(not pg.SpellsmithSpellbook.Enabled, "the Spellbook's close button did not close it")
	end
end

local function openShop() -- E at the Spell Merchant: its prompt, as the key does
	standBy("Spell Merchant", 8)
	local prompt = workspace.Salesmen["Spell Merchant"].HumanoidRootPart.SpellMarketPrompt
	prompt:InputHoldBegin()
	task.wait(0.1)
	prompt:InputHoldEnd()
	assert(waitFor(function()
		return pg:FindFirstChild("WandMarketControls") ~= nil
	end), "the Spells Market did not open")
	return pg.WandMarketControls.SafeArea.Shop
end

local function openBook() -- B; the book opens on the tab it was left at
	ask("key B")
	assert(pg.SpellsmithSpellbook.Enabled, "B did not open the Spellbook")
	return book()
end

local function openForge() -- the book on its Forge tab
	local b = openBook()
	if not b.ForgePane.Visible then
		ask("click " .. BOOK .. ".Header.ForgeTab")
		assert(b.ForgePane.Visible, "the Forge tab did not open")
	end
	return b
end

local function openSpells(b) -- the open book's Spells tab
	ask("click " .. BOOK .. ".Header.SpellsTab")
	assert(b.SpellsPane.Visible and not b.ForgePane.Visible, "the Spells tab did not open")
	return b.SpellsPane.SpellsScroll
end

-- the right page: the spell's name, the target slot (the one card whose banner says "✓ TARGET · SLOT n"; "none" without,
-- "n,m" if more than one), what the main button says, and the target card's caption
local function forgeShows()
	local right = book().RightPane
	local targets, caption = {}, ""
	for i = 1, 4 do
		local wrap = right.SlotRow:FindFirstChild("SlotWrap" .. i)
		local card = wrap and wrap:FindFirstChild("Slot" .. i)
		if wrap and wrap.Visible and card.Banner:FindFirstChild("Text").Text == "✓ TARGET · SLOT " .. i then
			table.insert(targets, tostring(i))
			caption = card.Caption.Text
		end
	end
	return right.SpellName.Text, if #targets == 0 then "none" else table.concat(targets, ","), right.Primary.Content.Caption.Text, caption
end

local function bookNudged() -- the HUD's Spellbook button glows, and bobs: its height on screen changes
	-- the menu's buttons are MetaHUD's since 2026-12-14: the copy on the screen is in its Grid, or on phones its Row
	local hud = pg.SpellsmithMetaHUD
	local holder = (if hud.Grid.Visible then hud.Grid else hud.Row):FindFirstChild("Spellbook")
	local glow, book = holder and holder:FindFirstChild("SpellbookGlow"), holder and holder:FindFirstChild("Button")
	if not (glow and glow.Visible) then
		return false
	end
	local low, high = math.huge, -math.huge
	for _ = 1, 12 do
		low, high = math.min(low, book.AbsolutePosition.Y), math.max(high, book.AbsolutePosition.Y)
		task.wait(0.06)
	end
	return high - low > 2
end

local function intoPortal() -- steps into the co-op portal (its trigger, wherever the lobby puts it)
	char:PivotTo(workspace.Map.Lobby.MissionPortal.PortalTrigger.CFrame)
end

table.insert(checks, { "tutorial: a new player is sent to Stage 1 at once (goal, arrows, line)", function()
	calm()
	local s = market("devReset")
	assert(s.tutorial == "stage1" and s.coins == 0 and s.carried[1] == "Wand01", "a new player is at " .. tostring(s.tutorial))
	expectGoal(table.unpack(STAGE1))
	assert(waitFor(function()
		return arrows() == "Stage 1"
	end, 2), "no arrows to Stage 1, but to " .. tostring(arrows()))
	assert(waitFor(function()
		local holder = workspace:FindFirstChild("GuideArrows")
		local lead = holder and holder:FindFirstChildWhichIsA("Beam")
		return lead ~= nil and lead.Enabled
	end, 2), "the line to Stage 1 did not show at once")
end, alone = true })

table.insert(checks, { "tutorial: at the rune step the arrow hovers over the middle rune; taking it moves on to the forge (nudge, notification)", function()
	calm()
	restored({ tutorial = "rune", tower = { best = 1, rune = "owed" } })
	expectGoal(table.unpack(RUNE))
	assert(waitFor(function()
		return arrows() == "Pick a rune"
	end), "the arrows lead to " .. tostring(arrows()))
	local _, at = arrows()
	local middle = require(RS.Spellsmith.CastZones).arenaCentre(1)
	assert(Vector3.new(at.X - middle.X, 0, at.Z - middle.Z).Magnitude < 4, "the arrow hovers at " .. tostring(at) .. ", not over the middle rune")
	moveTo(CFrame.new(middle + Vector3.new(0, 3.5, 14))) -- in arena 1, off the runes
	task.wait(0.6) -- the tower's tick (every 0.2 s) sees me out of reach of all three first
	moveTo(CFrame.new(middle + Vector3.new(0, 3.5, 0))) -- into the middle one: Burst
	local s
	assert(waitFor(function()
		s = progress()
		return s.tutorial == "forge"
	end, 4), "taking the rune did not move on to the forge")
	assert(s.unlocked.Burst and s.tower.rune == "taken", "Burst was not taken")
	Remotes.Tower:FireServer("leave") -- out of the stage, where the goals panel steps aside for the stage's bar
	local lobby = require(RS.Spellsmith.CastZones).tower().lobby.Position -- the Lobby button's place (since 2026-12-15)
	assert(waitFor(function()
		local at = char:GetPivot().Position
		return player:GetAttribute("TowerStage") == nil and Vector3.new(at.X - lobby.X, 0, at.Z - lobby.Z).Magnitude < 6
	end, 10), "Leave did not take me out of the tower")
	calm() -- its reveal
	expectGoal(table.unpack(FORGE))
	assert(not arrows(), "arrows at the forge step, to " .. tostring(arrows()))
	assert(bookNudged(), "the Spellbook button does not glow and bob")
	local notify = pg.SpellsmithHUD.Menu.Notify
	assert(waitFor(function()
		return notify.Position.X.Offset > -100 and string.find(texts(notify), "NEW RUNE LEARNED", 1, true) ~= nil
	end), "no NEW RUNE LEARNED notification: " .. texts(notify))
	assert(string.find(texts(notify), "Burst", 1, true), "the notification says " .. texts(notify))
end, alone = true })

table.insert(checks, { "tutorial: at the forge step the forge starts from the new rune, aims at slot 2 and Forge & Equip glows", function()
	calm()
	restored({ unlocked = { "Fire", "Projectile", "None", "Frost" }, tutorial = "forge" })
	local b = openBook()
	assert(b.ForgePane.Visible, "the Spellbook opened on its Spells tab, not the forge")
	local name, slot, button = forgeShows()
	assert(name == "Ice Bolt" and slot == "2", "the forge opened at " .. name .. " for slot " .. slot .. ", want Ice Bolt for slot 2")
	assert(button == "FORGE & EQUIP  →  SLOT 2", "the main button says " .. button)
	assert(b.ForgePane.Frost.TileGlow.Visible and not b.ForgePane.Fire.TileGlow.Visible, "the Element row has not chosen Frost") -- the chosen rune's glow
	local glow = b.RightPane:FindFirstChild("PrimaryGlow")
	assert(glow and glow.Visible, "Forge & Equip does not glow")
	ask("key B")
end, alone = true })

table.insert(checks, { "tutorial: a rejoin at the forge step shows the forge goal", function()
	calm()
	local s = restored({ unlocked = { "Fire", "Projectile", "None", "Frost" }, tutorial = "forge" }) -- as a join restores it
	assert(s.tutorial == "forge", "the save came back at " .. tostring(s.tutorial))
	expectGoal(table.unpack(FORGE))
	assert(bookNudged(), "the Spellbook button does not glow and bob")
end, alone = true })

table.insert(checks, { "tutorial: a second rune bought at the forge step keeps the forge step", function()
	calm()
	market("devCoins")
	standBy("Spell Merchant", 8)
	local s = market("buy", "Behavior", "Burst")
	assert(s.unlocked.Burst and s.tutorial == "forge", "after a second rune: " .. tostring(s.tutorial))
	calm() -- its reveal
	expectGoal(table.unpack(FORGE))
end, alone = true })

table.insert(checks, { "tutorial: Forge & Equip at the forge step ends the tutorial", function()
	calm()
	local b = openBook()
	assert(b.ForgePane.Visible, "the Spellbook opened on its Spells tab, not the forge")
	local name, slot = forgeShows()
	assert(name == "Flame Nova" and slot == "2", "the forge opened at " .. name .. " for slot " .. slot .. ", want Flame Nova (Burst, the newest rune) for slot 2")
	ask("click " .. BOOK .. ".RightPane.Primary")
	assert(not pg.SpellsmithSpellbook.Enabled, "the forge stayed open")
	local s = progress()
	local second = slotOf(s, 2)
	assert(s.tutorial == "done" and second and second.BehaviorId == "Burst", "after Forge & Equip: " .. tostring(s.tutorial))
	assert(waitFor(function()
		return not string.find(goalNow(), "STEP", 1, true)
	end), "the goals panel still shows a step: " .. goalNow())
end, alone = true })

table.insert(checks, { "forge: ten runes a row inside the rune pane; a rune not owned is dimmed and locked and says where to learn it", function()
	calm()
	restored({ unlocked = { "Fire", "Projectile", "None", "Frost" } })
	local b = openForge()
	local f = b.ForgePane
	local left, right = f.AbsolutePosition.X, f.AbsolutePosition.X + f.AbsoluteSize.X
	local preview = b.RightPane.Art.AbsolutePosition.X -- the preview, on the right page, starts right of the runes
	for _, category in Defs.Categories do
		local row, y = Defs.sorted(category.defs), nil
		assert(#row == 10, category.title .. " has " .. #row .. " runes, want ten")
		for _, def in row do
			local holder = f:FindFirstChild(def.id)
			local tile = holder and holder:FindFirstChild("Tile")
			local x = tile and tile.AbsolutePosition.X
			assert(tile and holder.Visible and tile.Visible and x >= left and x + tile.AbsoluteSize.X <= right + 0.5 and x + tile.AbsoluteSize.X < preview,
				def.id .. "'s button is not inside the rune pane")
			y = y or tile.AbsolutePosition.Y
			assert(math.abs(tile.AbsolutePosition.Y - y) < 1, def.id .. " is not in the " .. category.title .. " row")
		end
	end
	local locked, owned = f.Arcane.Tile, f.Frost.Tile
	assert(locked.Lock.Visible and locked.Shade.Visible and not owned.Lock.Visible and not owned.Shade.Visible, "Arcane is not shown locked, or Frost is")
	-- the toast clears itself after 2.2 s, which a slow runner can take to report the click: note what it says as it says it
	local label, toast = pg.SpellsmithToast.Toast:FindFirstChild("Text"), ""
	local said = label:GetPropertyChangedSignal("Text"):Connect(function()
		if label.Text ~= "" then
			toast = label.Text
		end
	end)
	ask("click " .. BOOK .. ".ForgePane.Arcane.Tile")
	said:Disconnect()
	assert(toast == "Learn Arcane at the Spells Market  ·  Level 12", "a locked rune's toast: " .. toast)
	-- the ready spells are on the Spells tab since 2026-12-11: with none owned, each is locked and says where to buy it
	local list = openSpells(b)
	for _, def in Defs.byKind("Spell") do
		local row = list:FindFirstChild("S:" .. def.id)
		local sub = row and row:FindFirstChild("Sub")
		assert(row and row:FindFirstChild("Padlock") and sub.Text == string.format("Buy in Spells Market  ·  Level %d", def.level),
			def.id .. " is not shown locked with where to buy it: " .. (if sub then sub.Text else "no row"))
	end
	ask("click " .. BOOK .. ".Header.ForgeTab") -- the next check finds the book as a player left it
	ask("key B")
end, alone = true })

-- Test Spell left the Spellbook in its restyle of 2026-12-11 (no button calls it), so this check no longer tests the spell
table.insert(checks, { "forge: a ready spell is chosen in the Spells tab, equipped with Equip, and chosen again on its slot", function()
	calm()
	restored({ level = 5, spells = { "BoulderCrash" } }) -- Fireball in slot 1; Boulder Crash owned, in no slot
	local b = openForge()
	local list = openSpells(b)
	for _, def in Defs.byKind("Spell") do -- Boulder Crash owned, the other nine locked
		local row = list:FindFirstChild("S:" .. def.id)
		local mine = def.id == "BoulderCrash"
		assert(row and (row:FindFirstChild("Padlock") == nil) == mine and (row:FindFirstChild("OwnedPill") ~= nil) == mine,
			"the Spells tab does not show Boulder Crash alone owned: " .. def.id)
	end
	ask("click " .. BOOK .. ".SpellsPane.SpellsScroll.S:BoulderCrash")
	local name, slot, button = forgeShows()
	assert(name == "Boulder Crash" and slot == "2" and button == "EQUIP TO SLOT 2", string.format("chosen: %s for slot %s, button %s", name, slot, button))
	ask("click " .. BOOK .. ".RightPane.Primary")
	local s = progress()
	assert(slotOf(s, 2) and slotOf(s, 2).SpellId == "BoulderCrash", "Equip did not put Boulder Crash in slot 2")
	assert(pg.SpellsmithSpellbook.Enabled and b.SpellsPane.Visible, "the Spellbook closed after Equip, or left its Spells tab")
	local caption
	name, slot, button, caption = forgeShows()
	assert(name == "Boulder Crash" and slot == "2" and button == "EQUIPPED IN SLOT 2" and caption == "Already here",
		string.format("after Equip: %s for slot %s, button %s, slot card %s", name, slot, button, caption))
	local row = list:FindFirstChild("S:BoulderCrash")
	assert(row and row:FindFirstChild("EquippedPill") and row.EquippedPill:FindFirstChild("Text").Text == "SLOT 2", "Boulder Crash's row is not marked SLOT 2")
	ask("key B")
	openBook() -- again: the Spells tab with Boulder Crash chosen, aimed at the empty slot 3
	name, slot, button = forgeShows()
	assert(b.SpellsPane.Visible and name == "Boulder Crash" and slot == "3" and button == "EQUIP TO SLOT 3",
		string.format("reopened at %s for slot %s, button %s", name, slot, button))
	ask("click " .. BOOK .. ".RightPane.SlotRow.SlotWrap2.Slot2") -- its slot
	name, slot, button, caption = forgeShows()
	assert(name == "Boulder Crash" and slot == "2" and button == "EQUIPPED IN SLOT 2" and caption == "Already here",
		string.format("on slot 2: %s, button %s, slot card %s", name, button, caption))
	ask("click " .. BOOK .. ".Header.ForgeTab")
	ask("key B")
end, alone = true })

table.insert(checks, { "hud: the Runes popover counts the runes and names the next one in the Spells Market", function()
	calm()
	restored({ unlocked = { "Fire", "Projectile", "None", "Frost", "Burst" } }) -- level 1
	local said = texts(pg.SpellsmithHUD.Menu.RuneProgress)
	assert(string.find(said, "Runes  5 / 30", 1, true) and string.find(said, "Next in the Spells Market: Lightning at level 3", 1, true), "the popover says " .. said)
end, alone = true })

table.insert(checks, { "hud: a level-up lists what it put on the Spells Market's shelves, flashes the XP bar and bursts nothing", function()
	calm()
	restored({ level = 2, xp = 75 }) -- a Stage 1 slime (10 XP) short of level 3
	moveTo(CFrame.new(require(RS.Spellsmith.CastZones).arenaCentre(1) + Vector3.new(0, 3.5, 30)))
	assert(waitFor(function() -- out of their caves (TowerLeft counts them while they are still inside)
		local n = 0
		for _, m in workspace.Enemies:GetChildren() do
			if m:GetAttribute("Owner") == player.UserId then
				n += 1
			end
		end
		return n == 3
	end, 6), "Stage 1's slimes did not come")
	seen = {}
	Remotes.Tower:FireServer("devWin")
	assert(waitFor(function()
		return count("levelUp") > 0
	end), "no level-up")
	assert(waitFor(function()
		return pg.SpellsmithHUD:FindFirstChild("Flash", true) ~= nil
	end, 2), "the XP bar did not flash")
	assert(not pg:FindFirstChild("LevelUp", true), "a level-up burst in the middle of the screen")
	local notify = pg.SpellsmithHUD.Menu.Notify -- beside the Spellbook button since 2026-12-11 (under the buttons on phones since 2026-12-12), slid in from the left
	assert(waitFor(function() -- it may wait behind a rune's notification
		return notify.Position.X.Offset > -100 and string.find(texts(notify), "Level 3", 1, true) ~= nil
	end, 12), "no level-up notification: " .. texts(notify))
	local said = texts(notify)
	assert(string.find(said, "New in the Spells Market: Lightning, Vortex, Echo", 1, true), "the level-up says " .. said)
	assert(string.find(said, "AT THE MARKET", 1, true), "it does not say where: " .. said)
	Remotes.Tower:FireServer("leave")
	standAt(25)
end, alone = true })

-- vfx section (checkpoint 2, Task 2): the client playing the effect library's stages (wiki/entities/vfx-library.md),
-- through Test Spell at the training dummy. Alone: `python3 tools/run_checks.py <studio id> "vfx:"`. "vfx: leftovers"
-- wants three dummies, so that Shards find more than one target: before the playtest, make the Studio copy of
-- Main.server.luau spawn two more beside each training dummy (in its loop over the Dummy markers, by the Enemy.spawn
-- line; Test Spell still aims at the marker's, the nearest to a player standing in front of it), and run
-- tools/push_src.py afterwards:
--   for _, dx in { -7, 7 } do Enemy.spawn("Dummy", marker.Position + marker.CFrame.RightVector * dx) end
-- Every cast of "vfx: leftovers" comes from the one player, so the effects of two casters at once are not covered.

local function test(element, behavior, modifier) -- a Test Spell, then the 0.6 s it allows between two
	Remotes.TestSpell:FireServer({ ElementId = element, BehaviorId = behavior, ModifierId = modifier })
	task.wait(0.65)
end

local function clientErrors(since) -- errors in this client's log that mention Spellsmith, logged from os.time() `since`
	local found = {}
	for _, m in game:GetService("LogService"):GetLogHistory() do
		if m.messageType == Enum.MessageType.MessageError and m.timestamp >= since and string.find(m.message, "Spellsmith", 1, true) and not table.find(found, m.message) then
			table.insert(found, m.message)
		end
	end
	return found
end

local function firingBeam() -- the Roblox Beam a beam spell shows while it fires
	for _, d in effects:GetDescendants() do
		if d:IsA("Beam") and d.Enabled and d.Attachment1 then
			return d
		end
	end
	return nil
end

table.insert(checks, { "vfx: bare: with the library's Spells, Modifiers and Status hidden, every behavior and modifier casts and the client logs no error", function()
	standAt(10) -- inside the Nova's ring
	local vfx, hidden = RS:WaitForChild("SpellsmithVFX"), {}
	for _, name in { "Spells", "Modifiers", "Status" } do -- renamed on this client only: the plain looks draw
		local set = vfx:FindFirstChild(name)
		if set then
			set.Name = "Hidden" .. name
			table.insert(hidden, set)
		end
	end
	local since = os.time()
	local ok, err = pcall(function()
		-- each behavior with an element of its own, so Wind's knockback and Shadow's drain are among them
		local elements, behaviors, modifiers = Defs.sorted(Defs.Elements), Defs.sorted(Defs.Behaviors), Defs.sorted(Defs.Modifiers)
		for i, b in behaviors do
			test(elements[i].id, b.id, "None")
		end
		for i, m in modifiers do
			test(elements[i].id, "Burst", m.id)
		end
		task.wait(6)
	end)
	for _, set in hidden do
		set.Name = string.sub(set.Name, #"Hidden" + 1)
	end
	standAt(25)
	assert(ok, err)
	local errors = clientErrors(since)
	assert(#errors == 0, #errors .. " client errors:\n" .. table.concat(errors, "\n"))
end, alone = true })

table.insert(checks, { "vfx: leftovers: every behavior cast twice with each of Echo, Shards, Lingering and Gravity, then a Meteor Storm and a Thornstorm, at three dummies leaves Effects as it was 12 s later", function()
	local dummies = 0
	for _, d in workspace:GetDescendants() do
		if d.Name == "Stats" and d:IsA("BillboardGui") then
			dummies += 1
		end
	end
	assert(dummies >= 3, dummies .. " dummies: spawn two more first (this section's note)")
	standAt(10) -- inside the Nova's ring, so every behavior hits and its modifier acts
	task.wait(8) -- what earlier checks drew is gone
	local children, all = #effects:GetChildren(), #effects:GetDescendants()
	local since = os.time()
	local elements, n = Defs.sorted(Defs.Elements), 0
	for _, b in Defs.sorted(Defs.Behaviors) do
		for _, m in { "Echo", "Shards", "Lingering", "Gravity" } do
			for _ = 1, 2 do
				n += 1
				test(elements[(n - 1) % #elements + 1].id, b.id, m)
			end
		end
	end
	for _, id in { "MeteorStorm", "Thornstorm" } do -- the densest casts: 24 drops, each a Strike and an Impact; a 16-wide wave leaving pools
		n += 1
		Remotes.TestSpell:FireServer({ SpellId = id })
		task.wait(0.65)
	end
	task.wait(12)
	standAt(25)
	local left = {}
	for _, e in effects:GetChildren() do
		table.insert(left, e.Name)
	end
	assert(#effects:GetChildren() == children and #effects:GetDescendants() == all, string.format("Effects held %d children (%d in all) before %d casts and %d (%d) 12 s after: %s",
		children, all, n, #left, #effects:GetDescendants(), table.concat(left, ", ")))
	local errors = clientErrors(since)
	assert(#errors == 0, #errors .. " client errors:\n" .. table.concat(errors, "\n"))
end, alone = true })

table.insert(checks, { "vfx: beam wall: a beam cast at a wall ends within 1 stud of its face", function()
	standAt(25)
	local here, target = char:GetPivot().Position, dummy:GetPivot().Position
	local dir = Vector3.new(target.X - here.X, 0, target.Z - here.Z).Unit
	-- a wall of the map 10 studs ahead, on this client only: the client's beam sees it, the server's ray does not
	local face = here + dir * 10
	local wall = Instance.new("Part")
	wall.Name = "CheckWall"
	wall.Anchored = true
	wall.Size = Vector3.new(16, 14, 1)
	wall.CFrame = CFrame.lookAt(face + dir * 0.5, face + dir)
	wall.Parent = workspace.Map
	local ok, err = pcall(function()
		Remotes.TestSpell:FireServer({ ElementId = "Fire", BehaviorId = "Beam", ModifierId = "None" })
		assert(waitFor(function()
			return firingBeam() ~= nil
		end), "no beam fired")
		task.wait(0.2)
		local beam = assert(firingBeam(), "the beam stopped")
		local off = (beam.Attachment1.WorldPosition - face):Dot(dir) -- past the face (+) or short of it (-)
		assert(math.abs(off) <= 1, string.format("the beam ends %.1f studs %s the wall's face", math.abs(off), off > 0 and "past" or "short of"))
	end)
	wall:Destroy()
	assert(ok, err)
	task.wait(2) -- the beam ends
end, alone = true })

table.insert(checks, { "vfx: beam early: a beamEnd before the charge ends leaves no beam enabled and no beam part 1 s later", function()
	standAt(25)
	for _ = 1, 3 do -- the second cast must reach the server inside the first's 0.9 s charge: Studio's frame rate can miss
		task.wait(3) -- no beam alive
		local added = {}
		local conn = effects.ChildAdded:Connect(function(c)
			table.insert(added, c)
		end)
		seen = {}
		Remotes.TestSpell:FireServer({ SpellId = "RadiantCannon" }) -- a beam with a 0.9 s charge
		assert(waitFor(function()
			return seen.beam ~= nil
		end), "no beam event")
		local first = seen.beam[1]
		while os.clock() - first._t < 0.62 do -- Test Spell takes one cast in 0.6 s
			task.wait()
		end
		conn:Disconnect()
		Remotes.TestSpell:FireServer({ ElementId = "Fire", BehaviorId = "Beam", ModifierId = "None" }) -- one beam a caster: it ends the first
		local ended
		assert(waitFor(function()
			for _, e in seen.beamEnd or {} do
				if e.id == first.id then
					ended = e
				end
			end
			return ended ~= nil
		end), "the first beam never ended")
		if ended._t - first._t < first.charge then
			local lines = {}
			for _, p in added do
				for _, d in p:GetDescendants() do
					if d:IsA("Beam") then
						table.insert(lines, d)
					end
				end
			end
			local lit, t = false, os.clock()
			repeat
				for _, line in lines do
					lit = lit or line.Enabled
				end
				task.wait()
			until os.clock() - t > 1
			assert(#added > 0, "the first beam drew nothing")
			assert(not lit, "the first beam fired after it had ended")
			for _, p in added do
				assert(p.Parent == nil, "the first beam's " .. p.Name .. " is still there 1 s after its end")
			end
			task.wait(2) -- the second beam ends
			return
		end
	end
	error("in three tries the first beam's end never came inside its charge")
end, alone = true })

-- sound section (checkpoint 2, Task 6): the third sound sheet (wiki/concepts/audio.md), with the seven new elements'
-- spell sounds and the new behaviors' own, and since 2026-12-12 the fourth, whose heavier versions of the spell sounds
-- (and of barrage, nova, wave, beam_charge and meteor_fall) take the place of the older sheets' (wiki/concepts/spell-tiers.md).
-- Alone: `python3 tools/run_checks.py <studio id> "sound:"`. The client plays a sound as a Sound on its sheet with the
-- sound's PlaybackRegion: each sheet-3 or sheet-4 Sound started is caught as it is added, and named by its region.
local Audio = require(player.PlayerScripts:WaitForChild("Spellsmith"):WaitForChild("SpellsmithClient"):WaitForChild("AudioAssets"))
local heard = {} -- [sheet-3 or sheet-4 sound] = the Sounds started playing it since the last reset
local listener -- what fills heard: connected by the sound checks that read it, disconnected after the checks (below)
local listened = { [Audio.sheet3 or "-"] = Audio.regions3, [Audio.sheet4 or "-"] = Audio.regions4, [Audio.sheet5 or "-"] = Audio.regions5 }

local function regionOf(sound)
	local r = sound.PlaybackRegion
	for name, span in listened[sound.SoundId] or {} do
		if math.abs(r.Min - span[1]) < 1e-3 and math.abs(r.Max - span[2]) < 1e-3 then
			return name
		end
	end
	return nil
end

local function listen()
	listener = listener or game.DescendantAdded:Connect(function(d)
		if d:IsA("Sound") and listened[d.SoundId] then
			task.defer(function() -- by then the client has started it
				local name = d.Playing and regionOf(d)
				if name then
					heard[name] = heard[name] or {}
					table.insert(heard[name], d)
				end
			end)
		end
	end)
end

table.insert(checks, { "sound: sheets: the third sheet has its 48 sounds, the fourth its 48 and the fifth its 11, each preloaded, loaded and as long as its last sound's end", function()
	assert(Audio.sheet3 and Audio.regions3, "AudioAssets has no third sheet")
	assert(Audio.sheet4 and Audio.regions4, "AudioAssets has no fourth sheet")
	-- the third: the seven elements' four spell sounds, the behaviors' own, the two learned reveals and, since
	-- checkpoint 3 (2026-12-09), the ten ready spells' signature cues
	local third = { "beam_charge", "beam_loop", "meteor_fall", "rain", "nova", "wave", "orb", "barrage", "learned_rune", "learned_spell" }
	for _, element in { "Earth", "Wind", "Water", "Nature", "Light", "Shadow", "Arcane" } do
		for _, kind in { "cast", "impact", "burst", "vortex" } do
			table.insert(third, kind .. "_" .. element)
		end
	end
	-- the first ten ready spells' cues are on the third sheet; the ten mythic spells' (tier 6) and the stun's sound are on
	-- the fifth (2026-12-14, tools/audio/make_sheet5.py)
	local fifth = { "stun" }
	for id, ready in Defs.Spells do
		table.insert(ready.tier >= 6 and fifth or third, "sig_" .. id)
	end
	-- the fourth (2026-12-12, tools/audio/make_impact_audio.py): every element's heavier cast, impact and burst, five
	-- behaviors' heavier sounds and the tier layers
	local fourth = { "nova", "wave", "barrage", "beam_charge", "meteor_fall", "heavy_boom", "quake", "debris", "ground_crack",
		"rock_rise", "invoke", "suck", "cine_whoosh", "shock_wave", "cast_heavy", "ring", "sub_thump", "sub_drop" }
	for element in Defs.Elements do
		for _, kind in { "cast", "impact", "burst" } do
			table.insert(fourth, kind .. "_" .. element)
		end
	end
	for _, sheet in { { "third", Audio.sheet3, Audio.regions3, third }, { "fourth", Audio.sheet4, Audio.regions4, fourth },
		{ "fifth", Audio.sheet5, Audio.regions5, fifth } } do
		local label, id, regions, want = sheet[1], sheet[2], sheet[3], sheet[4]
		for _, name in want do
			assert(regions[name], "no " .. name .. " on the " .. label .. " sheet")
		end
		local last, n = 0, 0
		for _, span in regions do
			last, n = math.max(last, span[2]), n + 1
		end
		assert(n == #want, n .. " sounds on the " .. label .. " sheet, want " .. #want)
		local loaded -- the copy the client preloads at start
		for _, s in game:GetService("SoundService"):GetChildren() do
			if s:IsA("Sound") and s.SoundId == id then
				loaded = s
			end
		end
		assert(loaded, "the client does not preload the " .. label .. " sheet")
		assert(waitFor(function()
			return loaded.IsLoaded
		end, 15), "the " .. label .. " sheet did not load within 15 s")
		assert(loaded.TimeLength >= last, string.format("the %s sheet is %.2f s long, its last sound ends at %.2f", label, loaded.TimeLength, last))
	end
end, alone = true })

-- { behavior, the new element it is cast with, the sheet-3 or sheet-4 sounds the cast must start }: the behavior's own,
-- and the element's own where the cast plays one (a hit, an orb's pulse, a drop, the meteor's landing) instead of Fire's
local played = {
	{ "Barrage", "Earth", { "barrage", "impact_Earth" } },
	{ "Nova", "Wind", { "nova" } },
	{ "Wave", "Water", { "wave" } },
	{ "Orb", "Nature", { "orb", "impact_Nature" } },
	{ "Beam", "Light", { "beam_charge", "beam_loop" } },
	{ "Meteor", "Shadow", { "meteor_fall", "burst_Shadow" } },
	{ "Rain", "Arcane", { "rain", "impact_Arcane" } },
}
table.insert(checks, { "sound: plays: each new behavior cast with a new element starts its sounds on the third or fourth sheet", function()
	assert(Audio.regions3, "AudioAssets has no third sheet")
	listen()
	local missing = {}
	for _, p in played do
		heard = {}
		test(p[2], p[1], "None")
		task.wait(4.4) -- the longest, a rain, lasts 3 s
		for _, name in p[3] do
			if not heard[name] then
				table.insert(missing, p[2] .. " " .. p[1] .. ": " .. name)
			end
		end
	end
	assert(#missing == 0, "not started: " .. table.concat(missing, ", "))
end, alone = true })

-- { behavior, element, its loop, its end event, the casts it takes to end the first one early (a caster has one beam,
-- two orbs and one rain at a time), how long one lasts uncut }
local looped = {
	{ "Beam", "Light", "beam_loop", "beamEnd", 2, Defs.Behaviors.Beam.charge + Defs.Behaviors.Beam.duration },
	{ "Orb", "Nature", "orb", "orbEnd", 3, Defs.Behaviors.Orb.range / Defs.Behaviors.Orb.speed },
	{ "Rain", "Arcane", "rain", "rainEnd", 2, Defs.Behaviors.Rain.duration },
}
table.insert(checks, { "sound: loops: a beam, orb or rain ended early, or at its end, leaves none of its loops playing 0.5 s later", function()
	assert(Audio.regions3, "AudioAssets has no third sheet")
	listen()
	local function ending(kind, id) -- the end event of the spell `id`, once it has come
		local found
		waitFor(function()
			for _, e in seen[kind] or {} do
				found = found or (e.id == id and e)
			end
			return found
		end, 6)
		return found
	end
	local function playing(sounds)
		local n = 0
		for _, s in sounds or {} do
			if s.Parent and s.IsPlaying then
				n += 1
			end
		end
		return n
	end
	for _, l in looped do
		local kind, loop, stop, casts = string.lower(l[1]), l[3], l[4], l[5]
		task.wait(3) -- the last one is over
		seen, heard = {}, {}
		test(l[2], l[1], "None")
		assert(waitFor(function()
			return heard[loop] ~= nil
		end), "no " .. loop .. " loop for a " .. kind)
		local first = heard[loop][1]
		for _ = 2, casts do
			test(l[2], l[1], "None")
		end
		local starts = seen[kind]
		assert(#starts == casts, #starts .. " " .. kind .. " events, want " .. casts)
		local early = ending(stop, starts[1].id)
		assert(early, "the first " .. kind .. " never ended")
		assert(early._t - starts[1]._t < l[6] - 0.2, string.format("the first %s ended %.2f s after it began: not cut short", kind, early._t - starts[1]._t))
		task.wait(math.max(0, early._t + 0.5 - os.clock()))
		assert(not (first.Parent and first.IsPlaying), "the first " .. kind .. "'s " .. loop .. " still plays 0.5 s after it was cut short")
		local last = ending(stop, starts[casts].id)
		assert(last, "the last " .. kind .. " never ended")
		task.wait(math.max(0, last._t + 0.5 - os.clock()))
		assert(playing(heard[loop]) == 0, playing(heard[loop]) .. " " .. loop .. " loops still play 0.5 s after the last " .. kind .. " ended")
	end
end, alone = true })

-- Mission 1 section (Task 4): real enemies, which only a mission run has. Selected by ONLY = "mission", and last: the
-- player steps into the lobby portal and stays in the mission. Like the status section it needs the player hurt just
-- before (Health = 50, from the Server datamodel). Spells are cast for real from the slots of the item in hand, at the
-- Green Slimes by the trail head (A-D at their homes in studio/build_map.luau); each check leaves them as the next expects.
-- It wants a test save past the tutorial (devRestore with tutorial = "done") with Wand I in hand: its numbers assume
-- Wand I's x1.0 damage ("the bolt hits for 24"), and with a stronger item (Staff V's x2.0) the Light and Wind bolts kill
-- the slimes they must leave alive, and four checks fail.
local homes = { A = Vector3.new(-12, 0, -72), B = Vector3.new(6, 0, -76), C = Vector3.new(-4, 0, -90), D = Vector3.new(-16, 0, -98) }
local slimes = {}
local shockShows -- the control for the resisted-element check: Lightning's stun shows on the dummy

local function flatDist(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function goTo(x, z)
	moveTo(CFrame.new(x, 3.2, z))
end

local function nextHit(since) -- the first direct hits event after `since`, or nil after 3 s
	local t = os.clock()
	repeat
		for _, d in seen.hits or {} do
			if not d.dot and d._t > since then
				return d
			end
		end
		task.wait(0.03)
	until os.clock() - t > 3
	return nil
end

local function stunned(model) -- Lightning's stun turns on its Status.Shock emitters (EnemyService.statusEmitter)
	local root = model:FindFirstChild("HumanoidRootPart")
	local pe = root and (root:FindFirstChild("Crackle") or root:FindFirstChild("Shock"))
	return pe ~= nil and pe.Enabled
end

local function healthLog(hum) -- every change of the player's health from now on: { amount, t }
	local log, last = {}, hum.Health
	local conn = hum.HealthChanged:Connect(function(health)
		table.insert(log, { amount = health - last, t = os.clock() })
		last = health
	end)
	return log, conn
end

table.insert(checks, { "mission 1: the portal takes the player to the trail head", function()
	standAt(25)
	Remotes.TestSpell:FireServer({ ElementId = "Lightning", BehaviorId = "Projectile", ModifierId = "None" })
	local t = os.clock()
	repeat
		shockShows = stunned(dummy)
		task.wait()
	until shockShows or os.clock() - t > 1.5
	intoPortal() -- inside the portal's trigger, on its landing
	local arrival = Vector3.new(0, 0, -48)
	t = os.clock()
	repeat
		task.wait(0.1)
	until (player:GetAttribute("Mission") == 1 and flatDist(char:GetPivot().Position, arrival) < 4) or os.clock() - t > 8
	assert(player:GetAttribute("Mission") == 1, "the portal did not let the player in")
	assert(flatDist(char:GetPivot().Position, arrival) < 4, "the player is not at the trail head")
	t = os.clock()
	repeat
		for letter, home in homes do
			for _, m in workspace.Enemies:GetChildren() do
				if m.Name == "Green Slime" and flatDist(m:GetPivot().Position, home) < 3 then
					slimes[letter] = m
				end
			end
		end
		task.wait(0.1)
	until (slimes.A and slimes.B and slimes.C and slimes.D) or os.clock() - t > 3
	for letter in homes do
		assert(slimes[letter], "no Green Slime at home " .. letter)
	end
end, alone = true })

table.insert(checks, { "mission 1: a resisted element gives no status (Lightning on a Green Slime)", function()
	assert(shockShows, "control: a Lightning hit showed no stun on the dummy")
	goTo(0, -46) -- outside every slime's territory: only the hit brings slime A over
	seen = {}
	local a = slimes.A
	local d = nextHit(castAt("Lightning", "Projectile", "None", a))
	assert(d and d.hits[1].model == a, "the bolt did not hit slime A")
	assert(d.hits[1].resisted, "the hit is not marked resisted")
	local t = os.clock()
	repeat
		assert(not stunned(a), "slime A shows the stun")
		task.wait()
	until os.clock() - t > 0.8
end, alone = true })

table.insert(checks, { "mission 1: a Shadow kill heals the caster (drain on a killing blow)", function()
	local hum = char.Humanoid
	assert(hum.Health <= hum.MaxHealth - 10, "hurt the player first (health " .. hum.Health .. ")")
	seen = {}
	local log, conn = healthLog(hum)
	local d = nextHit(castAt("Shadow", "Projectile", "None", slimes.A)) -- A has 35 - 15 left; the bolt hits for 24
	task.wait(0.6)
	conn:Disconnect()
	assert(d and d.hits[1].model == nil, "the Shadow bolt did not kill slime A")
	local want, healed = d.hits[1].dmg * 0.15, false
	for _, c in log do -- regeneration adds 1 a second besides
		healed = healed or (c.t >= d._t - 0.2 and math.abs(c.amount - want) <= 1.1)
	end
	assert(healed, string.format("no heal of %.1f at the kill", want))
end, alone = true })

table.insert(checks, { "mission 1: a dazed slime next to the player deals no damage for 2 s", function()
	local b = slimes.B
	goTo(6, -52) -- inside slime B's territory only (A is gone): B comes over and bumps the player
	local log, conn = healthLog(char.Humanoid)
	local function bumps(from, to) -- how often the player lost health between these times
		local n = 0
		for _, c in log do
			if c.amount < 0 and c.t > from and c.t < to then
				n += 1
			end
		end
		return n
	end
	local t = os.clock()
	repeat
		task.wait(0.05)
	until bumps(t, math.huge) > 0 or os.clock() - t > 10
	assert(bumps(t, math.huge) > 0, "control: slime B never hurt the player")
	seen = {}
	local d = nextHit(castAt("Light", "Projectile", "None", b))
	assert(d and d.hits[1].model == b, "the Light bolt did not hit slime B")
	task.wait(0.3)
	assert(b:GetAttribute("Dazed"), "slime B is not dazed")
	t = os.clock()
	repeat
		task.wait(0.05)
	until bumps(d._t + 2, math.huge) > 0 or os.clock() - t > 4.5
	conn:Disconnect()
	local dazed = bumps(d._t + 0.05, d._t + 1.9)
	assert(dazed == 0, dazed .. " hits on the player while slime B was dazed")
	assert(bumps(d._t + 1.9, math.huge) > 0, "slime B did not attack again after the daze")
end, alone = true })

table.insert(checks, { "mission 1: a slime killed by Fire|Burst|Volatile explodes", function()
	seen = {}
	castAt("Fire", "Burst", "Volatile", slimes.B) -- B has 35 - 24 left; the burst hits for 38
	task.wait(1)
	local death, blast = seen.death and seen.death[1], nil
	for _, d in seen.burst or {} do
		if d.volatile then
			blast = d
		end
	end
	assert(death, "slime B did not die")
	assert(blast, "no burst with volatile=true")
	assert(blast.radius == 7 and blast.element == "Fire" and blast.player == player, "the explosion lacks radius 7, element or player")
	assert(blast._t >= death._t and flatDist(blast.pos, death.pos) < 1, "the explosion is not where the slime died")
end, alone = true })

table.insert(checks, { "mission 1: a Wind bolt knocks a slime about 8 studs", function()
	local c = slimes.C -- idle at home; the player at (6, -52) is outside its territory
	local before = c:GetPivot().Position
	seen = {}
	local d = nextHit(castAt("Wind", "Projectile", "None", c))
	assert(d and d.hits[1].model == c, "the Wind bolt did not hit slime C")
	local most, t = 0, os.clock()
	repeat
		most = math.max(most, flatDist(c:GetPivot().Position, before))
		task.wait()
	until os.clock() - t > 1.2
	assert(most >= 5 and most <= 11, string.format("slime C went %.1f studs, want about 8 (5-11)", most))
end, alone = true })

table.insert(checks, { "mission 1: a Fire|Projectile|Shards hit sprays shards at a slime nearby", function()
	local c, d = slimes.C, slimes.D
	goTo(-4, -76) -- inside the territories of C (provoked already) and D only: both come for the player
	local function near(m)
		return flatDist(m:GetPivot().Position, char:GetPivot().Position)
	end
	local t = os.clock()
	repeat
		task.wait(0.1)
	until (near(c) < 6.5 and near(d) < 6.5 and flatDist(c:GetPivot().Position, d:GetPivot().Position) < 11.5) or os.clock() - t > 10
	assert(near(c) < 6.5 and near(d) < 6.5, "slimes C and D did not both come over")
	seen = {}
	castAt("Fire", "Projectile", "Shards", near(c) < near(d) and c or d)
	task.wait(1)
	local s = seen.shards and seen.shards[1]
	assert(s, "no shards event")
	assert(#s.points >= 1 and s.from and s.element == "Fire" and s.player == player, #s.points .. " shard points, want 1 or more (and from, element, player)")
end, alone = true })


-- tier section (2026-12-12, wiki/concepts/spell-tiers.md): every spell's tier, the tier on its events, a tier 5 spell's
-- invoke (held still and safe, its spell coming Config.UltimateInvoke seconds later) and the ground it breaks.
local Config = require(RS.Spellsmith.Config)
local Factory = require(RS.Spellsmith.SpellFactory)

table.insert(checks, { "tier: data: forged spells take their behavior's tier (1-3, one more overcharged, 4 at most), ready spells 4 to 6", function()
	for _, b in Defs.Behaviors do
		assert(b.tier and b.tier >= 1 and b.tier <= 3, b.name .. " has tier " .. tostring(b.tier))
		local plain = Factory.build({ ElementId = "Fire", BehaviorId = b.id, ModifierId = "None" })
		local over = Factory.build({ ElementId = "Fire", BehaviorId = b.id, ModifierId = "Overcharge" })
		assert(plain.tier == b.tier and over.tier == math.min(4, b.tier + 1), b.name .. ": " .. plain.tier .. " / " .. over.tier)
	end
	for id, r in Defs.Spells do
		local spell = Factory.build({ SpellId = id })
		assert(spell.tier == r.tier and r.tier >= 4 and r.tier <= 6, id .. " has tier " .. tostring(spell.tier))
	end
end })

-- A staff in hand and every rune and ready spell owned, whatever the sections before left (the progression section
-- ends with a new player, who has no wand to cast with). The restored save never saves (Unsaved).
local function tierReady()
	restored({ level = 20, tutorial = "done", owned = { Staff05 = { spells = { false, false, false, false } } }, carried = { "Staff05" } })
	Remotes.DevUnlockAll:FireServer()
	task.wait(1)
	standAt(25)
	task.wait(0.5)
end

table.insert(checks, { "tier: events: a forged spell's cast and landing carry its tier", function()
	tierReady()
	seen = {}
	Remotes.TestSpell:FireServer({ ElementId = "Fire", BehaviorId = "Burst", ModifierId = "None" })
	assert(waitFor(function()
		return seen.burst and seen.cast
	end, 3), "no cast and burst events")
	assert(seen.cast[1].tier == 2 and seen.burst[1].tier == 2, "tiers " .. tostring(seen.cast[1].tier) .. " / " .. tostring(seen.burst[1].tier) .. ", want 2")
	assert(seen.cast[1].invoke == nil, "a tier 2 spell is invoked")
	task.wait(0.7)
end })

table.insert(checks, { "tier: invoke: a tier 5 spell is invoked first, its caster held and safe, its spell coming Config.UltimateInvoke later", function()
	seen = {}
	local hum = char:FindFirstChildOfClass("Humanoid")
	local speed = hum.WalkSpeed
	Remotes.TestSpell:FireServer({ SpellId = "ThunderJudgement" })
	assert(waitFor(function()
		return seen.cast
	end, 3), "no cast event")
	local c = seen.cast[1]
	assert(c.tier == 5 and c.invoke == Config.UltimateInvoke, "cast tier " .. tostring(c.tier) .. " invoke " .. tostring(c.invoke))
	task.wait(0.1)
	local safe = player:GetAttribute("InvokeUntil")
	assert(type(safe) == "number" and safe > workspace:GetServerTimeNow(), "no InvokeUntil while invoking")
	assert(hum.WalkSpeed == 0, "the caster can walk while invoking (" .. hum.WalkSpeed .. ")")
	assert(waitFor(function()
		return seen.meteor
	end, 3), "the meteor never came")
	local late = seen.meteor[1]._t - c._t
	assert(late >= Config.UltimateInvoke - 0.15 and late <= Config.UltimateInvoke + 0.5, string.format("the meteor came %.2f s after the cast", late))
	task.wait(0.3)
	assert(hum.WalkSpeed == speed, "the walk speed is " .. hum.WalkSpeed .. " after the invoke, want " .. speed)
	task.wait(1.6) -- its landing (the meteor's 1.1 s) and the cinematic's end, before the next check casts
end })

table.insert(checks, { "tier: ground: a tier 5 landing breaks the ground, and 9 s later none of it is left", function()
	local folder = workspace:FindFirstChild("GroundBreak")
	assert(folder, "no GroundBreak folder")
	seen = {}
	Remotes.TestSpell:FireServer({ SpellId = "ThunderJudgement" })
	assert(waitFor(function()
		return seen.burst
	end, 4), "the strike never landed")
	task.wait(0.4)
	local pieces = #folder:GetChildren()
	assert(pieces >= 8, pieces .. " pieces of broken ground, want 8 or more")
	assert(waitFor(function()
		return #folder:GetChildren() == 0
	end, 10), #folder:GetChildren() .. " pieces of broken ground are left")
	assert(workspace.CurrentCamera.CameraType ~= Enum.CameraType.Scriptable, "the camera was not handed back")
end })

-- owner, first minute and tower sections (since 2026-12-15; wiki/concepts/endless-tower.md): private enemies, the new
-- first minute and the endless tower. Every one is alone: `python3 tools/run_checks.py <studio id> "tower:"` (and
-- "owner:", "first minute:"). They move the player into the tower and back, and restore test saves (saving off).
local TowerConfig = require(RS.Spellsmith.Config).Tower
local CastZones = require(RS.Spellsmith.CastZones)
local ME, STRANGER = player.UserId, -1
local function gates()
	return workspace.Map.Tower:WaitForChild("Gates")
end
local function arenaAt(i) -- 3.5 over arena i's middle, facing north
	local c = CastZones.arenaCentre(i)
	return CFrame.lookAt(c + Vector3.new(0, 3.5, 0), c + Vector3.new(0, 3.5, -10))
end
local function stage()
	return player:GetAttribute("TowerStage")
end
local function win()
	Remotes.Tower:FireServer("devWin")
end
local function fall()
	Remotes.Tower:FireServer("devFall")
end
local function byStone()
	-- the stone streams in a moment after the lobby's spawn (seen 2026-12-16, back from stage 60): wait for it
	local s = workspace.Map.Tower:WaitForChild("JumpStone", 10):WaitForChild("Stone", 10).Position
	return CFrame.new(s.X - 6, 3.5, s.Z)
end
local function owned() -- the server's owned enemies: { type, owner, pos, home, hp, dormant }
	seen.devOwned = nil
	Remotes.Market:FireServer("devOwned")
	waitFor(function()
		return seen.devOwned ~= nil
	end, 3)
	return seen.devOwned and seen.devOwned[1].list or {}
end
local function mineOwned()
	local list = {}
	for _, e in owned() do
		if e.owner == ME then
			table.insert(list, e)
		end
	end
	return list
end
local function unown(owner)
	Remotes.Market:FireServer("devUnown", owner)
end
local function spawnOwned(kind, owner, pos)
	Remotes.Market:FireServer("devSpawn", { type = kind, owner = owner, pos = pos })
end
local function here()
	return char:GetPivot().Position
end
local function lobbySpawn() -- where the Lobby button puts a player (since 2026-12-15): over the lobby's spawn
	return CastZones.tower().lobby.Position
end
local function out() -- back to the lobby, out of the tower, every owned enemy gone
	local inside = stage() ~= nil or CastZones.inTower(here())
	Remotes.Tower:FireServer("leave")
	waitFor(function()
		return stage() == nil
	end, 4)
	if inside then -- the Lobby button's move is covered and lands a moment later: wait for it
		waitFor(function()
			return flatDist(here(), lobbySpawn()) < 6
		end, 12)
	end
	unown(STRANGER)
	standAt(25)
end
local function cavesOf(i) -- arena i's cave markers (Map.Tower.Caves)
	local list = {}
	for _, m in workspace.Map.Tower:WaitForChild("Caves"):GetChildren() do
		if m:GetAttribute("Arena") == i then
			table.insert(list, m)
		end
	end
	return list
end

table.insert(checks, { "owner: a stranger's slimes leave me alone; my own comes for me", function()
	restored({ level = 30 }) -- strong enough to stand a hit or two
	out()
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hurt, last = false, hum.Health -- any drop of health (regeneration outpaces a slime's bump at level 30)
	local conn = hum.HealthChanged:Connect(function(h)
		if h < last - 0.01 then
			hurt = true
		end
		last = h
	end)
	local spot = here()
	spawnOwned("GreenSlime", STRANGER, spot + Vector3.new(10, 0, 0))
	spawnOwned("FrostSlime", STRANGER, spot + Vector3.new(-8, 0, 0))
	task.wait(4)
	for _, e in owned() do
		assert(e.owner ~= STRANGER or flatDist(e.pos, e.home) < 3, e.type .. " of a stranger left its home")
	end
	assert(not hurt and player:GetAttribute("Chilled") ~= true, "a stranger's slime hurt or chilled me")
	for _, m in workspace.Enemies:GetChildren() do
		assert(m:GetAttribute("Owner") ~= STRANGER, "a stranger's enemy is in my world: " .. m.Name)
	end
	spawnOwned("GreenSlime", ME, spot + Vector3.new(0, 0, 10))
	local ok = waitFor(function()
		return hurt
	end, 8)
	conn:Disconnect()
	assert(ok, "my own slime never reached me")
	unown(ME)
	unown(STRANGER)
end, alone = true })

table.insert(checks, { "owner: my spells pass through a stranger's slime, and nothing about it reaches my client", function()
	restored({})
	out()
	local spot = here() + Vector3.new(0, 0, -12)
	spawnOwned("GreenSlime", STRANGER, spot)
	task.wait(1)
	local coins = progress().coins
	seen = {}
	Remotes.TestSpell:FireServer({ ElementId = "Fire", BehaviorId = "Burst", ModifierId = "None" }) -- the dummy's; the slime is beside
	Remotes.Cast:FireServer(1, spot)
	task.wait(2)
	local stranger
	for _, e in owned() do
		if e.owner == STRANGER then
			stranger = e
		end
	end
	assert(stranger and stranger.hp == 35, "the stranger's slime was hurt: " .. tostring(stranger and stranger.hp))
	assert(progress().coins == coins, "the stranger's slime paid me")
	for _, kind in { "death", "telegraph", "coins" } do
		for _, d in seen[kind] or {} do
			assert(d.pos == nil or flatDist(d.pos, spot) > 6, kind .. " of the stranger's slime reached me")
		end
	end
	unown(STRANGER)
end, alone = true })

table.insert(checks, { "owner: a mission's calls leave owned enemies alone", function()
	restored({ level = 30 })
	out()
	spawnOwned("Guardian", STRANGER, here() + Vector3.new(0, 0, 40))
	task.wait(1)
	local before = owned()
	Remotes.Mission:FireServer("enter", 1)
	assert(waitFor(function()
		return player:GetAttribute("Mission") == 1
	end, 25), "the mission did not start")
	assert(waitFor(function() -- a leave during the arrival's cinematic is not taken: ask again until it is
		if player:GetAttribute("Mission") ~= nil then
			Remotes.Mission:FireServer("leave")
			task.wait(2)
		end
		return player:GetAttribute("Mission") == nil
	end, 40), "the mission did not end")
	local after = owned()
	assert(#before == 1 and #after == 1 and after[1].hp == before[1].hp, #after .. " owned enemies after a mission's clear, want the stranger's Guardian untouched")
	unown(STRANGER)
	standAt(25)
end, alone = true })

table.insert(checks, { "owner: collision groups: owned enemies touch the map only; wizards pass through each other in the lobby", function()
	local P = game:GetService("PhysicsService")
	assert(not P:CollisionGroupsAreCollidable("TowerEnemy", "Wizards") and not P:CollisionGroupsAreCollidable("TowerEnemy", "TowerEnemy"),
		"TowerEnemy collides with wizards or itself")
	assert(not P:CollisionGroupsAreCollidable("Wizards", "Wizards"), "wizards collide in the lobby")
	for _, part in char:GetDescendants() do
		if part:IsA("BasePart") then
			assert(part.CollisionGroup == "Wizards", part.Name .. " is not a wizard's part")
		end
	end
	spawnOwned("GreenSlime", ME, here() + Vector3.new(0, 0, 14))
	local m
	assert(waitFor(function()
		for _, c in workspace.Enemies:GetChildren() do
			if c:GetAttribute("Owner") == ME then
				m = c
			end
		end
		return m ~= nil
	end, 3), "my slime did not come to my client")
	for _, part in m:GetDescendants() do
		if part:IsA("BasePart") then
			assert(part.CollisionGroup == "TowerEnemy", part.Name .. " of my slime is not TowerEnemy")
		end
	end
	unown(ME)
end, alone = true })

table.insert(checks, { "first minute: a new player holds the first wand with Fireball, has no coins and is sent to Stage 1", function()
	out()
	local s = market("devReset")
	assert(s.coins == 0 and s.carried[1] == "Wand01" and slotOf(s, 1) and slotOf(s, 1).ElementId == "Fire" and s.tutorial == "stage1"
		and s.tower.best == 0, "a new player: " .. s.coins .. " coins, " .. tostring(s.carried[1]) .. ", " .. tostring(s.tutorial))
	assert(waitFor(function()
		return arrows() == "Stage 1"
	end, 2), "the arrows to Stage 1 did not show at once")
	assert(waitFor(function()
		return #mineOwned() == 3
	end, 4), "no three slimes wait in Stage 1")
end, alone = true })

table.insert(checks, { "first minute: Stage 1's clear brings level 2 and three runes, one of them free, once", function()
	market("devReset")
	moveTo(arenaAt(1))
	assert(waitFor(function()
		return stage() == 1 and player:GetAttribute("TowerLeft") == 3
	end, 4), "Stage 1 did not begin with its three slimes")
	seen = {}
	win()
	assert(waitFor(function()
		return progress().level == 2
	end, 4) and count("levelUp") == 1, "Stage 1's clear did not bring level 2")
	assert(pg:FindFirstChild("SpellsmithReveal") == nil and not pg.SpellsmithSpellbook.Enabled, "a window opened by itself")
	task.wait(2) -- standing on the middle rune's spot as it appears: nothing is taken
	local s = progress()
	assert(s.tutorial == "rune" and s.tower.rune == "owed" and not s.unlocked.Burst, "the rune was taken without stepping off: " .. tostring(s.tutorial))
	moveTo(arenaAt(1) + Vector3.new(0, 0, 12))
	task.wait(0.6) -- the tower's tick sees me off the runes first
	moveTo(arenaAt(1))
	assert(waitFor(function()
		return progress().unlocked.Burst
	end, 4), "walking into the middle rune did not take Burst")
	s = progress()
	assert(s.tutorial == "forge" and s.tower.rune == "taken" and not s.unlocked.Frost, "after the rune: " .. tostring(s.tutorial))
	moveTo(arenaAt(1) + Vector3.new(-10, 0, 12))
	task.wait(0.6)
	moveTo(arenaAt(1) + Vector3.new(-10, 0, 0))
	task.wait(1.5)
	assert(not progress().unlocked.Frost, "a second rune was taken")
	out()
end, alone = true })

table.insert(checks, { "first minute: a player who strays keeps the rune, and the portal refuses nobody", function()
	restored({ tower = { best = 1, rune = "owed" }, tutorial = "rune" })
	out()
	seen = {}
	intoPortal()
	assert(waitFor(function()
		return count("chooseMission") > 0
	end, 4) and count("notice") == 0, "the portal refused or did not open Mission Select")
	Remotes.Mission:FireServer("enter", 1)
	assert(waitFor(function()
		return player:GetAttribute("Mission") == 1
	end, 25), "the mission did not start")
	assert(waitFor(function() -- a leave during the arrival's cinematic is not taken: ask again until it is
		if player:GetAttribute("Mission") ~= nil then
			Remotes.Mission:FireServer("leave")
			task.wait(2)
		end
		return player:GetAttribute("Mission") == nil
	end, 40), "the mission did not end")
	local s = progress()
	assert(s.tutorial == "done" and s.tower.rune == "owed", "after a mission: " .. tostring(s.tutorial) .. ", rune " .. tostring(s.tower.rune))
	moveTo(arenaAt(1) + Vector3.new(0, 0, 14))
	task.wait(0.6)
	moveTo(arenaAt(1))
	assert(waitFor(function()
		return progress().unlocked.Burst
	end, 4) and #mineOwned() == 0, "the owed rune was not offered again, or slimes came")
	out()
end, alone = true })

table.insert(checks, { "first minute: a save from before the tower that owns a wand counts as done", function()
	local s = restored({ tutorial = "train" }, true)
	assert(s.tutorial == "done" and s.tower.best == 0 and s.carried[1] == "Wand01", "a save at the old train step: " .. tostring(s.tutorial))
	s = restored({ owned = { Staff01 = { spells = { false, false, false, false } } }, carried = { "Staff01" }, tutorial = "portal" }, true)
	assert(s.carried[1] == "Staff01" and #s.carried == 1 and s.tutorial == "done", "a staff's save came back carrying " .. table.concat(s.carried, " "))
	out()
end, alone = true })

table.insert(checks, { "first minute: the funnel logs each step once, in order", function()
	out()
	market("devReset")
	seen = {}
	moveTo(arenaAt(1) + Vector3.new(0, 0, 30))
	assert(waitFor(function()
		return stage() == 1 and player:GetAttribute("TowerLeft") == 3
	end, 4), "Stage 1 did not begin")
	Remotes.Cast:FireServer(1, CastZones.arenaCentre(1))
	task.wait(1)
	win()
	assert(waitFor(function()
		return progress().tower.rune == "owed"
	end, 4), "Stage 1 was not cleared")
	moveTo(arenaAt(1) + Vector3.new(0, 0, 12))
	task.wait(0.6) -- the tower's tick sees me off the runes first
	moveTo(arenaAt(1))
	assert(waitFor(function()
		return progress().unlocked.Burst
	end, 4), "no rune")
	answered(function()
		Remotes.SaveSpell:FireServer(2, { ElementId = "Fire", BehaviorId = "Burst", ModifierId = "None" })
	end)
	moveTo(arenaAt(2))
	assert(waitFor(function()
		return stage() == 2 and player:GetAttribute("TowerLeft") ~= nil
	end, 5), "Stage 2 did not begin")
	win()
	assert(waitFor(function()
		return player:GetAttribute("TowerCleared") == true
	end, 4), "Stage 2 was not cleared")
	task.wait(1)
	local steps = {}
	for _, d in seen.funnel or {} do
		table.insert(steps, d.step)
	end
	assert(table.concat(steps, " ") == "firstCast firstKill stage1 runePicked spellForged stage2", table.concat(steps, " "))
	out() -- back in the lobby the run is over, and Stage 1 brings its slimes again
	moveTo(arenaAt(1))
	assert(waitFor(function()
		return stage() == 1 and player:GetAttribute("TowerLeft") == 3
	end, 5), "Stage 1 did not begin again")
	win()
	task.wait(1.5)
	assert(#seen.funnel == 6, "a step was logged twice: " .. #seen.funnel)
	out()
end, alone = true })

table.insert(checks, { "tower: Stage 1 brings three slimes, and clearing it pays once and opens stage 2", function()
	out()
	local coins = restored({ tower = { best = 0, rune = "taken" } }).coins -- the rune already had: replays bring slimes
	moveTo(arenaAt(1))
	assert(waitFor(function()
		return stage() == 1 and player:GetAttribute("TowerLeft") == 3
	end, 4), "Stage 1 did not begin with three")
	for _, e in mineOwned() do
		assert(e.type == "GreenSlime" and e.hp == 35, e.type .. " with " .. e.hp)
	end
	win()
	assert(waitFor(function()
		return player:GetAttribute("TowerCleared") == true
	end, 3), "not cleared")
	local s = progress()
	local first = s.coins - coins
	assert(s.tower.best == 1 and first >= 25 + 12 and #mineOwned() == 0, "after the first clear: best " .. s.tower.best .. ", +" .. first .. " coins")
	moveTo(arenaAt(2))
	assert(waitFor(function()
		return stage() == 2
	end, 4), "stage 2 did not open")
	out() -- a new run: Stage 1 brings its slimes again
	moveTo(arenaAt(1))
	assert(waitFor(function()
		return stage() == 1 and player:GetAttribute("TowerLeft") == 3
	end, 5), "stage 1 did not bring its slimes again")
	coins = progress().coins
	win()
	task.wait(1)
	assert(progress().tower.best == 1 and progress().coins - coins < first, "a second clear paid the clear reward")
	out()
end, alone = true })

table.insert(checks, { "tower: leaving any way removes my enemies; the Lobby button and a fall bring me to the lobby", function()
	restored({ tower = { best = 3 }, level = 30 })
	out()
	for _, how in { "walk", "leave", "fall" } do
		moveTo(arenaAt(2))
		assert(waitFor(function()
			return #mineOwned() == 4
		end, 6), how .. ": stage 2's enemies did not come")
		if how == "walk" then
			moveTo(CFrame.new(0, 3.5, 60))
		elseif how == "leave" then
			Remotes.Tower:FireServer("leave")
		else
			fall()
		end
		assert(waitFor(function()
			return #mineOwned() == 0
		end, 3), "enemies left after " .. how)
		if how == "leave" then -- the Lobby button's move is covered and comes a moment later
			assert(waitFor(function()
				return flatDist(here(), lobbySpawn()) < 6
			end, 10), "the Lobby button did not put me at the lobby's spawn")
		end
	end
	char = player.CharacterAdded:Wait()
	task.wait(3)
	local spawnAt = workspace.SpawnLocation.Position
	assert(stage() == nil and #mineOwned() == 0 and not CastZones.inTower(here()) and flatDist(here(), spawnAt) < 12,
		"after a fall I came back at " .. tostring(here()) .. ", stage " .. tostring(stage()))
	out()
end, alone = true })

table.insert(checks, { "tower: a stage's enemies come out of its caves, one after another", function()
	restored({ tower = { best = 3 }, level = 30 })
	out()
	local caves = cavesOf(2)
	assert(#caves == 3, "arena 2 has " .. #caves .. " caves, want 3 for its 4 enemies")
	moveTo(arenaAt(2) + Vector3.new(0, 0, 40))
	assert(waitFor(function()
		return stage() == 2 and player:GetAttribute("TowerLeft") == 4
	end, 4), "stage 2 did not begin with 4 to come")
	local firstSeen, inCave = nil, false
	assert(waitFor(function()
		local list = mineOwned()
		if #list > 0 and not firstSeen then
			firstSeen = #list
			for _, e in list do
				for _, m in caves do
					if flatDist(e.pos, m.Position) < 5 and math.abs(e.pos.X) > 47 then
						inCave = true
					end
				end
			end
		end
		return firstSeen ~= nil
	end, 3), "no enemy came")
	assert(firstSeen < 4 and inCave, "the first enemies: " .. tostring(firstSeen) .. " at once, one in a cave: " .. tostring(inCave))
	assert(waitFor(function()
		local list = mineOwned()
		if #list < 4 then
			return false
		end
		for _, e in list do
			if math.abs(e.pos.X) > 44 then
				return false -- still in its cave's mouth
			end
		end
		return true
	end, 9), "not all four came out of their caves")
	out()
end, alone = true })

table.insert(checks, { "tower: a stage cleared on this run stays clear, back in the lobby it fills again", function()
	restored({ tower = { best = 3 }, level = 30 })
	out()
	moveTo(arenaAt(1))
	assert(waitFor(function()
		return stage() == 1 and player:GetAttribute("TowerLeft") == 3
	end, 4), "stage 1 did not begin")
	task.wait(1.5)
	win()
	assert(waitFor(function()
		return player:GetAttribute("TowerCleared") == true
	end, 4), "stage 1 was not cleared")
	moveTo(arenaAt(2))
	assert(waitFor(function()
		return stage() == 2 and #mineOwned() > 0
	end, 5), "stage 2 brought nothing")
	moveTo(arenaAt(1)) -- back: stage 1 stays clear
	assert(waitFor(function()
		return stage() == 1
	end, 4), "not back in stage 1")
	task.wait(2.5)
	assert(player:GetAttribute("TowerCleared") == true and #mineOwned() == 0, "stage 1 brought enemies again on the same run")
	assert(string.find(texts(pg.SpellsmithTower), "Stage 1  ·  Clear", 1, true), "the bar says " .. texts(pg.SpellsmithTower))
	moveTo(arenaAt(2)) -- stage 2 was left uncleared: it begins again
	assert(waitFor(function()
		return stage() == 2 and player:GetAttribute("TowerLeft") == 4
	end, 5), "stage 2 did not begin again")
	out() -- the run is over
	moveTo(arenaAt(1))
	assert(waitFor(function()
		return stage() == 1 and #mineOwned() > 0
	end, 5), "stage 1 brought no enemies on a new run")
	out()
end, alone = true })

table.insert(checks, { "tower: the bar and its Lobby button show anywhere in the tower, the funnel too", function()
	restored({ tower = { best = 3 } })
	out()
	assert(waitFor(function()
		return not pg.SpellsmithTower.Enabled
	end, 2), "the tower's bar shows in the lobby")
	moveTo(CFrame.new(0, 3.5, 0)) -- the funnel, south of gate 1
	local button = pg.SpellsmithTower:FindFirstChild("Leave", true)
	assert(waitFor(function()
		return pg.SpellsmithTower.Enabled and string.find(texts(pg.SpellsmithTower), "Endless Tower", 1, true) ~= nil
			and button and button.Text == "Lobby"
	end, 3), "in the funnel the bar says " .. texts(pg.SpellsmithTower) .. " with " .. (button and button.Text or "no button"))
	Remotes.Tower:FireServer("leave")
	assert(waitFor(function()
		return flatDist(here(), lobbySpawn()) < 6
	end, 10), "the Lobby button in the funnel did not take me to the lobby")
	out()
end, alone = true })

table.insert(checks, { "tower: through a green gate a whoosh, into a red one a thud and the stage to clear", function()
	restored({ tower = { best = 1 } })
	out()
	local Audio = require(player.PlayerScripts:FindFirstChild("SpellsmithClient", true).AudioAssets)
	local heard = {}
	local watch = workspace.DescendantAdded:Connect(function(d)
		if d:IsA("Sound") and d.SoundId == Audio.sheet6 then
			for name, r in Audio.regions6 do
				if math.abs(d.PlaybackRegion.Min - r[1]) < 0.01 then
					heard[name] = true
				end
			end
		end
	end)
	local ok, err = pcall(function()
		moveTo(arenaAt(1))
		assert(waitFor(function()
			return stage() == 1
		end, 4), "not in stage 1")
		local gz = CastZones.tower().gate1.Z - CastZones.tower().pitch -- gate 2: open (best 1)
		moveTo(CFrame.lookAt(Vector3.new(0, 3.5, gz + 2), Vector3.new(0, 3.5, gz - 10)))
		task.wait(0.3)
		moveTo(CFrame.lookAt(Vector3.new(0, 3.5, gz - 3), Vector3.new(0, 3.5, gz - 10)))
		assert(waitFor(function()
			return heard.gate_pass
		end, 2), "no whoosh through the green gate 2")
		local red = gz - CastZones.tower().pitch -- gate 3: shut
		moveTo(CFrame.lookAt(Vector3.new(0, 3.5, red + 2.5), Vector3.new(0, 3.5, red - 10)))
		-- walk north into it (MoveTo: since 2026-12-16 a Humanoid:Move from here no longer steers the wizard); the toast
		-- clears itself after 2.2 s: note what it says as it says it
		local label, said = pg.SpellsmithToast.Toast:FindFirstChild("Text"), ""
		local listen = label:GetPropertyChangedSignal("Text"):Connect(function()
			if string.find(label.Text, "Clear Stage", 1, true) then
				said = label.Text
			end
		end)
		local hum = char:FindFirstChildOfClass("Humanoid")
		local t0 = os.clock()
		hum:MoveTo(Vector3.new(0, 3.5, red - 8)) -- past the gate, which stops the walk
		while os.clock() - t0 < 1.5 and not heard.gate_bump do
			task.wait()
		end
		hum:MoveTo(char:GetPivot().Position)
		task.wait(0.2)
		listen:Disconnect()
		assert(heard.gate_bump, "no thud at the red gate 3")
		assert(said == "Clear Stage 2 first", "the toast at the red gate 3: " .. said)
	end)
	watch:Disconnect()
	out()
	assert(ok, err)
end, alone = true })

table.insert(checks, { "tower: a first clear breaks the next red gate into pieces, with a crash, and the green one comes in", function()
	restored({ tower = { best = 2 }, level = 30 })
	out()
	local Audio = require(player.PlayerScripts:FindFirstChild("SpellsmithClient", true).AudioAssets)
	local crash, shards = false, 0
	local watch = workspace.DescendantAdded:Connect(function(d)
		if d:IsA("Sound") and d.SoundId == Audio.sheet6 and math.abs(d.PlaybackRegion.Min - Audio.regions6.gate_break[1]) < 0.01 then
			crash = true
		elseif d:IsA("BasePart") and d.Name == "GateShard" then
			shards += 1
		end
	end)
	local ok, err = pcall(function()
		moveTo(arenaAt(3) + Vector3.new(0, 0, 30))
		assert(waitFor(function()
			return stage() == 3
		end, 5), "not in stage 3")
		local gate = gates():WaitForChild("Gate4", 5)
		assert(gate and gate.CanCollide, "gate 4 is not red before the clear")
		task.wait(1)
		win()
		task.wait(0.8)
		assert(gate.CanCollide and shards == 0, "gate 4 broke at once: it should stay red 2 s after the clear")
		assert(waitFor(function()
			return crash and shards >= 48
		end, 5), string.format("the break: crash %s, %d pieces", tostring(crash), shards))
		assert(not gate.CanCollide and gate.Color.G > gate.Color.R, "gate 4 did not turn green and open")
		assert(waitFor(function()
			return gate.Transparency < 0.95
		end, 3), "the green gate never came in: " .. gate.Transparency)
		task.wait(3.5)
		local left = 0
		for _, d in workspace:GetDescendants() do
			if d.Name == "GateShard" then
				left += 1
			end
		end
		assert(left == 0, left .. " pieces of the gate left 3.5 s later")
	end)
	watch:Disconnect()
	out()
	assert(ok, err)
end, alone = true })

table.insert(checks, { "tower: Continue, at the pad by the bridge or after a fall, takes me to my furthest open stage", function()
	restored({ tower = { best = 7 }, level = 30 })
	out()
	local pad = workspace.Map.Tower:WaitForChild("ContinuePad", 5)
	assert(pad, "no Continue pad")
	moveTo(CFrame.new(pad.Position + Vector3.new(0, 3.5, 5)))
	local sign = pad:WaitForChild("ContinueSign", 5)
	waitFor(function() -- the sign follows the new save a moment later (it said Stage 60 after a save at 59, 2026-12-16)
		return sign and sign.Enabled and string.find(texts(sign), "Stage 8", 1, true) ~= nil
	end, 4)
	assert(sign and sign.Enabled and string.find(texts(sign), "Stage 8", 1, true), "the pad's sign says " .. (sign and texts(sign) or "nothing"))
	assert(pad.ContinuePrompt.Enabled, "the pad's prompt is off")
	Remotes.Tower:FireServer("continue") -- as its prompt does
	assert(waitFor(function()
		return stage() == 8
	end, 12), "Continue did not take me to stage 8")
	fall()
	char = player.CharacterAdded:Wait()
	assert(waitFor(function()
		return pg.SpellsmithContinue.Enabled and string.find(texts(pg.SpellsmithContinue), "Back to Stage 8", 1, true) ~= nil
	end, 6), "after the fall the bar says " .. texts(pg.SpellsmithContinue))
	Remotes.Tower:FireServer("continue") -- as its button does
	assert(waitFor(function()
		return stage() == 8
	end, 12), "Continue after the fall did not take me back to stage 8")
	assert(waitFor(function()
		return not pg.SpellsmithContinue.Enabled
	end, 2), "the Continue bar stayed in the tower")
	out()
	restored({ tower = { best = 0 }, tutorial = "done" })
	task.wait(1)
	assert(not pad.ContinuePrompt.Enabled and not sign.Enabled, "the pad offers Continue to a player who has cleared nothing")
	out()
end, alone = true })

table.insert(checks, { "tower: an enemy's plate: its name with nothing behind it, its bar green, orange under half, red at a fifth or less", function()
	restored({ tower = { best = 1 }, level = 30 })
	out()
	moveTo(arenaAt(1) + Vector3.new(0, 0, 30))
	local model
	assert(waitFor(function()
		for _, m in workspace.Enemies:GetChildren() do
			if m:GetAttribute("Owner") == player.UserId and m:FindFirstChild("HealthBar", true) then
				model = m
				return true
			end
		end
		return false
	end, 6), "no slime of mine came")
	local plate = model:FindFirstChild("HealthBar", true)
	assert(plate:FindFirstChild("Name").BackgroundTransparency == 1, "the name still has a background") -- (plate.Name is the gui's name)
	local function colour()
		local mid = plate.Bar.Fill:FindFirstChildOfClass("UIGradient").Color.Keypoints[2].Value
		return if mid.G > mid.R * 1.5 then "green" elseif mid.R > 0.9 and mid.G > 0.45 then "orange" elseif mid.R > mid.G * 2 then "red" else tostring(mid)
	end
	assert(colour() == "green", "at full health the bar is " .. colour())
	Remotes.Market:FireServer("devHurt", 0.4)
	assert(waitFor(function()
		return colour() == "orange"
	end, 3), "at 40 % the bar is " .. colour())
	Remotes.Market:FireServer("devHurt", 0.2)
	assert(waitFor(function()
		return colour() == "red"
	end, 3), "at 20 % the bar is " .. colour())
	out()
end, alone = true })

table.insert(checks, { "tower: a locked stage gives nothing and puts me back", function()
	restored({ tower = { best = 0 } })
	out()
	moveTo(arenaAt(1))
	assert(waitFor(function()
		return stage() == 1
	end, 4), "stage 1 did not begin")
	char:PivotTo(arenaAt(2))
	task.wait(2)
	assert(stage() == 1 and CastZones.towerArena(here()) == 1, "walking into the locked stage 2 did not put me back into arena 1")
	char:PivotTo(arenaAt(5))
	assert(waitFor(function() -- a far move is covered, and the place there streams in first
		return stage() == nil and flatDist(here(), CastZones.tower().entrance.Position) < 6
	end, 12) and progress().tower.best == 0, "a jump into stage 5 was not sent back to the entrance")
	out()
end, alone = true })

table.insert(checks, { "tower: a save without the field starts at 0, and a rebirth keeps it", function()
	assert(restored({}, true).tower.best == 0, "a save without the tower did not start at 0")
	restored({ tower = { best = 7 }, level = 25 })
	Remotes.Meta:FireServer("rebirth")
	task.wait(1.5)
	local s = progress()
	assert(s.rebirths == 1 and s.tower.best == 7, "after a rebirth: rebirths " .. tostring(s.rebirths) .. ", best " .. tostring(s.tower.best))
	out()
end, alone = true })

table.insert(checks, { "tower: gates are green up to my best stage plus one and red past it, the bar counts my enemies", function()
	restored({ tower = { best = 1 } })
	moveTo(arenaAt(1))
	local function open(i)
		local g = gates():FindFirstChild("Gate" .. i)
		return g and not g.CanCollide and g.Color.G > g.Color.R
	end
	assert(waitFor(function()
		return open(1) and open(2) and gates():FindFirstChild("Gate3") ~= nil and not open(3)
	end, 5), "the gates are not green, green, red")
	assert(string.find(texts(gates().Gate2), "Stage 2", 1, true), "gate 2 does not say Stage 2")
	assert(waitFor(function()
		return string.find(texts(pg.SpellsmithTower), "Stage 1  ·  3 left", 1, true) ~= nil and goalNow() == ""
	end, 5), "the bar says " .. texts(pg.SpellsmithTower) .. " and the goals panel " .. goalNow())
	win()
	assert(waitFor(function()
		return string.find(texts(pg.SpellsmithTower), "Stage 1  ·  Clear", 1, true) ~= nil
	end, 3), "the bar does not say Clear")
	out()
end, alone = true })

-- all six bosses since 2026-12-16 (the Djinn at 40, the Titan at 50, the Lich at 60): run it alone, it takes minutes
table.insert(checks, { "tower: boss stages: the boss with its minions, never past the cap, cleared when the boss falls", function()
	for _, n in { 10, 20, 30, 40, 50, 60 } do
		restored({ tower = { best = n - 1 }, level = 80 })
		out()
		moveTo(byStone())
		Remotes.Tower:FireServer("jump", n)
		assert(waitFor(function()
			return stage() == n
		end, 12), "no jump to " .. n)
		assert(waitFor(function()
			return #mineOwned() == 1 + TowerConfig.bossMinions
		end, 5), "stage " .. n .. " has " .. #mineOwned() .. " enemies")
		for _, e in mineOwned() do
			assert(not e.dormant, e.type .. " sleeps")
		end
		assert(string.find(texts(gates()["Gate" .. n]), "BOSS", 1, true), "gate " .. n .. " does not say BOSS")
		local t = os.clock()
		while n == 10 and os.clock() - t < 12 do -- past the Guardian's first summons
			assert(#mineOwned() <= TowerConfig.maxEnemies, "over the cap")
			task.wait(0.5)
		end
		win()
		assert(waitFor(function()
			return player:GetAttribute("TowerCleared") == true and #mineOwned() == 0
		end, 4) and progress().tower.best == n, "stage " .. n .. " was not cleared")
	end
	out()
end, alone = true })

-- sixty arenas since 2026-12-16: the lap comes after arena 60 (after arena 30 until then)
table.insert(checks, { "tower: the lap: past arena 60 comes stage 61 in arena 1, stronger, under the lobby's music", function()
	restored({ tower = { best = 60 }, level = 80 })
	out()
	moveTo(byStone())
	Remotes.Tower:FireServer("jump", 60)
	assert(waitFor(function()
		return stage() == 60
	end, 12), "no jump to 60")
	win()
	task.wait(1)
	local lobby = game:GetService("SoundService"):FindFirstChild("Music_lobby")
	assert(waitFor(function()
		return lobby and lobby.Volume > 0
	end, 6), "the lobby's music does not play in arena 60")
	moveTo(arenaAt(60) + Vector3.new(0, 0, -64))
	assert(waitFor(function()
		return stage() == 61 and CastZones.towerArena(here()) == 1
	end, 15), "no stage 61 in arena 1")
	assert(waitFor(function()
		return #mineOwned() == 3
	end, 5) and mineOwned()[1].hp > 35, "stage 61's slimes are not stronger")
	assert(string.find(texts(gates().Gate2), "62", 1, true), "gate 2 does not say 62 on the second lap")
	out()
end, alone = true })

table.insert(checks, { "tower: the jump stone takes me to my next stage or any fifth stage I cleared, and nowhere else", function()
	restored({ tower = { best = 12 } })
	out()
	Remotes.Tower:FireServer("jump", 13)
	task.wait(2)
	assert(stage() == nil, "a jump away from the stone worked")
	moveTo(byStone())
	Remotes.Tower:FireServer("jump", 12)
	task.wait(2)
	assert(stage() == nil, "a jump to a stage not offered worked")
	Remotes.Tower:FireServer("jump", 10)
	assert(waitFor(function()
		return stage() == 10
	end, 12), "the jump to the beaten boss stage 10 did not work")
	out()
end, alone = true })

table.insert(checks, { "tower: the Highest Stage board stands with the other two", function()
	local boards = workspace.Map.Lobby.Leaderboards
	assert(boards:FindFirstChild("Power") and boards:FindFirstChild("Stage") and boards:FindFirstChild("Rebirths"), "three boards are not there")
	assert(waitFor(function()
		return string.find(texts(boards.Stage), "HIGHEST STAGE", 1, true) ~= nil
	end, 5), "the middle board does not say HIGHEST STAGE")
end, alone = true })

-- gear section (since 2026-12-16; wiki/concepts/gear-and-enchanting.md): essence, enchanting, the gear slots and the
-- Wizard Gear window. Every one is alone: `python tools/run_checks.py <studio id> "gear:"` (the window's check asks the
-- runner for its clicks). They restore test saves (saving off) and move the player into the tower and back.
local GearConfig = require(RS.Spellsmith.Config)
local Enchant = GearConfig.Enchant
local function gear(action, a, b) -- one Gear request; the State the server answers with
	return answered(function()
		Remotes.Gear:FireServer(action, a, b)
	end)
end
local function lastNotice()
	local list = seen.notice or {}
	return list[#list] and tostring(list[#list].text) or ""
end
local TWO_WANDS = { Wand01 = { spells = { { ElementId = "Fire", BehaviorId = "Projectile", ModifierId = "None" }, false, false } },
	Wand02 = { spells = { false, false, false } } }

table.insert(checks, { "gear: an enchant costs its coins and essence and adds its numbers", function()
	local s = restored({ coins = 1000, essence = 100 })
	assert(s.essence == 100 and s.enchant.w[1] == 0, "the save's essence and levels did not come back")
	local before = s.stats
	s = gear("enchant", "w1")
	local coins, essence = GearConfig.enchantCost(1)
	assert(s.enchant.w[1] == 1, "Weapon I is at +" .. tostring(s.enchant.w[1]) .. " after one enchant")
	assert(s.coins == 1000 - coins and s.essence == 100 - essence,
		string.format("paid %d coins and %d essence, want %d and %d", 1000 - s.coins, 100 - s.essence, coins, essence))
	assert(math.abs(s.stats.damage - before.damage * (1 + Enchant.weapon.damage / 100)) < 0.001, "spell damage went " .. before.damage .. " -> " .. s.stats.damage)
	assert(s.stats.mana == before.mana + Enchant.weapon.mana, "mana went " .. before.mana .. " -> " .. s.stats.mana)
	assert(s.stats.power > before.power, "Power did not grow")
end, alone = true })

table.insert(checks, { "gear: an enchant short of essence or coins, or with nothing in the slot, is refused and says why", function()
	local s = restored({ coins = 1000, essence = 5 })
	seen.notice = nil
	s = gear("enchant", "w1")
	assert(s.enchant.w[1] == 0 and s.coins == 1000 and s.essence == 5, "an enchant short of essence went through")
	assert(waitFor(function()
		return string.find(lastNotice(), "essence", 1, true) ~= nil
	end, 2), "the refusal says '" .. lastNotice() .. "', not that essence is short")
	restored({ coins = 10, essence = 100 })
	seen.notice = nil
	s = gear("enchant", "w1")
	assert(s.enchant.w[1] == 0 and s.coins == 10 and s.essence == 100, "an enchant short of coins went through")
	assert(waitFor(function()
		return string.find(lastNotice(), "coins", 1, true) ~= nil
	end, 2), "the refusal says '" .. lastNotice() .. "', not that coins are short")
	restored({ coins = 1000, essence = 100 })
	s = gear("enchant", "cape")
	assert(s.enchant.cape == 0 and s.coins == 1000, "the Cape slot was enchanted with no cape worn")
	s = gear("enchant", "w2")
	assert(s.enchant.w[2] == 0 and s.coins == 1000, "an empty weapon slot was enchanted")
end, alone = true })

table.insert(checks, { "gear: a better wand put in a slot from anywhere keeps the slot's level", function()
	local s = restored({ owned = TWO_WANDS, enchant = { w = { 3, 0, 0 }, cape = 0 } })
	assert(s.enchant.w[1] == 3 and s.carried[1] == "Wand01", "the save's Weapon I at +3 did not come back")
	s = gear("carry", "Wand02", 1) -- the player stands at the training dummy, far from Wands & Staffs
	assert(s.carried[1] == "Wand02" and s.enchant.w[1] == 3, "Weapon I holds " .. tostring(s.carried[1]) .. " at +" .. tostring(s.enchant.w[1]))
	local item = GearConfig.item("Wand02")
	assert(math.abs(s.stats.damage - item.damage * (1 + 3 * Enchant.weapon.damage / 100)) < 0.001, "damage is " .. s.stats.damage .. " with Wand II at +3")
end, alone = true })

table.insert(checks, { "gear: a carried wand never moves into an empty slot; a new one fills it", function()
	local s = restored({ owned = TWO_WANDS })
	s = gear("carry", "Wand01", 2)
	assert(s.carried[1] == "Wand01" and s.carried[2] == nil and s.active == 1, "moving the wand in hand to an empty slot left " .. tostring(s.carried[1]) .. ", " .. tostring(s.carried[2]))
	if s.carry >= 2 then -- the Holster's +1 (Studio counts the creator as owning every pass)
		s = gear("carry", "Wand02", 2)
		assert(s.carried[2] == "Wand02" and s.carried[1] == "Wand01" and s.active == 1, "Wand II did not fill the empty Weapon II")
	end
end, alone = true })

table.insert(checks, { "gear: Hold puts a carried wand in hand", function()
	local s = restored({ level = 8, owned = TWO_WANDS, carried = { "Wand01", "Wand02" }, active = 1 })
	assert(#s.carried == 2 and s.active == 1, "two wands are not carried at level 8")
	task.wait(Config.SwapCooldown or 1)
	s = gear("hold", 2)
	assert(s.active == 2, "Weapon II is not in hand after Hold")
end, alone = true })

table.insert(checks, { "gear: an owned cape goes on from anywhere; the Cape slot's level adds health and defense to any cape", function()
	local s = restored({ capes = { "Wanderer", "Ember" }, cape = "Wanderer", enchant = { w = { 0, 0, 0 }, cape = 2 } })
	local stats = GearConfig.Stats
	assert(s.stats.health == stats.health + GearConfig.cape("Wanderer").health + 2 * Enchant.cape.health, "health is " .. s.stats.health)
	assert(s.stats.defense == 2 * Enchant.cape.defense, "defense is " .. s.stats.defense .. "% with the Set Spark and the Cape slot at +2")
	s = gear("wear", "Ember")
	assert(s.cape == "Ember", "the Ember Cloak did not go on away from the Cape Hall")
	assert(s.stats.health == stats.health + GearConfig.cape("Ember").health + 2 * Enchant.cape.health, "the level did not stay with the Cape slot")
	s = gear("unwear", "Ember")
	assert(s.cape == nil and s.stats.health == stats.health and s.stats.defense == 0, "with no cape on, the Cape slot still adds")
end, alone = true })

table.insert(checks, { "gear: the server's damage follows the in-hand slot's enchant", function()
	restored({})
	standAt(25)
	local plain = cast("Fire", "Projectile")
	restored({ enchant = { w = { 10, 0, 0 }, cape = 0 } })
	standAt(25)
	task.wait(0.7) -- Test Spell allows one every 0.6 s
	local strong = cast("Fire", "Projectile")
	near(strong, plain * (1 + 10 * Enchant.weapon.damage / 100), "a Fireball from Weapon I at +10")
end, alone = true })

-- the enchant aura (since the evening of 2026-12-16, EnchantAura.luau): drawn by this client from the attributes the
-- server puts on the item, a new layer every five levels, in the item's own colours
local function auraOf(item)
	local folder = item and item:FindFirstChild("EnchantAura")
	local beams = 0
	for _, d in item and item:GetDescendants() or {} do
		if d:IsA("Beam") then
			beams += 1
		end
	end
	return folder, beams
end
local function hasLayer(item, name)
	return item ~= nil and item:FindFirstChild(name, true) ~= nil
end

table.insert(checks, { "gear: an enchanted item wears its aura in its own colours, a new layer every five levels, none at +0", function()
	restored({ enchant = { w = { 1, 0, 0 }, cape = 0 } })
	assert(waitFor(function()
		return auraOf(char:FindFirstChild("Wand")) ~= nil
	end, 5), "the Set Spark at +1 has no aura")
	local wand = char.Wand
	local _, beams = auraOf(wand)
	assert(hasLayer(wand, "Sheath") and hasLayer(wand, "Motes") and beams == 0 and not hasLayer(wand, "Flames"), "+1 is not a sheath and motes alone")
	assert(wand:GetAttribute("AuraColor") == GearConfig.Enchant.colors.Wand01[1], "its colour is " .. tostring(wand:GetAttribute("AuraColor")) .. ", not the Set Spark's")
	-- +5 one ribbon (six curved beams), +7 two, +10 flames, +12 three ribbons, +15 the crown's flare, +20 the column
	for _, step in { { 5, nil, 1 }, { 7, nil, 2 }, { 10, "Flames", 2 }, { 12, "Flames", 3 }, { 15, "Flare", 3 }, { 20, "Column", 3 } } do
		restored({ enchant = { w = { step[1], 0, 0 }, cape = 0 } })
		assert(waitFor(function()
			local folder = auraOf(char:FindFirstChild("Wand"))
			return folder ~= nil and folder:GetAttribute("Level") == step[1]
		end, 5), "no aura of +" .. step[1])
		wand = char.Wand
		_, beams = auraOf(wand)
		assert(beams == step[3] * 6, "+" .. step[1] .. " has " .. beams .. " ribbon beams, want " .. step[3] * 6)
		assert(not step[2] or hasLayer(wand, step[2]), "+" .. step[1] .. " has no " .. tostring(step[2]))
	end
	restored({})
	assert(waitFor(function()
		return auraOf(char:FindFirstChild("Wand")) == nil
	end, 5), "the aura stayed at +0")
end, alone = true })

table.insert(checks, { "gear: the worn cape wears the Cape slot's aura in the cape's colours", function()
	restored({ capes = { "Wanderer" }, cape = "Wanderer", enchant = { w = { 0, 0, 0 }, cape = 10 } })
	assert(waitFor(function()
		return auraOf(char:FindFirstChild("WizardCape")) ~= nil
	end, 6), "the Wanderer's Cape at +10 has no aura")
	local cape = char.WizardCape
	local _, beams = auraOf(cape)
	assert(hasLayer(cape, "Flames") and beams == 12, "+10 on a cape: flames " .. tostring(hasLayer(cape, "Flames")) .. ", " .. beams .. " ribbon beams (want 12)")
	assert(cape:GetAttribute("AuraColor") == GearConfig.cape("Wanderer").color, "its colour is not the Wanderer's")
	restored({})
end, alone = true })

table.insert(checks, { "gear: tower enemies and a first clear pay essence, and the tower bar counts it", function()
	local s = restored({ tower = { best = 1, rune = "taken" } })
	assert(s.essence == 0, "the test save has essence")
	moveTo(arenaAt(2))
	assert(waitFor(function()
		return stage() == 2
	end, 8), "not in stage 2")
	local want = #require(RS.Spellsmith.TowerStages).enemies(2)
	assert(waitFor(function()
		return #mineOwned() == want
	end, 10), "stage 2's enemies did not all come out")
	win()
	local total = want * GearConfig.enemyEssence({}, require(RS.Spellsmith.TowerStages).strength(2)) + GearConfig.clearEssence(2, false)
	assert(waitFor(function()
		return snapshot.essence == total
	end, 8), "essence is " .. tostring(snapshot.essence) .. ", want " .. total .. " (" .. want .. " enemies and the first clear)")
	local chip = pg.SpellsmithTower:FindFirstChild("Essence", true)
	assert(chip and waitFor(function()
		return chip.Amount.Text == tostring(total)
	end, 3), "the tower bar's essence counter says " .. tostring(chip and chip.Amount.Text))
	out()
end, alone = true })

table.insert(checks, { "gear: the Gear button opens the window; the forge enchants the slot in hand", function()
	restored({ coins = 1000, essence = 100 })
	calm()
	ask("click SpellsmithMetaHUD.Grid.Gear.Button")
	assert(waitFor(function()
		return pg:FindFirstChild("SpellsmithGear") ~= nil and pg.SpellsmithGear.Enabled
	end, 3), "the Wizard Gear window did not open")
	local body = pg.SpellsmithGear.Stage.Body
	assert(body.Gear.Visible, "it did not open on the Gear tab")
	assert(string.find(texts(body.Gear.Right.w1), "Set Spark", 1, true), "Weapon I's card does not name the Set Spark")
	assert(body.Gear.Head.Tile.Padlock.Visible, "the Head slot shows no padlock")
	ask("click SpellsmithGear.Stage.Body.Tabs.Enchant")
	assert(waitFor(function()
		return body.Enchant.Visible
	end, 2), "the Enchant tab did not show")
	assert(string.find(texts(body.Enchant.Forge), "+1", 1, true), "the forge does not show +0 -> +1")
	local n = snapshots
	ask("click SpellsmithGear.Stage.Body.Enchant.Pane.Buy")
	assert(waitFor(function()
		return snapshots > n and snapshot.enchant.w[1] == 1
	end, 3), "the Enchant button did not enchant Weapon I")
	assert(waitFor(function()
		return string.find(texts(body.Enchant.w1), "+1", 1, true) ~= nil
	end, 2), "Weapon I's card in the forge does not say +1")
	assert(waitFor(function() -- the Set Spark has no effects of its own: the particles over it are its new aura's
		return body.Enchant.Forge:FindFirstChild("Particles", true) ~= nil
	end, 3), "the forge does not draw the +1 aura over the Set Spark")
	ask("click SpellsmithGear.Stage.Close")
	assert(not pg.SpellsmithGear.Enabled, "the close button did not close the window")
end, alone = true })

-- the window's own way to fill an empty weapon slot, clicked through (since 2026-12-16: the client dropped the slot on
-- its way to the server, so Equip did nothing, while the request sent straight from the checks worked)
table.insert(checks, { "gear: the window's Change and Equip put a new wand in an empty weapon slot", function()
	local s = restored({ owned = TWO_WANDS })
	assert(s.carry >= 2 and s.carried[1] == "Wand01" and s.carried[2] == nil, "the test save has no empty Weapon II (carry " .. tostring(s.carry) .. ")")
	calm()
	ask("click SpellsmithMetaHUD.Grid.Gear.Button")
	assert(waitFor(function()
		return pg:FindFirstChild("SpellsmithGear") ~= nil and pg.SpellsmithGear.Enabled
	end, 3), "the Wizard Gear window did not open")
	local page = pg.SpellsmithGear.Stage.Body.Gear
	ask("click SpellsmithGear.Stage.Body.Gear.Right.w2.Plate")
	assert(waitFor(function()
		return string.find(texts(page.Pane.Detail), "Empty slot", 1, true) ~= nil
	end, 2), "Weapon II's pane does not say Empty slot")
	ask("click SpellsmithGear.Stage.Body.Gear.Pane.Detail.Change")
	assert(waitFor(function()
		return page.Pane.Change.Visible and page.Pane.Change.List:FindFirstChild("Wand02") ~= nil
	end, 2), "the Change list does not offer Wand II")
	assert(page.Pane.Change.List:FindFirstChild("Wand01") == nil, "the Change list offers the wand Weapon I carries")
	ask("click SpellsmithGear.Stage.Body.Gear.Pane.Change.List.Wand02.Plate")
	local n = snapshots
	ask("click SpellsmithGear.Stage.Body.Gear.Pane.Change.Buy")
	assert(waitFor(function()
		return snapshots > n and snapshot.carried[2] == "Wand02"
	end, 3), "Equip left Weapon II with " .. tostring(snapshot.carried[2]))
	assert(snapshot.carried[1] == "Wand01" and snapshot.active == 1, "Weapon I or the wand in hand changed")
	assert(waitFor(function()
		return string.find(texts(page.Right.w2), GearConfig.item("Wand02").name, 1, true) ~= nil
	end, 2), "Weapon II's card does not name " .. GearConfig.item("Wand02").name)
	ask("click SpellsmithGear.Stage.Close")
end, alone = true })

-- quick cast section (since 2026-12-16; wiki/concepts/combat-and-controls.md): a spell's key or hotbar slot casts it at
-- once, at the locked target or else the aim, and held keeps casting; a click or tap only picks the target. Every one is
-- alone: `python tools/run_checks.py <studio id> "quick cast:"` presses the keys and clicks (its "hold", "clickat" and
-- "moveto"). The first three hold a still camera behind the player, looking at the training dummy, so where the dummy is
-- on the screen is known; the last needs the tutorial's Stage 1 (it resets the test save to a new player's).
local RunService = game:GetService("RunService")
local function stillCamera(on)
	RunService:UnbindFromRenderStep("SpellsmithCheckCam")
	local cam = workspace.CurrentCamera
	if not on then
		cam.CameraType = Enum.CameraType.Custom
		return
	end
	local at = dummy.PrimaryPart.Position
	local eye = at + Vector3.new(0, 9, 26) -- behind and over the player, who stands 12 studs south (+Z) of the dummy
	RunService:BindToRenderStep("SpellsmithCheckCam", Enum.RenderPriority.Camera.Value + 1, function()
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(eye, at)
	end)
	task.wait(0.3)
end
local function screen(pos) -- where a point in the world is on the screen, in the viewport pixels the runner's mouse takes
	local p = workspace.CurrentCamera:WorldToViewportPoint(pos)
	return math.floor(p.X + 0.5) .. " " .. math.floor(p.Y + 0.5)
end
local function locked() -- whether the target lock's reticle shows, and the angle in degrees, seen from the camera,
	-- between its anchor and the dummy's middle (the anchor hangs on the line of sight, just behind the player: TargetLock)
	local reticle = pg:FindFirstChild("SpellsmithLockReticle")
	local anchor = reticle and reticle.Adornee
	if not anchor then
		return reticle ~= nil, nil
	end
	local eye = workspace.CurrentCamera.CFrame.Position
	local dot = (anchor.Position - eye).Unit:Dot((dummy.PrimaryPart.Position - eye).Unit)
	return true, math.deg(math.acos(math.clamp(dot, -1, 1)))
end
local function atDummy(c) -- a cast event's aim, within 3 studs of the dummy across the ground
	local d = dummy.PrimaryPart.Position
	return c ~= nil and c.aim ~= nil and Vector3.new(c.aim.X - d.X, 0, c.aim.Z - d.Z).Magnitude < 3
end
local function withCamera(body) -- the check's body with the still camera, given back however it ends
	restored({})
	calm()
	standAt(12)
	stillCamera(true)
	if locked() then -- a lock left from before: a click on the ground lets it go
		ask("clickat " .. screen(dummy.PrimaryPart.Position + Vector3.new(16, -2.5, 0)))
	end
	local ok, err = pcall(body)
	stillCamera(false)
	assert(ok, err)
end

table.insert(checks, { "quick cast: a spell's key casts it at once where the cursor points; held, it keeps casting until let go", function()
	withCamera(function()
		ask("moveto " .. screen(dummy.PrimaryPart.Position))
		seen = {}
		ask("key One")
		assert(waitFor(function()
			return count("cast") >= 1
		end, 2), "a press of 1 cast nothing")
		assert(count("cast") == 1, count("cast") .. " casts from one press of 1")
		assert(atDummy(seen.cast[1]), "the cast went to " .. tostring(seen.cast[1].aim) .. ", not the dummy under the cursor")
		task.wait(0.8) -- the Fireball's cooldown
		seen = {}
		ask("hold One 2.2")
		local held = count("cast")
		assert(held >= 3, held .. " casts while 1 was held for 2.2 s, want 3 or more")
		task.wait(1.2)
		assert(count("cast") == held, "casting went on after 1 was let go")
	end)
end, alone = true })

table.insert(checks, { "quick cast: a click on an enemy locks it and casts nothing; a key then casts at it; a click on the ground lets go", function()
	withCamera(function()
		seen = {}
		ask("clickat " .. screen(dummy.PrimaryPart.Position))
		assert(waitFor(function()
			return (locked())
		end, 2), "a click on the dummy did not lock it")
		local _, angle = locked()
		assert(angle and angle < 3, "the lock's reticle is " .. tostring(angle) .. " degrees off the dummy")
		task.wait(0.6)
		assert(count("cast") == 0, "the click on the dummy cast " .. count("cast") .. " spells")
		local side = dummy.PrimaryPart.Position + Vector3.new(16, -2.5, 0) -- the ground off to the dummy's side
		ask("moveto " .. screen(side))
		ask("key One")
		assert(waitFor(function()
			return count("cast") >= 1
		end, 2), "a press of 1 with the dummy locked cast nothing")
		assert(atDummy(seen.cast[1]), "the cast went to " .. tostring(seen.cast[1].aim) .. " under the cursor, not the locked dummy")
		ask("clickat " .. screen(side))
		assert(waitFor(function()
			return not (locked())
		end, 2), "a click on the ground did not let the lock go")
		task.wait(0.5)
		assert(count("cast") == 1, "the click on the ground cast")
	end)
end, alone = true })

table.insert(checks, { "quick cast: a press on a hotbar slot casts it at the enemy ahead (the aim assist)", function()
	withCamera(function()
		seen = {}
		ask("click SpellsmithHUD.Hotbar.Slot1.Frame")
		assert(waitFor(function()
			return count("cast") >= 1
		end, 2), "a press on slot 1 cast nothing")
		task.wait(0.4)
		assert(count("cast") == 1, count("cast") .. " casts from one press on slot 1")
		assert(atDummy(seen.cast[1]), "the cast went to " .. tostring(seen.cast[1].aim) .. ", not the dummy ahead")
	end)
end, alone = true })

table.insert(checks, { "quick cast: in Stage 1 the tutorial's pointer shows slot 1's key over it until 1 is pressed", function()
	out()
	-- a new player's save (the Set Spark with Fireball in slot 1, Stage 1 not cleared), with the teleport's and the
	-- shield's introductions had, so a slime's hit brings no pointer of its own first
	restored({ tutorial = "stage1", tower = { best = 0 }, hints = { "teleport", "shield" } })
	moveTo(arenaAt(1))
	assert(waitFor(function()
		return stage() == 1
	end, 8), "not in Stage 1")
	local hint = pg:WaitForChild("SpellsmithHint", 5)
	assert(waitFor(function()
		return hint.Enabled
	end, Config.HintDelay + 4), "no pointer " .. Config.HintDelay .. " s into Stage 1 without a cast")
	local cap = hint.Key:FindFirstChild("Text")
	assert(cap and cap.Text == "1", "the pointer's key cap says '" .. tostring(cap and cap.Text) .. "', want 1")
	local slot = pg.SpellsmithHUD.Hotbar.Slot1.Frame
	local ringAt = hint.Ring.AbsolutePosition + hint.Ring.AbsoluteSize / 2
	local slotAt = slot.AbsolutePosition + slot.AbsoluteSize / 2
	assert((ringAt - slotAt).Magnitude < 12, string.format("the pointer's ring is %.0f px from slot 1's middle", (ringAt - slotAt).Magnitude))
	-- the pointer hides at the cast and comes back after Config.HintDelay without another: the runner's round trips can
	-- outlast that, so the moment it hides is caught as it happens
	local hidden = false
	local watch = hint:GetPropertyChangedSignal("Enabled"):Connect(function()
		hidden = hidden or not hint.Enabled
	end)
	seen = {}
	ask("key One")
	waitFor(function()
		return hidden
	end, 3)
	watch:Disconnect()
	assert(count("cast") >= 1, "a press of 1 in Stage 1 cast nothing")
	assert(hidden, "the pointer stayed after 1 was pressed")
	out()
end, alone = true })

local report, failed = {}, 0
Remotes.DevUnlockAll:FireServer()
task.wait(1)
standAt(25)
task.wait(0.5)
for _, check in checks do
	local selected = if ONLY then string.find(check[1], ONLY, 1, true) ~= nil else not check.alone
	if selected then
		local ok, err = pcall(check[2])
		if not ok then
			failed += 1
		end
		table.insert(report, (ok and "PASS " or "FAIL ") .. check[1] .. (ok and "" or " -- " .. tostring(err)))
		task.wait(0.7)
	end
end
if listener then
	listener:Disconnect() -- each run in a playtest would otherwise leave one more behind
end
if player:GetAttribute("Mission") then
	Remotes.Mission:FireServer("leave") -- back to the lobby: the run and what is left of its enemies are cleared
end
table.insert(report, failed == 0 and "ALL PASS" or failed .. " FAILED")
return table.concat(report, "\n")
