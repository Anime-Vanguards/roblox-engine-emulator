-- physics: frames=725 context=client tags=humanoid,sleep,anchoring,weld studio-version=0.747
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
PH.part({ Name = "Floor", Anchored = true, Size = V(48, 1, 48), Position = V(0, 31.5, 0),
	Material = Enum.Material.Concrete })
local characters = 0
for _, p in game:GetService("Players"):GetPlayers() do
	if p.Character and p.Character:IsDescendantOf(workspace) then characters += 1 end
end
PH.note("characters", characters)
PH.note("initial-count", workspace:GetNumAwakeParts())
local configurations = {
	{ "bare", 0, 1 }, { "one-visual", 1, 1 }, { "two-visuals", 2, 1 },
	{ "two-controllers-bare", 0, 2 }, { "two-controllers-visuals", 2, 2 },
}
local active
local function read(phase)
	if not active then
		PH.note("awake", "empty " .. phase .. " " .. workspace:GetNumAwakeParts())
		return
	end
	local a = active
	local linked, bodies, controllers, roots = 0, 0, 0, 0
	for _, child in a.model:GetChildren() do
		if child:IsA("BasePart") then
			bodies += 1
			if child.AssemblyRootPart == a.root then linked += 1 end
		elseif child:IsA("Humanoid") then
			controllers += 1
			if child.RootPart == a.root then roots += 1 end
		end
	end
	local second = a.second
	PH.note("awake", string.format("%s %s %d %d %d %d %d %s %s %s %s %s %.9g %.9g %.9g",
		a.label, phase, workspace:GetNumAwakeParts(), bodies, linked, controllers, roots,
		tostring(a.root.Anchored), a.h:GetState().Name, a.h.FloorMaterial.Name,
		if second then second:GetState().Name else "-", if second then second.FloorMaterial.Name else "-",
		a.root.Position.Y, a.root.AssemblyLinearVelocity.Magnitude, a.root.AssemblyAngularVelocity.Magnitude))
end

for i, config in configurations do
	local first = (i - 1) * 145
	PH.at(first + 1, function()
		read("before-entry")
		local h, root, model = makeRig(config[1], V(0, 35, 0))
		local second
		if config[3] == 2 then
			second = Instance.new("Humanoid")
			second.Name, second.RigType, second.Parent = "SecondHumanoid", Enum.HumanoidRigType.R6, model
		end
		for j = 1, config[2] do
			local visual = PH.part({ Name = "Visual" .. j, Size = Vector3.one * 0.25,
				Position = root.Position + V(if j == 1 then 2.5 else -2.5, 0, 0),
				CanCollide = false, CanTouch = false, Massless = true, RootPriority = -127 }, model)
			visual.CanQuery = false
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1, weld.Parent = root, visual, root
		end
		active = { label = config[1], model = model, h = h, root = root, second = second }
		read("entered")
	end)
	PH.at(first + 105, function()
		read("before-anchor")
		active.root.Anchored = true
		read("anchor-inline")
	end)
	PH.at(first + 114, function()
		read("before-release")
		active.root.Anchored = false
		read("release-inline")
		if run:IsServer() then active.root:SetNetworkOwner(nil) end
	end)
	if config[3] == 2 then
		PH.at(first + 128, function()
			read("before-primary-removal")
			active.h.Parent = nil
			read("removed-primary-inline")
		end)
	end
	PH.at(first + 142, function()
		read("before-destroy")
		local a = active
		if a.second then a.h:Destroy() end
		a.model:Destroy()
		active = nil
		read("destroyed-inline")
	end)
end
local selected = { [1] = true, [50] = true, [100] = true, [104] = true, [105] = true, [106] = true,
	[113] = true, [114] = true, [115] = true, [116] = true, [127] = true, [128] = true,
	[129] = true, [140] = true, [142] = true, [143] = true }
local post = run.PostSimulation:Connect(function()
	if selected[(PH.frame() - 1) % 145 + 1] then read("post") end
end)
PH.watch(run.PostSimulation, "dt")
PH.run(725)
post:Disconnect()
