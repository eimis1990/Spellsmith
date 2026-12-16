-- Every button on the player's screens clicks when it is pressed (wiki/concepts/audio.md, since 2026-12-12): one
-- watcher on the PlayerGui instead of a sound call beside each Activated, so a button made later clicks too. A button
-- that is part of the game rather than a menu, or makes a sound of its own, carries the attribute Silent: the touch
-- Cast button, the hotbar's slots (they cast since 2026-12-16), Teleport, Shield, Swap, the item reveal's skip and the
-- turntable's drag. A click that a button's own code also plays (Effects.ui("click")) lands in the same instant and is
-- heard once (Effects.ui).
local Players = game:GetService("Players")

local ButtonSounds = {}

local hooked = setmetatable({}, { __mode = "k" })

function ButtonSounds.start(play)
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local function hook(object)
		if hooked[object] or not object:IsA("GuiButton") then
			return
		end
		hooked[object] = true
		object.Activated:Connect(function()
			if not object:GetAttribute("Silent") then
				play()
			end
		end)
	end
	playerGui.DescendantAdded:Connect(hook)
	for _, object in playerGui:GetDescendants() do
		hook(object)
	end
end

return ButtonSounds
