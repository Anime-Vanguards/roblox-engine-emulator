-- physics: frames=12 context=server tags=property,recovery,degenerate
-- Hold the detached part for one callback, record its AssemblyLinearVelocity readback and admit it only after finite repair.
game:GetService("Players").CharacterAutoLoads = false

workspace.Gravity = 0

local body = Instance.new("Part")
body.Name = "Recovered"
body.Size = Vector3.one * 2
body.CanCollide = false
body.CFrame = CFrame.new(0, 25, 0)

PH.trace(body)

PH.at(2, function()
	local accepted = pcall(function()
		body.AssemblyLinearVelocity = Vector3.new(0, 0 / 0, 0)
	end)
	PH.note("write-accepted", accepted)
end)

PH.at(3, function()
	local value = body.AssemblyLinearVelocity.Y
	PH.note("readback-class", if value ~= value then "nan" elseif math.abs(value) == math.huge then "infinite" else "finite")
	body.AssemblyLinearVelocity = Vector3.new(0, 4, 0)
	body.Parent = workspace
end)

PH.run()
