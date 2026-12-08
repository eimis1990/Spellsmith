-- The same cosmetic pose on every client. C0 and C1 retain the imported grip-relative rest pose.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local TAG = "SpellsmithWandIdle"
local WAND_PERIOD = 6
local motors = {}

local function track(motor)
	if motor:IsA("Motor6D") then
		motors[motor] = motor:GetAttribute("LoopSeconds") or WAND_PERIOD
	end
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(track)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(motor)
	motors[motor] = nil
end)
for _, motor in CollectionService:GetTagged(TAG) do
	track(motor)
end

RunService.PreSimulation:Connect(function()
	local now = workspace:GetServerTimeNow()
	for motor, period in motors do
		if motor:IsDescendantOf(workspace) then
			local phase = (now % (2 * period)) * (2 * math.pi / period)
			local turns = motor:GetAttribute("TurnsPerLoop")
			if turns then
				motor.Transform = CFrame.Angles(0, phase * turns, 0)
			else
				-- The star has two gentle rise-and-return cycles per turn and keeps its orientation.
				motor.Transform = CFrame.new(0, motor:GetAttribute("HoverRise") * (0.5 - 0.5 * math.cos(2 * phase)), 0)
			end
		end
	end
end)
