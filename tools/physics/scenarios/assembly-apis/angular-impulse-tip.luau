-- physics: frames=60 context=server tags=impulse,angular,assemblies,weld
-- In zero gravity, ApplyAngularImpulse on the non-root tip of a welded pair with a dense tip spins the whole assembly about its centre of mass.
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
local body, tip = pair(V(0, 30, 0))
tip.CustomPhysicalProperties = PhysicalProperties.new(5, 0.3, 0.5)
PH.trace(body)
PH.trace(tip)
PH.at(5, function() tip:ApplyAngularImpulse(V(0, 20, 0)) end)

PH.run()
