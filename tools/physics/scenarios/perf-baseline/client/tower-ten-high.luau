-- physics: frames=320 context=client tags=perf,stack perf chaotic studio-version=0.747

local scene = Instance.new("Folder", workspace)
local material = PhysicalProperties.new(1, 0.5, 0, 1, 1)
PH.part({
	Anchored = true,
	Size = Vector3.new(130, 2, 130),
	Position = Vector3.new(0, -1, 0),
	CustomPhysicalProperties = material,
}, scene)

local levels = {}
for level = 1, 10 do
	levels[level] = PH.part({
		Size = Vector3.new(2, 2, 2),
		Position = Vector3.new(0, 2 * level - 1, 0),
		CustomPhysicalProperties = material,
	}, scene)
end
PH.trace(levels[1], "base")
PH.trace(levels[5], "middle")
PH.trace(levels[10], "top")
PH.at(316, function()
	local top = levels[10].Position
	PH.note("top-drift", Vector2.new(top.X, top.Z).Magnitude)
	PH.note("top-height", top.Y)
	PH.note("base-height", levels[1].Position.Y)
end)
PH.run(320)
