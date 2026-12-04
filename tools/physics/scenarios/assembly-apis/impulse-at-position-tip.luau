-- physics: frames=60 context=server tags=impulse,assemblies,weld,free-flight
-- In zero gravity, ApplyImpulseAtPosition on the non-root tip of a welded pair, at a point off its centre, sets the assembly moving and spinning.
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
PH.trace(body)
PH.trace(tip)
PH.at(5, function() tip:ApplyImpulseAtPosition(V(0, 4, 0) * body.AssemblyMass, tip.Position + V(0.5, 0, 1.5)) end)

PH.run()
