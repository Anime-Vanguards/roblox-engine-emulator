-- physics: frames=60 context=server tags=weld,joints,break,edit
-- A spinning two-part WeldConstraint assembly loses its joint when Part1 is set to nil mid-flight; both halves fly apart.
local V = Vector3.new

local body = PH.part({ Name = "Body", Size = V(2, 2, 2), Position = V(0, 60, 0), CanCollide = false })
local tip = PH.part({ Name = "Tip", Size = V(1, 1, 3), Position = V(0, 60, 2.5), CanCollide = false })
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1 = body, tip
weld.Parent = body
PH.trace(body)
PH.trace(tip)

PH.at(2, function()
	body.AssemblyAngularVelocity = V(0, 3, 0)
	body.AssemblyLinearVelocity = V(4, 0, 0)
end)
PH.at(20, function() weld.Part1 = nil end)

PH.run()
