-- Reasons to come back and to bring friends (wiki/concepts/daily-rewards.md, since 2026-12-14):
--   * the daily login reward: one a day (UTC), day 1 to 7 of Config.Daily and round again; a missed day starts over at
--     day 1; VIP doubles its coins
--   * playtime gifts: Config.Gifts open one after another as a visit's minutes pass (counted again each visit)
--   * daily quests: Config.QuestsPerDay quests a day, picked and sized for each player by the day; each pays when
--     claimed, all of them together Config.QuestBonus more. Progression and the services count what they read
--     (RewardsService.count, through Progression.onEvent)
--   * codes (Config.Codes), each once per player
--   * playing together: friends in the same server, Roblox Premium and the group raise the coins and XP bonuses
--     (Stats.luau); an invite that brings a friend in for their first visit pays both (Roblox fills in the invitee's
--     ReferredByPlayerId, Player:GetJoinData; an inviter who is not in the server is paid on their next join from
--     the DataStore SpellsmithReferrals_v1)
-- The client only names what to claim; every amount and rule is here and in Config.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Spellsmith")
local Remotes = Shared:WaitForChild("Remotes")
local Config = require(Shared.Config)
local Progression = require(script.Parent.ProgressionService)

local Rewards = {}

local referrals
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore("SpellsmithReferrals_v1")
	end)
	referrals = ok and result or nil
end

local function today()
	return math.floor(os.time() / 86400)
end

local function notice(player, text, good)
	Remotes.Fx:FireClient(player, "notice", { text = text, sound = if good then "equip" else nil })
end

-- Gives a reward table { coins, boost, minutes } to a player (not multiplied: fixed rewards). Returns its coins.
local function give(player, data, reward, double)
	local coins = (reward.coins or 0) * (if double then 2 else 1)
	if coins > 0 then
		data.coins += coins
	end
	if reward.boost then
		Progression.addBoost(data, reward.boost, (reward.minutes or reward.boostMinutes or 0) * 60)
	end
	return coins
end

---------------------------------------------------------------- the daily login reward

-- What the client's calendar shows.
function Rewards.dailyView(data)
	local day = today()
	local claimed = data.daily.day == day
	local streak = data.daily.streak
	if not claimed and data.daily.day ~= day - 1 then
		streak = 0 -- missed a day: today's claim starts over
	end
	local index = if claimed then ((streak - 1) % #Config.Daily) + 1 else (streak % #Config.Daily) + 1
	return { claimed = claimed, streak = streak, index = index, resetsIn = (day + 1) * 86400 - os.time() }
end

local function claimDaily(player, data)
	local day = today()
	if data.daily.day == day then
		return
	end
	local streak = if data.daily.day == day - 1 then data.daily.streak + 1 else 1
	local index = ((streak - 1) % #Config.Daily) + 1
	local reward = Config.Daily[index]
	local coins = give(player, data, reward, data.passes.VIP)
	data.daily = { day = day, streak = streak }
	Progression.changed(player, data)
	Remotes.Fx:FireClient(player, "claimed", { what = "daily", index = index, coins = coins, boost = reward.boost, minutes = reward.minutes })
end

---------------------------------------------------------------- playtime gifts

function Rewards.giftView(data)
	local claimed = {}
	for i in data.gifts or {} do
		table.insert(claimed, i)
	end
	return { elapsed = os.clock() - (data.joinedT or os.clock()), claimed = claimed }
end

local function claimGift(player, data, index)
	local gift = type(index) == "number" and Config.Gifts[index]
	if not gift or data.gifts[index] or os.clock() - data.joinedT < gift.minutes * 60 - 1 then
		return
	end
	data.gifts[index] = true
	local coins = give(player, data, gift)
	Progression.changed(player, data)
	Remotes.Fx:FireClient(player, "claimed", { what = "gift", index = index, coins = coins, boost = gift.boost, minutes = gift.boostMinutes })
end

---------------------------------------------------------------- daily quests

local questById = {}
for _, q in ipairs(Config.Quests) do
	questById[q.id] = q
end
function Rewards.questDef(id)
	return questById[id]
end

-- Today's quests for this player: picked anew on a new day, by the day and the player, so a rejoin gets the same.
local function ensureQuests(player, data)
	local day = today()
	if data.quests.day == day and #data.quests.list > 0 then
		return false
	end
	local rng = Random.new(player.UserId % 1000003 * 31 + day)
	local pool = table.clone(Config.Quests)
	local list = {}
	while #list < Config.QuestsPerDay and #pool > 0 do
		local def = table.remove(pool, rng:NextInteger(1, #pool))
		table.insert(list, { id = def.id, goal = def.goals[rng:NextInteger(1, #def.goals)], progress = 0, claimed = false })
	end
	data.quests = { day = day, list = list, bonus = false }
	data.dirty = true
	return true
end

-- Something a quest counts happened: what is a quest id ("defeat", "mission", "cast", "earn", "levitate", "boss",
-- "arena", "chest").
function Rewards.count(player, what, amount)
	local data = Progression.get(player)
	if not data then
		return
	end
	local fresh = ensureQuests(player, data)
	for i, q in ipairs(data.quests.list) do
		if q.id == what and not q.claimed and q.progress < q.goal then
			q.progress = math.min(q.goal, q.progress + (amount or 1))
			data.dirty = true
			Remotes.Fx:FireClient(player, "quest", { index = i, progress = q.progress, goal = q.goal, done = q.progress >= q.goal })
		end
	end
	if fresh then
		Progression.push(player)
	end
end

local function claimQuest(player, data, index)
	ensureQuests(player, data)
	if index == "bonus" then
		if data.quests.bonus then
			return
		end
		for _, q in ipairs(data.quests.list) do
			if not q.claimed then
				return
			end
		end
		data.quests.bonus = true
		local coins, xp = Progression.earn(player, Config.QuestBonus.coins, Config.QuestBonus.xp)
		Progression.changed(player, data)
		Remotes.Fx:FireClient(player, "claimed", { what = "questBonus", coins = coins, xp = xp })
		return
	end
	local q = type(index) == "number" and data.quests.list[index]
	local def = q and questById[q.id]
	if not def or q.claimed or q.progress < q.goal then
		return
	end
	q.claimed = true
	local coins, xp = Progression.earn(player, def.coins, def.xp) -- quests count among what the multipliers double
	Progression.changed(player, data)
	Remotes.Fx:FireClient(player, "claimed", { what = "quest", index = index, coins = coins, xp = xp })
end

---------------------------------------------------------------- codes

local function redeem(player, data, text)
	if type(text) ~= "string" or #text > 30 then
		return
	end
	local code = string.upper((text:gsub("%s", "")))
	local reward = Config.Codes[code]
	if not reward then
		Remotes.Fx:FireClient(player, "codeResult", { ok = false, text = "That code doesn't exist (or has expired)." })
		return
	end
	if data.codes[code] then
		Remotes.Fx:FireClient(player, "codeResult", { ok = false, text = "You've already used that code." })
		return
	end
	data.codes[code] = true
	local coins = give(player, data, reward)
	Progression.changed(player, data)
	local parts = {}
	if coins > 0 then
		table.insert(parts, "+" .. coins .. " coins")
	end
	if reward.boost then
		table.insert(parts, string.format("%d min of 2x %s", reward.minutes, if reward.boost == "xp" then "XP" else "coins"))
	end
	Remotes.Fx:FireClient(player, "codeResult", { ok = true, text = "Code redeemed: " .. table.concat(parts, " and ") .. "!", coins = coins })
end

---------------------------------------------------------------- friends, Premium, the group, invites

local friendCache = {} -- ["a:b"] = true/false, the smaller user id first
local function friends(a, b)
	local k = if a.UserId < b.UserId then a.UserId .. ":" .. b.UserId else b.UserId .. ":" .. a.UserId
	if friendCache[k] == nil then
		local ok, yes = pcall(a.IsFriendsWith, a, b.UserId)
		friendCache[k] = ok and yes == true
	end
	return friendCache[k]
end

local groupMember = {} -- [player] = bool
local function recount()
	local list = Players:GetPlayers()
	for _, p in list do
		local n = 0
		for _, q in list do
			if p ~= q and friends(p, q) then
				n += 1
			end
		end
		Progression.setSocial(p, n, groupMember[p] == true)
	end
end

-- An invite brought this player in for their first visit: pay them, and the inviter now or on the inviter's next join.
local function referral(player, data)
	local ok, joinData = pcall(player.GetJoinData, player)
	local by = ok and type(joinData) == "table" and tonumber(joinData.ReferredByPlayerId) or 0
	if by <= 0 or by == player.UserId or data.invitedBy or not data.isNew then
		return
	end
	data.invitedBy = by
	data.coins += Config.Social.invitedReward
	Progression.changed(player, data)
	notice(player, string.format("Welcome! Your friend's invite gave you %d coins.", Config.Social.invitedReward), true)
	local inviter = Players:GetPlayerByUserId(by)
	local idata = inviter and Progression.get(inviter)
	if idata then
		if not table.find(idata.referrals, player.UserId) then
			table.insert(idata.referrals, player.UserId)
			idata.coins += Config.Social.inviteReward
			Progression.changed(inviter, idata)
			notice(inviter, string.format("%s joined from your invite: +%d coins!", player.DisplayName, Config.Social.inviteReward), true)
		end
	elseif referrals then
		pcall(referrals.UpdateAsync, referrals, "r_" .. by, function(old)
			local list = type(old) == "table" and old or {}
			if not table.find(list, player.UserId) and #list < 200 then
				table.insert(list, player.UserId)
			end
			return list
		end)
	end
end

-- Invites that brought friends in while this player was away.
local function pendingReferrals(player, data)
	if not referrals or not data.loaded then
		return
	end
	local paid = {}
	local ok = pcall(referrals.UpdateAsync, referrals, "r_" .. player.UserId, function(old)
		if type(old) ~= "table" or #old == 0 then
			return nil -- nothing waiting: leave the key alone
		end
		table.clear(paid)
		for _, id in old do
			if type(id) == "number" and not table.find(data.referrals, id) then
				table.insert(paid, id)
			end
		end
		return {}
	end)
	if ok and #paid > 0 then
		for _, id in paid do
			table.insert(data.referrals, id)
		end
		data.coins += Config.Social.inviteReward * #paid
		Progression.changed(player, data)
		notice(player, string.format("%d friend%s joined from your invites: +%d coins!", #paid, if #paid == 1 then "" else "s",
			Config.Social.inviteReward * #paid), true)
	end
end

local function joined(player)
	for _ = 1, 80 do
		if Progression.get(player) or not player.Parent then
			break
		end
		task.wait(0.25)
	end
	local data = Progression.get(player)
	if not data then
		return
	end
	if Config.Social.groupId ~= 0 then
		local ok, yes = pcall(player.IsInGroup, player, Config.Social.groupId)
		groupMember[player] = ok and yes == true
	end
	ensureQuests(player, data)
	referral(player, data)
	pendingReferrals(player, data)
	recount()
	Progression.push(player)
end

---------------------------------------------------------------- the client's requests (Main passes them on)

function Rewards.request(player, action, a)
	local data = Progression.get(player)
	if not data then
		return
	end
	if action == "daily" then
		claimDaily(player, data)
	elseif action == "gift" then
		claimGift(player, data, a)
	elseif action == "quest" then
		claimQuest(player, data, a)
	elseif action == "code" then
		redeem(player, data, a)
	end
end

function Rewards.start()
	Progression.dailyView = Rewards.dailyView
	Progression.giftView = Rewards.giftView
	Progression.questDef = Rewards.questDef
	Progression.onEvent = Rewards.count
	Players.PlayerAdded:Connect(function(player)
		task.spawn(joined, player)
	end)
	for _, player in ipairs(Players:GetPlayers()) do
		task.spawn(joined, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		groupMember[player] = nil
		task.defer(recount)
	end)
	Players.PlayerMembershipChanged:Connect(function(player)
		local data = Progression.get(player)
		if data then
			data.premium = player.MembershipType == Enum.MembershipType.Premium
			Progression.push(player)
		end
	end)
end

return Rewards
