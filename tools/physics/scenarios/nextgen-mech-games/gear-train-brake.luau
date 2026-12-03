-- physics: frames=95 context=server tags=gear,hinge,contact,chaotic
-- A brake on the third gear loads a moving train through the idler teeth.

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

local function weld(first, second)
	local link = Instance.new("WeldConstraint")
	link.Part0 = first
	link.Part1 = second
	link.Parent = first
	return link
end

local driver, lastBearing
for i = 1, 3 do
	local x = (i - 1) * 5
	local hub = block("Hub" .. i, x, 10, 0, V(2.5, 2.5, 1))
	local bearing = block("Bearing", x, 10, 0, Vector3.one * 0.3, true)
	bearing.CanCollide = false
	local pin = hinge(bearing, hub, Vector3.zero, Vector3.zero)
	for j = 0, 7 do
		local angle = (j + (if i % 2 == 0 then 0.5 else 0)) * math.pi / 4
		local tooth = block("Tooth", 0, 0, 0, V(1.7, 0.72, 1))
		tooth.CFrame = hub.CFrame * CFrame.Angles(0, 0, angle) * CFrame.new(2.1, 0, 0)
		weld(hub, tooth)
	end
	PH.trace(hub)
	if i == 1 then driver = pin end
	lastBearing = pin
end
driver.ActuatorType = Enum.ActuatorType.Motor
driver.MotorMaxTorque = 6000
driver.AngularVelocity = 3
PH.at(45, function()
	lastBearing.ActuatorType = Enum.ActuatorType.Motor
	lastBearing.AngularVelocity = 0
	lastBearing.MotorMaxTorque = 2000
end)
PH.run()
