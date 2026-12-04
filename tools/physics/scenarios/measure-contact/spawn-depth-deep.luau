-- physics: frames=40 context=server tags=contact,overlap,penetration,spawn,shapes
-- Deep spawns into a floor, at rest and thrown (TRIAGE-O, follow-up to spawn-depth-floor, after FUZZ round 008 seed 1801): at PH5, thirty-two free 4-stud parts are created, each in its own column, with their bottom (bounding box) 2.5, 3, 3.5 or 4 studs (top flush with the surface) below the top of an anchored 8-stud-thick floor. Each depth is spawned at rest and thrown at 60 studs/s along +Z. Shapes: Wedge, Block, Ball, Cylinder (axis along X). Lanes are named shape, depth in tenths and Rest or Throw: Wedge25Rest, Wedge25Throw, ... Cylinder40Throw. Eight more lanes (WedgeThinRest ... CylinderThinThrow) spawn each shape with its centre at the centre of a separate 2-stud-thick floor, so the part pokes out of both faces.
local V = Vector3.new
PH.part({ Name = "Floor", Size = V(340, 8, 120), CFrame = CFrame.new(0, -4, 40), Anchored = true })
local shapes = { "Wedge", "Block", "Ball", "Cylinder" }
local depths = { 2.5, 3, 3.5, 4 }
local x = -155
for _, shape in shapes do
	for _, depth in depths do
		for _, speed in { 0, 60 } do
			local name = string.format("%s%02d%s", shape, math.round(depth * 10), speed > 0 and "Throw" or "Rest")
			local at = x
			PH.at(5, function()
				local p = shape == "Wedge" and PH.part({ Name = name, ClassName = "WedgePart" })
					or PH.part({ Name = name, Shape = Enum.PartType[shape] })
				p.Size = V(4, 4, 4)
				p.CFrame = CFrame.new(at, 2 - depth, 0)
				p:SetNetworkOwner(nil)
				if speed > 0 then p.AssemblyLinearVelocity = V(0, 0, speed) end
				PH.trace(p, name)
			end)
			x += 10
		end
	end
end
-- Thin floor, as in seed 1801: 2 studs thick, each part spawned with its centre at the floor's centre (bottom 1 stud below the floor).
PH.part({ Name = "ThinFloor", Size = V(80, 2, 120), CFrame = CFrame.new(215, -1, 40), Anchored = true })
x = 180
for _, shape in shapes do
	for _, speed in { 0, 60 } do
		local name = string.format("%sThin%s", shape, speed > 0 and "Throw" or "Rest")
		local at = x
		PH.at(5, function()
			local p = shape == "Wedge" and PH.part({ Name = name, ClassName = "WedgePart" })
				or PH.part({ Name = name, Shape = Enum.PartType[shape] })
			p.Size = V(4, 4, 4)
			p.CFrame = CFrame.new(at, -1, 0)
			p:SetNetworkOwner(nil)
			if speed > 0 then p.AssemblyLinearVelocity = V(0, 0, speed) end
			PH.trace(p, name)
		end)
		x += 10
	end
end
PH.run()
