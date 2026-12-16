-- The endless tower's stages as data (wiki/concepts/endless-tower.md, since 2026-12-15): pure functions of a stage
-- number n >= 1 over Config.Tower, read when called (so a check may change Config.Tower and ask again). Server and
-- client both use it, so they agree on every stage.
local Config = require(script.Parent:WaitForChild("Config"))

local Stages = {}

local function T()
	return Config.Tower
end

-- The arena stage n is played in: 1 to arenas, again from 1 after the last.
function Stages.arena(n)
	return ((n - 1) % T().arenas) + 1
end

-- The lap of stage n: 0 for stages 1 to arenas, 1 for the next round, and so on.
function Stages.lap(n)
	return (n - 1) // T().arenas
end

-- The theme of stage n's arena: each ten arenas has its own.
function Stages.theme(n)
	local themes = T().themes
	return themes[math.min(#themes, (Stages.arena(n) - 1) // 10 + 1)]
end

-- The boss of stage n, or nil: every tenth arena holds its theme's boss.
function Stages.boss(n)
	if Stages.arena(n) % 10 == 0 then
		return Stages.theme(n).boss
	end
	return nil
end

-- The regular enemies of stage n, in the order they appear: the mix for its place in its ten (the theme's own mix when
-- it has one, since 2026-12-16: the Inferno has two kinds), or on a boss stage bossMinions of the theme's first enemy;
-- cut, first type first, so the list and the boss never pass maxEnemies.
function Stages.enemies(n)
	local t, theme = T(), Stages.theme(n)
	local list = {}
	local boss = Stages.boss(n)
	if boss then
		for _ = 1, t.bossMinions do
			table.insert(list, theme.enemies[1])
		end
	else
		local mix = (theme.mix or t.mix)[(Stages.arena(n) - 1) % 10 + 1]
		for i, count in ipairs(mix) do
			for _ = 1, if theme.enemies[i] then count else 0 do
				table.insert(list, theme.enemies[i])
			end
		end
	end
	local room = t.maxEnemies - (boss and 1 or 0)
	while #list > math.max(1, room) do
		table.remove(list, 1) -- the first (weakest) type gives way first
	end
	return list
end

-- How strong stage n's enemies are: a multiplier of their health, their hits, their coins and their XP.
function Stages.strength(n)
	return 1 + T().growth * (n - 1)
end

-- What stage n's first clear pays: { coins, xp }.
function Stages.clearReward(n)
	local c = T().clear
	local mult = if Stages.boss(n) then c.bossMult else 1
	return { coins = (c.coins + c.coinsPerStage * n) * mult, xp = (c.xp + c.xpPerStage * n) * mult }
end

-- Whether a player whose highest cleared stage is best may enter stage n.
function Stages.unlocked(best, n)
	return n >= 1 and n <= best + 1 and n <= T().open
end

-- The stages the jump stone offers a player whose highest cleared stage is best, ascending: every fifth stage up to best
-- (the bosses among them), to farm, and best + 1 when it is unlocked (since 2026-12-15; until then the bosses alone and
-- best + 1).
function Stages.jumps(best)
	local list = {}
	for n = 5, best, 5 do
		table.insert(list, n)
	end
	if Stages.unlocked(best, best + 1) then
		table.insert(list, best + 1)
	end
	return list
end

-- Where Continue takes a player whose highest cleared stage is best: their furthest open stage, or nil.
function Stages.continueTo(best)
	return if Stages.unlocked(best, best + 1) then best + 1 else nil
end

return Stages
