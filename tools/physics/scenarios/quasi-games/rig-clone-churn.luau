-- physics: frames=180 context=client tags=quasi-games,clone,destroy,motor6d,transform,anchored,churn,debris,client
-- An anchored-root rig animates (joint Transforms each frame). From PH20 to PH35 it is cloned once per frame (unanchored Motor6D limbs included) and each clone is destroyed three frames later. From PH40 to PH170 a small unanchored, non-colliding effect part is cloned every two or three frames at the hand with a velocity write and destroyed twelve frames later.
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
local arms = { 0, 0.1563, 0.3078, 0.45, 0.5785, 0.6894, 0.7794, 0.8457, 0.8863, 0.9, 0.8863, 0.8457, 0.7794, 0.6894, 0.5785, 0.45, 0.3078, 0.1563, 0, -0.1563, -0.3078, -0.45, -0.5785, -0.6894, -0.7794, -0.8457, -0.8863, -0.9, -0.8863, -0.8457, -0.7794, -0.6894, -0.5785, -0.45, -0.3078, -0.1563, 0, 0.1563, 0.3078, 0.45, 0.5785, 0.6894, 0.7794, 0.8457, 0.8863, 0.9, 0.8863, 0.8457, 0.7794, 0.6894, 0.5785, 0.45, 0.3078, 0.1563, 0, -0.1563, -0.3078, -0.45, -0.5785, -0.6894, -0.7794, -0.8457, -0.8863, -0.9, -0.8863, -0.8457, -0.7794, -0.6894, -0.5785, -0.45, -0.3078, -0.1563, 0, 0.1563, 0.3078, 0.45, 0.5785, 0.6894, 0.7794, 0.8457, 0.8863, 0.9, 0.8863, 0.8457, 0.7794, 0.6894, 0.5785, 0.45, 0.3078, 0.1563, 0, -0.1563, -0.3078, -0.45, -0.5785, -0.6894, -0.7794, -0.8457, -0.8863, -0.9, -0.8863, -0.8457, -0.7794, -0.6894, -0.5785, -0.45, -0.3078, -0.1563, 0, 0.1563, 0.3078, 0.45, 0.5785, 0.6894, 0.7794, 0.8457, 0.8863, 0.9, 0.8863, 0.8457, 0.7794, 0.6894, 0.5785, 0.45, 0.3078, 0.1563, 0, -0.1563, -0.3078, -0.45, -0.5785, -0.6894, -0.7794, -0.8457, -0.8863, -0.9, -0.8863, -0.8457, -0.7794, -0.6894, -0.5785, -0.45, -0.3078, -0.1563, 0, 0.1563, 0.3078, 0.45, 0.5785, 0.6894, 0.7794, 0.8457, 0.8863, 0.9, 0.8863, 0.8457, 0.7794, 0.6894, 0.5785, 0.45, 0.3078, 0.1563, 0, -0.1563, -0.3078, -0.45, -0.5785, -0.6894, -0.7794, -0.8457, -0.8863, -0.9, -0.8863, -0.8457, -0.7794, -0.6894, -0.5785, -0.45, -0.3078, -0.1563, 0 }
local legs = { 0.2, 0.2571, 0.3064, 0.3464, 0.3759, 0.3939, 0.4, 0.3939, 0.3759, 0.3464, 0.3064, 0.2571, 0.2, 0.1368, 0.0695, 0, -0.0695, -0.1368, -0.2, -0.2571, -0.3064, -0.3464, -0.3759, -0.3939, -0.4, -0.3939, -0.3759, -0.3464, -0.3064, -0.2571, -0.2, -0.1368, -0.0695, 0, 0.0695, 0.1368, 0.2, 0.2571, 0.3064, 0.3464, 0.3759, 0.3939, 0.4, 0.3939, 0.3759, 0.3464, 0.3064, 0.2571, 0.2, 0.1368, 0.0695, 0, -0.0695, -0.1368, -0.2, -0.2571, -0.3064, -0.3464, -0.3759, -0.3939, -0.4, -0.3939, -0.3759, -0.3464, -0.3064, -0.2571, -0.2, -0.1368, -0.0695, 0, 0.0695, 0.1368, 0.2, 0.2571, 0.3064, 0.3464, 0.3759, 0.3939, 0.4, 0.3939, 0.3759, 0.3464, 0.3064, 0.2571, 0.2, 0.1368, 0.0695, 0, -0.0695, -0.1368, -0.2, -0.2571, -0.3064, -0.3464, -0.3759, -0.3939, -0.4, -0.3939, -0.3759, -0.3464, -0.3064, -0.2571, -0.2, -0.1368, -0.0695, 0, 0.0695, 0.1368, 0.2, 0.2571, 0.3064, 0.3464, 0.3759, 0.3939, 0.4, 0.3939, 0.3759, 0.3464, 0.3064, 0.2571, 0.2, 0.1368, 0.0695, 0, -0.0695, -0.1368, -0.2, -0.2571, -0.3064, -0.3464, -0.3759, -0.3939, -0.4, -0.3939, -0.3759, -0.3464, -0.3064, -0.2571, -0.2, -0.1368, -0.0695, 0, 0.0695, 0.1368, 0.2, 0.2571, 0.3064, 0.3464, 0.3759, 0.3939, 0.4, 0.3939, 0.3759, 0.3464, 0.3064, 0.2571, 0.2, 0.1368, 0.0695, 0, -0.0695, -0.1368, -0.2, -0.2571, -0.3064, -0.3464, -0.3759, -0.3939, -0.4, -0.3939, -0.3759, -0.3464, -0.3064, -0.2571, -0.2, -0.1368, -0.0695, 0, 0.0695, 0.1368, 0.2 }
-- Lua tables start at 1: frame f reads arms[f + 1]
local function shifted(t) local s = {} for i, v in t do s[i - 1] = v end return s end
arms, legs = shifted(arms), shifted(legs)
PH.part({ Name = "Floor", Size = V(80, 1, 80), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
local r, m = rig("Rig", V(0, 3, 0), true)
animate(m, 1, 180, arms, legs)
local effect = Instance.new("Part")
effect.Name = "Effect"
effect.Size = V(0.6, 0.6, 0.6)
effect.CanCollide, effect.CanTouch = false, false
for i = 0, 15 do
	PH.at(20 + i, function()
		local c = r:Clone()
		c.Name = "Clone" .. i
		c.Parent = workspace
		c:PivotTo(r:GetPivot() * CFrame.new(-3 - 0.5 * i, 0, 0))
		if i == 0 or i == 15 then PH.trace(c["Right Arm"], "cloneArm" .. i) end
		PH.at(23 + i, function() c:Destroy() end)
	end)
end
local f, n = 40, 0
while f <= 170 do
	local k, at = n, f
	PH.at(at, function()
		local e = effect:Clone()
		e.CFrame = r["Right Arm"].CFrame * CFrame.new(0, -1.2, 0)
		e.Parent = workspace
		e.AssemblyLinearVelocity = V(14, 10, (k % 3 - 1) * 6)
		if k % 10 == 0 then PH.trace(e, "effect" .. k) end
		PH.at(at + 12, function() e:Destroy() end)
	end)
	n += 1
	f += if n % 2 == 0 then 2 else 3
end
PH.trace(r["Right Arm"], "arm")
PH.run()
