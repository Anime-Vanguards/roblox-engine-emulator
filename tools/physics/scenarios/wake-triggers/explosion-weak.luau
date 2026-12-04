-- physics: frames=130 context=server tags=sleep,wake,explosion,awake-count
-- Two sleeping boxes sit inside explosions at PH75: one with zero blast pressure, one with a pressure too weak to lift it far.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(80, 2, 20), Position = V(0, -1, 0), Anchored = true })
local zero = PH.part({ Name = "Zero", Size = V(2, 2, 2), Position = V(-15, 1, 0) })
local weak = PH.part({ Name = "Weak", Size = V(2, 2, 2), Position = V(15, 1, 0) })
PH.trace(zero)
PH.trace(weak)

PH.at(74, function() PH.note("awake-before", workspace:GetNumAwakeParts()) end)
PH.at(75, function()
	for _, spec in { { zero, 0 }, { weak, 2000 } } do
		local blast = Instance.new("Explosion")
		blast.Position = spec[1].Position + V(-3, -0.5, 0)
		blast.BlastRadius = 6
		blast.BlastPressure = spec[2]
		blast.DestroyJointRadiusPercent = 0
		PH.watch(blast.Hit, "hit-" .. spec[1].Name, function(part, distance) return part.Name .. " " .. string.format("%.4f", distance) end)
		blast.Parent = workspace
	end
end)
PH.at(77, function() PH.note("awake-after", workspace:GetNumAwakeParts()) end)

PH.run()
