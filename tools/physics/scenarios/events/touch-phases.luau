-- physics: frames=23 context=server tags=touch,contact studio-version=0.747
workspace.Gravity = 0
local run = game:GetService("RunService")
local sensor = PH.part({ Name = "Sensor", Anchored = true, CanCollide = false, Size = Vector3.new(3, 5, 5), Position = Vector3.new(0, 40, 0) })
local ball = PH.part({ Name = "Ball", Shape = Enum.PartType.Ball, CanCollide = false, Size = Vector3.one * 2, Position = Vector3.new(-5, 40, 0) })
ball:SetNetworkOwner(nil)
local phase = "setup"
local function contacts(p)
	local list = {}
	for _, other in p:GetTouchingParts() do table.insert(list, other.Name) end
	return if #list == 0 then "-" else table.concat(list, ",")
end
local function payload(other)
	return other.Name .. " " .. phase .. " " .. contacts(sensor) .. " " .. contacts(ball)
end
PH.note("interest-before", sensor:FindFirstChildOfClass("TouchTransmitter") ~= nil)
PH.watch(sensor.Touched, "sensor-first", payload)
PH.watch(sensor.Touched, "sensor-second", payload)
PH.watch(sensor.TouchEnded, "sensor-end", payload)
PH.watch(ball.Touched, "ball-begin", payload)
PH.watch(ball.TouchEnded, "ball-end", payload)
PH.note("interest-after", sensor:FindFirstChildOfClass("TouchTransmitter") ~= nil)
local post = run.PostSimulation:Connect(function()
	phase = "post"
	PH.note("post-contacts", contacts(sensor) .. "/" .. contacts(ball))
end)
local heart = run.Heartbeat:Connect(function()
	phase = "heartbeat"
	PH.note("heartbeat-contacts", contacts(sensor) .. "/" .. contacts(ball))
end)
for frame = 1, 23 do
	PH.at(frame, function()
		phase = "pre"
		PH.note("pre-contacts", contacts(sensor) .. "/" .. contacts(ball))
	end)
end
PH.at(3, function() ball.AssemblyLinearVelocity = Vector3.new(30, 0, 0) end)
PH.trace(ball)
PH.run()
post:Disconnect()
heart:Disconnect()
