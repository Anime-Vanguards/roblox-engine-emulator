-- physics: frames=200 context=client tags=quasi-games,client,unanchor,bodyangularvelocity,spin,friction,shrink
-- A 2-stud ball held anchored just above the floor is released at PH10 (unanchored, solid) under a BodyAngularVelocity with MaxTorque (0, inf, 0), P 100000 and AngularVelocity (0, 1200, 0), spinning on the floor; a second ball gets the same at 0.5 stud above. The movers are destroyed at PH130 and the balls shrink to nothing over PH130-PH189, removed at PH190.
local V = Vector3.new
PH.part({ Name = "Floor", Size = V(120, 1, 120), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
local balls = {}
for i, lift in { 0, 0.5 } do
	local b = PH.part({ Name = "Ball" .. i, Shape = Enum.PartType.Ball, Size = V(2, 2, 2), CFrame = CFrame.new((i - 1.5) * 10, 1 + lift, 0), Anchored = true, CanCollide = false })
	PH.trace(b)
	table.insert(balls, b)
end
local movers = {}
PH.at(10, function()
	for _, b in balls do
		b.Anchored = false
		b.CanCollide = true
		local m = Instance.new("BodyAngularVelocity")
		m.MaxTorque = V(0, math.huge, 0)
		m.P = 100000
		m.AngularVelocity = V(0, 1200, 0)
		m.Parent = b
		table.insert(movers, m)
	end
end)
PH.at(130, function()
	for _, m in movers do m:Destroy() end
end)
for f = 131, 189 do
	PH.at(f, function()
		for _, b in balls do b.Size = V(2, 2, 2) * math.max(1 - (f - 130) / 60, 0.05) end
	end)
end
PH.at(190, function()
	for _, b in balls do b:Destroy() end
end)
PH.run()
