-- physics: frames=120 context=client tags=quasi-games,humanoid,anchored,pivot,stash,clone,motor6d,client
-- A Humanoid character stands on a floor. At PH20 its root is anchored and the model pivoted 512 studs up while an anchored-root, non-colliding copy plays on the floor (cloned at PH22, joint Transforms written each frame, destroyed at PH70). At PH70 the character is pivoted back to its start pose and its root unanchored.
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
local arms = { 0, 0.1663, 0.3254, 0.4702, 0.5945, 0.6928, 0.7608, 0.7956, 0.7956, 0.7608, 0.6928, 0.5945, 0.4702, 0.3254, 0.1663, 0, -0.1663, -0.3254, -0.4702, -0.5945, -0.6928, -0.7608, -0.7956, -0.7956, -0.7608, -0.6928, -0.5945, -0.4702, -0.3254, -0.1663, 0, 0.1663, 0.3254, 0.4702, 0.5945, 0.6928, 0.7608, 0.7956, 0.7956, 0.7608, 0.6928, 0.5945, 0.4702, 0.3254, 0.1663, 0, -0.1663, -0.3254, -0.4702, -0.5945, -0.6928, -0.7608, -0.7956, -0.7956, -0.7608, -0.6928, -0.5945, -0.4702, -0.3254, -0.1663, 0, 0.1663, 0.3254, 0.4702, 0.5945, 0.6928, 0.7608, 0.7956, 0.7956, 0.7608, 0.6928, 0.5945, 0.4702, 0.3254, 0.1663, 0, -0.1663, -0.3254, -0.4702, -0.5945, -0.6928, -0.7608, -0.7956, -0.7956, -0.7608, -0.6928, -0.5945, -0.4702, -0.3254, -0.1663, 0, 0.1663, 0.3254, 0.4702, 0.5945, 0.6928, 0.7608, 0.7956, 0.7956, 0.7608, 0.6928, 0.5945, 0.4702, 0.3254, 0.1663, 0, -0.1663, -0.3254, -0.4702, -0.5945, -0.6928, -0.7608, -0.7956, -0.7956, -0.7608, -0.6928, -0.5945, -0.4702, -0.3254, -0.1663, 0 }
local legs = { 0.2939, 0.3716, 0.433, 0.4755, 0.4973, 0.4973, 0.4755, 0.433, 0.3716, 0.2939, 0.2034, 0.104, 0, -0.104, -0.2034, -0.2939, -0.3716, -0.433, -0.4755, -0.4973, -0.4973, -0.4755, -0.433, -0.3716, -0.2939, -0.2034, -0.104, 0, 0.104, 0.2034, 0.2939, 0.3716, 0.433, 0.4755, 0.4973, 0.4973, 0.4755, 0.433, 0.3716, 0.2939, 0.2034, 0.104, 0, -0.104, -0.2034, -0.2939, -0.3716, -0.433, -0.4755, -0.4973, -0.4973, -0.4755, -0.433, -0.3716, -0.2939, -0.2034, -0.104, 0, 0.104, 0.2034, 0.2939, 0.3716, 0.433, 0.4755, 0.4973, 0.4973, 0.4755, 0.433, 0.3716, 0.2939, 0.2034, 0.104, 0, -0.104, -0.2034, -0.2939, -0.3716, -0.433, -0.4755, -0.4973, -0.4973, -0.4755, -0.433, -0.3716, -0.2939, -0.2034, -0.104, 0, 0.104, 0.2034, 0.2939, 0.3716, 0.433, 0.4755, 0.4973, 0.4973, 0.4755, 0.433, 0.3716, 0.2939, 0.2034, 0.104, 0, -0.104, -0.2034, -0.2939, -0.3716, -0.433, -0.4755, -0.4973, -0.4973, -0.4755, -0.433, -0.3716, -0.2939, -0.2034, -0.104, 0, 0.104, 0.2034, 0.2939 }
-- Lua tables start at 1: frame f reads arms[f + 1]
local function shifted(t) local s = {} for i, v in t do s[i - 1] = v end return s end
arms, legs = shifted(arms), shifted(legs)
PH.part({ Name = "Floor", Size = V(60, 1, 60), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
local char, _ = rig("Character", V(0, 3, 0), false)
for _, p in char:GetChildren() do if p:IsA("BasePart") and (p.Name == "Torso" or p.Name:find("Leg")) then p.CanCollide = true end end
local humanoid = Instance.new("Humanoid")
humanoid.RigType = Enum.HumanoidRigType.R6
humanoid.Parent = char
local root = char.PrimaryPart
local home
PH.at(20, function()
	home = char:GetPivot()
	root.Anchored = true
	char:PivotTo(home + V(0, 512, 0))
end)
local copy, motors
PH.at(22, function()
	copy = char:Clone()
	copy.Name = "Copy"
	for _, p in copy:GetDescendants() do if p:IsA("BasePart") then p.CanCollide = false end end
	copy.PrimaryPart.Anchored = true
	copy.Parent = workspace
	copy:PivotTo(CFrame.new(4, 3, 0))
	motors = {}
	for _, m in copy:GetDescendants() do if m:IsA("Motor6D") then motors[m.Name] = m end end
	PH.trace(copy["Right Arm"], "copyArm")
end)
for f = 23, 69 do
	PH.at(f, function()
		motors["Right Shoulder"].Transform = CFrame.Angles(arms[f], 0, 0)
		motors["Left Shoulder"].Transform = CFrame.Angles(-arms[f], 0, 0)
		motors["Right Hip"].Transform = CFrame.Angles(legs[f], 0, 0)
		motors["Left Hip"].Transform = CFrame.Angles(-legs[f], 0, 0)
	end)
end
PH.at(70, function()
	copy:Destroy()
	char:PivotTo(home)
	root.Anchored = false
end)
PH.traceModel(char, "character")
PH.traceHumanoid(humanoid, "humanoid")
PH.trace(char["Left Leg"], "leg")
PH.run()
