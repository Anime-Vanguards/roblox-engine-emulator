-- physics: frames=20 context=server tags=constraints,ballsocket,chain,solver-probe studio-version=0.747
-- Vertical ball-socket chains of unit cubes hanging near the origin (float32 joint error stays small): 2 links 1:100,
-- 3 links, 8 links alternating density 1 and 100. Nextgen joint rows use rho h^2 = max(125 mu, 750 |lambda_prev| / 240^2);
-- 3+ body islands are solved by PCR, whose stopping rule shapes the result.
workspace.Gravity = 196.2
local function chain(x, densities, label)
	local prev = PH.part({ Anchored = true, CanCollide = false, Size = Vector3.one, Position = Vector3.new(x, 1, 0) })
	for i, d in densities do
		local link = PH.part({ CanCollide = false, Size = Vector3.one, Position = Vector3.new(x, 1 - i, 0), CustomPhysicalProperties = PhysicalProperties.new(d, 0.3, 0, 1, 1) })
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, -0.5, 0)
		a0.Parent = prev
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, 0.5, 0)
		a1.Parent = link
		local joint = Instance.new("BallSocketConstraint")
		joint.Attachment0, joint.Attachment1 = a0, a1
		joint.Parent = link
		PH.trace(link, label .. "-L" .. i)
		prev = link
	end
end
chain(-6, { 1, 100 }, "d1x100")
chain(0, { 1, 1, 1 }, "c3")
chain(6, { 1, 100, 1, 100, 1, 100, 1, 100 }, "c8r100")
PH.run(20)
