-- physics: frames=120 context=client tags=client,hinge,servo,responsiveness
-- A playing client's local vertical-axis hinge servo turns an arm to 90 degrees with AngularResponsiveness 15.
local V = Vector3.new
local up = CFrame.Angles(0, 0, math.pi / 2)
local post = PH.part({ Name = "Post", Size = V(1, 1, 1), Position = V(0, 10, 0), Anchored = true, CanCollide = false })
local arm = PH.part({ Name = "Arm", Size = V(4, 0.5, 0.5), Position = V(2, 10, 0), CanCollide = false })
local a0 = Instance.new("Attachment")
a0.CFrame = up
a0.Parent = post
local a1 = Instance.new("Attachment")
a1.CFrame = CFrame.new(-2, 0, 0) * up
a1.Parent = arm
local hinge = Instance.new("HingeConstraint")
hinge.Attachment0, hinge.Attachment1 = a0, a1
hinge.ActuatorType = Enum.ActuatorType.Servo
hinge.ServoMaxTorque = 100000
hinge.AngularSpeed = 10
hinge.AngularResponsiveness = 15
hinge.TargetAngle = 0
hinge.Parent = post
PH.trace(arm)
PH.at(20, function() hinge.TargetAngle = 90 end)

PH.run()
