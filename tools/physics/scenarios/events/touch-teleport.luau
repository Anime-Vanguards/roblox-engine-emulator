-- physics: frames=12 context=server tags=touch,filters studio-version=0.747
workspace.Gravity = 0
local sensor = PH.part({ Name = "Sensor", Anchored = true, CanCollide = false, Size = Vector3.one * 2, Position = Vector3.new(0, 40, 0) })
local body = PH.part({ Name = "Moving", CanCollide = false, Size = Vector3.one, Position = Vector3.new(-5, 40, 0) })
body:SetNetworkOwner(nil)
PH.watch(sensor.Touched, "begin")
PH.watch(sensor.TouchEnded, "end")
PH.trace(body)
PH.at(2, function()
	body.Position = sensor.Position
	PH.note("teleport-in", #sensor:GetTouchingParts())
end)
PH.at(4, function()
	body.Position += Vector3.new(5, 0, 0)
	PH.note("teleport-out", #sensor:GetTouchingParts())
end)
PH.at(6, function()
	body.AssemblyLinearVelocity = Vector3.new(-600, 0, 0)
end)
PH.at(9, function()
	body.AssemblyLinearVelocity = Vector3.zero
	body.Position = sensor.Position
end)
PH.run()
