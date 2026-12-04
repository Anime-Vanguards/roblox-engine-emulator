-- physics: frames=150 context=server tags=prismatic,servo,softlock,motor,acceleration,constraint-props
-- Three horizontal sliders: a Servo with SoftlockServoUponReachingTarget, a plain Servo (both knocked at PH90) and a Motor with MotorMaxAcceleration 3.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

local sliders = {}
for i, kind in { "Softlock", "Servo", "Motor" } do
	local z = -10 + 10 * (i - 1)
	local rail = PH.part({ Name = "Rail" .. i, Size = V(1, 1, 1), Position = V(0, 10, z), Anchored = true, CanCollide = false })
	local slider = PH.part({ Name = kind, Size = V(2, 1, 1), Position = V(0, 10, z), CanCollide = false })
	local slide = Instance.new("PrismaticConstraint")
	slide.Attachment0 = attach(rail, CFrame.identity)
	slide.Attachment1 = attach(slider, CFrame.identity)
	if kind == "Motor" then
		slide.ActuatorType = Enum.ActuatorType.Motor
		slide.MotorMaxForce = 100000
		slide.MotorMaxAcceleration = 3
		slide.Velocity = 6
	else
		slide.ActuatorType = Enum.ActuatorType.Servo
		slide.ServoMaxForce = 40
		slide.Speed = 5
		slide.TargetPosition = 3
		slide.SoftlockServoUponReachingTarget = kind == "Softlock"
	end
	slide.Parent = rail
	sliders[kind] = slider
	PH.trace(slider)
end
PH.at(90, function()
	for _, kind in { "Softlock", "Servo" } do
		sliders[kind]:ApplyImpulse(V(-4 * sliders[kind].AssemblyMass, 0, 0))
	end
end)

PH.run()
