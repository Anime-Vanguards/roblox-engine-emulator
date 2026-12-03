-- physics: frames=120 context=server tags=belt,pulley,hinge,chaotic
-- A closed hinged belt around powered and passive rollers carries a loose parcel.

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
local cy = 6
local chassis = block("Chassis", 0, cy, 0, V(8, 1, 1), true)
chassis.CanCollide = false
for _, x in {-4, 4} do
	local wheel = ball("Roller", x, cy, 0, 3.8)
	wheel.CustomPhysicalProperties = PhysicalProperties.new(1, 1.5, 0)
	local axle = hinge(chassis, wheel, V(x, 0, 0), Vector3.zero)
	if x < 0 then
		axle.ActuatorType = Enum.ActuatorType.Motor
		axle.MotorMaxTorque = 12000
		axle.AngularVelocity = 5
	end
	PH.trace(wheel, if x < 0 then "Driver" else "Idler")
end
local points = {}
for i = 0, 7 do table.insert(points, V(-4 + i, cy + 2.15, 0)) end
for i = 0, 7 do
	local angle = math.pi / 2 - i * math.pi / 8
	table.insert(points, V(4 + 2.15 * math.cos(angle), cy + 2.15 * math.sin(angle), 0))
end
for i = 0, 7 do table.insert(points, V(4 - i, cy - 2.15, 0)) end
for i = 0, 7 do
	local angle = -math.pi / 2 - i * math.pi / 8
	table.insert(points, V(-4 + 2.15 * math.cos(angle), cy + 2.15 * math.sin(angle), 0))
end
local links = {}
for i, a in points do
	local b = points[i % #points + 1]
	local d = b - a
	local p = block("Link", 0, 0, 0, V(d.Magnitude * 0.96, 0.36, 2.2))
	p.CFrame = CFrame.new((a + b) / 2) * CFrame.Angles(0, 0, math.atan2(d.Y, d.X))
	p.CustomPhysicalProperties = PhysicalProperties.new(0.7, 1.5, 0)
	table.insert(links, p)
end
for i, p in links do
	local n = i % #links + 1
	local q = links[n]
	hinge(p, q, p.CFrame:PointToObjectSpace(points[n]), q.CFrame:PointToObjectSpace(points[n]))
end
PH.trace(links[1], "Marker")
PH.trace(chassis)
local parcel = block("Parcel", 0, cy + 2.87, 0, V(1, 1, 1))
PH.trace(parcel)
PH.run()
