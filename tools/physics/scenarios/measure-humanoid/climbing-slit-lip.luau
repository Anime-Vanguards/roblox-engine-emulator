-- physics: frames=40 context=server tags=humanoid,climbing,geometry studio-version=0.747
-- climbing-slit-contact's wall held 0.55 stud from a rigid R6 that faces it: a single block with nothing above it, its top stepped by 0.05 from just above its bottom to 4.40 studs above the floor, on walls starting 0, 0.5, 1.0, 1.5, 2.0 and 2.5 above the floor; and on the HipHeight 0.5 rig from 4.40 to 5.00
-- (HUMANOID-O: which stations the climb sampler reads).
local V = Vector3.new

local function makeRig(name, cf, variant)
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
	local tall = variant == "torso"
	local torso = limb("Torso", V(2, if tall then 3 else 2, 1), Vector3.zero, root, "RootJoint")
	limb("Head", V(2, 1, 1), V(0, if tall then 2 else 1.5, 0), torso, "Neck")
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
local function trial(label, wallBottom, openLow, gap, variant)
	index += 1
	local ground = V(0, 32, index * 14)
	local y = if variant == "hip" then 3.5 else 3
	local h, root = makeRig(label, CFrame.lookAt(ground + V(5.45, y, 0), ground + V(6.45, y, 0)), variant)
	h.HipHeight, h.AutoRotate = if variant == "hip" then 0.5 else 0, false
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
	local high = if gap then block("Upper", 7, openLow + gap, 5.05, 2, 1) else nil
	local entered = false
	h.StateChanged:Connect(function(_, state)
		if state ~= Enum.HumanoidStateType.Climbing or entered then return end
		entered = true
		PH.note(label, string.format("%d %.9g %.9g %.9g", PH.frame(), low.Position.Y + low.Size.Y / 2,
			if high then high.Position.Y - high.Size.Y / 2 else -1, root.Position.Y))
	end)
	PH.at(30, function()
		if not entered then
			PH.note(label, string.format("none %.9g %.9g %.9g", low.Position.Y + low.Size.Y / 2,
				if high then high.Position.Y - high.Size.Y / 2 else -1, root.Position.Y))
		end
	end)
	if index % 5 == 0 then rs.Heartbeat:Wait() end
end

for _, bottom in { 0, 0.5, 1.0, 1.5, 2.0, 2.5 } do
	for step = 0, 88 do
		local top = step * 0.05
		if top > bottom + 0.1 then
			trial(string.format("lip%02d-%03d", math.round(bottom * 10), math.round(top * 100)), bottom, top, nil, "std")
		end
	end
end
for step = 0, 30 do
	local top = 4.4 + step * 0.02
	trial(string.format("hip20-%03d", math.round(top * 100)), 2.0, top, nil, "hip")
end

PH.watch(rs.PostSimulation, "dt")
PH.run(40)
