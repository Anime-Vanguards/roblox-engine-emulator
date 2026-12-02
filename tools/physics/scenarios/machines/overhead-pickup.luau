-- physics: frames=165 context=server tags=prismatic,weld,contact chaotic studio-version=0.747
-- A passing carriage couples to a crate on contact, carries it over a gap and releases it onto the receiving platform.

game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new
local function part(name, size, position, anchored)
	return PH.part({ Name = name, Size = size, Position = position, Anchored = anchored })
end

local function bearing(body)
	local a = Instance.new("Attachment")
	a.Parent = body
	return a
end

local function weld(first, second)
	local link = Instance.new("WeldConstraint")
	link.Part0, link.Part1 = first, second
	link.Parent = first
	return link
end

part("Shelf", V(8, 1, 5), V(-1, -0.5, 0), true)
local receiver = part("Receiver", V(17, 1, 7), V(11, -4.5, 0), true)
local cargo = part("Cargo", V(1.5, 1.5, 1.5), V(0, 0.77, 0), false)
local pin = part("Rail", V(0.3, 0.3, 0.3), V(-8, 4, 0), true)
local carriage = part("Carriage", V(2, 1, 2), pin.Position, false)
pin.CanCollide, carriage.CanCollide = false, false
local sensor = part("Pickup", V(1.1, 1.1, 1.1), V(-8, 0.95, 0), false)
sensor.CanCollide, sensor.Massless = false, true
weld(carriage, sensor)

local slide = Instance.new("PrismaticConstraint")
slide.Attachment0 = bearing(pin)
slide.Attachment1 = bearing(carriage)
slide.ActuatorType = Enum.ActuatorType.Servo
slide.Speed, slide.ServoMaxForce = 12, 100000
slide.Parent = pin

local parcelLink = nil
local coupled, released, received = false, false, false
PH.watch(sensor.Touched, "pickup", function(other)
	if other == cargo and not coupled then
		coupled = true
		parcelLink = weld(carriage, cargo)
	end
	return other.Name
end)
PH.watch(receiver.Touched, "receiver", function(other)
	if other == cargo and released then received = true end
	return other.Name
end)
PH.at(8, function() slide.TargetPosition = 19 end)
for frame = 9, 165 do
	PH.at(frame, function()
		if parcelLink and carriage.Position.X >= 7 then
			parcelLink:Destroy()
			parcelLink = nil
			released = true
		end
	end)
end
PH.trace(carriage, "carriage")
PH.trace(cargo, "cargo")
PH.at(165, function()
	PH.note("coupled", if coupled then 1 else 0)
	PH.note("released", if released then 1 else 0)
	PH.note("received", if received then 1 else 0)
end)
PH.run(165)
