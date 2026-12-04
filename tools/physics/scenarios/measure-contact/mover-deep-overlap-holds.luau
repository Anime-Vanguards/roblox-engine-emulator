-- physics: frames=40 context=server tags=contact,overlap,penetration,resize,movers,edit
-- Deep overlap under holding movers (MOVERS-O, follow-up to mover-deep-overlap): ten 2-stud concrete blocks rest on a rubber floor (gravity 96), each alone in its lane. At PH20 each is resized taller about its centre, pushing its bottom 2.05 studs (deep lanes) or 0.5 stud (shallow lanes) into the floor. Lanes per depth: LinearVelocity (-3, -3, 0.5) at MaxForce 1 and at MaxForce 100000; rigid AlignPosition holding the start position; BodyPosition holding the start position (default MaxForce, P and D); a zero VectorForce as the control.
local V = Vector3.new
workspace.Gravity = 96
PH.part({ Name = "Floor", Size = V(120, 1, 30), CFrame = CFrame.new(0, -0.5, 0), Anchored = true, Material = Enum.Material.Rubber })
local function linear(force)
	return function(body)
		local c = Instance.new("LinearVelocity")
		c.Attachment0 = Instance.new("Attachment", body)
		c.VectorVelocity = V(-3, -3, 0.5)
		c.MaxForce = force
		c.Parent = body
	end
end
local movers = {
	LinearVelocity1 = linear(1),
	LinearVelocity100000 = linear(100000),
	AlignPositionRigid = function(body)
		local c = Instance.new("AlignPosition")
		c.Attachment0 = Instance.new("Attachment", body)
		c.Mode = Enum.PositionAlignmentMode.OneAttachment
		c.Position = body.Position
		c.RigidityEnabled = true
		c.Parent = body
	end,
	BodyPosition = function(body)
		local c = Instance.new("BodyPosition")
		c.Position = body.Position
		c.Parent = body
	end,
	VectorForce = function(body)
		local c = Instance.new("VectorForce")
		c.Attachment0 = Instance.new("Attachment", body)
		c.Force = V(0, 0, 0)
		c.Parent = body
	end,
}
local bodies = {}
local x = -54
for _, depth in { 2.05, 0.5 } do
	for _, kind in { "LinearVelocity1", "LinearVelocity100000", "AlignPositionRigid", "BodyPosition", "VectorForce" } do
		local body = PH.part({ Name = kind .. (if depth > 1 then "Deep" else "Shallow"), Material = Enum.Material.Concrete })
		body.Size = V(2, 2, 2)
		body.CFrame = CFrame.new(x, 1, 0)
		body:SetNetworkOwner(nil)
		movers[kind](body)
		PH.trace(body)
		table.insert(bodies, { body, depth })
		x += 12
	end
end
PH.at(20, function()
	for _, entry in bodies do
		local body, depth = entry[1], entry[2]
		body.Size = V(2, 2 + 2 * depth, 2)
	end
end)
PH.run()
