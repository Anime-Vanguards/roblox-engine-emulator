-- physics: frames=104 context=server tags=bowling,contact,control
-- The bowling spare retains the near pin and the same angled ball with its far pin removed.

local V = Vector3.new

local function block(name, x, y, z, size, anchored)
	return PH.part({
		Name = name, Position = V(x, y, z), Size = size,
		Anchored = anchored or false,
	})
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
local pin = block("Pin1", 2, 1.8, -1.25, V(0.9, 3.6, 0.9))
local lead = ball("Ball", -8, 1.05, -2.1, 2)
lead.CustomPhysicalProperties = PhysicalProperties.new(4, 0.2, 0.05)
lead.AssemblyLinearVelocity = V(22, 0, 2)
PH.trace(pin)
PH.trace(lead)
PH.run()
