-- physics: frames=90 context=client tags=quasi-games,stage,pivot,anchored,motor6d,transform,loose-part,client
-- A stage model (two rigs on anchored roots, Motor6D limbs, joint Transforms written each frame) is pivoted to (2048, 2048, 2048) at PH6. Next to it, a loose unanchored trail part is left free while the scene waits, falls, and is anchored and put back at the hand at PH14. A second trail part is anchored from the start, as the control.
local V = Vector3.new
local function rig(name, origin, anchoredRoot)
	local model = Instance.new("Model")
	model.Name = name
	local function limb(n, size, offset, collide)
		return PH.part({ Name = n, Size = size, CFrame = CFrame.new(origin + offset), CanCollide = collide or false }, model)
	end
	local root = limb("HumanoidRootPart", V(2, 2, 1), V(0, 0, 0))
	root.Anchored = anchoredRoot
	local torso = limb("Torso", V(2, 2, 1), V(0, 0, 0))
	local motors = {}
	local function joint(n, a, b, c0, c1)
		local m = Instance.new("Motor6D")
		m.Name, m.Part0, m.Part1, m.C0, m.C1 = n, a, b, c0, c1
		m.Parent = a
		motors[n] = m
	end
	joint("RootJoint", root, torso, CFrame.new(), CFrame.new())
	joint("Left Shoulder", torso, limb("Left Arm", V(1, 2, 1), V(-1.5, 0, 0)), CFrame.new(-1, 0.5, 0), CFrame.new(0.5, 0.5, 0))
	joint("Right Shoulder", torso, limb("Right Arm", V(1, 2, 1), V(1.5, 0, 0)), CFrame.new(1, 0.5, 0), CFrame.new(-0.5, 0.5, 0))
	joint("Left Hip", torso, limb("Left Leg", V(1, 2, 1), V(-0.5, -2, 0)), CFrame.new(-0.5, -1, 0), CFrame.new(0, 1, 0))
	joint("Right Hip", torso, limb("Right Leg", V(1, 2, 1), V(0.5, -2, 0)), CFrame.new(0.5, -1, 0), CFrame.new(0, 1, 0))
	joint("Neck", torso, limb("Head", V(2, 1, 1), V(0, 1.5, 0)), CFrame.new(0, 1, 0), CFrame.new(0, -0.5, 0))
	model.PrimaryPart = root
	model.Parent = workspace
	return model, motors
end
-- Animator stand-in: joint Transforms written at PreSimulation from a per-frame angle table.
local function animate(motors, first, last, arms, legs)
	for f = first, last do
		PH.at(f, function()
			local a, l = arms[f] or 0, legs[f] or 0
			motors["Right Shoulder"].Transform = CFrame.Angles(a, 0, 0)
			motors["Left Shoulder"].Transform = CFrame.Angles(-a, 0, 0)
			motors["Right Hip"].Transform = CFrame.Angles(l, 0, 0)
			motors["Left Hip"].Transform = CFrame.Angles(-l, 0, 0)
		end)
	end
end
local arms = { 0, 0.1408, 0.2781, 0.4086, 0.529, 0.6364, 0.7281, 0.8019, 0.856, 0.8889, 0.9, 0.8889, 0.856, 0.8019, 0.7281, 0.6364, 0.529, 0.4086, 0.2781, 0.1408, 0, -0.1408, -0.2781, -0.4086, -0.529, -0.6364, -0.7281, -0.8019, -0.856, -0.8889, -0.9, -0.8889, -0.856, -0.8019, -0.7281, -0.6364, -0.529, -0.4086, -0.2781, -0.1408, 0, 0.1408, 0.2781, 0.4086, 0.529, 0.6364, 0.7281, 0.8019, 0.856, 0.8889, 0.9, 0.8889, 0.856, 0.8019, 0.7281, 0.6364, 0.529, 0.4086, 0.2781, 0.1408, 0, -0.1408, -0.2781, -0.4086, -0.529, -0.6364, -0.7281, -0.8019, -0.856, -0.8889, -0.9, -0.8889, -0.856, -0.8019, -0.7281, -0.6364, -0.529, -0.4086, -0.2781, -0.1408, 0, 0.1408, 0.2781, 0.4086, 0.529, 0.6364, 0.7281, 0.8019, 0.856, 0.8889, 0.9 }
local legs = { 0.1472, 0.1927, 0.2351, 0.2738, 0.3082, 0.3377, 0.3619, 0.3804, 0.3929, 0.3992, 0.3992, 0.3929, 0.3804, 0.3619, 0.3377, 0.3082, 0.2738, 0.2351, 0.1927, 0.1472, 0.0995, 0.0501, 0, -0.0501, -0.0995, -0.1472, -0.1927, -0.2351, -0.2738, -0.3082, -0.3377, -0.3619, -0.3804, -0.3929, -0.3992, -0.3992, -0.3929, -0.3804, -0.3619, -0.3377, -0.3082, -0.2738, -0.2351, -0.1927, -0.1472, -0.0995, -0.0501, 0, 0.0501, 0.0995, 0.1472, 0.1927, 0.2351, 0.2738, 0.3082, 0.3377, 0.3619, 0.3804, 0.3929, 0.3992, 0.3992, 0.3929, 0.3804, 0.3619, 0.3377, 0.3082, 0.2738, 0.2351, 0.1927, 0.1472, 0.0995, 0.0501, 0, -0.0501, -0.0995, -0.1472, -0.1927, -0.2351, -0.2738, -0.3082, -0.3377, -0.3619, -0.3804, -0.3929, -0.3992, -0.3992, -0.3929, -0.3804, -0.3619, -0.3377, -0.3082 }
-- Lua tables start at 1: frame f reads arms[f + 1]
local function shifted(t) local s = {} for i, v in t do s[i - 1] = v end return s end
arms, legs = shifted(arms), shifted(legs)
local stage = Instance.new("Model")
stage.Name = "Stage"
stage.Parent = workspace
local a, am = rig("RigA", V(0, 5, 0), true)
local b, bm = rig("RigB", V(6, 5, 0), true)
a.Parent, b.Parent = stage, stage
local trail = PH.part({ Name = "Trail", Size = V(0.4, 0.4, 3), CFrame = CFrame.new(2.5, 3.5, 0), CanCollide = false, CanTouch = false }, stage)
local fixed = PH.part({ Name = "TrailFixed", Size = V(0.4, 0.4, 3), CFrame = CFrame.new(-2.5, 3.5, 0), CanCollide = false, CanTouch = false, Anchored = true }, stage)
stage.PrimaryPart = a.PrimaryPart
animate(am, 1, 90, arms, legs)
animate(bm, 1, 90, legs, arms)
PH.at(6, function() stage:PivotTo(CFrame.new(2048, 2048, 2048)) end)
PH.at(14, function()
	trail.Anchored = true
	trail.CFrame = a["Right Arm"].CFrame * CFrame.new(0, -1.2, -1.5)
end)
PH.trace(trail, "trail")
PH.trace(fixed, "fixed")
PH.trace(a["Right Arm"], "armA")
PH.trace(b["Left Leg"], "legB")
PH.run()
