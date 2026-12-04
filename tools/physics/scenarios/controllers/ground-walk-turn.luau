-- physics: frames=180 context=server tags=controllermanager,groundcontroller,aircontroller,sensor
-- A Humanoid-free root driven by a ControllerManager: GroundController active with a floor ControllerPartSensor, MovingDirection +x from PH10, turned to +z at PH60; at PH100 the script switches to the AirController and adds an upward velocity, as a jump would.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(120, 2, 120), Position = V(0, -1, 0), Anchored = true })
local model = Instance.new("Model")
model.Name = "Walker"
local root = PH.part({ Name = "Root", Size = V(2, 2, 1), Position = V(0, 3, 0) }, model)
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
cm.RootPart = root
cm.GroundSensor = sensor
cm.BaseMoveSpeed = 12
cm.FacingDirection = V(1, 0, 0)
cm.ActiveController = ground
cm.Parent = model
model.PrimaryPart = root
model.Parent = workspace
PH.trace(root, "root")

PH.at(10, function() cm.MovingDirection = V(1, 0, 0) end)
PH.at(60, function() cm.MovingDirection = V(0, 0, 1); cm.FacingDirection = V(0, 0, 1) end)
PH.at(100, function()
	cm.ActiveController = air
	root.AssemblyLinearVelocity += V(0, 40, 0)
end)
for f = 20, 180, 20 do
	PH.at(f, function() PH.note("sensed", if sensor.SensedPart then sensor.SensedPart.Name else "none") end)
end
PH.run()
