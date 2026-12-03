-- physics: frames=112 context=server tags=puzzle,hinge,contact
-- A rolling key loads one end of a pivoted beam. Crossing the tilt threshold releases a second ball.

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

block("Floor", 0, 4, 0, V(40, 0.6, 8), true)
local pin = block("Pin", 0, 9, 0, Vector3.one, true)
pin.CanCollide = false
local beam = block("Beam", 0, 9, 0, V(12, 0.5, 4))
local pivot = joint("HingeConstraint", pin, beam, Vector3.zero, Vector3.zero)
pivot.Attachment0.Orientation = V(0, 90, 0)
pivot.Attachment1.Orientation = V(0, 90, 0)
pivot.LimitsEnabled = true
pivot.LowerAngle = -25
pivot.UpperAngle = 25
local key = block("Key", 3, 11, 0, Vector3.one * 2)
key.Shape = Enum.PartType.Ball
key.AssemblyLinearVelocity = V(4, 0, 0)
local prize = block("Prize", 10, 15, 0, Vector3.one * 2, true)
prize.Shape = Enum.PartType.Ball
PH.trace(key)
PH.trace(beam)
PH.trace(prize)
for frame = 2, 90 do
	PH.at(frame, function()
		if prize.Anchored and beam.CFrame.RightVector.Y < -0.15 then
			prize.Anchored = false
			PH.note("unlocked", true)
		end
	end)
end
PH.run()
