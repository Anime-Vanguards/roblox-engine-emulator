-- physics: frames=150 context=server tags=movers,align-orientation,linear-velocity,aim
-- A flying body steered by script, as a homing effect would be: a LinearVelocity holds its velocity and an AlignOrientation (OneAttachment, CFrame goal) keeps its nose along the travel direction. Script turns both at PH40 and PH80 (velocity (40, 10, 0) to (0, 20, -40) to (-30, -15, 20)), and the body tracks the turn under gravity.
local V = Vector3.new
workspace.Gravity = 196.2
local body = PH.part({ Name = "Body", Size = V(1, 1, 3), CFrame = CFrame.lookAt(V(0, 40, 0), V(40, 50, 0)), CanCollide = false })
local a = Instance.new("Attachment")
a.Parent = body
local push = Instance.new("LinearVelocity")
push.Attachment0 = a
push.MaxForce = 100000
push.Parent = body
local align = Instance.new("AlignOrientation")
align.Mode = Enum.OrientationAlignmentMode.OneAttachment
align.Attachment0 = a
align.Responsiveness = 25
align.MaxTorque = 50000
align.Parent = body
local function steer(v)
	push.VectorVelocity = v
	align.CFrame = CFrame.lookAt(V(), v)
end
steer(V(40, 10, 0))
PH.trace(body)
PH.at(40, function() steer(V(0, 20, -40)) end)
PH.at(80, function() steer(V(-30, -15, 20)) end)
PH.run()
