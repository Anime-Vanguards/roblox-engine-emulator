-- physics: frames=180 context=server tags=hinge,rolling,gate,contact chaotic studio-version=0.747
-- A rolling ball pushes a hinged gate aside and crosses the finish behind it.

game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new
local CF = CFrame.new

local function block(name, size, cf, anchored)
	return PH.part({ Name = name, Size = size, CFrame = cf, Anchored = anchored or false })
end

local function ball(name, size, position, anchored)
	return PH.part({
		Name = name, Shape = Enum.PartType.Ball, Size = V(size, size, size),
		Position = position, Anchored = anchored or false,
	})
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

local function sensor(name, size, cf)
	local zone = block(name, size, cf, true)
	zone.CanCollide = false
	return zone
end

block("Floor", V(120, 1, 80), CF(0, -0.5, 0), true)

local pivot = block("Bearing", V(0.3, 0.3, 0.3), CF(0, 2.2, -2.5), true)
pivot.CanCollide = false
local gate = block("Gate", V(0.5, 3.8, 5), CF(0, 2.2, 0))
gate.CustomPhysicalProperties = PhysicalProperties.new(0.25, 0.3, 0.1)
local hinge = joint("HingeConstraint", pivot, gate, pivot.CFrame * CFrame.Angles(0, 0, math.pi / 2))
hinge.LimitsEnabled, hinge.LowerAngle, hinge.UpperAngle = true, -100, 100
local finish = sensor("Finish", V(0.4, 5, 14), CF(7, 2.5, 0))
local b = ball("Ball", 2.7, V(-11, 1.37, 0))
b.CustomPhysicalProperties = PhysicalProperties.new(3, 0.4, 0.2)
local opened, struck, finished = 0, false, false
PH.watch(gate.Touched, "gate", function(p) if p == b then struck = true end return p.Name end)
PH.watch(finish.Touched, "finish", function(p) if p == b then finished = true end return p.Name end)
PH.at(15, function()
	b.AssemblyLinearVelocity = V(27, 0, 0)
	b.AssemblyAngularVelocity = V(0, 0, -27 / 1.35)
end)
for f = 16, 180 do PH.at(f, function() opened = math.max(opened, math.abs(hinge.CurrentAngle)) end) end
PH.trace(b, "ball")
PH.trace(gate, "gate")

PH.at(180, function()
	PH.note("struck", if struck then 1 else 0)
	PH.note("opening", opened)
	PH.note("finished", if finished then 1 else 0)
end)
PH.run(180)
