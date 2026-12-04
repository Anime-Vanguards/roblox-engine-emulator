-- physics: frames=180 context=server tags=vehicle-seat,hinge,motor,vehicle
-- An unoccupied car with a VehicleSeat and four motor hinges gets ThrottleFloat 1 and SteerFloat 0.5 written at PH30; the trace shows whether the seat drives the hinges.
local V = Vector3.new

local function attach(part, cf)
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = part
	return a
end

PH.part({ Name = "Ground", Size = V(200, 2, 200), Position = V(0, -1, 0), Anchored = true })
local chassis = PH.part({ Name = "Chassis", Size = V(6, 1, 4), Position = V(0, 2, 0) })
local seat = PH.part({ ClassName = "VehicleSeat", Name = "Seat", Size = V(2, 1, 2), Position = V(0, 3, 0) })
seat.MaxSpeed = 20
seat.Torque = 2000
seat.TurnSpeed = 1
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1 = chassis, seat
weld.Parent = seat
for _, corner in { V(2, 0, 2.5), V(-2, 0, 2.5), V(2, 0, -2.5), V(-2, 0, -2.5) } do
	local wheel = PH.part({ Name = "Wheel", Shape = Enum.PartType.Cylinder, Size = V(0.8, 2, 2), CFrame = CFrame.new(corner + V(0, 1, 0)) * CFrame.Angles(0, math.pi / 2, 0) })
	local hinge = Instance.new("HingeConstraint")
	hinge.Attachment0 = attach(chassis, CFrame.new(corner.X, -1, corner.Z) * CFrame.Angles(0, math.pi / 2, 0))
	hinge.Attachment1 = attach(wheel, CFrame.identity)
	hinge.ActuatorType = Enum.ActuatorType.Motor
	hinge.MotorMaxTorque = 2000
	hinge.Parent = chassis
end
PH.trace(chassis)
PH.at(30, function()
	seat.ThrottleFloat = 1
	seat.SteerFloat = 0.5
end)
PH.at(31, function() PH.note("hinges", seat.AreHingesDetected) end)

PH.run()
