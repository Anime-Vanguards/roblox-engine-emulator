-- physics: frames=30 context=server tags=triage,mechanisms,cylinder
-- Studio: a 2x2x2 cylinder born lying on the floor at (5, 1, -1.5) rolls at birth (f1 w_z -0.0597), sinks 0.0017, and stops rolling after two frames.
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
workspace.Gravity = 96
local Floor = part("Floor", V(0, -0.5, 0), V(240, 1, 240), true, Enum.PartType.Block, true)
local Load1 = part("Load1", V(5, 1, -1.5), V(2, 2, 2), false, Enum.PartType.Cylinder, true)
PH.trace(Load1)
PH.run()
