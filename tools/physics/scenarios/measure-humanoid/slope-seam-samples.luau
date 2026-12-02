-- physics: frames=190 context=server tags=humanoid,slope,contact studio-version=0.747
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

local function slab(name, size, pose, material, belt)
	local p = PH.part({ Name = name, Anchored = true, Size = size, CFrame = pose,
		Material = material, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth })
	p.AssemblyLinearVelocity = belt
	return p
end

-- Body yaw stays fixed. The last three lanes vary travel and input independently along the seam.
local cases = {
	{ "yaw-0", 0 }, { "yaw-30", 30 }, { "yaw-45", 45 }, { "yaw-60", 60 },
	{ "yaw-90", 90 }, { "yaw-120", 120 }, { "yaw-135", 135 }, { "yaw-150", 150 },
	{ "yaw-180", 180 }, { "yaw-270", 270 },
	{ "half-phase", 0, shift = 0.027 }, { "reverse", 0, reverse = true },
	{ "world-z", 0, runway = -90 }, { "world-z-yaw90", 90, runway = -90 },
	{ "root-wide", 0, rootSize = V(4, 2, 1) }, { "root-deep", 0, rootSize = V(2, 2, 2) },
	{ "torso-wide", 0, torsoSize = V(4, 2, 1) },
	{ "belt-straight", 0, belt = 3.2 },
	{ "input-diagonal", 0, inputZ = 0.6 },
	{ "belt-cancels-input", 0, inputZ = 0.6, belt = -1.92 },
}
local speed, angle = 3.2, math.rad(30)
local rs = game:GetService("RunService")

for index, case in cases do
	local label = case[1]
	local base = CFrame.new(((index - 1) % 5) * 90, 32, math.floor((index - 1) / 5) * 90)
		* CFrame.Angles(0, math.rad(case.runway or 0), 0)
	local belt = base:VectorToWorldSpace(V(0, 0, case.belt or 0))
	slab("Approach", V(40, 1, 50), base * CFrame.new(-20, -0.5, 0), Enum.Material.Concrete, belt)
	slab("Ramp", V(40, 1, 50), base * CFrame.Angles(0, 0, angle) * CFrame.new(20, -0.5, 0),
		Enum.Material.Metal, belt)
	local start = (if case.reverse then 2.8 else -2.8) + (case.shift or 0)
	local h, root, model = makeRig(label, base:PointToWorldSpace(V(start, 3 + math.max(start, 0) * math.tan(angle), 0)))
	h.WalkSpeed, h.AutoRotate, h.MaxSlopeAngle = speed, false, 45
	model:PivotTo(CFrame.new(root.Position) * CFrame.Angles(0, math.rad(case[2]), 0))
	if case.rootSize then root.Size = case.rootSize end
	if case.torsoSize then model.Torso.Size = case.torsoSize end
	local z = case.inputZ or 0
	local direction = base:VectorToWorldSpace(V((if case.reverse then -1 else 1) * math.sqrt(1 - z * z), 0, z))
	PH.trace(root, label)
	PH.traceHumanoid(h, label .. "-h")
	PH.at(0, function()
		PH.note(label .. "-basis", string.format("%.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g",
			base.Position.X, base.Position.Z, base.RightVector.X, base.RightVector.Z, direction.X,
			direction.Z, belt.X, belt.Z, case[2]))
	end)
	PH.at(25, function() h:Move(direction) end)
	if index % 4 == 0 then rs.Heartbeat:Wait() end
end

PH.watch(rs.PostSimulation, "dt")
PH.run(190)
