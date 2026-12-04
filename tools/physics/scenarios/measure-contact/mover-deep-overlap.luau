-- physics: frames=40 context=server tags=contact,overlap,penetration,resize,movers,edit
-- Deep overlap under a mover (CORE-O, from FUZZ 1455): ten 2-stud concrete blocks rest on a rubber floor (gravity 96), each alone in its lane. At PH20 each is resized taller about its centre, pushing its bottom 2.05 studs (deep lanes) or 0.5 stud (shallow lanes) into the floor. Lanes per depth: no mover; BodyVelocity (-3, -3, 0.5), MaxForce (2000, 2000, 4), P 96 as in 1455; LinearVelocity with the same velocity and MaxForce 2000; non-rigid AlignPosition holding the start position (MaxForce 2000, Responsiveness 10); Torque (0, 5, 0) only.
local V = Vector3.new
workspace.Gravity = 96
PH.part({ Name = "Floor", Size = V(120, 1, 30), CFrame = CFrame.new(0, -0.5, 0), Anchored = true, Material = Enum.Material.Rubber })
local movers = {
	None = function(body) end,
	BodyVelocity = function(body)
		local c = Instance.new("BodyVelocity")
		c.Velocity = V(-3, -3, 0.5)
		c.MaxForce = V(2000, 2000, 4)
		c.P = 96
		c.Parent = body
	end,
	LinearVelocity = function(body)
		local c = Instance.new("LinearVelocity")
		c.Attachment0 = Instance.new("Attachment", body)
		c.VectorVelocity = V(-3, -3, 0.5)
		c.MaxForce = 2000
		c.Parent = body
	end,
	AlignPosition = function(body)
		local c = Instance.new("AlignPosition")
		c.Attachment0 = Instance.new("Attachment", body)
		c.Mode = Enum.PositionAlignmentMode.OneAttachment
		c.Position = body.Position
		c.RigidityEnabled = false
		c.MaxForce = 2000
		c.Responsiveness = 10
		c.Parent = body
	end,
	Torque = function(body)
		local c = Instance.new("Torque")
		c.Attachment0 = Instance.new("Attachment", body)
		c.RelativeTo = Enum.ActuatorRelativeTo.World
		c.Torque = V(0, 5, 0)
		c.Parent = body
	end,
}
local bodies = {}
local x = -54
for _, depth in { 2.05, 0.5 } do
	for _, kind in { "None", "BodyVelocity", "LinearVelocity", "AlignPosition", "Torque" } do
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
