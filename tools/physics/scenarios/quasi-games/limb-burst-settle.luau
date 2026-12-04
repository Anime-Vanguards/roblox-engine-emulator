-- physics: frames=110 context=client tags=quasi-games,client,weld,unanchor,impulse,density,shrink
-- A six-part figure (torso, head, two arms, two legs) stands welded to an anchored, non-colliding root on the client. At PH10 every part but the root has its welds destroyed, is unanchored and made solid, gets a density of 0.38 / mass x 0.5 (friction 0.7, elasticity 0.1), its velocities zeroed and an impulse of (0.75-1.5, 4, 0.75-1.5); the parts fall and settle on the floor, shrink to nothing over PH80-PH100 and are removed at PH101.
local V = Vector3.new
local seed = 4242
local function r(a, b)
	seed = seed * 16807 % 2147483647
	return a + (b - a) * seed / 2147483647
end
PH.part({ Name = "Floor", Size = V(120, 1, 120), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
local root = PH.part({ Name = "Root", Size = V(2, 2, 1), CFrame = CFrame.new(0, 3, 0), Anchored = true, CanCollide = false })
local specs = {
	{ "Torso", V(2, 2, 1), V(0, 3, 0) }, { "Head", V(2, 1, 1), V(0, 4.5, 0) },
	{ "LeftArm", V(1, 2, 1), V(-1.5, 3, 0) }, { "RightArm", V(1, 2, 1), V(1.5, 3, 0) },
	{ "LeftLeg", V(1, 2, 1), V(-0.5, 1, 0) }, { "RightLeg", V(1, 2, 1), V(0.5, 1, 0) },
}
local limbs = {}
for _, s in specs do
	local p = PH.part({ Name = s[1], Size = s[2], CFrame = CFrame.new(s[3]), CanCollide = false })
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, p
	w.Parent = p
	PH.trace(p)
	table.insert(limbs, p)
end
local sizes = {}
PH.at(10, function()
	for _, p in limbs do
		for _, c in p:GetChildren() do
			if c:IsA("WeldConstraint") or c:IsA("JointInstance") then c:Destroy() end
		end
		p.CanCollide = true
		p.Anchored = false
		p.CustomPhysicalProperties = PhysicalProperties.new(0.38 / p:GetMass() * 0.5, 0.7, 0.1, 1, 1)
		p.AssemblyLinearVelocity = V(0, 0, 0)
		p.AssemblyAngularVelocity = V(0, 0, 0)
		p:ApplyImpulse(V(r(0.75, 1.5), 4, r(0.75, 1.5)))
		sizes[p] = p.Size
	end
end)
for f = 80, 100 do
	PH.at(f, function()
		for _, p in limbs do p.Size = sizes[p] * math.max(1 - (f - 79) / 21, 0.05) end
	end)
end
PH.at(101, function()
	for _, p in limbs do p:Destroy() end
end)
PH.run()
