-- physics: frames=150 context=server tags=quasi-games,humanoid,body-velocity,legacy,fling,r6
-- Three standing R6 rigs each get a BodyVelocity of 150 studs/s in a random upward direction (MaxForce 1e5 per axis, P 1250) at PH10, destroyed at PH40; they fly and land.
local V = Vector3.new

local function rig(name, position)
	local model = Instance.new("Model")
	model.Name = name
	local function limb(label, size, offset, solid)
		return PH.part({ Name = label, Size = size, Position = position + offset, CanCollide = solid }, model)
	end
	local function motor(label, first, second)
		local m = Instance.new("Motor6D")
		m.Name, m.Part0, m.Part1 = label, first, second
		m.C0 = first.CFrame:ToObjectSpace(second.CFrame)
		m.Parent = first
	end
	local root = limb("HumanoidRootPart", V(2, 2, 1), V(0, 0, 0), false)
	root.RootPriority = 127
	local rootAttachment = Instance.new("Attachment")
	rootAttachment.Name = "RootAttachment"
	rootAttachment.Parent = root
	local torso = limb("Torso", V(2, 2, 1), V(0, 0, 0), true)
	motor("RootJoint", root, torso)
	motor("Neck", torso, limb("Head", V(2, 1, 1), V(0, 1.5, 0), true))
	for _, side in { -1, 1 } do
		local prefix = if side < 0 then "Left" else "Right"
		motor(prefix .. " Shoulder", torso, limb(prefix .. " Arm", V(1, 2, 1), V(side * 1.5, 0, 0), false))
		motor(prefix .. " Hip", torso, limb(prefix .. " Leg", V(1, 2, 1), V(side * 0.5, -2, 0), false))
	end
	local h = Instance.new("Humanoid")
	h.RigType = Enum.HumanoidRigType.R6
	h.Parent = model
	model.PrimaryPart = root
	model.Parent = workspace
	return model, h, root, torso
end

local function watchRig(model, h, label)
	PH.traceModel(model, label)
	PH.traceHumanoid(h, label .. "-humanoid")
	PH.watch(h.StateChanged, label .. "-state", function(_, new) return new.Name end)
end

PH.part({ Name = "Floor", Size = V(800, 1, 800), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
local directions = { V(0.1338, 0.9697, -0.2046), V(0.1829, 0.8189, 0.544), V(-0.3641, 0.7023, 0.6117) }
for i, direction in directions do
	local model, h, root = rig("Flung" .. i, V(-24 + 24 * (i - 1), 3, 0))
	watchRig(model, h, "flung" .. i)
	local mover
	PH.at(10, function()
		mover = Instance.new("BodyVelocity")
		mover.Velocity = direction * 150
		mover.MaxForce = V(1e5, 1e5, 1e5)
		mover.P = 1250
		mover.Parent = root
	end)
	PH.at(40, function() mover:Destroy() end)
end

PH.run()
