-- physics: frames=150 context=server tags=legacy,joints,motor,mutation,break
-- The legacy joint pairs (Glue, ManualGlue, ManualWeld, Snap, Rotate, RotateP, RotateV, Motor, VelocityMotor) hang from anchored hubs under gravity. At PH10 the Motor and VelocityMotor get DesiredAngle 1.2 at MaxVelocity 0.08; at PH60 they go back to -0.6. At PH90 the Glue, ManualGlue, Snap and ManualWeld joints are destroyed and their arms fall, and at PH110 every remaining joint's Part1 is set to nil.
local V = Vector3.new
workspace.Gravity = 196.2
PH.part({ Name = "Floor", Size = V(100, 2, 30), CFrame = CFrame.new(0, -1, 0), Anchored = true })
local joints = {}
local function pair(i, class)
	local x = (i - 5) * 8
	local hub = PH.part({ Name = class .. "Hub", Size = V(2, 2, 2), CFrame = CFrame.new(x, 12, 0), Anchored = true })
	local arm = PH.part({ Name = class .. "Arm", Size = V(3, 1, 1), CFrame = CFrame.new(x + 2.5, 12, 0), Anchored = false })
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
PH.at(10, function()
	for _, class in { "Motor", "VelocityMotor" } do
		joints[class].MaxVelocity = 0.08
		joints[class].DesiredAngle = 1.2
	end
end)
PH.at(60, function() joints.Motor.DesiredAngle = -0.6 joints.VelocityMotor.DesiredAngle = -0.6 end)
PH.at(90, function() for _, class in { "Glue", "ManualGlue", "Snap", "ManualWeld" } do joints[class]:Destroy() end end)
PH.at(110, function() for _, class in { "Rotate", "RotateP", "RotateV", "Motor", "VelocityMotor" } do joints[class].Part1 = nil end end)
PH.run()
