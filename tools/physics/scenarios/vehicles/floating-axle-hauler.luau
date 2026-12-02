-- physics: frames=170 context=server tags=cylindrical,motor,cargo,course chaotic studio-version=0.747
-- Four motorized cylindrical axles allow slight lateral wheel travel as a hauler carries a parcel through a gate.

game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new
local CF = CFrame.new

local function block(name, size, cf, anchored)
	return PH.part({ Name = name, Size = size, CFrame = cf, Anchored = anchored or false })
end

local function attachment(part, worldFrame)
	local a = Instance.new("Attachment")
	a.CFrame = part.CFrame:ToObjectSpace(worldFrame)
	a.Parent = part
	return a
end

local function joint(kind, first, second, firstFrame, secondFrame)
	local constraint = Instance.new(kind)
	constraint.Attachment0 = attachment(first, firstFrame)
	constraint.Attachment1 = attachment(second, secondFrame or firstFrame)
	constraint.Parent = first
	return constraint
end

local function wheel(name, radius, width, x, y, z)
	return PH.part({
		Name = name, Shape = Enum.PartType.Cylinder, Size = V(width, 2 * radius, 2 * radius),
		CFrame = CF(x, y, z) * CFrame.Angles(0, math.pi / 2, 0),
	})
end

local function weld(first, second)
	local link = Instance.new("WeldConstraint")
	link.Part0 = first
	link.Part1 = second
	link.Parent = first
end

local function sensor(name, size, cf)
	local zone = block(name, size, cf, true)
	zone.CanCollide = false
	return zone
end

block("Floor", V(120, 1, 80), CF(0, -0.5, 0), true)

local bed = block("Bed", V(7, 0.7, 3), CF(-16, 1.9, 0))
for _, x in { -2.5, 2.5 } do
	for _, z in { -2.15, 2.15 } do
		local tire = wheel("Wheel", 1.45, 0.7, -16 + x, 1.47, z)
		local axle = joint("CylindricalConstraint", bed, tire, tire.CFrame)
		axle.InclinationAngle = 0
		axle.LimitsEnabled, axle.LowerLimit, axle.UpperLimit = true, -0.2, 0.2
		axle.AngularActuatorType, axle.AngularVelocity, axle.MotorMaxTorque = Enum.ActuatorType.Motor, 13, 45000
	end
end
for _, x in { -2.9, 2.9 } do weld(bed, block("Pocket", V(0.3, 1.6, 3), CF(-16 + x, 2.85, 0))) end
local cargo = block("Parcel", V(1.5, 1.5, 1.5), CF(-16, 3.02, 0))
local zone = sensor("Gate", V(0.3, 7, 13), CF(3, 3, 0))
local passed = false
PH.watch(zone.Touched, "gate", function(p) if p == cargo then passed = true end return p.Name end)
PH.trace(bed, "bed")
PH.trace(cargo, "parcel")

PH.at(170, function()
	PH.note("parcel-crossed", if passed then 1 else 0)
	PH.note("cargo-offset", (cargo.Position - bed.Position).Magnitude)
end)
PH.run(170)
