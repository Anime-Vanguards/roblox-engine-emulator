-- physics: frames=120 context=client tags=quasi-games,weld,c0,anchored,release,handoff,motor6d,transform,client
-- A three-part rider (anchored root plus two welded parts) is grabbed by rig A's animated arm at PH10: a Weld is made, then the rider's root is unanchored. PH40-46: the weld's C0 is moved over six frames to a turned grip. PH70: the weld's Part0 is handed to rig B's arm. Both rigs animate on anchored roots.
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
local arms = { 0, 0.0939, 0.1854, 0.2724, 0.3527, 0.4243, 0.4854, 0.5346, 0.5706, 0.5926, 0.6, 0.5926, 0.5706, 0.5346, 0.4854, 0.4243, 0.3527, 0.2724, 0.1854, 0.0939, 0, -0.0939, -0.1854, -0.2724, -0.3527, -0.4243, -0.4854, -0.5346, -0.5706, -0.5926, -0.6, -0.5926, -0.5706, -0.5346, -0.4854, -0.4243, -0.3527, -0.2724, -0.1854, -0.0939, 0, 0.0939, 0.1854, 0.2724, 0.3527, 0.4243, 0.4854, 0.5346, 0.5706, 0.5926, 0.6, 0.5926, 0.5706, 0.5346, 0.4854, 0.4243, 0.3527, 0.2724, 0.1854, 0.0939, 0, -0.0939, -0.1854, -0.2724, -0.3527, -0.4243, -0.4854, -0.5346, -0.5706, -0.5926, -0.6, -0.5926, -0.5706, -0.5346, -0.4854, -0.4243, -0.3527, -0.2724, -0.1854, -0.0939, 0, 0.0939, 0.1854, 0.2724, 0.3527, 0.4243, 0.4854, 0.5346, 0.5706, 0.5926, 0.6, 0.5926, 0.5706, 0.5346, 0.4854, 0.4243, 0.3527, 0.2724, 0.1854, 0.0939, 0, -0.0939, -0.1854, -0.2724, -0.3527, -0.4243, -0.4854, -0.5346, -0.5706, -0.5926, -0.6, -0.5926, -0.5706, -0.5346, -0.4854, -0.4243, -0.3527, -0.2724, -0.1854, -0.0939, 0 }
local legs = { 0.1362, 0.1763, 0.2121, 0.2427, 0.2673, 0.2853, 0.2963, 0.3, 0.2963, 0.2853, 0.2673, 0.2427, 0.2121, 0.1763, 0.1362, 0.0927, 0.0469, 0, -0.0469, -0.0927, -0.1362, -0.1763, -0.2121, -0.2427, -0.2673, -0.2853, -0.2963, -0.3, -0.2963, -0.2853, -0.2673, -0.2427, -0.2121, -0.1763, -0.1362, -0.0927, -0.0469, 0, 0.0469, 0.0927, 0.1362, 0.1763, 0.2121, 0.2427, 0.2673, 0.2853, 0.2963, 0.3, 0.2963, 0.2853, 0.2673, 0.2427, 0.2121, 0.1763, 0.1362, 0.0927, 0.0469, 0, -0.0469, -0.0927, -0.1362, -0.1763, -0.2121, -0.2427, -0.2673, -0.2853, -0.2963, -0.3, -0.2963, -0.2853, -0.2673, -0.2427, -0.2121, -0.1763, -0.1362, -0.0927, -0.0469, 0, 0.0469, 0.0927, 0.1362, 0.1763, 0.2121, 0.2427, 0.2673, 0.2853, 0.2963, 0.3, 0.2963, 0.2853, 0.2673, 0.2427, 0.2121, 0.1763, 0.1362, 0.0927, 0.0469, 0, -0.0469, -0.0927, -0.1362, -0.1763, -0.2121, -0.2427, -0.2673, -0.2853, -0.2963, -0.3, -0.2963, -0.2853, -0.2673, -0.2427, -0.2121, -0.1763, -0.1362, -0.0927, -0.0469, 0, 0.0469, 0.0927, 0.1362 }
-- Lua tables start at 1: frame f reads arms[f + 1]
local function shifted(t) local s = {} for i, v in t do s[i - 1] = v end return s end
arms, legs = shifted(arms), shifted(legs)
local a, am = rig("RigA", V(0, 6, 0), true)
local b, bm = rig("RigB", V(5, 6, 0), true)
animate(am, 1, 120, arms, legs)
animate(bm, 1, 120, legs, arms)
local rider = Instance.new("Model")
rider.Name = "Rider"
local root = PH.part({ Name = "RiderRoot", Size = V(1, 2, 1), CFrame = a["Right Arm"].CFrame * CFrame.new(0, -2.5, 0), Anchored = true }, rider)
for i, off in { V(0.75, 0.5, 0), V(-0.75, 0.5, 0) } do
	local p = PH.part({ Name = "RiderPart" .. i, Size = V(0.5, 1, 0.5), CFrame = root.CFrame * CFrame.new(off) }, rider)
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, p
	w.Parent = p
	PH.trace(p, "riderPart" .. i)
end
rider.Parent = workspace
local hold
local grip, turned = CFrame.new(0, -2.5, 0), CFrame.new(0, -2.5, -1) * CFrame.Angles(0, math.rad(90), 0)
PH.at(10, function()
	hold = Instance.new("Weld")
	hold.Part0, hold.Part1, hold.C0 = a["Right Arm"], root, grip
	hold.Parent = root
	root.Anchored = false
end)
local steps = { 0, 0.1667, 0.3333, 0.5, 0.6667, 0.8333, 1 }
for i = 0, 6 do PH.at(40 + i, function() hold.C0 = grip:Lerp(turned, steps[i + 1]) end) end
PH.at(70, function() hold.Part0 = b["Left Arm"] end)
PH.trace(root, "rider")
PH.trace(a["Right Arm"], "armA")
PH.run()
