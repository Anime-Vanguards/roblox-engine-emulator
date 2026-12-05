-- physics: frames=90 context=server tags=far-origin,offset-com,spin,wedge,corner-wedge,weld
-- Bodies whose centre of mass is off their part origin, spinning and tumbling in flight 10,000 studs out on X and Z, with collisions off: a Wedge spinning about its X axis at 12 and at 24 rad/s, a Wedge turned 90 degrees about Y spinning about world Z, a CornerWedge tumbling about a skew axis, and a welded pair (a 2-stud block with a 1 x 1 x 3 block on one side) spinning about a skew axis; plus a plain Block with the same spin as the control. All are thrown up at 30 studs/s under normal gravity.
local V = Vector3.new
workspace.Gravity = 196.2
local O = V(10000, 300, -10000)
local x = 0
local function launch(p, w)
	p.AssemblyLinearVelocity = V(0, 30, 0.5)
	p.AssemblyAngularVelocity = w
	PH.trace(p)
end
local function at()
	x += 20
	return CFrame.new(O + V(x, 0, 0))
end
launch(PH.part({ ClassName = "WedgePart", Name = "Wedge12", Size = V(0.5, 5, 5), CFrame = at(), CanCollide = false }), V(12, 0, 0))
launch(PH.part({ ClassName = "WedgePart", Name = "Wedge24", Size = V(0.5, 5, 5), CFrame = at(), CanCollide = false }), V(24, 0, 0))
launch(PH.part({ ClassName = "WedgePart", Name = "WedgeYaw90", Size = V(0.5, 5, 5), CFrame = at() * CFrame.Angles(0, math.pi / 2, 0), CanCollide = false }), V(0, 0, 12))
launch(PH.part({ ClassName = "CornerWedgePart", Name = "CornerWedge", Size = V(3, 4, 5), CFrame = at() * CFrame.Angles(0.3, 0.2, 0), CanCollide = false }), V(5, 8, 3))
local root = PH.part({ Name = "PairRoot", Size = V(2, 2, 2), CFrame = at(), CanCollide = false })
local side = PH.part({ Name = "PairSide", Size = V(1, 1, 3), CFrame = root.CFrame * CFrame.new(1.5, 0.5, 0), CanCollide = false })
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1 = root, side
weld.Parent = root
launch(root, V(3, 10, 4))
launch(PH.part({ Name = "Block12", Size = V(0.5, 5, 5), CFrame = at(), CanCollide = false }), V(12, 0, 0))
PH.run()
