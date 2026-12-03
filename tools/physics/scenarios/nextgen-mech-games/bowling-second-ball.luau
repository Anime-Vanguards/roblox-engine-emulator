-- physics: frames=104 context=server tags=bowling,contact,chaotic
-- A second ball enters a four-pin cluster before the first scatter has settled.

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
local formation = { V(2, 1.8, 0), V(4, 1.8, -1.15), V(4, 1.8, 1.15), V(6, 1.8, 0) }
for i, p in formation do
	local pin = block("Pin" .. i, p.X, p.Y, p.Z, V(0.9, 3.6, 0.9))
	PH.trace(pin)
end
local lead = ball("Ball", -8, 1.05, 0, 2)
lead.CustomPhysicalProperties = PhysicalProperties.new(4, 0.2, 0.05)
lead.AssemblyLinearVelocity = V(22, 0, 0)
PH.trace(lead)
local follow = ball("Follow", -8, 1.05, 0.9, 2)
follow.Anchored = true
PH.at(28, function()
	follow.Anchored = false
	follow.AssemblyLinearVelocity = V(21, 0, 0)
end)
PH.trace(follow)
PH.run()
