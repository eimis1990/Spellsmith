-- Mission portals (wiki/entities/lobby-layout-plan.md). Stepping into the lobby's portal takes a player to a mission.
-- The lobby and the missions are still one place, so "taking" is moving the character to the arrival point the
-- portal names (its "Arrival" attribute, set by studio/build_map.luau). Once they are separate places this becomes a
-- TeleportService teleport, and the portal opens the mission map first; with one mission it goes straight there.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fx = ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Remotes"):WaitForChild("Fx")

local Portal = {}

Portal.allowed = nil -- function(player): false keeps the portal shut for them (no wand yet); set by Main
Portal.onUse = nil -- function(player), after the portal moved them; set by Main

local COOLDOWN = 2 -- seconds before the same player can be moved again

function Portal.start()
	local lobby = workspace:WaitForChild("Map"):WaitForChild("Lobby")
	local trigger = lobby:WaitForChild("MissionPortal"):WaitForChild("PortalTrigger")
	local arrival = trigger:GetAttribute("Arrival")
	local last = {}
	trigger.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not player or not humanoid or humanoid.Health <= 0 or typeof(arrival) ~= "CFrame" then
			return
		end
		local now = os.clock()
		if last[player] and now - last[player] < COOLDOWN then
			return
		end
		last[player] = now
		if Portal.allowed and not Portal.allowed(player) then
			Fx:FireClient(player, "notice", { text = "Buy your first wand at Wands & Staffs" })
			return
		end
		character:PivotTo(arrival)
		Fx:FireClient(player, "portal", {}) -- the portal sound, for the player who went through
		Fx:FireAllClients("portalFlash", { player = player }) -- the portal flares for everyone; the others hear it there
		if Portal.onUse then
			Portal.onUse(player)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		last[player] = nil
	end)
end

return Portal
