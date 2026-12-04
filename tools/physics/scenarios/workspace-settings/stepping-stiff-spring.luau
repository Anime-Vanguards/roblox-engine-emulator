-- physics: frames=120 context=server tags=stepping,spring,stiff,workspace-settings
-- A light block hangs from a very stiff, undamped spring and a soft damped one beside it; capture with --stepping Fixed and Adaptive to see whether the step rate changes the oscillation.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

for i, settings in { { 50000, 0 }, { 200, 5 } } do
	local x = -4 + 8 * (i - 1)
	local hook = PH.part({ Name = "Hook" .. i, Size = V(1, 1, 1), Position = V(x, 20, 0), Anchored = true, CanCollide = false })
	local block = PH.part({ Name = "Block" .. i, Size = V(1, 1, 1), Position = V(x, 16, 0), CanCollide = false })
	local spring = Instance.new("SpringConstraint")
	spring.Attachment0 = attach(hook, CFrame.identity)
	spring.Attachment1 = attach(block, CFrame.identity)
	spring.FreeLength = 3
	spring.Stiffness = settings[1]
	spring.Damping = settings[2]
	spring.Parent = hook
	PH.trace(block)
end

PH.run()
