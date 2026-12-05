-- physics: frames=40 context=server tags=triage,mechanisms,lift,cylindrical,limits,servo,motor,load
-- Studio: under a resting cylinder and ball the platform ends f1 moving up 9e-5 off its LowerLimit; the stop gives no force in f2 (free fall to y 0.94519), catches it with Restitution 0.3 at f3, and it rests 0.035 below the bound.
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
local Floor = part("Floor", V(0, -0.5, 0), V(240, 1, 240), true, Enum.PartType.Block, true)
local Guide = part("Guide", V(0, 1, 0), V(1, 1, 1), true, Enum.PartType.Block, false)
local Platform = part("Platform", V(0, 1, 0), V(4, 0.5, 4), false, Enum.PartType.Block, true)
PH.trace(Platform)
local slide = joint("CylindricalConstraint", Guide, Platform, V(0, 1, 0), Vector3.yAxis)
slide.LimitsEnabled = true
slide.LowerLimit = 0
slide.UpperLimit = 5
slide.Restitution = 0.3
PH.at(15, function() slide.ActuatorType = Enum.ActuatorType.Servo slide.TargetPosition = 8 slide.Speed = 4 slide.ServoMaxForce = 20000 end)
local Load1 = part("Load1", V(-1, 2.25, 1), V(2, 2, 2), false, Enum.PartType.Cylinder, true)
PH.trace(Load1)
local Load2 = part("Load2", V(-1, 4.25, 1), V(2, 2, 2), false, Enum.PartType.Ball, true)
PH.trace(Load2)
PH.run()
