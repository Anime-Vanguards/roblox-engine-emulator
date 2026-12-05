-- physics: frames=90 context=server tags=legacy,joints,spin
-- The same legacy joint pairs (Glue, ManualGlue, ManualWeld, Snap, Rotate, RotateP, RotateV, Motor, VelocityMotor) float with no gravity and are spun at PH5: each hub gets AssemblyAngularVelocity (0, 0, 6) and each arm (2, 0, -6), spinning the two parts apart wherever the joint lets them.
local V = Vector3.new
workspace.Gravity = 0
local joints = {}
local function pair(i, class)
	local x = (i - 5) * 8
	local hub = PH.part({ Name = class .. "Hub", Size = V(2, 2, 2), CFrame = CFrame.new(x, 20, 0) })
	local arm = PH.part({ Name = class .. "Arm", Size = V(3, 1, 1), CFrame = CFrame.new(x + 2.5, 20, 0) })
	local j = Instance.new(class)
	j.Part0, j.Part1 = hub, arm
	j.C0 = CFrame.new(1, 0, 0)
	j.C1 = CFrame.new(-1.5, 0, 0)
	j.Parent = hub
	joints[class] = j
	PH.trace(hub)
	PH.trace(arm)
	return hub, arm, j
end
for i, class in { "Glue", "ManualGlue", "ManualWeld", "Snap", "Rotate", "RotateP", "RotateV", "Motor", "VelocityMotor" } do pair(i, class) end
PH.at(5, function()
	for _, j in joints do
		j.Part0.AssemblyAngularVelocity = V(0, 0, 6)
		j.Part1.AssemblyAngularVelocity = V(2, 0, -6)
	end
end)
PH.run()
