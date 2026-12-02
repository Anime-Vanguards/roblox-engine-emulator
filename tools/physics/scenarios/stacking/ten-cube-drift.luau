-- physics: frames=320 context=server tags=stacking,stack,rest,topple chaotic studio-version=0.747
-- Stack ten cubes face to face and compare the drift and loss of height at their bottom, middle and top.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(130, 2, 130),
	CFrame = CFrame.new(0, -1, 0),
	Anchored = true,
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.5, 0, 1, 1),
})

local cubes = {}
for i = 1, 10 do
	local body = PH.part({
		Name = "Cube" .. i, Size = Vector3.new(2, 2, 2),
		Position = Vector3.new(0, i * 2 - 1, 0),
		CustomPhysicalProperties = PhysicalProperties.new(1, 0.5, 0, 1, 1),
	})
	cubes[i] = body
	if i == 1 or i == 5 or i == 10 then PH.trace(body) end
end
PH.at(316, function()
	local top = cubes[10].Position
	PH.note("top-drift", Vector2.new(top.X, top.Z).Magnitude)
	PH.note("top-height", top.Y)
	PH.note("base-height", cubes[1].Position.Y)
end)

PH.run(320)
