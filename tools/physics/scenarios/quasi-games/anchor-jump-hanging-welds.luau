-- physics: frames=90 context=client tags=quasi-games,bulk-move,anchored,weldconstraint,rigidconstraint,massless,motor6d,client
-- Three anchored blocks carry unanchored, massless, non-colliding aura parts on WeldConstraints, one also a part held by a RigidConstraint between attachments, and a rig on an anchored root carries Motor6D limbs. One workspace:BulkMoveTo of only the anchored parts jumps everything 150 studs at PH20 and back up and over at PH50; the hanging parts must follow through their joints.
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
local anchors, homes = {}, {}
local traced = {}
for i = 1, 3 do
	local base = PH.part({ Name = "Anchor" .. i, Size = V(2, 2, 2), CFrame = CFrame.new(i * 8, 6, 0), Anchored = true, CanCollide = false })
	table.insert(anchors, base)
	for j = 1, 2 do
		local aura = PH.part({ Name = "Aura" .. i .. j, Size = V(1, 3, 1), CFrame = base.CFrame * CFrame.new(j == 1 and -1.6 or 1.6, 0.5, 0) * CFrame.Angles(0, 0, math.rad(j == 1 and 20 or -20)), Massless = true, CanCollide = false })
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = base, aura
		w.Parent = aura
		table.insert(traced, aura)
	end
	if i == 2 then
		local held = PH.part({ Name = "Held", Size = V(1, 1, 1), CFrame = base.CFrame * CFrame.new(0, -2, 0), CanCollide = false })
		local a0 = Instance.new("Attachment", base)
		a0.CFrame = CFrame.new(0, -1, 0)
		local a1 = Instance.new("Attachment", held)
		a1.CFrame = CFrame.new(0, 1, 0)
		local c = Instance.new("RigidConstraint")
		c.Attachment0, c.Attachment1 = a0, a1
		c.Parent = held
		table.insert(traced, held)
	end
end
local r = rig("Rig", V(-6, 6, 0), true)
table.insert(anchors, r.PrimaryPart)
table.insert(traced, r["Right Arm"])
table.insert(traced, r["Left Leg"])
local function jump(offset)
	local targets = {}
	for _, p in anchors do table.insert(targets, p.CFrame + offset) end
	workspace:BulkMoveTo(anchors, targets, Enum.BulkMoveMode.FireCFrameChanged)
end
PH.at(20, function() jump(V(150, 0, 0)) end)
PH.at(50, function() jump(V(-100, 60, 30)) end)
for _, p in traced do PH.trace(p) end
PH.run()
