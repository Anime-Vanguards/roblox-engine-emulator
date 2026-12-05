-- physics: frames=120 context=server tags=legacy,joints,impact
-- A hub and an arm joined by each legacy joint class (Glue, ManualGlue, ManualWeld, Snap, Rotate, RotateP, RotateV, Motor, VelocityMotor), one pair per class in a row, are dropped from 6 studs onto a floor, the arm sticking out sideways.
local V = Vector3.new
workspace.Gravity = 196.2
PH.part({ Name = "Floor", Size = V(100, 2, 30), CFrame = CFrame.new(0, -1, 0), Anchored = true })
local joints = {}
local function pair(i, class)
	local x = (i - 5) * 8
	local hub = PH.part({ Name = class .. "Hub", Size = V(2, 2, 2), CFrame = CFrame.new(x, 6, 0) })
	local arm = PH.part({ Name = class .. "Arm", Size = V(3, 1, 1), CFrame = CFrame.new(x + 2.5, 6, 0) })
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
PH.run()
