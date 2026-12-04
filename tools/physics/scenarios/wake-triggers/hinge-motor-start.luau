-- physics: frames=130 context=server tags=sleep,wake,hinge,motor
-- A wheel on a hinge motor holding zero speed comes to rest; at PH75 its AngularVelocity becomes 3 rad/s.
local V = Vector3.new

local axle = PH.part({ Name = "Axle", Size = V(1, 1, 1), Position = V(0, 10, 0), Anchored = true, CanCollide = false })
local wheel = PH.part({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = V(1, 4, 4), Position = V(1, 10, 0), CanCollide = false })
local a0 = Instance.new("Attachment", axle)
local a1 = Instance.new("Attachment", wheel)
a1.Position = V(-1, 0, 0)
local hinge = Instance.new("HingeConstraint")
hinge.Attachment0, hinge.Attachment1 = a0, a1
hinge.ActuatorType = Enum.ActuatorType.Motor
hinge.AngularVelocity = 0
hinge.MotorMaxTorque = 10000
hinge.Parent = axle
PH.trace(wheel)

PH.at(74, function() PH.note("awake-before", workspace:GetNumAwakeParts()) end)
PH.at(75, function() hinge.AngularVelocity = 3 end)
PH.at(77, function() PH.note("awake-after", workspace:GetNumAwakeParts()) end)

PH.run()
