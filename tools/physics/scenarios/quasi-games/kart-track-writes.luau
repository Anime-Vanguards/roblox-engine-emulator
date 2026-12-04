-- physics: frames=150 context=server tags=quasi-games,kinematic,cframe-write,velocity-write,weld,humanoid,platform-stand,r6
-- An unanchored non-colliding kart body is written onto a hilly circular track every frame (CFrame, the track's velocity, zero spin) with a PlatformStand R6 rider welded on; the step after each write is what the trace sees.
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
local kart = PH.part({ Name = "Kart", Size = V(4, 1.5, 6), CFrame = CFrame.new(30, 2, 0), CanCollide = false })
local model, h, root = rig("Rider", V(30, 4.25, 0))
h.PlatformStand = true
h.EvaluateStateMachine = false
for _, p in model:GetDescendants() do
	if p:IsA("BasePart") then
		p.CanCollide = false
		p.AssemblyLinearVelocity = Vector3.zero
		p.AssemblyAngularVelocity = Vector3.zero
	end
end
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1 = kart, root
weld.Parent = kart
kart:SetNetworkOwner(nil)
PH.trace(kart)
watchRig(model, h, "rider")
local radius, speed = 30, 60
local function pose(t)
	local a = speed / radius * t
	local position = V(radius * math.cos(a), 2 + 1.5 * math.sin(2 * a), radius * math.sin(a))
	local velocity = V(-speed * math.sin(a), 1.5 * 2 * speed / radius * math.cos(2 * a), speed * math.cos(a))
	return CFrame.lookAlong(position, velocity), velocity
end
for frame = 1, 150 do
	PH.at(frame, function()
		local frameCFrame, velocity = pose(frame / 60)
		kart.CFrame = frameCFrame
		kart.AssemblyLinearVelocity = velocity
		kart.AssemblyAngularVelocity = Vector3.zero
	end)
end

PH.run()
