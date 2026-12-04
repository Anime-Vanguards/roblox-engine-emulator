-- physics: frames=120 context=server tags=contact,overlap,penetration,resize,movers,edit,sleep
-- Sleep under a shallow overlap (MOVERS-O, follow-up to mover-deep-overlap-holds): five 2-stud concrete blocks rest on a rubber floor (gravity 96), each alone in its lane. At PH20 each is resized taller about its centre, pushing its bottom 0.5 stud into the floor (0.25 stud in the Zero025 lane). Lanes: LinearVelocity at MaxForce 1 with VectorVelocity (-3, -3, 0.5) (Down), 0 (Zero), (-3, 0, 0.5) (Level), the zero-velocity one again at depth 0.25 (Zero025), and a zero VectorForce as the control. The run lasts 120 frames so the slow push-out can reach a sleep check.
local V = Vector3.new
workspace.Gravity = 96
PH.part({ Name = "Floor", Size = V(120, 1, 30), CFrame = CFrame.new(0, -0.5, 0), Anchored = true, Material = Enum.Material.Rubber })
local function linear(velocity)
	return function(body)
		local c = Instance.new("LinearVelocity")
		c.Attachment0 = Instance.new("Attachment", body)
		c.VectorVelocity = velocity
		c.MaxForce = 1
		c.Parent = body
	end
end
local lanes = {
	{ "Down", linear(V(-3, -3, 0.5)), 0.5 },
	{ "Zero", linear(V(0, 0, 0)), 0.5 },
	{ "Level", linear(V(-3, 0, 0.5)), 0.5 },
	{ "Zero025", linear(V(0, 0, 0)), 0.25 },
	{ "VectorForce", function(body)
		local c = Instance.new("VectorForce")
		c.Attachment0 = Instance.new("Attachment", body)
		c.Force = V(0, 0, 0)
		c.Parent = body
	end, 0.5 },
}
local bodies = {}
local x = -48
for _, lane in lanes do
	local name, mover, depth = lane[1], lane[2], lane[3]
	local body = PH.part({ Name = name, Material = Enum.Material.Concrete })
	body.Size = V(2, 2, 2)
	body.CFrame = CFrame.new(x, 1, 0)
	body:SetNetworkOwner(nil)
	mover(body)
	PH.trace(body)
	table.insert(bodies, { body, depth })
	x += 24
end
PH.at(20, function()
	for _, entry in bodies do
		local body, depth = entry[1], entry[2]
		body.Size = V(2, 2 + 2 * depth, 2)
	end
end)
PH.run()
