-- physics: frames=120 context=server tags=align-position,movers,per-axis,force-limit
-- Two boxes chase a goal 6 studs away along x and y under AlignPosition ForceLimitMode PerAxis: one with forces relative to World, one to its tilted Attachment0.
local V = Vector3.new

local tilt = CFrame.Angles(0, 0, math.rad(30))
for i, relative in { Enum.ActuatorRelativeTo.World, Enum.ActuatorRelativeTo.Attachment0 } do
	local box = PH.part({ Name = relative.Name, Size = V(2, 2, 2), CFrame = CFrame.new(-8 + 16 * (i - 1), 20, 0) * tilt, CanCollide = false })
	local attachment = Instance.new("Attachment", box)
	local align = Instance.new("AlignPosition")
	align.Mode = Enum.PositionAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	align.ForceLimitMode = Enum.ForceLimitMode.PerAxis
	align.ForceRelativeTo = relative
	align.MaxAxesForce = V(400, 2000, 0)
	align.Responsiveness = 25
	align.Position = box.Position + V(6, 6, 0)
	align.Parent = box
	PH.trace(box)
end

PH.run()
