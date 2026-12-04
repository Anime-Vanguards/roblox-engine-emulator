-- physics: frames=150 context=server tags=humanoid,align-orientation,walk,r6
-- An R6 rig with AutoRotate off walks along x while a OneAttachment AlignOrientation on its root holds it facing 90 degrees to the side.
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
	return model, h, root, torso
end

local function watchRig(model, h, label)
	PH.traceModel(model, label)
	PH.traceHumanoid(h, label .. "-humanoid")
	PH.watch(h.StateChanged, label .. "-state", function(_, new) return new.Name end)
end

PH.part({ Name = "Floor", Size = V(200, 1, 60), CFrame = CFrame.new(30, -0.5, 0), Anchored = true })
local model, h, root = rig("Strafer", V(0, 3, 0))
h.AutoRotate = false
local attachment = Instance.new("Attachment", root)
local gyro = Instance.new("AlignOrientation")
gyro.Mode = Enum.OrientationAlignmentMode.OneAttachment
gyro.Attachment0 = attachment
gyro.MaxTorque = math.huge
gyro.Responsiveness = 30
gyro.CFrame = CFrame.Angles(0, math.pi / 2, 0)
gyro.Parent = root
watchRig(model, h, "root")
PH.at(20, function() h:MoveTo(V(30, 0, 0)) end)

PH.run()
