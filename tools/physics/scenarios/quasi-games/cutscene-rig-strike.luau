-- physics: frames=180 context=server tags=quasi-game,cutscene,motor6d,transform,impulse,debris,ragdoll
-- Cutscene beat with physics on: an attacker rig on an anchored root winds up through Motor6D.Transform, a standing target rig takes an impulse at PH60 while ten debris chips burst from the hit point, and at PH100 the attacker's joints are destroyed so its limbs drop. Rigs are Humanoid-free part models, as cutscene rigs often are.
local V = Vector3.new

PH.part({ Name = "Floor", Size = V(80, 2, 40), Position = V(0, -1, 0), Anchored = true })

local function rig(name, position, anchoredRoot)
	local model = Instance.new("Model")
	model.Name = name
	local motors = {}
	local function limb(label, size, offset, solid)
		return PH.part({ Name = label, Size = size, Position = position + offset, CanCollide = solid }, model)
	end
	local function motor(label, first, second)
		local m = Instance.new("Motor6D")
		m.Name, m.Part0, m.Part1 = label, first, second
		m.C0 = first.CFrame:ToObjectSpace(second.CFrame)
		m.Parent = first
		motors[label] = m
	end
	local root = limb("Root", V(2, 2, 1), V(0, 0, 0), false)
	root.Anchored = anchoredRoot
	local torso = limb("Torso", V(2, 2, 1), V(0, 0, 0), true)
	motor("RootJoint", root, torso)
	motor("Neck", torso, limb("Head", V(2, 1, 1), V(0, 1.5, 0), true))
	for _, side in { -1, 1 } do
		local prefix = if side < 0 then "Left" else "Right"
		motor(prefix .. " Shoulder", torso, limb(prefix .. " Arm", V(1, 2, 1), V(side * 1.5, 0, 0), true))
		motor(prefix .. " Hip", torso, limb(prefix .. " Leg", V(1, 2, 1), V(side * 0.5, -2, 0), true))
	end
	model.PrimaryPart = root
	model.Parent = workspace
	return model, motors, root, torso
end

local attacker, attackerMotors = rig("Attacker", V(-4, 3, 0), true)
local target, _, targetRoot = rig("Target", V(2, 3, 0), false)
PH.traceModel(attacker, "Attacker")
PH.traceModel(target, "Target")

-- Wind-up and swing of the right arm and a torso twist, written every frame like an animation track.
local shoulder, rootJoint = attackerMotors["Right Shoulder"], attackerMotors.RootJoint
for f = 10, 60 do
	PH.at(f, function()
		local t = (f - 10) / 50
		local swing = if t < 0.7 then -math.rad(120) * (t / 0.7) else -math.rad(120) + math.rad(200) * ((t - 0.7) / 0.3)
		shoulder.Transform = CFrame.Angles(swing, 0, 0)
		rootJoint.Transform = CFrame.Angles(0, math.rad(30) * math.sin(t * math.pi), 0)
	end)
end

PH.at(60, function()
	targetRoot:ApplyImpulse(V(220, 90, 0))
	targetRoot:ApplyAngularImpulse(V(0, 0, -40))
	for k = 1, 10 do
		local a = (k - 1) * math.pi / 5
		local chip = PH.part({ Name = "Chip" .. k, Size = V(0.4, 0.4, 0.4), CFrame = CFrame.new(0.5, 3 + 0.2 * (k % 3), 0) * CFrame.Angles(a, a, 0) })
		chip.AssemblyLinearVelocity = V(10 + 4 * math.cos(a), 14 + 3 * (k % 4), 9 * math.sin(a))
		PH.trace(chip)
	end
end)

PH.at(100, function()
	for _, m in attackerMotors do m:Destroy() end
end)

PH.run()
