-- physics: frames=40 context=server tags=contact,overlap,penetration,spawn,shapes
-- Where Studio stops making contact for a part spawned into the floor (TRIAGE-O, after FUZZ round 008 seeds 1711, 1801, 1805, 1737 and 1773): at PH5, sixteen free 4-stud parts are created, each alone in its lane, with their bottom (bounding box) 0.1, 0.5, 1 or 2 studs (centre on the surface) below the top of an anchored floor. Shapes: Wedge, Block, Ball, Cylinder (axis along X). Lanes are named shape and depth in tenths: Wedge01, Wedge05, Wedge10, Wedge20, Block01, ... Cylinder20.
local V = Vector3.new
PH.part({ Name = "Floor", Size = V(160, 2, 20), CFrame = CFrame.new(0, -1, 0), Anchored = true })
local shapes = { "Wedge", "Block", "Ball", "Cylinder" }
local depths = { 0.1, 0.5, 1, 2 }
local x = -75
for _, shape in shapes do
	for _, depth in depths do
		local name = string.format("%s%02d", shape, math.round(depth * 10))
		local at = x
		PH.at(5, function()
			local p = shape == "Wedge" and PH.part({ Name = name, ClassName = "WedgePart" })
				or PH.part({ Name = name, Shape = Enum.PartType[shape] })
			p.Size = V(4, 4, 4)
			p.CFrame = CFrame.new(at, 2 - depth, 0)
			p:SetNetworkOwner(nil)
			PH.trace(p, name)
		end)
		x += 10
	end
end
PH.run()
