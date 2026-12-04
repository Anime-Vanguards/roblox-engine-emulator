-- physics: frames=120 context=server tags=align-orientation,movers,primary-axis
-- Three floating bars turn under OneAttachment AlignOrientation: AlignType PrimaryAxisParallel, PrimaryAxisPerpendicular and AllAxes with PrimaryAxis/SecondaryAxis goals.
local V = Vector3.new

workspace.Gravity = 0
local start = CFrame.Angles(0.3, 0.5, 0.2)
for i, alignType in { Enum.AlignType.PrimaryAxisParallel, Enum.AlignType.PrimaryAxisPerpendicular, Enum.AlignType.AllAxes } do
	local bar = PH.part({ Name = alignType.Name, Size = V(4, 1, 2), CFrame = CFrame.new(-10 + 10 * (i - 1), 30, 0) * start, CanCollide = false })
	local attachment = Instance.new("Attachment", bar)
	local align = Instance.new("AlignOrientation")
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	align.AlignType = alignType
	align.PrimaryAxis = V(0, 1, 0)
	align.SecondaryAxis = V(1, 0, 0)
	align.MaxTorque = 5000
	align.MaxAngularVelocity = 4
	align.Responsiveness = 15
	align.Parent = bar
	PH.trace(bar)
end

PH.run()
