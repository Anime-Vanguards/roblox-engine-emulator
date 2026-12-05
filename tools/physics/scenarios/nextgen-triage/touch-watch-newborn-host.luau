-- physics: frames=12 context=server tags=triage,birth,touch
-- Studio: at birth residue 0, a CanCollide=false ball with a TouchEnded connection moves 3 of 4 substeps in the frame a free part is made around it (0.375 instead of 0.5 studs); without the connection, or with only GetTouchingParts or GetPartsInPart calls, it moves all 4.
workspace.Gravity = 0
local run = game:GetService("RunService")
local lanes = {}
local function lane(name, z, watch, touching, inPart, every)
	local l = { name = name, touching = touching, inPart = inPart, every = every }
	l.ball = PH.part({ Name = name .. "_ball", Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Position = Vector3.new(44.5, 40, z), CanCollide = false })
	l.ball:SetNetworkOwner(nil)
	PH.trace(l.ball, name .. "-ball")
	if watch then PH.watch(l.ball.TouchEnded, name .. "-ball-end", function(o) return o.Name end) end
	PH.at(8, function()
		local p = PH.part({ Name = name .. "_cyl", Shape = Enum.PartType.Cylinder, Material = Enum.Material.Plastic, Anchored = false })
		p.Size = Vector3.new(3, 3, 3)
		p.CFrame = CFrame.new(Vector3.new(48, 40, z))
		p:SetNetworkOwner(nil)
		PH.trace(p, name .. "-host")
	end)
	table.insert(lanes, l)
end
lane("None", 0, false, false, false, false)
lane("Watch", 12, true, false, false, false)
lane("Touching", 24, false, true, false, false)
lane("InPart", 36, false, false, true, false)
lane("Every", 48, false, true, true, true)
lane("All", 60, true, true, true, true)
local function query(l)
	if l.touching then l.ball:GetTouchingParts() end
	if l.inPart then workspace:GetPartsInPart(l.ball) end
end
run.PostSimulation:Connect(function() for _, l in lanes do if l.every then query(l) end end end)
for f = 1, 12 do PH.at(f, function() for _, l in lanes do if l.every or f == 8 then query(l) end end end) end
PH.at(2, function() for _, l in lanes do l.ball.AssemblyLinearVelocity = Vector3.new(30, 0, 0) end end)
PH.run()
