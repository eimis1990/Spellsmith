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
	assert(S.arena(1) == 1 and S.arena(30) == 30 and S.arena(31) == 1 and S.arena(61) == 1, "arena of a stage")
	assert(S.lap(30) == 0 and S.lap(31) == 1, "lap of a stage")
	local one = S.enemies(1)
	assert(#one == 3 or #one == 4, "stage 1 has " .. #one)
	for _, id in one do
		assert(id == "GreenSlime", "stage 1 has a " .. id)
	end
	assert(S.boss(9) == nil and S.boss(10) == "Guardian" and S.boss(20) == "MyceliumOverlord" and S.boss(30) == "SporeBehemoth", "bosses")
	assert(#S.enemies(10) == T.bossMinions and S.theme(11).name == "Mire" and S.theme(31).name == "Forest", "themes")
	for _, cap in { 8, 6, 5 } do
		T.maxEnemies = cap
		for n = 1, 90 do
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
	assert(table.concat(S.jumps(0), ",") == "1" and table.concat(S.jumps(12), ",") == "5,10,13" and table.concat(S.jumps(30), ",") == "5,10,15,20,25,30,31",
		"jumps " .. table.concat(S.jumps(12), ","))
	assert(S.continueTo(0) == 1 and S.continueTo(24) == 25, "continueTo " .. tostring(S.continueTo(24)))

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
	assert(Z.towerArena(Z.arenaCentre(30)) == 30 and Z.towerArena(Z.arenaCentre(30) + Vector3.new(0, 0, -60)) == 31, "arena 30 and the lap's strip")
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
