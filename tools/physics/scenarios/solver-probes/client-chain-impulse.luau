-- physics: frames=24 context=client tags=constraints,ballsocket,chain,solver-probe studio-version=0.747
-- Client-role copy of solver-probes/chain-impulse: the same scene simulated by a playing client.
-- Hanging ball-socket chains of 20 and 40 unit cubes; an impulse on each bottom link at frame 10. Nextgen solves each
-- chain as one island (preconditioned conjugate residual), so every link moves within the same step.
workspace.Gravity = 196.2
local bottoms = {}
for c, n in { 20, 40 } do
	local x = (c - 1.5) * 20
	local prev = PH.part({ Anchored = true, CanCollide = false, Size = Vector3.one, Position = Vector3.new(x, 200, 0) })
	for i = 1, n do
		local link = PH.part({ CanCollide = false, Size = Vector3.one, Position = Vector3.new(x, 200 - i, 0), CustomPhysicalProperties = PhysicalProperties.new(1, 0.3, 0, 1, 1) })
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, -0.5, 0)
		a0.Parent = prev
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, 0.5, 0)
		a1.Parent = link
		local joint = Instance.new("BallSocketConstraint")
		joint.Attachment0, joint.Attachment1 = a0, a1
		joint.Parent = link
		if i > n - 6 or i % 5 == 0 then PH.trace(link, "c" .. n .. "-L" .. i) end
		prev = link
	end
	bottoms[c] = prev
end
PH.at(10, function()
	for _, link in bottoms do link:ApplyImpulse(Vector3.new(10, 0, 0)) end
end)
PH.run(24)
