-- physics: frames=2 context=client tags=assembly,velocity studio-version=0.747
workspace.Gravity = 0
local function vector(v) return string.format("%.9g %.9g %.9g", v.X, v.Y, v.Z) end
for i, centre in { Vector3.zero, Vector3.new(310, 60, 40), Vector3.new(4010, 620, 1600) } do
	local p = PH.part({ Name = "Body" .. i, Size = Vector3.new(2, 4, 6), CanCollide = false,
		CFrame = CFrame.new(centre) * CFrame.fromEulerAnglesXYZ(0.3, 0.5, 0.7) })
	p.AssemblyLinearVelocity, p.AssemblyAngularVelocity = Vector3.new(1, 2, 3), Vector3.new(0.4, 0.5, 0.6)
	local cf, velocity, spin = p.CFrame, p.Velocity, p.AssemblyAngularVelocity
	for j, d in { Vector3.new(1, 2, 1), Vector3.new(2, 1, 0), Vector3.new(-5, 7, 2), Vector3.new(0.125, -0.75, 4.5) } do
		local at = p.Position + d
		local key = tostring(i) .. "-" .. tostring(j)
		local delta = at - p.Position
		local localDelta = cf:VectorToObjectSpace(delta)
		local localPoint = cf:PointToObjectSpace(at)
		local localSpin = cf:VectorToObjectSpace(spin)
		PH.note(key .. "-actual", vector(p:GetVelocityAtPosition(at)))
		PH.note(key .. "-direct", vector(velocity + spin:Cross(delta)))
		PH.note(key .. "-axes", vector(velocity + spin:Cross(cf:VectorToWorldSpace(localDelta))))
		PH.note(key .. "-point", vector(velocity + spin:Cross(cf:VectorToWorldSpace(localPoint))))
		PH.note(key .. "-local", vector(velocity + cf:VectorToWorldSpace(localSpin:Cross(localDelta))))
		PH.note(key .. "-local-point", vector(velocity + cf:VectorToWorldSpace(localSpin:Cross(localPoint))))
	end
	if i == 1 then PH.trace(p) end
end
PH.run()
