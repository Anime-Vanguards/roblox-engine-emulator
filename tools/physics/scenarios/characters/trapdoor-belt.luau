-- physics: frames=145 context=server tags=humanoid,r6,freefall,conveyor chaotic studio-version=0.747
-- A trapdoor opens under a standing R6 rider. The rider lands on a metal conveyor and travels with it without walking.

game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new
local CF = CFrame.new

local function block(name, size, cf, anchored)
	return PH.part({ Name = name, Size = size, CFrame = cf, Anchored = anchored or false })
end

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
	h.UseJumpPower, h.JumpPower = true, 50
	h.Parent = model
	model.PrimaryPart = root
	model.Parent = workspace
	return model, h, root
end

local upper = block("Trapdoor", V(10, 0.6, 8), CF(-12, 8, 0), true)
upper.Material = Enum.Material.Wood
local belt = block("Conveyor", V(74, 1, 12), CF(8, -0.5, 0), true)
belt.Material = Enum.Material.Metal
belt.AssemblyLinearVelocity = V(9, 0, 0)
local model, h, root = rig("Rider", V(-12, 11.35, 0))
root:SetNetworkOwner(nil)

local opened, falling = false, false
PH.traceModel(model, "root")
PH.traceHumanoid(h, "humanoid")
PH.watch(h.StateChanged, "state", function(old, new)
	if opened and new == Enum.HumanoidStateType.Freefall then falling = true end
	return old.Name .. " " .. new.Name
end)
PH.watch(h:GetPropertyChangedSignal("FloorMaterial"), "support", function()
	return h.FloorMaterial.Name
end)
PH.at(35, function()
	opened = true
	upper.CanCollide = false
end)
PH.at(145, function()
	PH.note("freefall", if falling then 1 else 0)
	PH.note("metal-support", if h.FloorMaterial == Enum.Material.Metal then 1 else 0)
	PH.note("belt-travel", root.Position.X + 12)
	PH.note("landing-height", root.Position.Y)
end)
PH.run(145)
