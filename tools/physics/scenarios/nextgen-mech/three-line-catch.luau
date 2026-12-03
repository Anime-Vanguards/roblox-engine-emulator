-- physics: frames=84 context=server tags=rope,load
-- A falling payload exhausts three unequal tethers in sequence. The shortest tether releases after the catch.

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

local crate = block("Payload", 0, 26, 0, V(4, 2, 4))
PH.trace(crate)
for i = 1, 3 do
	local angle = i * 2 * math.pi / 3
	local x, z = math.cos(angle), math.sin(angle)
	local pin = block("Pin" .. i, 6 * x, 30, 6 * z, Vector3.one, true)
	local tether = joint("RopeConstraint", pin, crate, Vector3.zero, V(1.7 * x, 1, 1.7 * z))
	tether.Length = 7 + i
	if i == 1 then PH.at(40, function() tether.Enabled = false end) end
end
PH.run()
