-- physics: frames=80 context=server tags=spin,ball-socket,anisotropic
-- Spin thin 0.5 x 2 x 0.5 links hard about a cross axis with a tiny seed about their long axis, free and hung from a BallSocket, and trace whether the axial spin stays constant.
local V = Vector3.new
local function attach(part, cf) local a = Instance.new("Attachment"); a.CFrame = cf; a.Parent = part; return a end
for lane, cross in { 10, 30, 60 } do
	local free = PH.part({ Name = "Free" .. cross, Size = V(0.5, 2, 0.5), Position = V(lane * 10, 50, 0), CanCollide = false })
	free.AssemblyAngularVelocity = V(cross, 1e-3, 0)
	PH.trace(free)
	local post = PH.part({ Name = "Post" .. cross, Size = V(1, 1, 1), Position = V(lane * 10, 30, 10), Anchored = true, CanCollide = false })
	local link = PH.part({ Name = "Hung" .. cross, Size = V(0.5, 2, 0.5), Position = V(lane * 10, 29, 10), CanCollide = false })
	local s = Instance.new("BallSocketConstraint")
	s.Attachment0 = attach(post, CFrame.new(0, 0, 0)); s.Attachment1 = attach(link, CFrame.new(0, 1, 0)); s.Parent = link
	link.AssemblyAngularVelocity = V(cross, 1e-3, 0)
	PH.trace(link)
end
PH.run()
