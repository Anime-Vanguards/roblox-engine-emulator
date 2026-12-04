-- physics: frames=30 context=server tags=movers,alignposition,zero-gravity
-- Near-goal mode of a soft AlignPosition in free space (MOVERS-O, follow-up to align-hold-gate): zero gravity and no floor; three 2-stud concrete blocks, each under a OneAttachment, non-rigid AlignPosition (MaxForce 2000, Responsiveness 10) whose goal sits a set distance to the side (+X) of the start. Lanes: Side000 (goal at the start, control), Side006 (0.006 to the side, inside the floor gate), Side013 (0.013, outside it).
local V = Vector3.new
workspace.Gravity = 0
local lanes = { { "Side000", 0 }, { "Side006", 0.006 }, { "Side013", 0.013 } }
local z = -10
for _, lane in lanes do
	local body = PH.part({ Name = lane[1], Material = Enum.Material.Concrete })
	body.Size = V(2, 2, 2)
	body.CFrame = CFrame.new(0, 10, z)
	body:SetNetworkOwner(nil)
	local c = Instance.new("AlignPosition")
	c.Attachment0 = Instance.new("Attachment", body)
	c.Mode = Enum.PositionAlignmentMode.OneAttachment
	c.Position = body.Position + V(lane[2], 0, 0)
	c.RigidityEnabled = false
	c.MaxForce = 2000
	c.Responsiveness = 10
	c.Parent = body
	PH.trace(body)
	z += 10
end
PH.run()
