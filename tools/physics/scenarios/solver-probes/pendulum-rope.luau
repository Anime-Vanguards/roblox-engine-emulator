-- physics: frames=90 context=server tags=constraints,hinge,rope,solver-probe studio-version=0.747
-- A 4-stud plank on a hinge released horizontal (implicit Euler damping, joint drift), a ball on a taut horizontal
-- rope released (rope stretch), and a ball falling 5 studs until its rope catches (rests 0.05 past the rope length).
workspace.Gravity = 196.2
local base = PH.part({ Anchored = true, CanCollide = false, Size = Vector3.one, Position = Vector3.new(-20, 50, 0) })
local plank = PH.part({ CanCollide = false, Size = Vector3.new(4, 1, 1), Position = Vector3.new(-17.5, 50, 0) })
local h0 = Instance.new("Attachment")
h0.Position, h0.Axis, h0.SecondaryAxis = Vector3.new(0.5, 0, 0), Vector3.new(0, 0, 1), Vector3.new(1, 0, 0)
h0.Parent = base
local h1 = Instance.new("Attachment")
h1.Position, h1.Axis, h1.SecondaryAxis = Vector3.new(-2, 0, 0), Vector3.new(0, 0, 1), Vector3.new(1, 0, 0)
h1.Parent = plank
local hinge = Instance.new("HingeConstraint")
hinge.Attachment0, hinge.Attachment1 = h0, h1
hinge.Parent = plank
PH.trace(plank, "hinge-plank")
local function rope(x, offset, label)
	local top = PH.part({ Anchored = true, CanCollide = false, Size = Vector3.one, Position = Vector3.new(x, 100, 0) })
	local ball = PH.part({ Shape = Enum.PartType.Ball, CanCollide = false, Size = Vector3.one, Position = Vector3.new(x, 100, 0) + offset, CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1) })
	local a0 = Instance.new("Attachment")
	a0.Parent = top
	local a1 = Instance.new("Attachment")
	a1.Parent = ball
	local r = Instance.new("RopeConstraint")
	r.Attachment0, r.Attachment1, r.Length = a0, a1, 5
	r.Parent = ball
	PH.trace(ball, label)
end
rope(0, Vector3.new(5, 0, 0), "rope-swing")
rope(20, Vector3.new(0, -0.01, 0), "rope-catch")
PH.run(90)
