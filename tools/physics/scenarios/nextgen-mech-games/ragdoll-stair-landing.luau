-- physics: frames=120 context=server tags=ragdoll,stairs,joint,chaotic
-- An eight-part ragdoll takes a sideways push at the landing between perpendicular flights.

local V = Vector3.new

local function block(name, x, y, z, size, anchored)
	return PH.part({
		Name = name, Position = V(x, y, z), Size = size,
		Anchored = anchored or false,
	})
end

local function joint(kind, first, second, offset0, offset1)
	local a = Instance.new("Attachment", first)
	local b = Instance.new("Attachment", second)
	a.Position = offset0
	b.Position = offset1
	local constraint = Instance.new(kind)
	constraint.Attachment0 = a
	constraint.Attachment1 = b
	constraint.Parent = first
	return constraint
end

local function hinge(first, second, offset0, offset1)
	local pin = joint("HingeConstraint", first, second, offset0, offset1)
	pin.Attachment0.Orientation = V(0, 90, 0)
	pin.Attachment1.Orientation = V(0, 90, 0)
	return pin
end

local function ball(name, x, y, z, diameter)
	local p = block(name, x, y, z, Vector3.one * diameter)
	p.Shape = Enum.PartType.Ball
	return p
end

local function floor()
	return block("Floor", 0, -0.5, 0, V(140, 1, 100), true)
end

floor()
for i = 0, 7 do
	local height = 11 - i
	block("Step", i * 1.5, height / 2, 0, V(1.5, height, 5), true)
end
for i = 1, 4 do
	block("Return", 10.5, (4 - i / 2) / 2, -i * 1.6 - 1.8, V(5, 4 - i / 2, 1.6), true)
end
block("Rail", 12.5, 7, -3.5, V(0.5, 7, 12), true)
local torso = block("Torso", 0, 15, 0, V(1.2, 2, 1))
local head = ball("Head", 0, 16.65, 0, 1.3)
joint("BallSocketConstraint", torso, head, V(0, 1, 0), V(0, -0.65, 0))
for _, side in {-1, 1} do
	local arm = block("Arm", 0, 15, side * 0.9, V(0.7, 1.7, 0.7))
	joint("BallSocketConstraint", torso, arm, V(0, 0.75, side * 0.5), V(0, 0.75, -side * 0.4))
	local thigh = block("Thigh", 0, 13.4, side * 0.3, V(0.65, 1.2, 0.52))
	local shin = block("Shin", 0, 12.2, side * 0.3, V(0.6, 1.2, 0.5))
	joint("BallSocketConstraint", torso, thigh, V(0, -1, side * 0.3), V(0, 0.6, 0))
	local knee = hinge(thigh, shin, V(0, -0.6, 0), V(0, 0.6, 0))
	knee.LimitsEnabled = true
	knee.LowerAngle = -70
	knee.UpperAngle = 5
	shin.Name = if side < 0 then "LeftShin" else "RightShin"
	PH.trace(shin)
end
torso.AssemblyLinearVelocity = V(16, 0, 3)
PH.at(59, function()
	torso.AssemblyLinearVelocity = V(0, torso.AssemblyLinearVelocity.Y, -24)
end)
PH.trace(torso)
PH.trace(head)
PH.run()
