-- physics: frames=120 context=server tags=humanoid,spring,r6 studio-version=0.747
-- An R6 rig standing on an unanchored 4x1x4 block on the baseplate, and on the same block held up by a SpringConstraint,
-- beside both blocks with no rig (HUMANOID-O: whether the Humanoid's support pushes a free floor that is not its own part
-- down; a reaction shows as the sprung block sagging below its control).
game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new
local CF = CFrame.new

PH.part({ Name = "Floor", Size = V(200, 1, 200), CFrame = CF(0, -0.5, 0), Anchored = true })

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
	return h, root
end

local function lane(name, z, sprung, rider)
	local blockY = if sprung then 6 else 0.5
	local block = PH.part({ Name = name .. "-block", Size = V(4, 1, 4), CFrame = CF(0, blockY, z) })
	PH.trace(block, name .. "-block")
	if sprung then
		local base = PH.part({ Name = name .. "-base", Size = V(4, 1, 4), CFrame = CF(0, 0.5, z), Anchored = true, CanCollide = false })
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = base, block
		local spring = Instance.new("SpringConstraint")
		spring.Attachment0, spring.Attachment1 = a0, a1
		spring.Stiffness, spring.Damping, spring.FreeLength = 4000, 200, 5.5
		spring.Parent = block
	end
	if rider then
		local h, root = rig(name .. "-rig", V(0, blockY + 0.5 + 3, z))
		PH.trace(root, name)
		PH.watch(h.StateChanged, name .. "-state")
	end
end

lane("crate", -30, false, true)
lane("crate-ctrl", -10, false, false)
lane("spring", 10, true, true)
lane("spring-ctrl", 30, true, false)

PH.watch(game:GetService("RunService").PostSimulation, "dt")
PH.run(120)
