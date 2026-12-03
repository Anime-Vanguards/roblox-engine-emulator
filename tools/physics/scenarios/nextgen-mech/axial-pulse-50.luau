-- physics: frames=36 context=server tags=island,rod
-- An axial impulse enters a free 50-body rod train in zero gravity.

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
for i = 1, 50 do
	local cart = block("Cart" .. i, 2 * i, 12, 0, Vector3.one)
	carts[i] = cart
	if i > 1 then
		local rod = joint("RodConstraint", carts[i - 1], cart, Vector3.zero, Vector3.zero)
		rod.Length = 2
	end
end
PH.trace(carts[1])
PH.trace(carts[25])
PH.trace(carts[50])
PH.at(8, function() carts[1]:ApplyImpulse(V(18, 0, 0) * carts[1].AssemblyMass) end)
PH.run()
