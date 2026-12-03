-- physics: frames=100 context=server tags=cutscene,hinge,contact,chaotic
-- Two hinged shelves fold in sequence, dropping a set of loose tiles into a tray.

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

block("Tray", 16, 4, 0, V(64, 1, 16), true)
for i = 1, 2 do
	local x = if i == 1 then -2 else 1
	local y = 22 - 6 * (i - 1)
	local peg = block("Peg", x - 4, y, 0, Vector3.one, true)
	peg.CanCollide = false
	local shelf = block("Shelf" .. i, x, y, 0, V(8, 0.5, 5))
	local hinge = joint("HingeConstraint", peg, shelf, Vector3.zero, V(-4, 0, 0))
	hinge.Attachment0.Orientation = V(0, 90, 0)
	hinge.Attachment1.Orientation = V(0, 90, 0)
	hinge.ActuatorType = Enum.ActuatorType.Servo
	hinge.ServoMaxTorque = 1e6
	hinge.AngularSpeed = 8
	hinge.TargetAngle = 0
	PH.at(if i == 1 then 12 else 50, function() hinge.ActuatorType = Enum.ActuatorType.None end)
	PH.trace(shelf)
end
for i = 1, 4 do
	local tile = block("Tile" .. i, -3 + i, 22.7, 0, V(0.9, 0.6, 2))
	if i == 1 or i == 4 then PH.trace(tile) end
end
PH.run()
