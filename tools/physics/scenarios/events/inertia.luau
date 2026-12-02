-- physics: frames=2 context=server tags=assembly,inertia studio-version=0.747
workspace.Gravity = 0
local cases = {
	{ "Unit", Vector3.one, 1 },
	{ "Cube", Vector3.one * 2, 1 },
	{ "Brick", Vector3.new(2, 4, 6), 1 },
	{ "Plastic", Vector3.new(2, 4, 6), 0.7 },
	{ "Light", Vector3.new(2, 4, 6), 0.5 },
	{ "Long", Vector3.new(1, 3, 5), 1 },
	{ "Large", Vector3.new(4, 8, 12), 1 },
	{ "Sphere", Vector3.one * 3, 1, Enum.PartType.Ball },
	{ "Cylinder", Vector3.new(3, 2, 2), 1, Enum.PartType.Cylinder },
}
local axes = { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis }
local function number(v) return string.format("%.10g", v) end
for i, case in cases do
	local name, size, density, shape = table.unpack(case)
	local p = PH.part({ Name = name, Size = size, Shape = shape or Enum.PartType.Block, Position = Vector3.new(i * 35, 90, 0), CanCollide = false,
		CustomPhysicalProperties = PhysicalProperties.new(density, 0, 0) })
	p:SetNetworkOwner(nil)
	PH.note(name .. "-mass", number(p.Mass))
	local inertia, inverse = {}, {}
	for _, axis in axes do
		table.insert(inertia, number(p:AngularAccelerationToTorque(axis):Dot(axis)))
		table.insert(inverse, number(p:TorqueToAngularAcceleration(axis):Dot(axis)))
	end
	PH.note(name .. "-inertia", table.concat(inertia, " "))
	PH.note(name .. "-inverse", table.concat(inverse, " "))
	if i == 1 then PH.trace(p) end
end
PH.run()
