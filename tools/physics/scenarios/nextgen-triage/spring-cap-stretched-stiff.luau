-- physics: frames=60 context=server tags=triage,mechanisms,spring,spring-cap
-- Studio: a spring (k 50000) stretched to twice its FreeLength pulls only at its MaxForce 100 from the first frame: f1 Bob vz +6.821, vy -4.892.
local V = Vector3.new
local function frameAt(pos, axis)
	axis = axis.Unit
	local ref = if math.abs(axis.Y) < 0.9 then Vector3.yAxis else Vector3.xAxis
	local z = axis:Cross(ref).Unit
	return CFrame.fromMatrix(pos, axis, z:Cross(axis).Unit, z)
end
local function part(name, cf, size, anchored, shape, collide)
	local p = PH.part({ Name = name, Anchored = anchored, CanCollide = collide, Shape = shape })
	p.Size = size
	p.CFrame = if typeof(cf) == "Vector3" then CFrame.new(cf) else cf
	return p
end
local function att(p, pos, axis)
	local a = Instance.new("Attachment")
	a.CFrame = p.CFrame:ToObjectSpace(frameAt(pos, axis or Vector3.xAxis))
	a.Parent = p
	return a
end
-- A joint whose attachments sit at one world point with their X axes along axis (hinge, slider, socket).
local function joint(kind, p0, p1, pos, axis)
	local c = Instance.new(kind)
	c.Attachment0, c.Attachment1 = att(p0, pos, axis), att(p1, pos, axis)
	c.Parent = p0
	return c
end
-- A two-point link (rope, rod, spring) between world points.
local function link(kind, p0, pos0, p1, pos1)
	local c = Instance.new(kind)
	c.Attachment0, c.Attachment1 = att(p0, pos0), att(p1, pos1)
	c.Parent = p0
	return c
end
local function weld(p0, p1)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = p0, p1
	w.Parent = p0
	return w
end
local function motor6d(p0, p1, pos, desired, speed)
	local m = Instance.new("Motor6D")
	m.Part0, m.Part1 = p0, p1
	m.C0 = p0.CFrame:ToObjectSpace(CFrame.new(pos))
	m.C1 = p1.CFrame:ToObjectSpace(CFrame.new(pos))
	m.MaxVelocity, m.DesiredAngle = speed, desired
	m.Parent = p0
	return m
end
workspace.Gravity = 196.2
local Hub = part("Hub", V(0, 8, 0), V(1, 1, 1), true, Enum.PartType.Block, false)
local Bob4 = part("Bob4", V(0, 8, -4), V(1, 1, 1), false, Enum.PartType.Ball, true)
PH.trace(Bob4)
local s4 = link("SpringConstraint", Hub, V(0, 8, 0), Bob4, V(0, 8, -4))
s4.FreeLength = 2
s4.Stiffness = 50000
s4.Damping = 10
s4.MaxForce = 100
PH.run()
