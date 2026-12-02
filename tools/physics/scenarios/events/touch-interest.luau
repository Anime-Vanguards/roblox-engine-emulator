-- physics: frames=14 context=server tags=touch,filters studio-version=0.747
workspace.Gravity = 0
local entries = {}
local function make(name, x, sensorCollides, ballCollides, sensorWatch, ballWatch, canTouch)
	local sensor = PH.part({ Name = name .. "Sensor", Anchored = true, Size = Vector3.new(4, 4, 4), Position = Vector3.new(x, 40, 0), CanCollide = sensorCollides })
	local ball = PH.part({ Name = name .. "Ball", Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Position = Vector3.new(x - 3.5, 40, 0), CanCollide = ballCollides, CanTouch = canTouch })
	ball:SetNetworkOwner(nil)
	local entriesForPair = { sensor = sensor, ball = ball }
	if sensorWatch then entriesForPair.connection = PH.watch(sensor.Touched, name .. "-begin") end
	if ballWatch then PH.watch(ball.TouchEnded, name .. "-ball-end") end
	table.insert(entries, entriesForPair)
	return entriesForPair
end
make("Solid", 0, true, true, false, false, true)
make("SolidSensor", 12, true, false, false, false, true)
make("NoInterest", 24, false, false, false, false, true)
local watched = make("SensorInterest", 36, false, false, true, false, true)
make("BallEndOnly", 48, false, false, false, true, true)
make("MutedBall", 60, true, false, true, false, false)
local function state()
	for _, pair in entries do
		local a, b = pair.sensor, pair.ball
		local function status(p)
			return tostring(#p:GetTouchingParts()) .. (if p:FindFirstChildOfClass("TouchTransmitter") then "+" else "-")
		end
		PH.note(a.Name, status(a) .. "/" .. status(b))
	end
end
for _, n in { 1, 3, 5, 8, 10, 12, 14 } do PH.at(n, state) end
PH.at(2, function()
	for _, pair in entries do pair.ball.AssemblyLinearVelocity = Vector3.new(30, 0, 0) end
end)
PH.at(7, function()
	watched.sensor.CanTouch = false
	PH.note("original-connected", watched.connection.Connected)
	local ok, value = pcall(function() return watched.sensor.Touched:Connect(function() end) end)
	PH.note("subscribe-muted", ok)
	if ok then value:Disconnect() end
	watched.sensor.CanTouch = true
	PH.note("restored-connected", watched.connection.Connected)
end)
PH.trace(entries[1].sensor)
PH.run()
