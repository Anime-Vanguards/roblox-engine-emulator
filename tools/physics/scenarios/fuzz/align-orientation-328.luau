-- physics: frames=1 context=server tags=fuzz,alignorientation studio-version=0.747
workspace.Gravity = 0
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(1, 1, 1)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot" })
pivot.Size = Vector3.new(1, 1, 1)
pivot:SetNetworkOwner(nil)
do
	local c = Instance.new("AlignOrientation")
	local first = Instance.new("Attachment", body)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Mode = Enum.OrientationAlignmentMode.OneAttachment
	c.CFrame = CFrame.Angles(0, math.rad(1), 0)
	c.Parent = body
end
PH.run()
