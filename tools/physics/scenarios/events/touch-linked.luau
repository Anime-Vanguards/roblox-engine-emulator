-- physics: frames=5 context=server tags=touch,filters,query studio-version=0.747
workspace.Gravity = 0
local cases = {}
for i, name in { "Weld", "WeldConstraint", "NoCollisionConstraint", "Off", "None" } do
	local pos = Vector3.new(12 * i, 80, 0)
	local a = PH.part({ Name = name .. "A", Size = Vector3.one * 2, Position = pos, Anchored = true })
	local b = PH.part({ Name = name .. "B", Size = Vector3.one * 2, Position = pos + Vector3.xAxis })
	if name ~= "None" then
		local joint = Instance.new(if name == "Off" then "NoCollisionConstraint" else name)
		if name == "Weld" then joint.C0 = a.CFrame:ToObjectSpace(b.CFrame) end
		joint.Enabled = name ~= "Off"
		joint.Part0, joint.Part1, joint.Parent = a, b, a
	end
	PH.watch(a.Touched, a.Name)
	PH.watch(b.TouchEnded, b.Name)
	table.insert(cases, { a, b, name })
end
local function read(label)
	for _, row in cases do
		PH.note(row[3] .. "-" .. label, tostring(#row[1]:GetTouchingParts()) .. "/" .. tostring(#row[2]:GetTouchingParts()) .. "/" .. tostring(row[1]:CanCollideWith(row[2])))
	end
end
read("created")
PH.at(1, function() read("initial") end)
PH.at(4, function() read("settled") end)
PH.trace(cases[1][1])
PH.run()
