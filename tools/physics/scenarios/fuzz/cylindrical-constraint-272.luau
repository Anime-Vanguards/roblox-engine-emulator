-- physics: frames=1 context=client tags=fuzz,cylindricalconstraint studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(1, 1, 1)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot" })
pivot.Size = Vector3.new(1, 1, 1)
pivot.CFrame = CFrame.new(1, 0, 0)
do
	local c = Instance.new("CylindricalConstraint")
	local first = Instance.new("Attachment", body)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.AngularActuatorType = Enum.ActuatorType.Servo
	c.ServoMaxTorque = 1
	c.AngularSpeed = 1
	c.TargetAngle = 1
	c.InclinationAngle = 34
	c.Parent = body
end
PH.run()
