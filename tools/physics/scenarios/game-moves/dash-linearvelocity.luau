-- physics: frames=120 context=server tags=humanoid,linear-velocity,dash,r6
-- A standing R6 rig dashes: a World-relative Vector LinearVelocity with unlimited force drives its root at 40 studs/s for 15 frames, then is destroyed.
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
	return model, h, root
end

PH.part({ Name = "Floor", Size = V(200, 1, 40), CFrame = CFrame.new(40, -0.5, 0), Anchored = true })
local model, h, root = rig("Dasher", V(0, 3, 0))
PH.traceModel(model, "root")
PH.traceHumanoid(h, "humanoid")
PH.watch(h.StateChanged, "state", function(_, new) return new.Name end)

local mover
PH.at(30, function()
	local attachment = Instance.new("Attachment", root)
	mover = Instance.new("LinearVelocity")
	mover.Attachment0 = attachment
	mover.RelativeTo = Enum.ActuatorRelativeTo.World
	mover.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	mover.MaxForce = math.huge
	mover.VectorVelocity = V(40, 0, 0)
	mover.Parent = root
end)
PH.at(45, function() mover:Destroy() end)

PH.run()
