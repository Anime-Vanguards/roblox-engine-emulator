-- physics: frames=120 context=server tags=humanoid,accessory,weld,r6
-- A heavy 2-stud accessory is added to a standing R6 rig with Humanoid:AddAccessory at PH30, welding its handle to the head.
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
local model, h, root = rig("Wearer", V(0, 3, 0))
local head = model:FindFirstChild("Head")
local hat = Instance.new("Attachment")
hat.Name = "HatAttachment"
hat.Position = V(0, 0.5, 0)
hat.Parent = head
watchRig(model, h, "root")
PH.at(30, function()
	local accessory = Instance.new("Accessory")
	local handle = PH.part({ Name = "Handle", Size = V(2, 2, 2), Position = head.Position + V(0, 3, 0), CanCollide = false, CustomPhysicalProperties = PhysicalProperties.new(3, 0.3, 0.5) }, accessory)
	local a = Instance.new("Attachment")
	a.Name = "HatAttachment"
	a.Position = V(1, -1, 0)
	a.Parent = handle
	h:AddAccessory(accessory)
	PH.trace(handle, "handle")
end)

PH.run()
