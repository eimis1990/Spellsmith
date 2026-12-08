-- The same cosmetic pose on every client. C0 and C1 retain the imported grip-relative rest pose.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local TAG = "SpellsmithWandIdle"
local PERIOD = 6
local motors = {}

local function track(motor)
	if motor:IsA("Motor6D") then
		motors[motor] = true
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
	local phase = (workspace:GetServerTimeNow() % (2 * PERIOD)) * (2 * math.pi / PERIOD)
	for motor in motors do
		if motor:IsDescendantOf(workspace) then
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
