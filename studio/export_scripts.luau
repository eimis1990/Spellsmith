-- Mirrors every Spellsmith script from the open Studio place into src/ (Studio -> repo).
-- 1. In the repo: python3 tools/studio_bridge.py
-- 2. Run this file in Studio, Edit mode: through the Roblox Studio MCP `execute_luau` tool,
--    or pasted into the command bar (the command bar needs Game Settings > Security > Allow HTTP Requests).
-- File names follow Rojo conventions, so default.project.json can sync the same files back in.
local HttpService = game:GetService("HttpService")

local roots = {
	{ game:GetService("ReplicatedStorage").Spellsmith, "ReplicatedStorage/Spellsmith" },
	{ game:GetService("ServerScriptService").Spellsmith, "ServerScriptService/Spellsmith" },
	{ game:GetService("ServerStorage").Spellsmith, "ServerStorage/Spellsmith" },
	{ game:GetService("StarterPlayer").StarterPlayerScripts.Spellsmith, "StarterPlayerScripts/Spellsmith" },
}
local SUFFIX = { Script = ".server.luau", LocalScript = ".client.luau", ModuleScript = ".luau" }
local INIT = { Script = "init.server.luau", LocalScript = "init.client.luau", ModuleScript = "init.luau" }

local files = {}
local function visit(parent, path)
	for _, child in ipairs(parent:GetChildren()) do
		if child:IsA("LuaSourceContainer") then
			if child:FindFirstChildWhichIsA("LuaSourceContainer") then
				-- a script with script children becomes a folder with an init file
				table.insert(files, { path = path .. "/" .. child.Name .. "/" .. INIT[child.ClassName], source = child.Source })
				visit(child, path .. "/" .. child.Name)
			else
				table.insert(files, { path = path .. "/" .. child.Name .. SUFFIX[child.ClassName], source = child.Source })
			end
		elseif child:IsA("Folder") then
			visit(child, path .. "/" .. child.Name)
		end
	end
end
for _, root in ipairs(roots) do
	visit(root[1], root[2])
end

local response = HttpService:RequestAsync({
	Url = "http://127.0.0.1:34873/export",
	Method = "POST",
	Headers = { ["Content-Type"] = "application/json" },
	Body = HttpService:JSONEncode({ files = files }),
})
return response.StatusCode .. " " .. response.Body
