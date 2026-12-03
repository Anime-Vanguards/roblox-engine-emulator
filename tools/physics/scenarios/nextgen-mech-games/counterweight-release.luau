-- physics: frames=80 context=server tags=lever,payload,contact
-- A toy counterweighted lever releases its attached game token during the swing.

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

local function weld(first, second)
	local link = Instance.new("WeldConstraint")
	link.Part0 = first
	link.Part1 = second
	link.Parent = first
	return link
end

floor()
local axle = block("Axle", 0, 9, 0, Vector3.one, true)
axle.CanCollide = false
local beam = block("Beam", 0, 9, 0, V(8, 0.5, 1))
local pivot = hinge(axle, beam, Vector3.zero, Vector3.zero)
pivot.LimitsEnabled = true
pivot.LowerAngle = -55
pivot.UpperAngle = 55
local weight = block("Weight", -3, 9, 0, Vector3.one * 2)
weld(beam, weight)
local token = ball("Token", 3.6, 9.9, 0, 1.2)
local latch = weld(beam, token)
PH.trace(beam)
PH.trace(token)
PH.at(20, function() latch:Destroy() end)
PH.run()
