-- physics: frames=90 context=client tags=quasi-games,client,spawn,velocity,bounce,small-parts,debris
-- Every 8 frames from PH5 to PH53, a 0.125x0.5x0.125 metal cylinder is spawned beside a firing point 3 studs up and thrown backward (12-18 studs/s) and up (16-24 studs/s); it bounces on the floor and is removed 21 frames (0.35 s) after it spawned. Seven casings.
local V = Vector3.new
local seed = 777
local function r(a, b)
	seed = seed * 16807 % 2147483647
	return a + (b - a) * seed / 2147483647
end
PH.part({ Name = "Floor", Size = V(120, 1, 120), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
local n = 0
for f = 5, 53, 8 do
	n += 1
	local name = "Casing" .. n
	local back, up = r(12, 18), r(16, 24)
	PH.at(f, function()
		local c = PH.part({ Name = name, Shape = Enum.PartType.Cylinder, Size = V(0.5, 0.125, 0.125), Material = Enum.Material.Metal, CFrame = CFrame.new(0.5, 3, 0) * CFrame.Angles(0, 0, math.rad(90)) })
		c.AssemblyLinearVelocity = V(-back, up, 0)
		PH.trace(c, name)
		PH.at(f + 21, function() c:Destroy() end)
	end)
end
PH.run()
