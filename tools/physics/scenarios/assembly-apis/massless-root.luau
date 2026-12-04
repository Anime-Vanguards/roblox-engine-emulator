-- physics: frames=60 context=server tags=massless,assemblies,weld,impulse
-- A falling welded pair with Massless set on its root part takes an impulse at the tip; the root's mass still counts.
local V = Vector3.new
local function pair(position)
	local body = PH.part({ Name = "Body", Size = V(2, 2, 2), Position = position, CanCollide = false })
	local tip = PH.part({ Name = "Tip", Size = V(1, 1, 3), Position = position + V(0, 0, 2.5), CanCollide = false })
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = body, tip
	weld.Parent = body
	return body, tip
end
local body, tip = pair(V(0, 40, 0))
body.RootPriority = 10
body.Massless = true
PH.trace(body)
PH.trace(tip)
PH.at(5, function()
	PH.note("mass", body.AssemblyMass)
	PH.note("root", body.AssemblyRootPart.Name)
	tip:ApplyImpulse(V(0, 0, 3) * body.AssemblyMass)
end)

PH.run()
