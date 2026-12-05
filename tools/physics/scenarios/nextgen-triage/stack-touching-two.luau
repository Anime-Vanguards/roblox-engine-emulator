-- physics: frames=3 context=server tags=contact,stack
-- Studio: the bottom cube sinks 0.0035 into the floor at f1; at birth residues 0 and 1 the top cube stays on it, at residues 2 and 3 the zero-gap contact gives no support on its first tick and the top cube drops up to 0.07 into the bottom one.
game:GetService("Players").CharacterAutoLoads = false
local V = Vector3.new
PH.part({ Name = "Floor", Position = V(0, -0.5, 0), Size = V(20, 1, 20), Anchored = true })
for level = 1, 2 do
	PH.trace(PH.part({ Name = "L" .. level, Position = V(0, level - 0.5, 0), Size = V(1, 1, 1) }))
end
PH.run()
