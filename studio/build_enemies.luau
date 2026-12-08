-- Run in Studio Edit after syncing src/.
local storage = game:GetService("ServerStorage").Spellsmith
local library = require(storage.ForestEnemyLibrary:Clone()).install()
game:GetService("ChangeHistoryService"):SetWaypoint("Install Forest Path enemy rigs")
return "Installed " .. #library:GetChildren() .. " Forest Path enemy rigs"
