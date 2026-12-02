-- physics: frames=292 context=server tags=humanoid,climbing,contact studio-version=0.747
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
local states = Enum.HumanoidStateType
local targets = {
	"narrow", "wide", "narrow-tall", "narrow-wide-face", "closed", "upper-only",
	"single-top", "buried-gap", "buried-closed", "rungs",
}
local poses = { { 0.48, 0 }, { 0.55, 0 }, { 0.72, 0 }, { 0.48, math.rad(4.25) } }
local heights = { -0.5, 0, 0.25, 0.5, 0.75, 0.9, 0.95, 0.975, 1, 1.025, 1.05, 1.075, 1.10,
	1.125, 1.15, 1.20, 1.25, 1.50, 1.75 }
local lanes = {}
local function block(parent, name)
	return PH.part({ Name = name, Anchored = true, Size = Vector3.one,
		TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, parent)
end
local function shape(t, offset)
	local width = if t.kind == "narrow-wide-face" or t.kind == "rungs" then 4 else 1
	local depth = if t.kind == "rungs" then 0.6 else 2
	local function set(part, bottom, top)
		part.Size = V(width, top - bottom, depth)
		part.Position = V(t.x, 35 + (bottom + top) / 2, -depth / 2)
		part.Parent = t.obstacle
	end
	local low, high = t.lower, t.upper
	if t.kind == "rungs" then
		set(t.footRung, -2.975, -2.625)
		set(low, -0.975, -0.625)
		set(high, 1.025, 1.375)
	elseif t.kind == "single-top" then
		set(low, -2.5, offset)
		high.Parent = nil
	elseif t.kind == "buried-gap" or t.kind == "buried-closed" then
		set(low, -2.5, -1.60)
		set(high, if t.kind == "buried-gap" then -1.50 else -1.60, offset)
	else
		local gap = if t.kind == "wide" then 0.10 elseif t.kind == "closed" then 0 else 0.02
		if t.kind == "upper-only" then low.Parent = nil else set(low, -1, offset) end
		set(high, offset + gap, if t.kind == "narrow-tall" then 3.10 else 2.10)
	end
end

local function place(t, distance, yaw)
	local pose = CFrame.new(t.x, 35, distance) * CFrame.Angles(0, yaw, 0)
	t.position.Position, t.orientation.CFrame = pose:PointToWorldSpace(t.center), pose.Rotation
	t.model:PivotTo(pose)
	t.root.AssemblyLinearVelocity, t.root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	t.h:Move(-Vector3.zAxis)
end
for _, kind in targets do
	for j, pose in poses do
		local x = (#lanes + 1) * 12
		local label = kind .. "-" .. j
		PH.part({ Name = "Floor", Anchored = true, Size = V(10, 1, 20),
			Position = V(x, 31.5, 0), Material = Enum.Material.Concrete })
		local obstacle = Instance.new("Model")
		obstacle.Name, obstacle.Parent = "Obstacle", workspace
		local h, root, rig = makeRig(label, V(x, 35, 3))
		h.AutoRotate = false
		local center = root.CFrame:PointToObjectSpace(root.AssemblyCenterOfMass)
		local a = Instance.new("Attachment")
		a.Position, a.Parent = center, root
		local p = Instance.new("AlignPosition")
		p.Mode, p.Attachment0 = Enum.PositionAlignmentMode.OneAttachment, a
		p.ApplyAtCenterOfMass, p.RigidityEnabled = true, true
		p.Position, p.Parent = a.WorldPosition, root
		local o = Instance.new("AlignOrientation")
		o.Mode, o.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, a
		o.RigidityEnabled, o.CFrame, o.Parent = true, CFrame.identity, root
		local t = { kind = kind, label = label, x = x, distance = pose[1], yaw = pose[2], obstacle = obstacle,
			lower = block(obstacle, "Lower"), upper = block(obstacle, "Upper"), h = h, root = root,
			model = rig, center = center, position = p, orientation = o, first = -1, entries = 0, counting = false }
		if kind == "rungs" then t.footRung = block(obstacle, "FootRung") end
		shape(t, 0)
		t.connection = h.StateChanged:Connect(function(_, state)
			if t.counting and state == states.Climbing then
				t.entries += 1
				if t.first == -1 then t.first = PH.frame() end
			end
		end)
		table.insert(lanes, t)
	end
	run.Heartbeat:Wait()
end

local function report(t, height, elapsed)
	local contacts = 0
	for _, part in { t.model.Torso, t.model.Head } do
		for _, other in part:GetTouchingParts() do
			if other.Parent == t.obstacle then contacts += 1 end
		end
	end
	PH.note(t.label, string.format("%.4f %d %d %d %s %s %.9g %.9g %.9g %.9g %d",
		height, elapsed, t.entries, t.first, t.h:GetState().Name, t.h.FloorMaterial.Name,
		t.root.Position.Z, t.root.Position.Y - 35, t.root.CFrame.LookVector.Z, t.root.CFrame.LookVector.Y, contacts))
end
for i, height in heights do
	local first = 8 + (i - 1) * 15
	PH.at(first, function()
		for _, t in lanes do
			t.counting = false
			place(t, 3, 0)
			shape(t, height)
			t.h:ChangeState(states.Running)
		end
	end)
	PH.at(first + 5, function()
		for _, t in lanes do
			t.first, t.entries, t.counting = -1, 0, true
			place(t, t.distance, t.yaw)
		end
	end)
	for _, elapsed in { 1, 3, 8, 9 } do
		PH.at(first + 5 + elapsed, function()
			for _, t in lanes do report(t, height, elapsed) end
		end)
	end
end

-- Keep an unconstrained approach with the same outer top as the held narrow and wide slots.
for i, gap in { 0, 0.02, 0.10 } do
	local x = -i * 12
	PH.part({ Name = "Floor", Anchored = true, Size = V(10, 1, 80),
		Position = V(x, 31.5, 0), Material = Enum.Material.Concrete })
	local body = Instance.new("Model")
	body.Name, body.Parent = "FreeObstacle", workspace
	local lowerHeight = if i == 3 then 0.95 else 1
	local low, high = block(body, "Lower"), block(body, "Upper")
	low.Size, low.Position = V(1, lowerHeight + 1, 2), V(x, 35 + (lowerHeight - 1) / 2, -1)
	high.Size = V(1, 2.10 - lowerHeight - gap, 2)
	high.Position = V(x, 35 + (2.10 + lowerHeight + gap) / 2, -1)
	local label = "approach-" .. i
	local h, root = makeRig(label, V(x, 35, 6))
	PH.trace(root, label)
	PH.traceHumanoid(h, label .. "-h")
	PH.watch(h.StateChanged, label .. "-state")
	PH.at(35, function() h:Move(-Vector3.zAxis) end)
end
PH.watch(run.PostSimulation, "dt")
PH.run(292)
for _, t in lanes do t.connection:Disconnect() end
