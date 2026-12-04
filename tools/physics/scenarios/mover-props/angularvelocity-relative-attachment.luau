-- physics: frames=120 context=server tags=angular-velocity,movers,relative-to
-- Two floating tilted bars spin under AngularVelocity (1, 2, 0) rad/s, one relative to World and one to its Attachment0.
local V = Vector3.new

workspace.Gravity = 0
local tilt = CFrame.Angles(0.4, 0, 0.6)
for i, relative in { Enum.ActuatorRelativeTo.World, Enum.ActuatorRelativeTo.Attachment0 } do
	local bar = PH.part({ Name = relative.Name, Size = V(4, 1, 1), CFrame = CFrame.new(-6 + 12 * (i - 1), 30, 0) * tilt, CanCollide = false })
	local attachment = Instance.new("Attachment", bar)
	local spin = Instance.new("AngularVelocity")
	spin.Attachment0 = attachment
	spin.RelativeTo = relative
	spin.AngularVelocity = V(1, 2, 0)
	spin.MaxTorque = 300
	spin.Parent = bar
	PH.trace(bar)
end

PH.run()
