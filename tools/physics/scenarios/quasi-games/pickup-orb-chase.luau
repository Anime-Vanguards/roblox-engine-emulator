-- physics: frames=150 context=server tags=quasi-games,align-position,max-velocity,pickup,humanoid,walk,r6
-- An anchored non-colliding ball spawns at a chest, then is unanchored with an AlignPosition (MaxVelocity 500) to the RootAttachment of an R6 rig walking away, and chases it.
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

PH.part({ Name = "Floor", Size = V(200, 1, 200), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
local chest = PH.part({ Name = "Chest", Size = V(3, 2, 2), CFrame = CFrame.new(0, 1, 0), Anchored = true })
local model, h, root = rig("Collector", V(6, 3, 0))
watchRig(model, h, "collector")
PH.at(10, function() h:MoveTo(V(40, 0, 10)) end)
PH.at(30, function()
	local orb = Instance.new("Part")
	orb.Name = "Orb"
	orb.Shape = Enum.PartType.Ball
	orb.Size = V(1.5, 1.5, 1.5)
	orb.Anchored = true
	orb.CanCollide, orb.CanTouch, orb.CanQuery = false, false, false
	orb.Material = Enum.Material.Neon
	orb.Parent = workspace
	orb.Position = chest:GetPivot().Position
	orb.CanQuery = true
	local align = Instance.new("AlignPosition")
	local attachment = Instance.new("Attachment")
	align.Parent = orb
	attachment.Parent = orb
	align.Attachment0 = attachment
	align.Attachment1 = root.RootAttachment
	align.MaxVelocity = 500
	orb.Anchored = false
	orb:SetNetworkOwner(nil)
	PH.trace(orb)
end)

PH.run()
