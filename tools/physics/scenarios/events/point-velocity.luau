-- physics: frames=2 context=client tags=assembly,velocity studio-version=0.747
workspace.Gravity = 0
local function vector(v) return string.format("%.9g %.9g %.9g", v.X, v.Y, v.Z) end
for i, translation in { Vector3.zero, Vector3.new(310, 60, 40), Vector3.new(4010, 620, 1600) } do
	local root = PH.part({ Name = "Root" .. i, Size = Vector3.new(2, 4, 6), CanCollide = false,
		CFrame = CFrame.new(translation) * CFrame.fromEulerAnglesXYZ(0.3, 0.5, 0.7) })
	local tip = PH.part({ Name = "Tip" .. i, Size = Vector3.one, CanCollide = false, Position = translation + Vector3.new(2, 1, 0) })
	local joint = Instance.new("Weld")
	joint.Part0, joint.Part1, joint.C0 = root, tip, root.CFrame:ToObjectSpace(tip.CFrame)
	joint.Parent = root
	root.AssemblyLinearVelocity, root.AssemblyAngularVelocity = Vector3.new(1, 2, 3), Vector3.new(0.4, 0.5, 0.6)
	local point = translation + Vector3.new(1, 2, 1)
	local spin = root.AssemblyAngularVelocity
	PH.note("centre" .. i, vector(root.AssemblyCenterOfMass))
	PH.note("linear" .. i, vector(root.AssemblyLinearVelocity))
	for _, p in { root, tip } do
		PH.note(p.Name .. "-position", vector(p.Position))
		PH.note(p.Name .. "-legacy", vector(p.Velocity))
		for j, sample in { point, p.Position } do
			local key = p.Name .. j
			PH.note(key .. "-actual", vector(p:GetVelocityAtPosition(sample)))
			PH.note(key .. "-root", vector(root.Velocity + spin:Cross(sample - root.Position)))
			PH.note(key .. "-part", vector(p.Velocity + spin:Cross(sample - p.Position)))
			PH.note(key .. "-centre", vector(root.AssemblyLinearVelocity + spin:Cross(sample - root.AssemblyCenterOfMass)))
		end
	end
	if i == 1 then PH.trace(root) end
end
PH.run()
