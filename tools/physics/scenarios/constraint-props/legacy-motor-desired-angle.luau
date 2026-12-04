-- physics: frames=120 context=server tags=motor,legacy,joints,constraint-props
-- A legacy Motor joint turns a free arm toward DesiredAngle 1.5 rad at MaxVelocity 0.05 per step, then SetDesiredAngle sends it back to -0.5.
local V = Vector3.new

workspace.Gravity = 0
local hub = PH.part({ Name = "Hub", Size = V(2, 2, 2), Position = V(0, 30, 0), CanCollide = false })
local arm = PH.part({ Name = "Arm", Size = V(4, 0.5, 0.5), Position = V(3, 30, 0), CanCollide = false })
local motor = Instance.new("Motor")
motor.Part0, motor.Part1 = hub, arm
motor.C0 = CFrame.new(1, 0, 0)
motor.C1 = CFrame.new(-2, 0, 0)
motor.MaxVelocity = 0.05
motor.DesiredAngle = 1.5
motor.Parent = hub
PH.trace(hub)
PH.trace(arm)
PH.at(60, function()
	PH.note("current", motor.CurrentAngle)
	motor:SetDesiredAngle(-0.5)
end)
PH.at(119, function() PH.note("current", motor.CurrentAngle) end)

PH.run()
