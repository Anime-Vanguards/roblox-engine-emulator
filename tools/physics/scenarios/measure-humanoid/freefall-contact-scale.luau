-- physics: frames=342 context=server tags=humanoid,freefall,contact studio-version=0.747
local V = Vector3.new

local function makeRig(name, position)
	local m = Instance.new("Model")
	m.Name = name
	local function limb(label, size, offset, parent, joint)
		local part = PH.part({ Name = label, Size = size, Position = position + offset,
			CanCollide = label == "Torso" or label == "Head",
			TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, m)
		if parent then
			local motor = Instance.new("Motor6D")
			motor.Name, motor.Part0, motor.Part1 = joint, parent, part
			motor.C0 = parent.CFrame:ToObjectSpace(part.CFrame)
			motor.Parent = parent
		end
		return part
	end
	local root = limb("HumanoidRootPart", V(2, 2, 1), Vector3.zero)
	root.RootPriority = 127
	local torso = limb("Torso", V(2, 2, 1), Vector3.zero, root, "RootJoint")
	limb("Head", V(2, 1, 1), V(0, 1.5, 0), torso, "Neck")
	for _, sign in { -1, 1 } do
		local side = if sign < 0 then "Left" else "Right"
		limb(side .. " Arm", V(1, 2, 1), V(sign * 1.5, 0, 0), torso, side .. " Shoulder")
		limb(side .. " Leg", V(1, 2, 1), V(sign * 0.5, -2, 0), torso, side .. " Hip")
	end
	m.PrimaryPart = root
	local h = Instance.new("Humanoid")
	h.RigType = Enum.HumanoidRigType.R6
	h.Parent = m
	m.Parent = workspace
	if game:GetService("RunService"):IsServer() then root:SetNetworkOwner(nil) end
	return h, root, m
end

local run = game:GetService("RunService")
local originalGravity = workspace.Gravity
local settings = {
	{ "standard", 1, 2, 1, 1, true }, { "half-density", 0.5, 2, 1, 1, true },
	{ "double-density", 2, 2, 1, 1, true }, { "heavy-torso", 1, 2, 1, 2, true },
	{ "narrow-torso", 1, 1, 1, 1, true }, { "wide-torso", 1, 4, 1, 1, true },
	{ "deep-torso", 1, 2, 2, 1, true }, { "shallow-torso", 1, 2, 0.5, 1, true },
	{ "passive", 1, 2, 1, 1, false },
}
local lanes = {}
for k, gravity in { 98.1, 196.2, 392.4 } do
	local first = (k - 1) * 114 + 1
	PH.at(first, function()
		workspace.Gravity = gravity
		for i, config in settings do
			local label = "g" .. k .. "-" .. config[1]
			local c = V((i - 1) * 90, 20, 0)
			local catch = PH.part({ Name = "Catch", Anchored = true, Size = V(80, 1, 100),
				Position = c - V(0, 0.5, 0), Material = Enum.Material.Brick,
				CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0, 100, 100) })
			local deck = PH.part({ Name = "Deck", Anchored = true, Size = V(16, 1, 16),
				Position = c + V(0, 11.5, 0), Material = Enum.Material.Concrete })
			local h, root, rig = makeRig(label, c + V(0, 15, 0))
			local torso = rig.Torso
			torso.Size = V(config[3], 2, config[4])
			for _, part in rig:GetChildren() do
				if part:IsA("BasePart") then
					local rho = 0.7 * config[2]
					-- The width and depth variants keep the original torso and assembly masses.
					if part == torso then rho *= config[5] * 2 / (config[3] * config[4]) end
					part.CustomPhysicalProperties = PhysicalProperties.new(rho, 0, 0, 100, 100)
				end
			end
			PH.trace(root, label)
			PH.trace(torso, label .. "-torso")
			PH.traceHumanoid(h, label .. "-h")
			table.insert(lanes, { name = label, h = h, root = root, rig = rig, torso = torso,
				catch = catch, deck = deck, evaluated = config[6] })
		end
	end)
	PH.at(first + 16, function()
		for _, t in lanes do
			PH.note(t.name .. "-inputs", string.format("%.9g %.9g %.9g %.9g %.9g %.9g %.9g",
				workspace.Gravity, t.root.AssemblyMass, t.torso:GetMass(), t.torso.Size.X, t.torso.Size.Z,
				t.torso.CurrentPhysicalProperties.Friction, t.catch.CurrentPhysicalProperties.Friction))
			t.h:SetStateEnabled(Enum.HumanoidStateType.Landed, false)
			t.h.EvaluateStateMachine = t.evaluated
		end
	end)
	PH.at(first + 20, function()
		for _, t in lanes do t.deck:Destroy() end
	end)
	PH.at(first + 112, function()
		for _, t in lanes do
			t.rig:Destroy()
			t.catch:Destroy()
		end
		table.clear(lanes)
	end)
end
PH.watch(run.PostSimulation, "dt")
PH.run(342)
workspace.Gravity = originalGravity
