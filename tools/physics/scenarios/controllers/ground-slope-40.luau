-- physics: frames=120 context=server tags=controllermanager,groundcontroller,walk,slope
-- A walker stands on an anchored 40-degree WedgePart slope (the GroundSensor reads a wedge, not a box), walks up it from PH20, stops at PH60, walks down from PH80 and stops at PH105.
local V = Vector3.new
PH.part({ Name = "Floor", Size = V(200, 2, 200), Position = V(0, -1, 0), Anchored = true })
local rise = math.tan(math.rad(40)) * 40
PH.part({ ClassName = "WedgePart", Name = "Slope", Anchored = true, Size = V(20, rise, 40), CFrame = CFrame.new(0, rise / 2, -20) * CFrame.Angles(0, math.pi, 0) })
local model = Instance.new("Model")
model.Name = "Walker"
local root = PH.part({ Name = "Root", Size = V(2, 2, 1), CFrame = CFrame.new(0, rise * 0.25 + 3, -10) }, model)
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
PH.at(20, function() cm.MovingDirection = V(0, 0, -1) end)
PH.at(60, function() cm.MovingDirection = V(0, 0, 0) end)
PH.at(80, function() cm.MovingDirection = V(0, 0, 1) end)
PH.at(105, function() cm.MovingDirection = V(0, 0, 0) end)
for f = 10, 120, 10 do
	PH.at(f, function()
		PH.note("sensed", if sensor.SensedPart then sensor.SensedPart.Name else "none")
		PH.note("normal", string.format("%.4f %.4f %.4f", sensor.HitNormal.X, sensor.HitNormal.Y, sensor.HitNormal.Z))
		PH.note("active", string.format("ground=%s air=%s", tostring(ground.Active), tostring(air.Active)))
	end)
end
PH.run()
