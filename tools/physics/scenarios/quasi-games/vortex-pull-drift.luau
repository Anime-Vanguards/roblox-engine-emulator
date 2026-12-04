-- physics: frames=150 context=client tags=quasi-games,client,spawn,bodyvelocity,bodyangularvelocity,bodyforce,no-collide
-- Two non-colliding mover effects. Vortex: every 3 frames from PH3 to PH57 a 0.25-1.4 stud part is spawned within 12 studs of an orb 8 studs up; every 3 frames each live part gets a new BodyVelocity toward the orb (MaxForce 75000 per axis, P 1000, speed 55-95) and BodyAngularVelocity (up to 65 rad/s, MaxTorque 65000), each removed 20 frames later, and every part is removed 60 frames after it spawned. Drift: at PH20 twelve 0.1-0.2 stud bits get velocity sideways +-(5-10) and up 15-25 and a BodyForce of 150 x mass upward, and are removed at PH140.
local V = Vector3.new
local seed = 2718
local function r(a, b)
	seed = seed * 16807 % 2147483647
	return a + (b - a) * seed / 2147483647
end
local orb = V(0, 8, 0)
local live = {}
for f = 3, 57, 3 do
	local name = "Mote" .. f
	local size = r(0.25, 1.4)
	local at = orb + V(r(-12, 12), r(-7, 7), r(-12, 12))
	PH.at(f, function()
		local p = PH.part({ Name = name, Size = V(size, size, size), CFrame = CFrame.new(at), CanCollide = false })
		PH.trace(p, name)
		live[p] = f
	end)
end
for f = 3, 117, 3 do
	local speeds = {}
	for i = 1, 20 do speeds[i] = { math.clamp(75 + r(-20, 20), 50, 255), V(r(-65, 65), r(-65, 65), r(-65, 65)) } end
	PH.at(f, function()
		local order = {}
		for p, born in live do table.insert(order, { p, born }) end
		table.sort(order, function(a, b) return a[2] < b[2] end)
		for i, e in order do
			local p, born = e[1], e[2]
			if f - born >= 60 then
				live[p] = nil
				p:Destroy()
			else
				local s = speeds[i] or speeds[#speeds]
				local bv = Instance.new("BodyVelocity")
				bv.MaxForce = V(75000, 75000, 75000)
				bv.P = 1000
				bv.Velocity = (orb - p.Position).Unit * s[1]
				bv.Parent = p
				local bav = Instance.new("BodyAngularVelocity")
				bav.MaxTorque = V(65000, 65000, 65000)
				bav.AngularVelocity = s[2]
				bav.Parent = p
				PH.at(f + 20, function() bv:Destroy() bav:Destroy() end)
			end
		end
	end)
end
local bits = {}
for i = 1, 12 do
	local size = r(0.1, 0.2)
	table.insert(bits, { name = "Bit" .. i, size = size, at = V((i - 6.5) * 2, 4, 20), vel = V((i % 2 == 0 and 1 or -1) * r(5, 10), r(15, 25), 0) })
end
PH.at(20, function()
	for _, b in bits do
		local p = PH.part({ Name = b.name, Size = V(b.size, b.size, b.size), CFrame = CFrame.new(b.at), CanCollide = false, Material = Enum.Material.Neon })
		p.AssemblyLinearVelocity = b.vel
		local force = Instance.new("BodyForce")
		force.Force = V(0, 150 * p:GetMass(), 0)
		force.Parent = p
		PH.trace(p, b.name)
		b.part = p
	end
end)
PH.at(140, function()
	for _, b in bits do b.part:Destroy() end
end)
PH.run()
