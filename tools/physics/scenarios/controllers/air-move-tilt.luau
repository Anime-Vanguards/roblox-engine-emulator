-- physics: frames=45 context=server tags=controllermanager,aircontroller,walk,balance
-- Zero gravity: an AirController root tilted 30° about z balances upright and moves +x from PH5 to PH30 under MoveMaxForce.
local V = Vector3.new
local floor = PH.part({ Name = "Floor", Size = V(200, 2, 200), Position = V(0, -1, 0), Anchored = true })
workspace.Gravity = 0
local model = Instance.new("Model")
model.Name = "Walker"
local root = PH.part({ Name = "Root", Size = V(2, 2, 1), CFrame = CFrame.new(0, 60, 0) * CFrame.Angles(0, 0, math.rad(30)) }, model)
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
cm.ActiveController = air
cm.Parent = model
model.PrimaryPart = root
model.Parent = workspace
PH.trace(root, "root")

local FRAMES = 45
PH.at(5, function() cm.MovingDirection = V(1, 0, 0) end)
PH.at(30, function() cm.MovingDirection = V(0, 0, 0) end)
for f = 10, FRAMES, 10 do
	PH.at(f, function()
		PH.note("sensed", if sensor.SensedPart then sensor.SensedPart.Name else "none")
		PH.note("active", string.format("ground=%s air=%s", tostring(ground.Active), tostring(air.Active)))
	end)
end
PH.run()
