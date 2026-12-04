-- physics: frames=130 context=client tags=quasi-games,fast,impulse,angular-impulse,weldconstraint,bulk-move,anchored,debris,client
-- A burst of shards from one point 20 studs up: twelve two-part shards are moved kinematically (anchored, no collision, one workspace:BulkMoveTo per frame along scripted decaying paths), and twelve matching two-part welded shards are free bodies launched at 170-330 studs/s with an angular impulse, colliding with a large floor.
local V = Vector3.new
PH.part({ Name = "Floor", Size = V(600, 1, 600), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
local origin = V(0, 20, 0)
local shards = {
	{ dir = V(-0.2017, 0.4337, 0.8782), speed = 278.3719, spin = 9.0487, axis = V(-0.4307, 0.1005, 0.6595).Unit },
	{ dir = V(0.8248, 0.2822, -0.49), speed = 312.1195, spin = 12.3002, axis = V(0.2505, -0.109, -0.8174).Unit },
	{ dir = V(0.5401, 0.4439, -0.715), speed = 205.4568, spin = 16.0739, axis = V(-0.3644, -0.2526, 0.3447).Unit },
	{ dir = V(0.6405, 0.6365, 0.4298), speed = 229.9834, spin = 13.9519, axis = V(-0.2441, 0.9989, -0.945).Unit },
	{ dir = V(-0.9737, 0.1885, -0.128), speed = 199.8597, spin = 11.818, axis = V(0.3596, 0.0253, -0.6492).Unit },
	{ dir = V(0.5801, 0.3857, 0.7174), speed = 265.1403, spin = 15.6246, axis = V(-0.9819, -0.9942, -0.0034).Unit },
	{ dir = V(-0.8256, 0.4894, 0.2808), speed = 272.2632, spin = 8.9393, axis = V(0.9495, -0.2175, -0.6456).Unit },
	{ dir = V(0.5506, 0.5625, -0.6168), speed = 207.9716, spin = 12.8907, axis = V(0.7798, 0.3537, -0.5391).Unit },
	{ dir = V(0.3604, 0.5408, -0.76), speed = 216.4988, spin = 13.046, axis = V(-0.7156, 0.5259, -0.1054).Unit },
	{ dir = V(-0.8126, 0.3833, 0.439), speed = 296.5889, spin = 15.3036, axis = V(0.1623, 0.6581, 0.0517).Unit },
	{ dir = V(-0.3263, 0.2066, -0.9224), speed = 329.0815, spin = 9.3159, axis = V(0.9195, 0.4121, -0.7391).Unit },
	{ dir = V(0.611, 0.1872, 0.7692), speed = 266.939, spin = 19.7458, axis = V(0.8282, 0.6273, 0.9637).Unit },
}
local kinematic, paths = {}, {}
local function pair(name, anchored)
	local a = PH.part({ Name = name .. "a", Size = V(1.6, 0.3, 1.1), CFrame = CFrame.new(origin), Anchored = anchored, CanCollide = not anchored })
	local b = PH.part({ Name = name .. "b", Size = V(0.9, 0.3, 1.4), CFrame = CFrame.new(origin) * CFrame.new(0.8, 0, 0.3), Anchored = anchored, CanCollide = not anchored })
	if not anchored then
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = a, b
		w.Parent = a
	end
	return a, b
end
for i, s in shards do
	local a, b = pair("K" .. i, true)
	table.insert(kinematic, a)
	table.insert(kinematic, b)
	paths[i] = s
end
PH.at(10, function()
	for i, s in shards do
		local a = pair("F" .. i, false)
		a.AssemblyLinearVelocity = s.dir * s.speed
		a:ApplyAngularImpulse(s.axis * s.spin * a.AssemblyMass)
		if i <= 6 then PH.trace(a, "free" .. i) end
	end
end)
-- Scripted path: speed decays with a 0.2 s time constant onto a 24 stud/s drift; spin about the shard's axis.
for f = 11, 130 do
	PH.at(f, function()
		local t = (f - 10) / 60
		local reach = 0.2 * (1 - math.exp(-t / 0.2))
		local targets = {}
		for i, s in paths do
			local p = origin + s.dir * (s.speed * reach + 24 * t)
			local turn = CFrame.fromAxisAngle(s.axis, s.spin * t)
			table.insert(targets, CFrame.new(p) * turn)
			table.insert(targets, CFrame.new(p) * turn * CFrame.new(0.8, 0, 0.3))
		end
		workspace:BulkMoveTo(kinematic, targets, Enum.BulkMoveMode.FireCFrameChanged)
	end)
end
PH.run()
