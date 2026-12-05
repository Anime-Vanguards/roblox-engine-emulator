-- physics: frames=40 context=server tags=triage,mechanisms,hinge,servo
-- Studio: a hinge Servo switched on at f5 with the arm at rest (gravity 0) turns it at w_z 5.0378 at once, and the arm centre follows the turn: f5 v (-0.5499, 13.0984).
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
workspace.Gravity = 0
local Base = part("Base", V(0, 5, 0), V(1, 1, 1), true, Enum.PartType.Block, false)
local Arm1 = part("Arm1", V(2.6, 5, 0), V(4, 0.8, 0.8), false, Enum.PartType.Block, true)
PH.trace(Arm1)
local drive = joint("HingeConstraint", Base, Arm1, V(0, 5, 0), Vector3.zAxis)
PH.at(5, function() drive.ActuatorType = Enum.ActuatorType.Servo drive.TargetAngle = 45 drive.AngularSpeed = 20 drive.ServoMaxTorque = 10000000 end)
PH.run()
