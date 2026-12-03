-- physics: frames=48 context=server tags=rope,load
-- A lateral kick reaches the suspended end of a taut 64-segment cable with a 1000:1 end-to-link mass ratio.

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

local last = block("Anchor", 0, 76, 0, Vector3.one, true)
local tip
for i = 1, 64 do
	local link = block("Link" .. i, 0, 76 - i, 0, Vector3.one * 0.6)
	link.CanCollide = false
	link.CustomPhysicalProperties = PhysicalProperties.new(if i == 64 then 100 else 0.1, 0, 0)
	local rope = joint("RopeConstraint", last, link, Vector3.zero, Vector3.zero)
	rope.Length = 1
	if i == 1 or i == 32 or i == 64 then PH.trace(link) end
	last = link
end
tip = last
PH.at(6, function() tip:ApplyImpulse(V(14, 0, 0) * tip.AssemblyMass) end)
PH.run()
