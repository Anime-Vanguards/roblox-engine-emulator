-- physics: frames=7 context=server tags=explosion,joints studio-version=0.747
workspace.Gravity = 0
local cases = {
	{ "NoPressure", 0, 1, false },
	{ "None", 2048, 0, false },
	{ "Half", 2048, 0.5, false },
	{ "Full", 2048, 1, false },
	{ "Shield", 2048, 1, true },
}
for index, case in cases do
	local name, pressure, fraction, shield = table.unpack(case)
	local origin = Vector3.new(index * 70, 180, 0)
	local model = Instance.new("Model")
	model.Name, model.Parent = name, workspace
	if shield then Instance.new("ForceField", model) end
	local markers = {}
	for i, distance in { 2, 5, 8, 11 } do
		local delta = ({ Vector3.xAxis, Vector3.yAxis, Vector3.zAxis, -Vector3.xAxis })[i]
		local a = PH.part({ Name = name .. "A" .. i, Size = Vector3.one, Position = origin + delta * distance, CanCollide = false }, model)
		local b = PH.part({ Name = name .. "B" .. i, Size = Vector3.one, Position = origin + delta * (distance + 12), CanCollide = false }, model)
		local joint = Instance.new(if i % 2 == 0 then "WeldConstraint" else "Weld")
		joint.Name = name .. "Joint" .. i
		if joint:IsA("Weld") then joint.C0 = a.CFrame:ToObjectSpace(b.CFrame) end
		joint.Part0, joint.Part1, joint.Parent = a, b, a
		a:SetNetworkOwner(nil)
		PH.watch(joint.Destroying, joint.Name .. "-destroying")
		PH.watch(joint.AncestryChanged, joint.Name .. "-parent", function(_, parent) return if parent then parent.Name else "-" end)
		table.insert(markers, { a, b, joint })
	end
	local e = Instance.new("Explosion")
	e.Position, e.BlastRadius, e.BlastPressure = origin, 10, pressure
	e.DestroyJointRadiusPercent, e.ExplosionType = fraction, Enum.ExplosionType.NoCraters
	PH.watch(e.Hit, name .. "-hit", function(p, dist) return string.format("%s %.7g", p.Name, dist) end)
	PH.at(3, function() e.Parent = workspace end)
	for _, f in { 1, 3, 4, 6 } do
		PH.at(f, function()
			local states = {}
			for _, m in markers do
				local a, b, joint = table.unpack(m)
				table.insert(states, string.format("%s/%s/%s", tostring(a.AssemblyRootPart == b.AssemblyRootPart), tostring(joint.Parent ~= nil), tostring(joint.Part1 ~= nil)))
			end
			PH.note(name, table.concat(states, " "))
		end)
	end
	PH.trace(markers[1][1])
end
PH.run()
