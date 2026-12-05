-- physics: frames=135 context=server tags=humanoid,climbing,contact studio-version=0.747
-- climbing-slit-contact's wall and 0.05-stud opening, stepped by 0.05 from 2.50 to 4.60 studs above the floor, with a rig
-- held rigid 0.49 stud from the wall face (pressed 0.01 into it), Move toward it from frame 35 (HUMANOID-O: contact against sampler range).
local V = Vector3.new
local HELD, GHOST, DISTANCE = true, false, 0.49

local function makeRig(name, cf)
	local m = Instance.new("Model")
	m.Name = name
	local function limb(label, size, offset, parent, joint)
		local part = PH.part({ Name = label, Size = size, CFrame = cf * CFrame.new(offset),
			CanCollide = not GHOST and (label == "Torso" or label == "Head"),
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

local rs = game:GetService("RunService")
local index = 0
local function trial(label, lowerHeight, gap)
	index += 1
	local ground = V(0, 32, index * 14)
	local x = if HELD then 6 - 0.5 - DISTANCE + 0.5 else 0
	local h, root, model = makeRig(label, CFrame.lookAt(ground + V(x, 3, 0), ground + V(x + 1, 3, 0)))
	h.HipHeight = 0
	if HELD then
		h.AutoRotate = false
		local a = Instance.new("Attachment")
		a.Parent = root
		local hold = Instance.new("AlignPosition")
		hold.Mode, hold.Attachment0 = Enum.PositionAlignmentMode.OneAttachment, a
		hold.ApplyAtCenterOfMass, hold.RigidityEnabled = true, true
		hold.Position, hold.Parent = root.AssemblyCenterOfMass, root
		local face = Instance.new("AlignOrientation")
		face.Mode, face.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, a
		face.RigidityEnabled, face.CFrame, face.Parent = true, root.CFrame.Rotation, root
	end
	local function block(name, bx, low, high, width, depth)
		return PH.part({ Name = name, Anchored = true, Position = ground + V(bx, (low + high) / 2, 0),
			Size = V(width, high - low, depth), TopSurface = Enum.SurfaceType.Smooth,
			BottomSurface = Enum.SurfaceType.Smooth })
	end
	block("Floor", 0, -1, 0, 60, 10).Material = Enum.Material.Concrete
	local shoulder = 3 + lowerHeight
	local low = block("Lower", 7, 2, shoulder, 2, 1)
	local high = block("Upper", 7, shoulder + gap, 5 + gap, 2, 1)
	PH.trace(root, label)
	PH.watch(h.StateChanged, label .. "-state")
	PH.at(1, function()
		PH.note(label .. "-gap", string.format("%.9g %.9g %.9g", low.Position.Y + low.Size.Y / 2,
			high.Position.Y - high.Size.Y / 2, root.Position.X))
	end)
	PH.at(35, function() h:Move(Vector3.xAxis) end)
	local entered = false
	h.StateChanged:Connect(function(_, state)
		if state ~= Enum.HumanoidStateType.Climbing or entered then return end
		entered = true
		local names = {}
		for _, part in { model.Torso, model.Head } do
			for _, other in part:GetTouchingParts() do
				if other == low or other == high then table.insert(names, part.Name .. ":" .. other.Name) end
			end
		end
		PH.note(label .. "-climb", string.format("%d %.9g %.9g %.9g %s", PH.frame(), root.Position.X, root.Position.Y,
			root.CFrame.LookVector.X, if #names > 0 then table.concat(names, ",") else "none"))
	end)
	if index % 5 == 0 then rs.Heartbeat:Wait() end
end

for step = 0, 42 do
	local lower = -0.5 + step * 0.05
	trial(string.format("probe-%03d", math.round((lower + 3) * 100)), lower, 0.05)
end

PH.watch(rs.PostSimulation, "dt")
PH.run(135)
