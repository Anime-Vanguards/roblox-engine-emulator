-- physics: frames=150 context=server tags=prismatic,servo,responsiveness,constraint-props
-- Two horizontal prismatic servos drive sliders to 4 studs, with LinearResponsiveness 5 and 45.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

for i, responsiveness in { 5, 45 } do
	local z = -6 + 12 * (i - 1)
	local rail = PH.part({ Name = "Rail" .. i, Size = V(1, 1, 1), Position = V(0, 10, z), Anchored = true, CanCollide = false })
	local slider = PH.part({ Name = "Slider" .. responsiveness, Size = V(2, 1, 1), Position = V(0, 10, z), CanCollide = false })
	local slide = Instance.new("PrismaticConstraint")
	slide.Attachment0 = attach(rail, CFrame.identity)
	slide.Attachment1 = attach(slider, CFrame.identity)
	slide.ActuatorType = Enum.ActuatorType.Servo
	slide.ServoMaxForce = 100000
	slide.Speed = 20
	slide.LinearResponsiveness = responsiveness
	slide.TargetPosition = 0
	slide.Parent = rail
	PH.trace(slider)
	PH.at(20, function() slide.TargetPosition = 4 end)
	PH.at(149, function() PH.note("position-" .. responsiveness, slide.CurrentPosition) end)
end

PH.run()
