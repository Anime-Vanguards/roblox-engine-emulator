-- physics: frames=1 context=server tags=triage,animationconstraint
-- Studio: an AnimationConstraint drawing an attachment at (-0.5, 0.5, 0) on a free cube toward a second free cube at the same place moves it in the first frame by an amount that depends on the birth residue: x 0.2279, 0.2362, 0.2309, 0.2167 at residues 0 to 3.
workspace.Gravity = 0
local body = PH.part({ Name = "body" })
body.Size = Vector3.new(1, 1, 1)
body:SetNetworkOwner(nil)
PH.trace(body, "body")
local pivot = PH.part({ Name = "pivot" })
pivot.Size = Vector3.new(1, 1, 1)
pivot:SetNetworkOwner(nil)
do
	local c = Instance.new("AnimationConstraint")
	local first = Instance.new("Attachment", body)
	first.Position = Vector3.new(-0.5, 0.5, 0)
	c.Attachment0 = first
	c.Attachment1 = Instance.new("Attachment", pivot)
	c.Parent = body
end
PH.run()
