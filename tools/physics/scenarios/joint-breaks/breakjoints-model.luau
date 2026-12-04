-- physics: frames=60 context=server tags=weld,joints,break,legacy
-- BasePart:BreakJoints on the centre of a falling, spinning welded cross frees all four arms at once.
local V = Vector3.new

local model = Instance.new("Model")
local centre = PH.part({ Name = "Centre", Size = V(2, 2, 2), Position = V(0, 60, 0), CanCollide = false }, model)
for i, offset in { V(2, 0, 0), V(-2, 0, 0), V(0, 0, 2), V(0, 0, -2) } do
	local arm = PH.part({ Name = "Arm" .. i, Size = V(2, 1, 1), Position = V(0, 60, 0) + offset, CanCollide = false }, model)
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1 = centre, arm
	weld.C0 = CFrame.new(offset)
	weld.Parent = centre
	PH.trace(arm)
end
model.Parent = workspace
PH.trace(centre)

PH.at(2, function() centre.AssemblyAngularVelocity = V(0, 4, 1) end)
PH.at(20, function() centre:BreakJoints() end)

PH.run()
