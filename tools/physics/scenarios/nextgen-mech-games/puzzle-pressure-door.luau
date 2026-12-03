-- physics: frames=150 context=server tags=puzzle,gate,prismatic,chaotic
-- A rolling key presses a plate that opens a sliding door for a waiting block.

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

local function ball(name, x, y, z, diameter)
	local p = block(name, x, y, z, Vector3.one * diameter)
	p.Shape = Enum.PartType.Ball
	return p
end

local function floor()
	return block("Floor", 0, -0.5, 0, V(140, 1, 100), true)
end

floor()
local key = ball("Key", -8, 1, 0, 2)
key.AssemblyLinearVelocity = V(16, 0, 0)
local plate = block("Plate", 1.8, 0.1, 0, V(3, 0.2, 3), true)
local frame = block("Track", 5, 2, 5, Vector3.one, true)
frame.CanCollide = false
local door = block("Door", 5, 2, 5, V(0.6, 4, 4))
local slide = joint("PrismaticConstraint", frame, door, Vector3.zero, Vector3.zero)
slide.Attachment0.Orientation = V(0, 0, 90)
slide.Attachment1.Orientation = V(0, 0, 90)
slide.ActuatorType = Enum.ActuatorType.Servo
slide.Speed = 12
slide.ServoMaxForce = 100000
local belt = block("Lane", 0, 0.2, 5, V(25, 0.4, 4), true)
belt.AssemblyLinearVelocity = V(8, 0, 0)
local crate = block("Crate", 0, 1.4, 5, V(1.8, 1.8, 1.8))
local opened = false
for frameIndex = 1, 95 do
	PH.at(frameIndex, function()
		if not opened and math.abs(key.Position.X - plate.Position.X) < 1.5 then
			slide.TargetPosition = 5
			opened = true
			PH.note("plate", 1)
		end
	end)
end
PH.trace(key)
PH.trace(crate)
PH.trace(door)
PH.run()
