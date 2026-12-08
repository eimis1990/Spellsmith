-- Writes every script in the repo's src/ into the open Studio place (repo -> Studio).
-- 1. In the repo: python3 tools/studio_bridge.py
-- 2. Run this file in Studio, Edit mode: through the Roblox Studio MCP `execute_luau` tool, or pasted into the
--    command bar (the command bar needs Game Settings > Security > Allow HTTP Requests).
-- Creates missing folders and scripts, updates sources, and deletes scripts under the Spellsmith roots that
-- src/ no longer has. Non-script instances (such as the Remotes folder) are left alone.
-- Rojo (default.project.json) does the same job for people who prefer `rojo serve`.
local HttpService = game:GetService("HttpService")

local ROOTS = {
	["ReplicatedStorage/Spellsmith"] = function() return game:GetService("ReplicatedStorage") end,
	["ServerScriptService/Spellsmith"] = function() return game:GetService("ServerScriptService") end,
	["ServerStorage/Spellsmith"] = function() return game:GetService("ServerStorage") end,
	["StarterPlayerScripts/Spellsmith"] = function() return game:GetService("StarterPlayer").StarterPlayerScripts end,
}

local function child(parent, name, className)
	local found = parent:FindFirstChild(name)
	-- A script is wanted and something else stands there (a folder made for its children, or the wrong kind of
	-- script): replace it, keeping its children. Where a folder is wanted, a script with children already serves
	-- (Kit and its KitData): replacing it would throw its source away.
	if found and found.ClassName ~= className and className ~= "Folder" then
		local replacement = Instance.new(className)
		replacement.Name = name
		for _, c in ipairs(found:GetChildren()) do
			c.Parent = replacement
		end
		found:Destroy()
		replacement.Parent = parent
		return replacement
	end
	if not found then
		found = Instance.new(className)
		found.Name = name
		found.Parent = parent
	end
	return found
end

local function classOf(fileName)
	if fileName:match("%.server%.luau$") then
		return "Script", fileName:gsub("%.server%.luau$", "")
	elseif fileName:match("%.client%.luau$") then
		return "LocalScript", fileName:gsub("%.client%.luau$", "")
	end
	return "ModuleScript", fileName:gsub("%.luau$", "")
end

local response = HttpService:RequestAsync({ Url = "http://127.0.0.1:34873/src", Method = "GET" })
assert(response.Success, "bridge not reachable: " .. response.StatusCode)
local files = HttpService:JSONDecode(response.Body).files

local wanted = {}
local count = 0
for _, file in ipairs(files) do
	local segments = string.split(file.path, "/")
	local rootKey = segments[1] .. "/" .. segments[2]
	local service = ROOTS[rootKey]
	if service then
		local parent = child(service(), segments[2], "Folder")
		-- folders between the root and the file; a folder holding init.* is the script itself
		local fileName = segments[#segments]
		local isInit = fileName:match("^init%.") ~= nil
		local last = isInit and #segments - 2 or #segments - 1
		for i = 3, last do
			parent = child(parent, segments[i], "Folder")
		end
		local className, name = classOf(isInit and (segments[#segments - 1] .. fileName:sub(5)) or fileName)
		local script = child(parent, name, className)
		if file.source and script.Source ~= file.source then -- tools/push_src.py lists unchanged files without a source
			script.Source = file.source
		end
		wanted[script] = true
		count += 1
	end
end

local removed = 0
for key, service in pairs(ROOTS) do
	local root = service():FindFirstChild(string.split(key, "/")[2])
	if root then
		for _, d in ipairs(root:GetDescendants()) do
			if d:IsA("LuaSourceContainer") and not wanted[d] and d.Parent then
				d:Destroy()
				removed += 1
			end
		end
	end
end
return string.format("imported %d scripts, removed %d", count, removed)
