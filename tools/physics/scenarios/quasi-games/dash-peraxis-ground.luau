-- physics: frames=90 context=server tags=quasi-games,humanoid,linear-velocity,per-axis,dash,walk,r6
-- Two R6 rigs, one standing and one walking along z, dash: a World Vector LinearVelocity with PerAxis MaxAxesForce (50000, 50000, 50000) holds (120, 0, 0) for 12 frames and is destroyed.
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

PH.part({ Name = "Floor", Size = V(400, 1, 400), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
for i, walking in { false, true } do
	local z = -10 + 20 * (i - 1)
	local model, h, root = rig(if walking then "Walker" else "Stander", V(0, 3, z))
	watchRig(model, h, if walking then "walker" else "stander")
	if walking then PH.at(5, function() h:MoveTo(V(0, 0, z + 60)) end) end
	local attachment, mover
	PH.at(20, function()
		attachment = Instance.new("Attachment")
		attachment.Name = "DashAttachment"
		attachment.Parent = root
		mover = Instance.new("LinearVelocity")
		mover.Name = "DashVelocity"
		mover.Attachment0 = attachment
		mover.RelativeTo = Enum.ActuatorRelativeTo.World
		mover.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
		mover.ForceLimitMode = Enum.ForceLimitMode.PerAxis
		mover.MaxAxesForce = V(50000, 50000, 50000)
		mover.VectorVelocity = V(120, 0, 0)
		mover.Parent = root
	end)
	PH.at(32, function()
		mover:Destroy()
		attachment:Destroy()
	end)
end

PH.run()
