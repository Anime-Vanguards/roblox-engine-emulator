-- physics: frames=50 context=server tags=island,coupler
-- Releasing the middle rod separates the front carts from a second impulse.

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

workspace.Gravity = 0
local carts = {}
local coupler
for i = 1, 6 do
	local cart = block("Cart" .. i, 2 * i, 16, 0, Vector3.one)
	carts[i] = cart
	if i > 1 then
		local rod = joint("RodConstraint", carts[i - 1], cart, Vector3.zero, Vector3.zero)
		rod.Length = 2
		if i == 4 then coupler = rod end
	end
end
PH.trace(carts[1])
PH.trace(carts[3])
PH.trace(carts[4])
PH.trace(carts[6])
PH.at(4, function() carts[1]:ApplyImpulse(V(-16, 0, 0) * carts[1].AssemblyMass) end)
PH.at(12, function() coupler.Enabled = false end)
PH.at(16, function() carts[6]:ApplyImpulse(V(24, 0, 0) * carts[6].AssemblyMass) end)
PH.run()
