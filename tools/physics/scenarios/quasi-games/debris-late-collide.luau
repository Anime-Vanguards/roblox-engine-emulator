-- physics: frames=120 context=client tags=quasi-games,client,spawn,velocity,angular-velocity,cancollide,shrink,debris
-- Two bursts (PH5 and PH35) at a hit point on the floor. Each makes five solid rocks (sides 0.33-3.4 studs) with linear velocity (+-25, 15-45, +-25) and angular velocity up to 12 rad/s per axis, and six 0.3-stud specks launched the same way but non-colliding, made solid 6 frames later. Every piece lives 60 frames, shrinks to nothing over 15 frames and is removed.
local V = Vector3.new
local seed = 9001
local function r(a, b)
	seed = seed * 16807 % 2147483647
	return a + (b - a) * seed / 2147483647
end
PH.part({ Name = "Floor", Size = V(200, 1, 200), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
local function burst(f, tag)
	local pieces = {}
	for i = 1, 11 do
		local speck = i > 5
		local size = speck and V(0.3, 0.3, 0.3) or V(r(1, 5), r(1, 5), r(1, 5)) * 0.5 * r(0.65, 1.35)
		local lin = V(r(-25, 25), r(15, 45), r(-25, 25))
		local ang = V(r(-12, 12), r(-12, 12), r(-12, 12))
		local name = string.format("%s%s%d", tag, speck and "Speck" or "Rock", i)
		table.insert(pieces, { name = name, size = size, lin = lin, ang = ang, speck = speck })
	end
	PH.at(f, function()
		for _, s in pieces do
			local p = PH.part({ Name = s.name, Size = s.size, CFrame = CFrame.new(0, 1 + s.size.Y / 2, 0), CanCollide = not s.speck, Material = Enum.Material.Slate })
			p.AssemblyLinearVelocity = s.lin
			p.AssemblyAngularVelocity = s.ang
			PH.trace(p, s.name)
			s.part = p
		end
	end)
	PH.at(f + 6, function()
		for _, s in pieces do if s.speck then s.part.CanCollide = true end end
	end)
	for g = f + 60, f + 74 do
		PH.at(g, function()
			for _, s in pieces do s.part.Size = s.size * math.max(1 - (g - f - 59) / 15, 0.05) end
		end)
	end
	PH.at(f + 75, function()
		for _, s in pieces do s.part:Destroy() end
	end)
end
burst(5, "A")
burst(35, "B")
PH.run()
