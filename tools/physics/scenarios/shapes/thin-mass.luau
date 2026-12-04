-- physics: frames=2 context=server tags=assembly,inertia,mass,shapes
-- Mass, assembly mass, centre of mass and inertia of thin parts (CONTACT-O, after nextgen-edge2/shape-tiny-cylinder-axis:
-- Studio's solver trace gives the 0.001 x 1 x 1 cylinder mass 0.02749, as if its axis were 0.05). Six shapes (Block, Ball,
-- Cylinder, WedgePart, CornerWedgePart and a MeshPart without a mesh), each with 0.001, 0.005, 0.01, 0.02, 0.05 or 0.1
-- studs on X, Y or Z alone (the other axes 1) or on all three. Plastic, zero gravity, no collision. The notes carry the
-- size read back, Mass, GetMass(), AssemblyMass, the centre of mass in the part's frame and the inertia columns
-- (AngularAccelerationToTorque of each axis).
workspace.Gravity = 0
local sizes = { 0.001, 0.005, 0.01, 0.02, 0.05, 0.1 }
local shapes = {
	{ "Block", "Part", Enum.PartType.Block },
	{ "Ball", "Part", Enum.PartType.Ball },
	{ "Cylinder", "Part", Enum.PartType.Cylinder },
	{ "Wedge", "WedgePart" },
	{ "Corner", "CornerWedgePart" },
	{ "Mesh", "MeshPart" },
}
local variants = { "X", "Y", "Z", "All" }
local axes = { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis }
local function number(v) return string.format("%.9g", v) end
local function vector(v) return number(v.X) .. " " .. number(v.Y) .. " " .. number(v.Z) end
local index = 0
for _, shape in shapes do
	for _, variant in variants do
		for _, s in sizes do
			local size = if variant == "All" then Vector3.one * s
				else Vector3.new(if variant == "X" then s else 1, if variant == "Y" then s else 1, if variant == "Z" then s else 1)
			local name = shape[1] .. variant .. s
			local p = PH.part({ Name = name, ClassName = shape[2], Shape = shape[3], Size = size, Material = Enum.Material.Plastic,
				Position = Vector3.new((index % 24) * 4, 50, math.floor(index / 24) * 4), CanCollide = false })
			p:SetNetworkOwner(nil)
			index += 1
			PH.note(name .. "-size", vector(p.Size))
			PH.note(name .. "-mass", number(p.Mass) .. " " .. number(p:GetMass()) .. " " .. number(p.AssemblyMass))
			PH.note(name .. "-com", vector(p.CFrame:PointToObjectSpace(p.AssemblyCenterOfMass)))
			local columns = {}
			for _, axis in axes do
				table.insert(columns, vector(p:AngularAccelerationToTorque(axis)))
			end
			PH.note(name .. "-inertia", table.concat(columns, " | "))
			if index == 1 then PH.trace(p) end
		end
	end
end
PH.run()
