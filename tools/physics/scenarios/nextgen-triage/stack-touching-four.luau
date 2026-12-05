-- physics: frames=3 context=server tags=contact,stack
-- Studio: the bottom cube sinks 0.0035 at f1; at residues 0 and 1 the stack holds (the top cube rises to 3.505 at r1 f1), at residues 2 and 3 the zero-gap contacts give no support on their first tick and the top cube drops up to 0.37 by f3.
game:GetService("Players").CharacterAutoLoads = false
local V = Vector3.new
PH.part({ Name = "Floor", Position = V(0, -0.5, 0), Size = V(20, 1, 20), Anchored = true })
for level = 1, 4 do
	PH.trace(PH.part({ Name = "L" .. level, Position = V(0, level - 0.5, 0), Size = V(1, 1, 1) }))
end
PH.run()
