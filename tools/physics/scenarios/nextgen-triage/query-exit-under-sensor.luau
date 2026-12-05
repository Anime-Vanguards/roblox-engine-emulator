-- physics: frames=20 context=server tags=triage,touch,query
-- Studio: a ball leaves its host exactly flush at the end of f13; at birth residue 0 TouchEnded fires f15 for a free cylinder but f14 for an anchored one, and the sensor lanes keep the flush cylinder in the queries one frame longer.
workspace.Gravity = 0
local run = game:GetService("RunService")
local lanes = {}
local function lane(name, z, sensorOn, spawnFrame, anchored, shape)
	local l = { name = name }
	if sensorOn then l.sensor = PH.part({ Name = name .. "_sensor", Anchored = true, Size = Vector3.new(4, 4, 4), Position = Vector3.new(48, 40, z), CanCollide = false }) end
	l.ball = PH.part({ Name = name .. "_ball", Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Position = Vector3.new(44.5, 40, z), CanCollide = false })
	l.ball:SetNetworkOwner(nil)
	PH.trace(l.ball, name .. "-ball")
	PH.watch(l.ball.TouchEnded, name .. "-ball-end", function(o) return o.Name end)
	local function spawn()
		local p = PH.part({ Name = name .. "_cyl", Shape = shape or Enum.PartType.Cylinder, Material = Enum.Material.Plastic, Anchored = anchored })
		p.Size = Vector3.new(3, 3, 3)
		p.CFrame = CFrame.new(Vector3.new(48, 40, z))
		if not anchored then p:SetNetworkOwner(nil) end
		l.cyl = p
	end
	if spawnFrame == 0 then spawn() else PH.at(spawnFrame, spawn) end
	table.insert(lanes, l)
end
lane("S8", 0, true, 8, false)
lane("C8", 12, false, 8, false)
lane("C0", 24, false, 0, false)
lane("S0", 36, true, 0, false)
lane("A8", 48, false, 8, true)
lane("A0", 60, false, 0, true)
lane("B8", 72, false, 8, true, Enum.PartType.Block)
local function report(tag)
	for _, l in lanes do
		local names = {}
		for _, q in l.ball:GetTouchingParts() do table.insert(names, (string.gsub(q.Name, "^%w+_", ""))) end
		table.sort(names)
		local hit = 0
		if l.cyl then for _, q in workspace:GetPartsInPart(l.ball) do if q == l.cyl then hit = 1 end end end
		PH.note(tag .. " " .. l.name, (if #names == 0 then "-" else table.concat(names, ",")) .. "/" .. hit)
	end
end
local post = run.PostSimulation:Connect(function() report("post") end)
for f = 1, 20 do PH.at(f, function() report("pre") end) end
PH.at(2, function() for _, l in lanes do l.ball.AssemblyLinearVelocity = Vector3.new(30, 0, 0) end end)
PH.run()
post:Disconnect()
