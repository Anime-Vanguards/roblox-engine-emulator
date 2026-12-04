-- physics: frames=70 context=server tags=controllermanager,groundcontroller,sensor,walk
-- Walking +x onto a 1-stud step: the GroundSensor's hit moves to the step's edge and the stand lifts the root.
local V = Vector3.new
local floor = PH.part({ Name = "Floor", Size = V(200, 2, 200), Position = V(0, -1, 0), Anchored = true })
PH.part({ Name = "Step", Anchored = true, Size = V(10, 1, 20), Position = V(9, 0.5, 0) })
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

cm.RootPart = root
cm.GroundSensor = sensor
cm.FacingDirection = V(0, 0, -1)
cm.ActiveController = ground
cm.Parent = model
model.PrimaryPart = root
model.Parent = workspace
PH.trace(root, "root")

local FRAMES = 70
PH.at(5, function() cm.MovingDirection = V(1, 0, 0) end)
for f = 1, 70 do PH.at(f, function() PH.note("hit", string.format("%.6g %.6g %.6g", sensor.HitFrame.X, sensor.HitFrame.Y, sensor.HitFrame.Z)) end) end
for f = 10, FRAMES, 10 do
	PH.at(f, function()
		PH.note("sensed", if sensor.SensedPart then sensor.SensedPart.Name else "none")
		PH.note("active", string.format("ground=%s air=%s", tostring(ground.Active), tostring(air.Active)))
	end)
end
PH.run()
