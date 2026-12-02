-- physics: frames=220 context=server tags=vehicle,vector-force,rolling chaotic studio-version=0.747
-- A steady game force on a mast moves an unpowered four-wheel cart through a checkpoint.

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

local bed = block("Bed", V(6.5, 0.7, 3), CF(-14, 1.75, 0))
local mast = block("Mast", V(0.4, 5, 0.4), CF(-14, 4.25, 0))
weld(bed, mast)
for _, dx in { -2.2, 2.2 } do
	for _, z in { -2, 2 } do
		local tire = wheel("Wheel", 1.25, 0.6, -14 + dx, 1.27, z)
		joint("HingeConstraint", bed, tire, tire.CFrame)
	end
end
local sail = Instance.new("Attachment", mast)
local wind = Instance.new("VectorForce")
wind.Attachment0 = sail
wind.ApplyAtCenterOfMass = true
wind.RelativeTo = Enum.ActuatorRelativeTo.World
wind.Force = V(300, 0, 0)
wind.Parent = mast
local line = sensor("Checkpoint", V(0.4, 9, 11), CF(8, 4, 0))
local crossed = false
PH.watch(line.Touched, "checkpoint", function(p) if p == bed then crossed = true end return p.Name end)
PH.at(60, function() wind.Enabled = false end)
PH.trace(bed, "cart")

PH.at(220, function()
	PH.note("crossed", if crossed then 1 else 0)
	PH.note("remained-upright", if bed.CFrame.UpVector.Y > 0.7 then 1 else 0)
end)
PH.run(220)
