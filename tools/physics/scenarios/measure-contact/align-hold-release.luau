-- physics: frames=40 context=server tags=contact,overlap,penetration,resize,movers,edit,alignposition
-- What releases a soft AlignPosition's hold on a deep overlap (MOVERS-O, follow-up to mover-deep-overlap): six 2-stud concrete blocks rest on a rubber floor (gravity 96), each alone in its lane under a OneAttachment, non-rigid AlignPosition whose goal is the start position. At PH20 each is resized taller about its centre, pushing its bottom 2.05 studs into the floor. Lanes: Base (MaxForce 2000, Responsiveness 10); Force200000 (MaxForce 200000); Resp200 (Responsiveness 200); MaxVel001 (MaxVelocity 0.01); GoalBelow (goal 0.03 stud below the start); PerAxis (ForceLimitMode PerAxis, MaxAxesForce (2000, 2000, 2000)).
local V = Vector3.new
workspace.Gravity = 96
PH.part({ Name = "Floor", Size = V(120, 1, 30), CFrame = CFrame.new(0, -0.5, 0), Anchored = true, Material = Enum.Material.Rubber })
local lanes = {
	{ "Base", function(c) end },
	{ "Force200000", function(c) c.MaxForce = 200000 end },
	{ "Resp200", function(c) c.Responsiveness = 200 end },
	{ "MaxVel001", function(c) c.MaxVelocity = 0.01 end },
	{ "GoalBelow", function(c) c.Position = c.Position - V(0, 0.03, 0) end },
	{ "PerAxis", function(c)
		c.ForceLimitMode = Enum.ForceLimitMode.PerAxis
		c.MaxAxesForce = V(2000, 2000, 2000)
	end },
}
local bodies = {}
local x = -50
for _, lane in lanes do
	local body = PH.part({ Name = lane[1], Material = Enum.Material.Concrete })
	body.Size = V(2, 2, 2)
	body.CFrame = CFrame.new(x, 1, 0)
	body:SetNetworkOwner(nil)
	local c = Instance.new("AlignPosition")
	c.Attachment0 = Instance.new("Attachment", body)
	c.Mode = Enum.PositionAlignmentMode.OneAttachment
	c.Position = body.Position
	c.RigidityEnabled = false
	c.MaxForce = 2000
	c.Responsiveness = 10
	lane[2](c)
	c.Parent = body
	PH.trace(body)
	table.insert(bodies, body)
	x += 20
end
PH.at(20, function()
	for _, body in bodies do body.Size = V(2, 2 + 2 * 2.05, 2) end
end)
PH.run()
