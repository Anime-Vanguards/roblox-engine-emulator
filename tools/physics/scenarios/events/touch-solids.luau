-- physics: frames=3 context=server tags=touch,geometry studio-version=0.747
workspace.Gravity = 0
local cases = {
	{ "RoundCorner", "Part", Enum.PartType.Cylinder, Vector3.new(2, 4, 4), Vector3.new(0, 1.8, 1.8) },
	{ "RoundFace", "Part", Enum.PartType.Cylinder, Vector3.new(2, 4, 4), Vector3.new(0, 1.8, 0) },
	{ "RoundEnd", "Part", Enum.PartType.Cylinder, Vector3.new(2, 4, 4), Vector3.new(1.05, 0, 0) },
	{ "BallCorner", "Part", Enum.PartType.Ball, Vector3.one * 4, Vector3.new(1.7, 1.7, 0) },
	{ "BallFace", "Part", Enum.PartType.Ball, Vector3.one * 4, Vector3.new(1.95, 0, 0) },
	{ "WedgeTopFront", "WedgePart", nil, Vector3.one * 4, Vector3.new(0, 1.6, -1.6) },
	{ "WedgeTopBack", "WedgePart", nil, Vector3.one * 4, Vector3.new(0, 1.6, 1.6) },
}
for i, case in cases do
	local label, class, shape, size, offset = case[1], case[2], case[3], case[4], case[5]
	local a = Instance.new(class)
	a.Name, a.Size, a.Anchored, a.Position = label, size, true, Vector3.new(i * 16, 110, 0)
	if shape then a.Shape = shape end
	a.Parent = workspace
	local b = PH.part({ Name = label .. "Box", Size = Vector3.one * 0.2, Position = a.Position + offset, Anchored = true })
	local function read(stage)
		PH.note(label .. stage, tostring(#a:GetTouchingParts()) .. "/" .. tostring(#b:GetTouchingParts()))
	end
	read("-setup")
	PH.at(2, function() read("-next") end)
	if i == 1 then PH.trace(a) end
end
local support = PH.part({ Name = "Support", Position = Vector3.new(0, 130, 0), Size = Vector3.new(8, 2, 8), Anchored = true })
local free = PH.part({ Name = "Resting", Position = Vector3.new(0, 131.99, 0), Size = Vector3.one * 2, Shape = Enum.PartType.Ball })
free:SetNetworkOwner(nil)
PH.at(2, function()
	PH.note("supported", tostring(support:IsGrounded()) .. "/" .. tostring(free:IsGrounded()))
end)
local sensor = PH.part({ Name = "Sensor", Anchored = true, CanCollide = false, Position = Vector3.new(0, 210, 0) })
local other = PH.part({ Name = "Other", Anchored = true, CanCollide = false, Position = sensor.Position })
local connection = sensor.Touched:Connect(function() end)
local function contacts(label)
	PH.note(label, tostring(#sensor:GetTouchingParts()) .. "/" .. tostring(#other:GetTouchingParts()) .. "/" .. tostring(connection.Connected))
end
contacts("connected")
PH.at(1, function()
	local transmitter = sensor:FindFirstChildOfClass("TouchTransmitter")
	if transmitter then transmitter:Destroy() end
	contacts("removed")
end)
PH.at(2, function() sensor.TouchEnded:Connect(function() end); contacts("after-connect") end)
PH.at(3, function() sensor.CanTouch = false; sensor.CanTouch = true; contacts("restored") end)
PH.run()
