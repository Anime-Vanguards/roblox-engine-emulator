-- physics: frames=100 context=server tags=controllermanager,groundcontroller,walk,balance
-- ControllerManager.UpDirection is tilted 20 degrees off +Y (towards +X) while a walker stands on a flat floor: the GroundController balances the root towards the tilted up from PH1, the walker walks along -Z from PH40, and UpDirection goes back to +Y at PH70.
local V = Vector3.new
PH.part({ Name = "Floor", Size = V(200, 2, 200), Position = V(0, -1, 0), Anchored = true })
local model = Instance.new("Model")
model.Name = "Walker"
local root = PH.part({ Name = "Root", Size = V(2, 2, 1), CFrame = CFrame.new(0, 3, 0) }, model)
local cm = Instance.new("ControllerManager")
local ground = Instance.new("GroundController")
ground.GroundOffset = 2
ground.Parent = cm
local air = Instance.new("AirController")
air.Parent = cm
local sensor = Instance.new("ControllerPartSensor")
sensor.Name = "GroundSensor"
sensor.SensorMode = Enum.SensorMode.Floor
sensor.SearchDistance = 6
sensor.Parent = root
cm.UpDirection = V(math.sin(math.rad(20)), math.cos(math.rad(20)), 0)
cm.RootPart = root
cm.GroundSensor = sensor
cm.FacingDirection = V(0, 0, -1)
cm.ActiveController = ground
cm.Parent = model
model.PrimaryPart = root
model.Parent = workspace
PH.trace(root, "root")
PH.at(40, function() cm.MovingDirection = V(0, 0, -1) end)
PH.at(70, function() cm.UpDirection = V(0, 1, 0) end)
PH.at(85, function() cm.MovingDirection = V(0, 0, 0) end)
for f = 10, 100, 10 do
	PH.at(f, function()
		PH.note("sensed", if sensor.SensedPart then sensor.SensedPart.Name else "none")
		PH.note("normal", string.format("%.4f %.4f %.4f", sensor.HitNormal.X, sensor.HitNormal.Y, sensor.HitNormal.Z))
		PH.note("active", string.format("ground=%s air=%s", tostring(ground.Active), tostring(air.Active)))
	end)
end
PH.run()
