-- physics: frames=80 context=server tags=humanoid,death,contact studio-version=0.747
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

local parts = { "HumanoidRootPart", "Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
local function floor(z)
	PH.part({ Name = "Floor", Anchored = true, Position = V(0, 31.5, z), Size = V(12, 1, 10),
		Material = Enum.Material.Concrete })
end

local function sole(part)
	local cf, s = part.CFrame, part.Size / 2
	return cf.Y - math.abs(cf.RightVector.Y) * s.X - math.abs(cf.UpVector.Y) * s.Y
		- math.abs(cf.LookVector.Y) * s.Z - 32
end

local function note(label, stage, model)
	local root = model.HumanoidRootPart
	local v, w, mask = root.AssemblyLinearVelocity, root.AssemblyAngularVelocity, {}
	for i, name in parts do mask[i] = if model[name].CanCollide then "1" else "0" end
	PH.note(label, string.format("%s %s %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g",
		stage, table.concat(mask), sole(model["Left Leg"]), sole(model["Right Leg"]),
		v.X, v.Y, v.Z, w.X, w.Y, w.Z, root.AssemblyMass))
end

local state = Enum.HumanoidStateType
local rs = game:GetService("RunService")
for index, yaw in { 0, math.pi / 2 } do
	local z = index * 48
	local name = if yaw == 0 then "forward" else "sideways"
	floor(z)
	local h, root, rig = makeRig(name .. "-dead", V(0, 35, z))
	rig:PivotTo(CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0))
	h.WalkSpeed, h.BreakJointsOnDeath = 0, false
	PH.trace(root, name .. "-dead")
	PH.traceHumanoid(h, name .. "-dead-h")
	PH.watch(h.Running, name .. "-dead-running")
	local controls = {}
	for i, follow in { false, true } do
		local offset = V(0, 0, i * 12)
		local clone = rig:Clone()
		clone.Name = name .. (if follow then "-passive-follow" else "-passive-once")
		clone:FindFirstChildOfClass("Humanoid"):Destroy()
		floor(z + offset.Z)
		clone:PivotTo(CFrame.new(offset) * rig:GetPivot())
		clone.Parent = workspace
		local r = clone.HumanoidRootPart
		r:SetNetworkOwner(nil)
		local a = Instance.new("Attachment")
		a.Parent = r
		local force = Instance.new("VectorForce")
		force.Attachment0, force.RelativeTo, force.ApplyAtCenterOfMass = a, Enum.ActuatorRelativeTo.World, true
		force.Force = V(0, workspace.Gravity * r.AssemblyMass, 0)
		force.Parent = r
		PH.trace(r, clone.Name)
		table.insert(controls, { rig = clone, root = r, offset = offset, force = force, follow = follow })
	end

	local started = false
	local signal = h.StateChanged:Connect(function(_, after)
		if after ~= state.Dead and (not started or after ~= state.Running) then return end
		local first = not started and after == state.Dead
		if first then started = true end
		note(name .. "-dead", after.Name, rig)
		for _, t in controls do
			if first then
				-- The clone is unanchored throughout. Match the last living pose and remove its gravity compensation.
				t.rig:PivotTo(CFrame.new(t.offset) * rig:GetPivot())
				t.root.AssemblyLinearVelocity = root.AssemblyLinearVelocity
				t.root.AssemblyAngularVelocity = root.AssemblyAngularVelocity
				t.force.Enabled = false
				note(t.rig.Name, "before-mask", t.rig)
			end
			if first or t.follow then
				for _, part in parts do t.rig[part].CanCollide = rig[part].CanCollide end
				note(t.rig.Name, after.Name, t.rig)
			end
		end
	end)
	PH.at(49, function()
		note(name .. "-dead", "before-health", rig)
		h.Health = 0
	end)
	PH.at(51, function()
		h.Jump = true
		h:ChangeState(state.Running)
	end)
	for _, frame in { 48, 50, 51, 52, 53, 55, 60, 75 } do
		PH.at(frame, function()
			note(name .. "-dead", "sample", rig)
			for _, t in controls do note(t.rig.Name, "sample", t.rig) end
		end)
	end
	PH.at(79, function() signal:Disconnect() end)
end

PH.watch(rs.PostSimulation, "dt")
PH.run(80)
