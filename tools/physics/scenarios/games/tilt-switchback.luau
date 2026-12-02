-- physics: frames=250 context=client tags=servo,rolling,contact,feedback studio-version=0.747
-- A local tilt puzzle reverses its board when the marble touches an end. The marble rolls back and touches the opposite end.

local V = Vector3.new
local function part(name, size, pos, anchored)
	return PH.part({ Name = name, Size = size, Position = pos, Anchored = anchored })
end

local deck = part("Deck", V(18, 0.6, 3.2), V(0, 5, 0), false)
local axle = part("Axle", V(0.3, 0.3, 0.3), deck.Position, true)
axle.CanCollide = false
local function bearing(body)
	local a = Instance.new("Attachment")
	a.Axis, a.SecondaryAxis = Vector3.zAxis, Vector3.yAxis
	a.Parent = body
	return a
end
local hinge = Instance.new("HingeConstraint")
hinge.Attachment0, hinge.Attachment1 = bearing(axle), bearing(deck)
hinge.ActuatorType = Enum.ActuatorType.Servo
hinge.ServoMaxTorque, hinge.AngularSpeed = 200000, 3
hinge.Parent = axle

local function rim(name, size, offset)
	local piece = part(name, size, deck.Position + offset, false)
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1, weld.Parent = deck, piece, piece
	return piece
end
local ends = {
	rim("Left", V(0.45, 2.3, 3.2), V(-8.75, 1, 0)),
	rim("Right", V(0.45, 2.3, 3.2), V(8.75, 1, 0)),
}
rim("Front", V(17, 1.5, 0.3), V(0, 0.7, -1.65))
rim("Back", V(17, 1.5, 0.3), V(0, 0.7, 1.65))
local ball = PH.part({ Name = "Marble", Shape = Enum.PartType.Ball, Size = V(1, 1, 1), Position = V(0, 5.84, 0) })

local reached, count, firstAngle = {}, 0, 0
for _, stop in ends do
	PH.watch(stop.Touched, stop.Name, function(other)
		if other == ball and not reached[stop] then
			reached[stop] = true
			count += 1
			if count == 1 then
				firstAngle = math.abs(hinge.CurrentAngle)
				hinge.TargetAngle = -hinge.TargetAngle
			else
				hinge.TargetAngle = 0
			end
		end
		return other.Name
	end)
end
PH.trace(deck, "deck")
PH.trace(ball, "marble")
PH.at(10, function() hinge.TargetAngle = 12 end)
PH.at(250, function()
	PH.note("ends-reached", count)
	PH.note("contact-reversal", if count > 0 then 1 else 0)
	PH.note("angle-at-contact", firstAngle)
end)
PH.run(250)
