-- physics: frames=900 context=server tags=perf,domino,chain perf chaotic studio-version=0.747
-- Tip the first of 500 dominoes and measure how far the falling front travels in 15 seconds.
game:GetService("Players").CharacterAutoLoads = false

PH.part({
	Name = "Floor",
	Size = Vector3.new(360, 2, 18),
	CFrame = CFrame.new(140, -1, 0),
	Anchored = true,
	CustomPhysicalProperties = PhysicalProperties.new(1, 0.75, 0, 1, 1),
})

local tiles = table.create(500)
for i = 1, 500 do
	tiles[i] = PH.part({
		Name = "Tile" .. i, Size = Vector3.new(0.3, 3, 1.2),
		Position = Vector3.new((i - 1) * 0.55, 1.5, 0),
		CustomPhysicalProperties = PhysicalProperties.new(1, 0.75, 0, 1, 1),
	})
end
for _, i in { 1, 25, 100, 250, 500 } do PH.trace(tiles[i]) end
PH.at(15, function()
	tiles[1]:ApplyImpulseAtPosition(tiles[1].AssemblyMass * Vector3.new(5, 0, 0), tiles[1].Position + Vector3.yAxis)
end)
local function summarize()
	local tilted, front = 0, 0
	for i, tile in tiles do
		if tile.CFrame.UpVector.Y < 0.9 then
			tilted += 1
			front = i
		end
	end
	PH.note("tilted", tilted)
	PH.note("front", front)
	PH.note("awake", workspace:GetNumAwakeParts())
end
for _, frame in { 10, 120, 300, 600, 899 } do PH.at(frame, summarize) end

PH.run(900)
