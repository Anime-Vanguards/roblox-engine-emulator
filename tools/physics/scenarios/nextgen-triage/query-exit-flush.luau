-- physics: frames=20 context=server tags=triage,touch,query
-- Studio: a non-colliding ball moving out of a host leaves both queries at the flush frame for every host shape and touch-interest setup; TouchEnded fires one frame later.
workspace.Gravity = 0
local run = game:GetService("RunService")
local lanes = {}
local shapes = {
	{ "cylEnd", Enum.PartType.Cylinder, CFrame.new() },
	{ "cylSide", Enum.PartType.Cylinder, CFrame.Angles(0, 0, math.rad(90)) },
	{ "box", Enum.PartType.Block, CFrame.new() },
	{ "wedgeBottom", Enum.PartType.Wedge, CFrame.Angles(0, 0, math.rad(90)) },
	{ "ball", Enum.PartType.Ball, CFrame.new() },
}
for si, s in shapes do
	for ii, mode in { "N", "I", "H" } do
		local z = (si * 3 + ii) * 12
		local name = s[1] .. "_" .. mode
		local host = PH.part({ Name = name .. "_host", Shape = s[2], Size = Vector3.new(3, 3, 3), CanCollide = true })
		host.CFrame = CFrame.new(48, 40, z) * s[3]
		host:SetNetworkOwner(nil)
		local ball = PH.part({ Name = name .. "_ball", Shape = Enum.PartType.Ball, Size = Vector3.one * 2, Position = Vector3.new(44.5, 40, z), CanCollide = false })
		ball:SetNetworkOwner(nil)
		if mode == "I" then PH.watch(ball.TouchEnded, name .. "-ball-end") end
		if mode == "H" then PH.watch(host.Touched, name .. "-host-begin") PH.watch(host.TouchEnded, name .. "-host-end") end
		if si == 1 and ii == 1 then PH.trace(ball, "ball") end
		table.insert(lanes, { name = name, host = host, ball = ball })
	end
end
local function report(tag)
	for _, l in lanes do
		local hit = 0
		for _, q in workspace:GetPartsInPart(l.ball) do if q == l.host then hit = 1 end end
		PH.note(tag .. " " .. l.name, #l.ball:GetTouchingParts() .. "/" .. #l.host:GetTouchingParts() .. "/" .. hit)
	end
end
local post = run.PostSimulation:Connect(function() report("post") end)
for f = 1, 20 do PH.at(f, function() report("pre") end) end
PH.at(2, function() for _, l in lanes do l.ball.AssemblyLinearVelocity = Vector3.new(30, 0, 0) end end)
PH.run()
post:Disconnect()
