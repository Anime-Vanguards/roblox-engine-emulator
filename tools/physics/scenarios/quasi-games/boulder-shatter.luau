-- physics: frames=130 context=client tags=quasi-games,client,unanchor,velocity,pivot-offset,burst,debris
-- A boulder of twelve anchored 1.5-stud blocks around an anchored core ball sits on the floor; each block's PivotOffset points to the boulder's centre. At PH10 the core is destroyed and every block is unanchored with velocity -PivotOffset.Position x 70-90 (a radial burst), then lands; the blocks are removed at PH125.
local V = Vector3.new
local seed = 31337
local function r(a, b)
	seed = seed * 16807 % 2147483647
	return a + (b - a) * seed / 2147483647
end
PH.part({ Name = "Floor", Size = V(400, 1, 400), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
local centre = V(0, 3, 0)
local core = PH.part({ Name = "Core", Shape = Enum.PartType.Ball, Size = V(3, 3, 3), CFrame = CFrame.new(centre), Anchored = true })
local pieces = {}
for i = 1, 12 do
	local yaw = (i - 1) * math.pi / 3
	local ring = math.floor((i - 1) / 6)
	local offset = V(math.cos(yaw), ring == 0 and -0.6 or 0.6, math.sin(yaw)).Unit * 2.2
	local p = PH.part({ Name = "Piece" .. i, Size = V(1.5, 1.5, 1.5), CFrame = CFrame.new(centre + offset), Anchored = true, Material = Enum.Material.Slate })
	p.PivotOffset = CFrame.new(-offset)
	PH.trace(p)
	table.insert(pieces, { part = p, k = r(70, 90) })
end
PH.at(10, function()
	core:Destroy()
	for _, s in pieces do
		s.part.Anchored = false
		s.part.AssemblyLinearVelocity = -s.part.PivotOffset.Position * s.k
	end
end)
PH.at(125, function()
	for _, s in pieces do s.part:Destroy() end
end)
PH.run()
