-- physics: frames=120 context=server tags=contact,overlap,penetration,movers,sleep
-- Which movers keep a body awake (MOVERS-O, follow-up to mover-deep-overlap-sleep): ten 2-stud concrete blocks are born 0.5 stud deep in a rubber floor (gravity 96), each alone in its lane, so a slow push-out runs until a sleep check can freeze it. Lanes: LinearVelocity (0, -3, 0) at MaxForce 1, pushing into the floor (Blocked); LinearVelocity (-3, 0, 0.5) disabled (Disabled); the same at MaxForce 0 (NoForce); Line mode along x at -3, MaxForce 1 (Line); Plane mode (-3, 0.5) on the default plane, MaxForce 1 (Plane); AngularVelocity (0, 2, 0) at MaxTorque 1 (Spin); LinearVelocity (-3, 0, 0.5) at MaxForce 1 (Awake, control); a zero VectorForce (Asleep, control); a LinearVelocity (-3, 0, 0.5) at MaxForce 1 on block RelativeA, relative to Attachment1 on block RelativeB 4 studs away, both traced (Relative).
local V = Vector3.new
workspace.Gravity = 96
PH.part({ Name = "Floor", Size = V(120, 1, 30), CFrame = CFrame.new(0, -0.5, 0), Anchored = true, Material = Enum.Material.Rubber })
local function linear(setup)
	return function(body)
		local c = Instance.new("LinearVelocity")
		c.Attachment0 = Instance.new("Attachment", body)
		c.MaxForce = 1
		setup(c)
		c.Parent = body
	end
end
local lanes = {
	{ "Blocked", linear(function(c) c.VectorVelocity = V(0, -3, 0) end) },
	{ "Disabled", linear(function(c) c.VectorVelocity = V(-3, 0, 0.5) c.Enabled = false end) },
	{ "NoForce", linear(function(c) c.VectorVelocity = V(-3, 0, 0.5) c.MaxForce = 0 end) },
	{ "Line", linear(function(c)
		c.VelocityConstraintMode = Enum.VelocityConstraintMode.Line
		c.LineDirection = V(1, 0, 0)
		c.LineVelocity = -3
	end) },
	{ "Plane", linear(function(c)
		c.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
		c.PlaneVelocity = Vector2.new(-3, 0.5)
	end) },
	{ "Spin", function(body)
		local c = Instance.new("AngularVelocity")
		c.Attachment0 = Instance.new("Attachment", body)
		c.AngularVelocity = V(0, 2, 0)
		c.MaxTorque = 1
		c.Parent = body
	end },
	{ "Awake", linear(function(c) c.VectorVelocity = V(-3, 0, 0.5) end) },
	{ "Asleep", function(body)
		local c = Instance.new("VectorForce")
		c.Attachment0 = Instance.new("Attachment", body)
		c.Force = V(0, 0, 0)
		c.Parent = body
	end },
}
local function block(name, x)
	local body = PH.part({ Name = name, Material = Enum.Material.Concrete })
	body.Size = V(2, 2, 2)
	body.CFrame = CFrame.new(x, 0.5, 0)
	body:SetNetworkOwner(nil)
	PH.trace(body)
	return body
end
local x = -48
for _, lane in lanes do
	lane[2](block(lane[1], x))
	x += 11
end
-- Ninth lane (Relative): a LinearVelocity on A expressed relative to Attachment1 on B, 4 studs away; both blocks traced.
local a, b = block("RelativeA", x), block("RelativeB", x + 4)
local c = Instance.new("LinearVelocity")
c.Attachment0 = Instance.new("Attachment", a)
c.Attachment1 = Instance.new("Attachment", b)
c.RelativeTo = Enum.ActuatorRelativeTo.Attachment1
c.VectorVelocity = V(-3, 0, 0.5)
c.MaxForce = 1
c.Parent = a
PH.run()
