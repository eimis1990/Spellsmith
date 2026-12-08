-- The lobby's mission portal (wiki/entities/lobby.md). Stepping into it, with a wand or staff, starts the trip into
-- the mission: the portal sounds and flares, and MissionService takes the player there (Portal.onUse). Once there
-- are several missions the portal opens the mission map first; with one it goes straight in.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fx = ReplicatedStorage:WaitForChild("Spellsmith"):WaitForChild("Remotes"):WaitForChild("Fx")

local Portal = {}

Portal.allowed = nil -- function(player): false keeps the portal shut for them (no wand yet); set by Main
Portal.onUse = nil -- function(player): the portal let them through; set by Main to MissionService.enter

local COOLDOWN = 2 -- seconds before the same player can be moved again

function Portal.start()
	local lobby = workspace:WaitForChild("Map"):WaitForChild("Lobby")
	local trigger = lobby:WaitForChild("MissionPortal"):WaitForChild("PortalTrigger")
	local last = {}
	trigger.Touched:Connect(function(hit)
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not player or not humanoid or humanoid.Health <= 0 then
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
