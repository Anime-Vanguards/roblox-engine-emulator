-- physics: frames=12 context=server tags=contact,stack,float
-- FLOAT-O C7 probe: perf-baseline/tower-ten-high's tower with every level traced, for the first frames only.
-- Ten 2-stud boxes created exactly touching at y = 1, 3, ..., 19 on an anchored 130 x 2 x 130 floor; which level is
-- held in which frame tells the box-box admission rule apart from the 1-stud stack-touching scenes.
local scene = Instance.new("Folder", workspace)
local material = PhysicalProperties.new(1, 0.5, 0, 1, 1)
PH.part({
	Anchored = true,
	Size = Vector3.new(130, 2, 130),
	Position = Vector3.new(0, -1, 0),
	CustomPhysicalProperties = material,
}, scene)

for level = 1, 10 do
	PH.trace(PH.part({
		Name = "L" .. level,
		Size = Vector3.new(2, 2, 2),
		Position = Vector3.new(0, 2 * level - 1, 0),
		CustomPhysicalProperties = material,
	}, scene), "L" .. level)
end
PH.run(12)
