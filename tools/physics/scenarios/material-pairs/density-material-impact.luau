-- physics: frames=120 context=server tags=impact,material,density,mass-ratio
-- A Metal ball rolls into a resting Plastic ball of the same size, and in a second lane a Plastic ball rolls into a resting Metal ball.
local V = Vector3.new

for i, pair in { { Enum.Material.Metal, Enum.Material.Plastic }, { Enum.Material.Plastic, Enum.Material.Metal } } do
	local z = -6 + 12 * (i - 1)
	PH.part({ Name = "Lane" .. i, Size = V(80, 2, 6), Position = V(20, -1, z), Anchored = true })
	local striker = PH.part({ Name = "Striker" .. pair[1].Name, Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(0, 1, z), Material = pair[1] })
	local target = PH.part({ Name = "Target" .. pair[2].Name, Shape = Enum.PartType.Ball, Size = V(2, 2, 2), Position = V(10, 1, z), Material = pair[2] })
	PH.trace(striker)
	PH.trace(target)
	PH.at(10, function() striker.AssemblyLinearVelocity = V(12, 0, 0) end)
end

PH.run()
