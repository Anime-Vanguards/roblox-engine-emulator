-- physics: frames=60 context=server tags=controllermanager,swimcontroller
-- A SwimController with no water: active from PH3, it levels the root and moves +x from PH10 to PH40.
local V = Vector3.new


local model = Instance.new("Model")
model.Name = "Walker"
local root = PH.part({ Name = "Root", Size = V(2, 2, 1), CFrame = CFrame.new(0, 30, 0) * CFrame.Angles(math.rad(25), 0, 0) }, model)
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
local swim = Instance.new("SwimController")
swim.Parent = cm
cm.RootPart = root
cm.GroundSensor = sensor
cm.FacingDirection = V(0, 0, -1)
cm.ActiveController = ground
cm.Parent = model
model.PrimaryPart = root
model.Parent = workspace
PH.trace(root, "root")

local FRAMES = 60
PH.at(3, function() cm.ActiveController = swim end)
PH.at(10, function() cm.MovingDirection = V(1, 0, 0) end)
PH.at(40, function() cm.MovingDirection = V(0, 0, 0) end)
for f = 10, FRAMES, 10 do
	PH.at(f, function()
		PH.note("sensed", if sensor.SensedPart then sensor.SensedPart.Name else "none")
		PH.note("active", string.format("ground=%s air=%s", tostring(ground.Active), tostring(air.Active)))
	end)
end
PH.run()
