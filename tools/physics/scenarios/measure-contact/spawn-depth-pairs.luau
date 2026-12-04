-- physics: frames=40 context=server tags=contact,overlap,penetration,spawn,shapes
-- Where Studio stops making contact between same-shape parts when one is spawned into another (TRIAGE-O, after FUZZ round 008): sixteen free 4-stud parts rest on an anchored floor from birth, each alone in its lane. At PH5 a second part of the same shape is created straight above each, its bottom (bounding box) 0.1, 0.5, 1 or 2 studs (centre on the lower part's top) below the lower part's top. Shapes: Wedge, Block, Ball, Cylinder (axis along X). Lower parts are named shape, depth in tenths and "Low" (Wedge01Low), spawned parts shape and depth (Wedge01).
local V = Vector3.new
PH.part({ Name = "Floor", Size = V(160, 2, 20), CFrame = CFrame.new(0, -1, 0), Anchored = true })
local shapes = { "Wedge", "Block", "Ball", "Cylinder" }
local depths = { 0.1, 0.5, 1, 2 }
local function make(shape, name)
	return shape == "Wedge" and PH.part({ Name = name, ClassName = "WedgePart" })
		or PH.part({ Name = name, Shape = Enum.PartType[shape] })
end
local x = -75
for _, shape in shapes do
	for _, depth in depths do
		local name = string.format("%s%02d", shape, math.round(depth * 10))
		local low = make(shape, name .. "Low")
		low.Size = V(4, 4, 4)
		low.CFrame = CFrame.new(x, 2, 0)
		low:SetNetworkOwner(nil)
		PH.trace(low)
		local at = x
		PH.at(5, function()
			local p = make(shape, name)
			p.Size = V(4, 4, 4)
			p.CFrame = CFrame.new(at, 6 - depth, 0)
			p:SetNetworkOwner(nil)
			PH.trace(p, name)
		end)
		x += 10
	end
end
PH.run()
