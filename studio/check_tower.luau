-- Data and map check for the endless tower (wiki/concepts/endless-tower.md, since 2026-12-15): TowerStages over
-- Config.Tower, and the marks studio/build_tower.luau leaves on Map.Tower that CastZones reads. Run in Studio, Edit
-- mode, through `execute_luau`. Requires a clone of the whole Spellsmith folder (Studio caches a module's first
-- require). Returns "ok: tower".
local copy = game:GetService("ReplicatedStorage").Spellsmith:Clone()
copy.Name = "SpellsmithTowerCheck"
copy.Parent = game:GetService("ServerStorage")
local ok, result = pcall(function()
	local T, S = require(copy.Config).Tower, require(copy.TowerStages)
	assert(T.open == math.huge, "stages past 10 are not open")
	-- sixty arenas since 2026-12-16 (thirty before): stage 61 is arena 1 again, a lap up
	assert(T.arenas == 60, "the tower has " .. T.arenas .. " arenas")
	assert(S.arena(1) == 1 and S.arena(60) == 60 and S.arena(61) == 1 and S.arena(121) == 1, "arena of a stage")
	assert(S.lap(60) == 0 and S.lap(61) == 1, "lap of a stage")
	local one = S.enemies(1)
	assert(#one == 3 or #one == 4, "stage 1 has " .. #one)
	for _, id in one do
		assert(id == "GreenSlime", "stage 1 has a " .. id)
	end
	assert(S.boss(9) == nil and S.boss(10) == "Guardian" and S.boss(20) == "MyceliumOverlord" and S.boss(30) == "SporeBehemoth"
		and S.boss(40) == "PyroclasticDjinn" and S.boss(50) == "GlacialTitan" and S.boss(60) == "SoulreaverLich" and S.boss(70) == "Guardian", "bosses")
	assert(#S.enemies(10) == T.bossMinions and S.theme(11).name == "Mire" and S.theme(31).name == "Inferno" and S.theme(41).name == "Glacier"
		and S.theme(51).name == "Crypt" and S.theme(61).name == "Forest", "themes")
	-- the Inferno's own mix of its two kinds; every enemy a stage names has a type
	assert(table.concat(S.enemies(32), ",") == "CinderScamp,CinderScamp,CinderScamp,CinderBrute", "stage 32 " .. table.concat(S.enemies(32), ","))
	assert(S.enemies(40)[1] == "CinderScamp" and S.enemies(50)[1] == "FrostShardling" and S.enemies(60)[1] == "CryptWraith", "the bosses' minions")
	for _, cap in { 8, 6, 5 } do
		T.maxEnemies = cap
		for n = 1, 130 do
			assert(#S.enemies(n) >= 1 and #S.enemies(n) + (S.boss(n) and 1 or 0) <= cap, "stage " .. n .. " at cap " .. cap)
			assert(S.strength(n + 1) > S.strength(n), "strength does not grow at " .. n)
		end
	end
	assert(S.strength(1) == 1 and math.abs(S.strength(11) - (1 + 10 * T.growth)) < 1e-9 and S.strength(31) > S.strength(30), "strength")
	assert(S.clearReward(1).coins == 25 and S.clearReward(1).xp == 15 and S.clearReward(10).coins == 350, "clear rewards")
	T.open = 10
	assert(S.unlocked(0, 1) and not S.unlocked(0, 2) and not S.unlocked(10, 11), "unlocked with 10 open")
	T.open = math.huge
	assert(S.unlocked(10, 11), "unlocked with all open")
	-- every fifth stage cleared and the next (since 2026-12-15), and Continue's furthest open stage
	assert(table.concat(S.jumps(0), ",") == "1" and table.concat(S.jumps(12), ",") == "5,10,13" and table.concat(S.jumps(30), ",") == "5,10,15,20,25,30,31"
		and #S.jumps(60) == 13 and S.jumps(60)[13] == 61,
		"jumps " .. table.concat(S.jumps(12), ","))
	assert(S.continueTo(0) == 1 and S.continueTo(24) == 25, "continueTo " .. tostring(S.continueTo(24)))

	-- every enemy and boss the tower names has a rig in the place (since 2026-12-16: the tower's own in TowerEnemyModels,
	-- the two bosses' staffs on their grip motors, the scaled copies posed as their originals)
	local storage = game:GetService("ServerStorage").Spellsmith
	local function rig(kind)
		for _, name in { "EnemyModels", "Mission2EnemyModels", "Mission3EnemyModels", "TowerEnemyModels" } do
			local f = storage:FindFirstChild(name)
			if f and f:FindFirstChild(kind) then
				return f[kind]
			end
		end
		return nil
	end
	for _, theme in T.themes do
		for _, kind in theme.enemies do
			assert(rig(kind), "no rig for " .. kind)
		end
		assert(rig(theme.boss), "no rig for " .. theme.boss)
	end
	for _, boss in { "PyroclasticDjinn", "GlacialTitan" } do
		local grip = rig(boss).PrimaryPart:FindFirstChild("StaffGrip")
		assert(grip and grip:IsA("Motor6D") and grip.Part1 and grip:GetAttribute("Bone") and typeof(grip:GetAttribute("Offset")) == "CFrame",
			boss .. " holds no staff")
	end
	assert(rig("CinderBrute"):GetAttribute("ArtKind") == "CinderScamp" and rig("CryptWraith"):GetAttribute("ArtKind") == "SoulreaverLich",
		"the scaled copies do not name their originals")

	-- the map (skipped in a place without the tower)
	local tower = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Tower")
	if not tower then
		return "ok: tower (data only: no Map.Tower)"
	end
	local Z = require(copy.CastZones)
	assert(#tower.Gates:GetChildren() == 3 * (T.arenas + 1) and tower:GetAttribute("Arenas") == T.arenas and tower:FindFirstChild("JumpStone"),
		"the gates, the arena count or the jump stone")
	for i = 1, T.arenas + 1 do
		local g = tower.Gates:FindFirstChild("Gate" .. i)
		assert(g and g:GetAttribute("Arena") == i, "gate " .. i)
	end
	assert(tower.JumpStone:FindFirstChild("JumpPrompt", true), "the jump stone has no prompt")
	local gate1 = tower:GetAttribute("Gate1")
	assert(Z.towerArena(Z.arenaCentre(1)) == 1 and Z.towerArena(gate1 - Vector3.new(0, 0, 1)) == 1 and Z.towerArena(gate1 + Vector3.new(0, 0, 1)) == nil,
		"arena 1's slot")
	assert(Z.towerArena(Z.arenaCentre(2)) == 2 and Z.towerArena(Z.arenaCentre(1) + Vector3.new(80, 0, 0)) == nil, "arena 2's slot, or beside the tower")
	assert(Z.towerArena(Z.arenaCentre(30)) == 30 and Z.towerArena(Z.arenaCentre(31)) == 31, "arenas 30 and 31")
	assert(Z.towerArena(Z.arenaCentre(T.arenas)) == T.arenas and Z.towerArena(Z.arenaCentre(T.arenas) + Vector3.new(0, 0, -60)) == T.arenas + 1,
		"the last arena and the lap's strip")
	-- nothing of the lobby stands in the tower's corridor north of the stream
	for _, f in { workspace.Map.Lobby, workspace.Map.Forest } do
		for _, m in f:GetChildren() do
			local p = if m:IsA("Model") then m:GetPivot().Position elseif m:IsA("BasePart") then m.Position else nil
			if p then
				assert(math.abs(p.X) > 64 or p.Z >= 16, m:GetFullName() .. " stands in the tower's corridor at " .. tostring(p))
			end
		end
	end
	return "ok: tower"
end)
copy:Destroy()
assert(ok, result)
return result
