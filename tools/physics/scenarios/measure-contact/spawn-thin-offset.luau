-- physics: frames=40 context=server tags=contact,overlap,penetration,spawn,shapes,thin-part
-- Follow-up to spawn-depth-deep's thin-floor lanes, whose centres sit exactly at the 2-stud floor's vertical centre, a float tie: at PH5 the same eight 4-stud parts (wedge, block, ball, cylinder; at rest and thrown at 60 studs/s) are created 0.01 stud above the centre and again 0.01 stud below it, each in its own column. If every shape leaves on the side of its offset, the exact-centre lanes are ties rather than a shape rule.
local V = Vector3.new
PH.part({ Name = "ThinFloor", Size = V(170, 2, 120), CFrame = CFrame.new(0, -1, 40), Anchored = true })
local x = -75
for _, offset in { 0.01, -0.01 } do
	for _, shape in { "Wedge", "Block", "Ball", "Cylinder" } do
		for _, speed in { 0, 60 } do
			local name = string.format("%sThin%s%s", shape, speed > 0 and "Throw" or "Rest", offset > 0 and "Up" or "Down")
			local at = x
			PH.at(5, function()
				local p = shape == "Wedge" and PH.part({ Name = name, ClassName = "WedgePart" })
					or PH.part({ Name = name, Shape = Enum.PartType[shape] })
				p.Size = V(4, 4, 4)
				p.CFrame = CFrame.new(at, -1 + offset, 0)
				p:SetNetworkOwner(nil)
				if speed > 0 then p.AssemblyLinearVelocity = V(0, 0, speed) end
				PH.trace(p, name)
			end)
			x += 10
		end
	end
end
PH.run()
