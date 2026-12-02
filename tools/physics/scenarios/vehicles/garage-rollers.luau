-- physics: frames=146 context=client tags=drive,hinge,prismatic,friction studio-version=0.747
-- A local garage test lowers a driven tire onto two free rollers. Traction spins both rollers on their bearings.

local V = Vector3.new
local function pin(name, point, anchored)
	return PH.part({ Name = name, Position = point, Size = V(0.35, 0.35, 0.35), Anchored = anchored, CanCollide = false })
end
local function axle(body, vertical)
	local a = Instance.new("Attachment")
	if vertical then a.Axis, a.SecondaryAxis = Vector3.yAxis, Vector3.zAxis end
	a.Parent = body
	return a
end
local function wheel(name, radius, point)
	return PH.part({
		Name = name, Shape = Enum.PartType.Cylinder, Size = V(1.9, 2 * radius, 2 * radius), Position = point,
		CustomPhysicalProperties = PhysicalProperties.new(1, 1, 0, 100, 1),
	})
end
local function bearing(support, rotating)
	local h = Instance.new("HingeConstraint")
	h.Attachment0, h.Attachment1 = axle(support), axle(rotating)
	h.Parent = support
	return h
end

local top = V(0, 3.2, 0)
local rail, carriage = pin("Rail", top, true), pin("Carriage", top, false)
local slide = Instance.new("PrismaticConstraint")
slide.Attachment0, slide.Attachment1 = axle(rail, true), axle(carriage, true)
slide.LimitsEnabled, slide.LowerLimit, slide.UpperLimit = true, -1.5, 0.2
slide.Parent = rail
local tire = wheel("Tire", 1.2, top)
local motor = bearing(carriage, tire)
motor.ActuatorType = Enum.ActuatorType.Motor
motor.MotorMaxTorque = 6000

local rollers, contacts = {}, {}
for index, z in { -1.1, 1.1 } do
	local point = V(0, 0.8, z)
	local roller = wheel("Roller" .. index, 0.8, point)
	bearing(pin("RollerPin" .. index, point, true), roller)
	rollers[index] = roller
	PH.watch(roller.Touched, roller.Name, function(other)
		if other == tire then contacts[index] = true end
		return other.Name
	end)
	PH.trace(roller, roller.Name)
end
PH.trace(carriage, "carriage")
PH.trace(tire, "tire")
PH.at(26, function() motor.AngularVelocity = 12 end)
PH.at(146, function()
	local touching, driven = 0, 0
	for index, roller in rollers do
		if contacts[index] then touching += 1 end
		local speed = roller.AssemblyAngularVelocity.X
		if speed * tire.AssemblyAngularVelocity.X < 0 and math.abs(speed) > 2 then driven += 1 end
	end
	PH.note("roller-contacts", touching)
	PH.note("driven-rollers", driven)
	PH.note("carriage-drop", top.Y - carriage.Position.Y)
end)
PH.run(146)
