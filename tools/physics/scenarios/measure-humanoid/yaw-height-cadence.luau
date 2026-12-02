-- physics: frames=140 context=server tags=humanoid,rotation,standing,stepping studio-version=0.747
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
local previousGravity = workspace.Gravity
local active = {}

for block, gravity in { 196.2, 24 } do
	local first = 1 + (block - 1) * 70
	local turn = first + 34
	PH.at(first, function()
		workspace.Gravity = gravity
		for i, angle in { 0, 121.75, 122, -121.75, -122, 150 } do
			for j, perturbation in { "none", "hip-before", "hip-at", "vy-at" } do
				local label = "g" .. block .. "-a" .. i .. "-" .. perturbation
				local c = V(i * 42, 32, j * 42)
				local floor = PH.part({ Name = "Floor", Anchored = true, Position = c - V(0, 0.5, 0),
					Size = V(40, 1, 40), Material = Enum.Material.Concrete })
				local h, root, rig = makeRig(label, c + V(0, 3, 0))
				h.AutoRotate, h.WalkSpeed = true, 16
				table.insert(active, { h = h, root = root, rig = rig, floor = floor, label = label,
					angle = angle, perturbation = perturbation })
				PH.trace(root, label)
				PH.traceHumanoid(h, label .. "-h")
				PH.note(label .. "-setup", string.format("%.9g %.9g %s", gravity, angle, perturbation))
			end
		end
	end)
	PH.at(first + 14, function()
		for _, t in active do t.h:Move(-Vector3.zAxis) end
	end)
	PH.at(turn - 1, function()
		for _, t in active do
			if t.perturbation == "hip-before" then t.h.HipHeight += 0.20 end
		end
	end)
	PH.at(turn, function()
		for _, t in active do
			local r, h = t.root, t.h
			local look = r.CFrame.LookVector
			local yaw = math.atan2(-look.X, -look.Z)
			local goal = yaw + math.rad(t.angle)
			if t.perturbation == "hip-at" then
				h.HipHeight += 0.20
			elseif t.perturbation == "vy-at" then
				local v = r.AssemblyLinearVelocity
				r.AssemblyLinearVelocity = V(v.X, -3, v.Z)
			end
			h:Move(V(-math.sin(goal), 0, -math.cos(goal)))
			PH.note(t.label .. "-command", string.format("%.17g %.17g %.17g %.17g %.17g %.17g %.17g",
				yaw, goal, r.Position.Y - 32, r.AssemblyLinearVelocity.Y, r.AssemblyAngularVelocity.Y,
				h.HipHeight, workspace.Gravity))
		end
	end)
	PH.at(first + 68, function()
		for _, t in active do
			t.rig:Destroy()
			t.floor:Destroy()
		end
		table.clear(active)
	end)
end
PH.watch(run.PostSimulation, "dt")
PH.run(140)
workspace.Gravity = previousGravity
