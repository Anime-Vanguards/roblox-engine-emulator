-- physics: frames=120 context=client tags=quasi-games,cancollide,motor6d,transform,anchored,humanoid-flags,weldconstraint,client
-- Two non-colliding rigs on anchored roots stand 3.5 studs apart over a floor, animating (joint Transforms each frame); rig A's Humanoid has EvaluateStateMachine, RequiresNeck and BreakJointsOnDeath off, and it carries two massless welded effect parts and one anchored welded effect part on its right arm. At PH30 every part of both rigs is switched to CanCollide true.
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
local arms = { 0, 0.2287, 0.4474, 0.6466, 0.8175, 0.9526, 1.0462, 1.094, 1.094, 1.0462, 0.9526, 0.8175, 0.6466, 0.4474, 0.2287, 0, -0.2287, -0.4474, -0.6466, -0.8175, -0.9526, -1.0462, -1.094, -1.094, -1.0462, -0.9526, -0.8175, -0.6466, -0.4474, -0.2287, 0, 0.2287, 0.4474, 0.6466, 0.8175, 0.9526, 1.0462, 1.094, 1.094, 1.0462, 0.9526, 0.8175, 0.6466, 0.4474, 0.2287, 0, -0.2287, -0.4474, -0.6466, -0.8175, -0.9526, -1.0462, -1.094, -1.094, -1.0462, -0.9526, -0.8175, -0.6466, -0.4474, -0.2287, 0, 0.2287, 0.4474, 0.6466, 0.8175, 0.9526, 1.0462, 1.094, 1.094, 1.0462, 0.9526, 0.8175, 0.6466, 0.4474, 0.2287, 0, -0.2287, -0.4474, -0.6466, -0.8175, -0.9526, -1.0462, -1.094, -1.094, -1.0462, -0.9526, -0.8175, -0.6466, -0.4474, -0.2287, 0, 0.2287, 0.4474, 0.6466, 0.8175, 0.9526, 1.0462, 1.094, 1.094, 1.0462, 0.9526, 0.8175, 0.6466, 0.4474, 0.2287, 0, -0.2287, -0.4474, -0.6466, -0.8175, -0.9526, -1.0462, -1.094, -1.094, -1.0462, -0.9526, -0.8175, -0.6466, -0.4474, -0.2287, 0 }
local legs = { 0.3527, 0.4459, 0.5196, 0.5706, 0.5967, 0.5967, 0.5706, 0.5196, 0.4459, 0.3527, 0.244, 0.1247, 0, -0.1247, -0.244, -0.3527, -0.4459, -0.5196, -0.5706, -0.5967, -0.5967, -0.5706, -0.5196, -0.4459, -0.3527, -0.244, -0.1247, 0, 0.1247, 0.244, 0.3527, 0.4459, 0.5196, 0.5706, 0.5967, 0.5967, 0.5706, 0.5196, 0.4459, 0.3527, 0.244, 0.1247, 0, -0.1247, -0.244, -0.3527, -0.4459, -0.5196, -0.5706, -0.5967, -0.5967, -0.5706, -0.5196, -0.4459, -0.3527, -0.244, -0.1247, 0, 0.1247, 0.244, 0.3527, 0.4459, 0.5196, 0.5706, 0.5967, 0.5967, 0.5706, 0.5196, 0.4459, 0.3527, 0.244, 0.1247, 0, -0.1247, -0.244, -0.3527, -0.4459, -0.5196, -0.5706, -0.5967, -0.5967, -0.5706, -0.5196, -0.4459, -0.3527, -0.244, -0.1247, 0, 0.1247, 0.244, 0.3527, 0.4459, 0.5196, 0.5706, 0.5967, 0.5967, 0.5706, 0.5196, 0.4459, 0.3527, 0.244, 0.1247, 0, -0.1247, -0.244, -0.3527, -0.4459, -0.5196, -0.5706, -0.5967, -0.5967, -0.5706, -0.5196, -0.4459, -0.3527, -0.244, -0.1247, 0, 0.1247, 0.244, 0.3527 }
-- Lua tables start at 1: frame f reads arms[f + 1]
local function shifted(t) local s = {} for i, v in t do s[i - 1] = v end return s end
arms, legs = shifted(arms), shifted(legs)
PH.part({ Name = "Floor", Size = V(60, 1, 60), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
local a, am = rig("RigA", V(0, 3, 0), true)
local b, bm = rig("RigB", V(3.5, 3, 0), true)
local h = Instance.new("Humanoid")
h.EvaluateStateMachine, h.RequiresNeck, h.BreakJointsOnDeath = false, false, false
h.Parent = a
local arm = a["Left Arm"]
for i, spec in { { V(0, -1.4, 0), false }, { V(0, -1.4, -0.8), false }, { V(0, 0, 0.8), true } } do
	local e = PH.part({ Name = "Effect" .. i, Size = V(0.8, 0.8, 0.8), CFrame = arm.CFrame * CFrame.new(spec[1]), CanCollide = false, Massless = true, Anchored = spec[2] }, a)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = arm, e
	w.Parent = e
	if i == 1 then PH.trace(e, "effect") end
end
animate(am, 1, 120, arms, legs)
animate(bm, 1, 120, legs, arms)
PH.at(30, function()
	for _, model in { a, b } do
		for _, p in model:GetDescendants() do if p:IsA("BasePart") then p.CanCollide = true end end
	end
end)
PH.trace(a["Right Arm"], "armA")
PH.trace(a["Left Arm"], "leftArmA")
PH.trace(b["Left Arm"], "armB")
PH.trace(b["Right Leg"], "legB")
PH.run()
