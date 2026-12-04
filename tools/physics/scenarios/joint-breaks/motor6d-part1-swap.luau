-- physics: frames=60 context=server tags=motor6d,joints,edit,assemblies
-- A Motor6D's Part1 moves from one free part to another during flight; the released part keeps its velocity and the new one joins the root.
local V = Vector3.new

workspace.Gravity = 0
local root = PH.part({ Name = "Root", Size = V(2, 2, 2), Position = V(0, 40, 0), CanCollide = false })
local first = PH.part({ Name = "First", Size = V(1, 1, 1), Position = V(2, 40, 0), CanCollide = false })
local second = PH.part({ Name = "Second", Size = V(1, 1, 1), Position = V(0, 40, 3), CanCollide = false })
local motor = Instance.new("Motor6D")
motor.Part0, motor.Part1 = root, first
motor.C0 = CFrame.new(2, 0, 0)
motor.Parent = root
PH.trace(root)
PH.trace(first)
PH.trace(second)

PH.at(2, function()
	root.AssemblyAngularVelocity = V(0, 2, 0)
	second.AssemblyLinearVelocity = V(0, 0, -1)
end)
PH.at(20, function()
	motor.C0 = CFrame.new(0, 0, 3)
	motor.Part1 = second
end)

PH.run()
