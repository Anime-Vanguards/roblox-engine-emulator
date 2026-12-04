-- physics: frames=40 context=server tags=velocity,assemblies,spin,reads
-- A spinning, flying welded pair reports GetVelocityAtPosition at its tip, its root and a far point.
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
PH.at(3, function()
	body.AssemblyLinearVelocity = V(2, 0, 0)
	body.AssemblyAngularVelocity = V(0, 3, 1)
end)
PH.at(20, function()
	PH.note("tip", tostring(body:GetVelocityAtPosition(tip.Position)))
	PH.note("root", tostring(body:GetVelocityAtPosition(body.Position)))
	PH.note("far", tostring(tip:GetVelocityAtPosition(V(10, 30, 10))))
end)

PH.run()
