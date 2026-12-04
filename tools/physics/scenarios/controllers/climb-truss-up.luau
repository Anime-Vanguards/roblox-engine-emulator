-- physics: frames=80 context=server tags=controllermanager,climbcontroller,sensor
-- In front of a TrussPart, the ClimbController takes over at PH5, climbs with MovingDirection into the truss from PH10, holds from PH45 and hands back to the GroundController at PH65.
local V = Vector3.new
local floor = PH.part({ Name = "Floor", Size = V(200, 2, 200), Position = V(0, -1, 0), Anchored = true })
PH.part({ ClassName = "TrussPart", Name = "Truss", Anchored = true, Size = V(2, 20, 2), Position = V(0, 10, -2) })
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
local climb = Instance.new("ClimbController")
climb.Parent = cm
local ladder = Instance.new("ControllerPartSensor")
ladder.Name = "ClimbSensor"
ladder.SensorMode = Enum.SensorMode.Ladder
ladder.SearchDistance = 3
ladder.Parent = root
cm.ClimbSensor = ladder
cm.RootPart = root
cm.GroundSensor = sensor
cm.FacingDirection = V(0, 0, -1)
cm.ActiveController = ground
cm.Parent = model
model.PrimaryPart = root
model.Parent = workspace
PH.trace(root, "root")

local FRAMES = 80
PH.at(5, function() cm.ActiveController = climb end)
PH.at(10, function() cm.MovingDirection = V(0, 0, -1) end)
PH.at(45, function() cm.MovingDirection = V(0, 0, 0) end)
PH.at(65, function() cm.ActiveController = ground end)
for f = 5, 80, 5 do PH.at(f + 1, function() PH.note("ladder", if ladder.SensedPart then ladder.SensedPart.Name else "none") PH.note("climb", tostring(climb.Active)) end) end
for f = 10, FRAMES, 10 do
	PH.at(f, function()
		PH.note("sensed", if sensor.SensedPart then sensor.SensedPart.Name else "none")
		PH.note("active", string.format("ground=%s air=%s", tostring(ground.Active), tostring(air.Active)))
	end)
end
PH.run()
