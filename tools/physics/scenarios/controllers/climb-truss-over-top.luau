-- physics: frames=120 context=server tags=controllermanager,climbcontroller,sensor
-- A ClimbController climbs a 6-stud TrussPart from PH5 with MovingDirection into it and runs out of truss at its top, beside a 4 x 1 x 4 ledge level with it; script hands back to the GroundController at PH70 with MovingDirection still into the truss.
local V = Vector3.new
PH.part({ Name = "Floor", Size = V(200, 2, 200), Position = V(0, -1, 0), Anchored = true })
PH.part({ ClassName = "TrussPart", Name = "Truss", Anchored = true, Size = V(2, 6, 2), Position = V(0, 3, -2) })
PH.part({ Name = "Ledge", Anchored = true, Size = V(4, 1, 4), Position = V(0, 5.5, -5) })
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
PH.at(5, function() cm.ActiveController = climb end)
PH.at(10, function() cm.MovingDirection = V(0, 0, -1) end)
PH.at(70, function() cm.ActiveController = ground end)
PH.at(100, function() cm.MovingDirection = V(0, 0, 0) end)
for f = 5, 120, 5 do PH.at(f + 1, function() PH.note("ladder", if ladder.SensedPart then ladder.SensedPart.Name else "none") PH.note("climb", tostring(climb.Active)) end) end
for f = 10, 120, 10 do
	PH.at(f, function()
		PH.note("sensed", if sensor.SensedPart then sensor.SensedPart.Name else "none")
		PH.note("normal", string.format("%.4f %.4f %.4f", sensor.HitNormal.X, sensor.HitNormal.Y, sensor.HitNormal.Z))
		PH.note("active", string.format("ground=%s air=%s", tostring(ground.Active), tostring(air.Active)))
	end)
end
PH.run()
