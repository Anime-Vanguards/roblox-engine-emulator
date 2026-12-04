-- physics: frames=120 context=client tags=quasi-games,client,scripted-motion,unanchor,anchor,linearvelocity,velocity,no-collide
-- Three hand-offs between script and engine. Rise: eight 3-4 stud non-colliding rocks rise anchored under a script whose time scale decays to 0.1 over 30 frames, then at PH36 are unanchored with velocity outward 50-100 and up 60-120. Catch: at PH10 six 0.43-1.29 stud chunks are thrown (forward 25-35, up 55-65), and 12-33 frames later each is anchored and eased to a stop by script over 10 frames. Thrust: at PH5 eight 1-stud glass shards on the floor get a LinearVelocity (MaxForce 800000, up 30-150) removed at PH23, then fall back and land. Rocks and chunks are removed at PH115.
local V = Vector3.new
local seed = 1618
local function r(a, b)
	seed = seed * 16807 % 2147483647
	return a + (b - a) * seed / 2147483647
end
PH.part({ Name = "Floor", Size = V(400, 1, 400), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
-- Rise
local rocks = {}
for i = 1, 8 do
	local yaw = (i - 1) * math.pi / 4
	local dir = V(math.cos(yaw), 0, math.sin(yaw))
	local s = r(3, 4)
	local p = PH.part({ Name = "Rock" .. i, Size = V(s, s, s), CFrame = CFrame.new(dir * 6 + V(-40, s / 2, 0)), Anchored = true, CanCollide = false, Material = Enum.Material.Slate })
	PH.trace(p)
	table.insert(rocks, { part = p, dir = dir, out = r(50, 100), up = r(60, 120) })
end
local rise = 0
for f = 1, 35 do
	PH.at(f, function()
		local scale = math.max(1 - f / 30, 0.1)
		rise += 0.3 * scale
		for _, k in rocks do k.part.CFrame = CFrame.new(k.part.Position.X, k.part.Size.Y / 2 + rise, k.part.Position.Z) end
	end)
end
PH.at(36, function()
	for _, k in rocks do
		k.part.Anchored = false
		k.part.AssemblyLinearVelocity = k.dir * k.out + V(0, k.up, 0)
	end
end)
-- Catch
local chunks = {}
for i = 1, 6 do
	local s = r(0.43, 1.29)
	table.insert(chunks, { name = "Chunk" .. i, size = s, at = V(0, s / 2, (i - 3.5) * 3), vel = V(r(25, 35), r(55, 65), 0), hold = 10 + math.floor(r(12, 33)) })
end
PH.at(10, function()
	for _, c in chunks do
		local p = PH.part({ Name = c.name, Size = V(c.size, c.size, c.size), CFrame = CFrame.new(c.at), Material = Enum.Material.Slate })
		p.AssemblyLinearVelocity = c.vel
		PH.trace(p, c.name)
		c.part = p
		PH.at(c.hold, function()
			local v = p.AssemblyLinearVelocity
			p.Anchored = true
			for g = 1, 10 do
				PH.at(c.hold + g, function() p.CFrame = p.CFrame + v * (1 - g / 10) / 60 end)
			end
		end)
	end
end)
-- Thrust
local shards = {}
for i = 1, 8 do
	local p = PH.part({ Name = "Shard" .. i, Size = V(1, 1, 1), CFrame = CFrame.new(40 + (i - 4.5) * 4, 0.5, r(-8, 8)), Material = Enum.Material.Glass })
	PH.trace(p)
	table.insert(shards, { part = p, up = r(30, 150) })
end
local thrusters = {}
PH.at(5, function()
	for _, s in shards do
		local a = Instance.new("Attachment", s.part)
		local lv = Instance.new("LinearVelocity")
		lv.Attachment0 = a
		lv.MaxForce = 800000
		lv.VectorVelocity = V(0, s.up, 0)
		lv.Parent = s.part
		table.insert(thrusters, lv)
	end
end)
PH.at(23, function()
	for _, lv in thrusters do lv:Destroy() end
end)
PH.at(115, function()
	for _, k in rocks do k.part:Destroy() end
	for _, c in chunks do c.part:Destroy() end
end)
PH.run()
