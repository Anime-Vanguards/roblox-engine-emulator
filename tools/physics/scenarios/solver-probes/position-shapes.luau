-- physics: frames=20 context=server tags=contact,penetration,solver-probe studio-version=0.747
-- Shapes created 0.3 studs into a floor: cubes of side 1, 2 and 4, a 4x1x2 and a 1x4x2 slab, a lying cylinder, a wedge and
-- balls of diameter 1 and 4. Nextgen's position stage weighs each contact by mass^0.3 and an inertia scaled up 20 times.
workspace.Gravity = 196.2
PH.part({ Anchored = true, Size = Vector3.new(120, 2, 20), Position = Vector3.new(0, -1, 0) })
local cases = {
	{ "cube1", "Block", Vector3.new(1, 1, 1) }, { "cube2", "Block", Vector3.new(2, 2, 2) }, { "cube4", "Block", Vector3.new(4, 4, 4) },
	{ "slab4x1x2", "Block", Vector3.new(4, 1, 2) }, { "slab1x4x2", "Block", Vector3.new(1, 4, 2) },
	{ "cylinder", "Cylinder", Vector3.new(4, 2, 2) }, { "wedge", "Wedge", Vector3.new(2, 2, 2) },
	{ "ball1", "Ball", Vector3.new(1, 1, 1) }, { "ball4", "Ball", Vector3.new(4, 4, 4) },
}
for i, case in cases do
	local props = { Size = case[3], CustomPhysicalProperties = PhysicalProperties.new(1, 0.5, 0, 1, 1) }
	if case[2] == "Wedge" then props.ClassName = "WedgePart" elseif case[2] ~= "Block" then props.Shape = Enum.PartType[case[2]] end
	props.CFrame = CFrame.new(-54 + i * 11, case[3].Y / 2 - 0.3, 0)
	PH.trace(PH.part(props), case[1])
end
PH.run(20)
