-- physics: frames=40 context=server tags=humanoid,climbing,geometry studio-version=0.747
-- climbing-slit-contact's wall held 0.55 stud from a rigid R6 that faces it: 0.01-stud openings stepped by 0.01 from 3.80 to 4.40 studs above the floor, on walls starting 2.0 and 0.5 above it
-- (HUMANOID-O: which stations the climb sampler reads).
local V = Vector3.new

local function makeRig(name, cf)
	local m = Instance.new("Model")
	m.Name = name
	local function limb(label, size, offset, parent, joint)
		local part = PH.part({ Name = label, Size = size, CFrame = cf * CFrame.new(offset),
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

local rs = game:GetService("RunService")
local index = 0
local function trial(label, wallBottom, openLow, gap)
	index += 1
	local ground = V(0, 32, index * 14)
	local h, root = makeRig(label, CFrame.lookAt(ground + V(5.45, 3, 0), ground + V(6.45, 3, 0)))
	h.HipHeight, h.AutoRotate = 0, false
	local a = Instance.new("Attachment")
	a.Parent = root
	local hold = Instance.new("AlignPosition")
	hold.Mode, hold.Attachment0 = Enum.PositionAlignmentMode.OneAttachment, a
	hold.ApplyAtCenterOfMass, hold.RigidityEnabled = true, true
	hold.Position, hold.Parent = root.AssemblyCenterOfMass, root
	local face = Instance.new("AlignOrientation")
	face.Mode, face.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, a
	face.RigidityEnabled, face.CFrame, face.Parent = true, root.CFrame.Rotation, root
	local function block(name, bx, low, high, width, depth)
		return PH.part({ Name = name, Anchored = true, Position = ground + V(bx, (low + high) / 2, 0),
			Size = V(width, high - low, depth), TopSurface = Enum.SurfaceType.Smooth,
			BottomSurface = Enum.SurfaceType.Smooth })
	end
	block("Floor", 0, -1, 0, 60, 10).Material = Enum.Material.Concrete
	local low = block("Lower", 7, wallBottom, openLow, 2, 1)
	local high = block("Upper", 7, openLow + gap, 5.05, 2, 1)
	local entered = false
	h.StateChanged:Connect(function(_, state)
		if state ~= Enum.HumanoidStateType.Climbing or entered then return end
		entered = true
		PH.note(label, string.format("%d %.9g %.9g %.9g", PH.frame(), low.Position.Y + low.Size.Y / 2,
			high.Position.Y - high.Size.Y / 2, root.Position.Y))
	end)
	PH.at(30, function()
		if not entered then
			PH.note(label, string.format("none %.9g %.9g %.9g", low.Position.Y + low.Size.Y / 2,
				high.Position.Y - high.Size.Y / 2, root.Position.Y))
		end
	end)
	if index % 5 == 0 then rs.Heartbeat:Wait() end
end

for _, bottom in { 2.0, 0.5 } do
	for step = 0, 60 do
		local open = 3.8 + step * 0.01
		trial(string.format("b%02d-%03d", math.round(bottom * 10), math.round(open * 100)), bottom, open, 0.01)
	end
end

PH.watch(rs.PostSimulation, "dt")
PH.run(40)
