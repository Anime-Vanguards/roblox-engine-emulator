-- physics: frames=60 context=server tags=velocity,assemblies,weld,edit
-- Two welded pairs in zero gravity: one gets AssemblyLinearVelocity written through its tip, the other AssemblyAngularVelocity written through its tip.
local V = Vector3.new
workspace.Gravity = 0
local function pair(position)
	local body = PH.part({ Name = "Body", Size = V(2, 2, 2), Position = position, CanCollide = false })
	local tip = PH.part({ Name = "Tip", Size = V(1, 1, 3), Position = position + V(0, 0, 2.5), CanCollide = false })
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = body, tip
	weld.Parent = body
	return body, tip
end
local bodyA, tipA = pair(V(-6, 30, 0))
local bodyB, tipB = pair(V(6, 30, 0))
PH.trace(bodyA)
PH.trace(tipA)
PH.trace(bodyB)
PH.trace(tipB)
PH.at(5, function()
	tipA.AssemblyLinearVelocity = V(3, 0, 0)
	tipB.AssemblyAngularVelocity = V(0, 2, 0)
end)

PH.run()
