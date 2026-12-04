-- physics: frames=30 context=server tags=contact,movers,alignposition
-- Near-goal mode of a soft AlignPosition (MOVERS-O, follow-up to align-hold-gate): thirteen 2-stud concrete blocks rest on a rubber floor (gravity 96), each alone in its lane under a OneAttachment, non-rigid AlignPosition (MaxForce 2000, Responsiveness 10 unless named) whose goal sits a set distance below the start position. No edits. Rate lanes, goal 0.006 below: Resp5, Resp20, Resp40, Resp100. Limit lanes, goal 0.006 below: Force1 (MaxForce 1), MaxVel0001 (MaxVelocity 0.001). Gate-edge lanes: Off0105, Off0110, Off0115, Off0120, Off0125 (goal 0.0105-0.0125 below), and Resp40Off010, Resp40Off013 (Responsiveness 40, goal 0.010 and 0.013 below).
local V = Vector3.new
workspace.Gravity = 96
PH.part({ Name = "Floor", Size = V(140, 1, 30), CFrame = CFrame.new(0, -0.5, 0), Anchored = true, Material = Enum.Material.Rubber })
local lanes = {
	{ "Resp5", 0.006, function(c) c.Responsiveness = 5 end },
	{ "Resp20", 0.006, function(c) c.Responsiveness = 20 end },
	{ "Resp40", 0.006, function(c) c.Responsiveness = 40 end },
	{ "Resp100", 0.006, function(c) c.Responsiveness = 100 end },
	{ "Force1", 0.006, function(c) c.MaxForce = 1 end },
	{ "MaxVel0001", 0.006, function(c) c.MaxVelocity = 0.001 end },
	{ "Off0105", 0.0105, function(c) end },
	{ "Off0110", 0.011, function(c) end },
	{ "Off0115", 0.0115, function(c) end },
	{ "Off0120", 0.012, function(c) end },
	{ "Off0125", 0.0125, function(c) end },
	{ "Resp40Off010", 0.010, function(c) c.Responsiveness = 40 end },
	{ "Resp40Off013", 0.013, function(c) c.Responsiveness = 40 end },
}
local x = -60
for _, lane in lanes do
	local body = PH.part({ Name = lane[1], Material = Enum.Material.Concrete })
	body.Size = V(2, 2, 2)
	body.CFrame = CFrame.new(x, 1, 0)
	body:SetNetworkOwner(nil)
	local c = Instance.new("AlignPosition")
	c.Attachment0 = Instance.new("Attachment", body)
	c.Mode = Enum.PositionAlignmentMode.OneAttachment
	c.Position = body.Position - V(0, lane[2], 0)
	c.RigidityEnabled = false
	c.MaxForce = 2000
	c.Responsiveness = 10
	lane[3](c)
	c.Parent = body
	PH.trace(body)
	x += 10
end
PH.run()
