-- physics: frames=698 context=server tags=humanoid,climbing,contact studio-version=0.747
local V = Vector3.new

-- Coordinates are relative to the root. All limbs are plain Parts with fixed Motor6D offsets.
local function makeRig(name, position, fifteen, rootSize, hip)
	local m = Instance.new("Model")
	m.Name = name
	local h = Instance.new("Humanoid")
	h.RigType = if fifteen then Enum.HumanoidRigType.R15 else Enum.HumanoidRigType.R6
	h.AutomaticScalingEnabled = false
	h.HipHeight = hip
	local function limb(label, size, offset, parent, joint, collides)
		local p = PH.part({ Name = label, Size = size, CFrame = CFrame.new(position + offset),
			CanCollide = collides == true, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, m)
		if parent then
			local j = Instance.new("Motor6D")
			j.Name, j.Part0, j.Part1 = joint, parent, p
			j.C0 = parent.CFrame:ToObjectSpace(p.CFrame)
			j.Parent = parent
		end
		return p
	end
	local r = limb("HumanoidRootPart", rootSize, Vector3.zero)
	r.RootPriority = 127
	if fifteen then
		local lower = limb("LowerTorso", V(2, 0.6, 1), V(0, -0.7, 0), r, "Root", true)
		local upper = limb("UpperTorso", V(2, 1.4, 1), V(0, 0.3, 0), lower, "Waist", true)
		limb("Head", V(2, 1, 1), V(0, 1.5, 0), upper, "Neck", true)
		for side, sign in { Left = -1, Right = 1 } do
			local arm = limb(side .. "UpperArm", V(1, 0.9, 1), V(sign*1.5, 0.55, 0), upper, side .. "Shoulder")
			local fore = limb(side .. "LowerArm", V(1, 0.8, 1), V(sign*1.5, -0.3, 0), arm, side .. "Elbow")
			limb(side .. "Hand", V(1, 0.3, 1), V(sign*1.5, -0.85, 0), fore, side .. "Wrist")
			local thigh = limb(side .. "UpperLeg", V(1, 0.85, 1), V(sign*0.5, -1.425, 0), lower, side .. "Hip")
			local shin = limb(side .. "LowerLeg", V(1, 0.85, 1), V(sign*0.5, -2.275, 0), thigh, side .. "Knee")
			limb(side .. "Foot", V(1, 0.3, 1), V(sign*0.5, -2.85, 0), shin, side .. "Ankle")
		end
	else
		local torso = limb("Torso", V(2, 2, 1), Vector3.zero, r, "RootJoint", true)
		limb("Head", V(2, 1, 1), V(0, 1.5, 0), torso, "Neck", true)
		for side, sign in { Left = -1, Right = 1 } do
			limb(side .. " Arm", V(1, 2, 1), V(sign * 1.5, 0, 0), torso, side .. " Shoulder")
			limb(side .. " Leg", V(1, 2, 1), V(sign * 0.5, -2, 0), torso, side .. " Hip")
		end
	end
	m.PrimaryPart = r
	h.Parent = m
	m.Parent = workspace
	if game:GetService("RunService"):IsServer() then
		r:SetNetworkOwner(nil)
	end
	return h, r, m
end

local run = game:GetService("RunService")
local lanes, free = {}, {}
local choices = {
	{ "look-in-move-in", 0, -1 }, { "look-in-move-out", 0, 1 },
	{ "look-out-move-in", math.pi, -1 }, { "look-in-still", 0, 0 },
}

-- The front face is world Z=0 on every course. Keep the two-foot standing height from the free ladder trial.
local lane = 0
local function course(fifteen, truss, name, gap)
	lane += 1
	local x = lane * 10
	PH.part({ Name = "Floor", Anchored = true, Position = V(x, 31.5, 0), Size = V(8, 1, 16),
		Material = Enum.Material.Concrete })
	if truss then
		PH.part({ ClassName = "TrussPart", Name = "Truss", Anchored = true, Size = V(2, 14, 2),
			Position = V(x, 39, -1) })
	else
		for i = 0, 7 do
			PH.part({ Name = "Rung", Anchored = true, Size = V(4, 0.35, 0.6),
				Position = V(x, 32.2 + i * 2, -0.3), Material = Enum.Material.Concrete,
				TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth })
		end
	end
	local h, root, rig = makeRig(name, V(x, 35, gap), fifteen, V(2, 2, 1), if fifteen then 2 else 0)
	h.AutoRotate, h.WalkSpeed = false, 16
	return { h = h, root = root, rig = rig, name = name, x = x }
end

for _, fifteen in { false, true } do
	for _, truss in { false, true } do
		local prefix = (if fifteen then "r15" else "r6") .. (if truss then "-truss" else "-rungs")
		local control = course(fifteen, truss, prefix .. "-free", 5.7)
		table.insert(free, control)
		PH.trace(control.root, control.name)
		PH.traceHumanoid(control.h, control.name .. "-h")
		PH.watch(control.h.StateChanged, control.name .. "-state")
		for _, inside in { false, true } do
			for _, choice in choices do
				local t = course(fifteen, truss, prefix .. (if inside then "-inside-" else "-outside-") .. choice[1], 1.5)
				t.inside, t.yaw, t.move = inside, choice[2], choice[3]
				local a = Instance.new("Attachment")
				t.center = t.root.CFrame:PointToObjectSpace(t.root.AssemblyCenterOfMass)
				a.Position = t.center
				a.Parent = t.root
				local p = Instance.new("AlignPosition")
				p.Mode, p.Attachment0 = Enum.PositionAlignmentMode.OneAttachment, a
				p.ApplyAtCenterOfMass, p.RigidityEnabled = true, true
				p.Position, p.Parent = a.WorldPosition, t.root
				local o = Instance.new("AlignOrientation")
				o.Mode, o.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, a
				o.RigidityEnabled, o.CFrame, o.Parent = true, CFrame.identity, t.root
				t.position, t.orientation = p, o
				table.insert(lanes, t)
			end
			run.Heartbeat:Wait()
		end
	end
end

local function place(t, gap, yaw, move)
	local pose = CFrame.new(t.x, 35, gap) * CFrame.Angles(0, yaw, 0)
	t.position.Position, t.orientation.CFrame = pose:PointToWorldSpace(t.center), pose.Rotation
	t.rig:PivotTo(pose)
	t.root.AssemblyLinearVelocity, t.root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	t.h:Move(V(0, 0, move))
end

local function observe(t, stage, target)
	local r, h = t.root, t.h
	PH.note(t.name, string.format("%s %.3f %s %s %.9g %.9g %.9g %.9g %.9g %.9g",
		stage, target, h:GetState().Name, h.FloorMaterial.Name, r.Position.Z,
		r.Position.Y - 32, r.CFrame.LookVector.Z, h.MoveDirection.Z, r.AssemblyLinearVelocity.Z,
		r.AssemblyLinearVelocity.Y))
end

local gaps = { 0.475, 0.48 }
for i = 20, 48 do table.insert(gaps, i / 40) end
for i = 25, 40 do table.insert(gaps, i / 20) end
table.insert(gaps, 2.25)
table.insert(gaps, 2.5)
PH.at(12, function()
	for _, t in free do t.h:Move(-Vector3.zAxis) end
end)

for i, gap in gaps do
	local first = 12 + (i - 1) * 14
	PH.at(first, function()
		for _, t in lanes do
			t.h:ChangeState(Enum.HumanoidStateType.Running)
			place(t, if t.inside then 0.48 else 3, 0, -1)
		end
	end)
	PH.at(first + 5, function()
		for _, t in lanes do
			observe(t, "before", gap)
			place(t, gap, t.yaw, t.move)
		end
	end)
	for _, offset in { 6, 7, 9, 12 } do
		PH.at(first + offset, function()
			for _, t in lanes do observe(t, tostring(offset - 5), gap) end
		end)
	end
end

PH.watch(run.PostSimulation, "dt")
PH.run(698)
