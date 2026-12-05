-- physics: frames=135 context=server tags=humanoid,climbing,contact studio-version=0.747
-- A rig walks into a wall with one 0.05-stud opening; the 51 lanes step the opening by 0.05 from 2.5 to 5.0 studs
-- above the floor, so each height lies in exactly one lane's opening (HUMANOID-O: where the climb sampler looks in contact).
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

local rs = game:GetService("RunService")
local index = 0
local function trial(label, lowerHeight, gap, hip, lift)
	index += 1
	local ground = V(0, 32, index * 14)
	local h, root, model = makeRig(label, ground + V(0, 3 + hip, 0))
	h.HipHeight = hip
	local function block(name, x, low, high, width, depth)
		return PH.part({ Name = name, Anchored = true, Position = ground + V(x, (low + high) / 2, 0),
			Size = V(width, high - low, depth), TopSurface = Enum.SurfaceType.Smooth,
			BottomSurface = Enum.SurfaceType.Smooth })
	end
	block("Floor", 0, -1, 0, 60, 10).Material = Enum.Material.Concrete
	local bottom, shoulder, top = 2 + lift, 3 + lowerHeight + lift, 5 + gap + lift
	local low = block("Lower", 7, bottom, shoulder, 2, 1)
	local high = block("Upper", 7, shoulder + gap, top, 2, 1)
	PH.trace(root, label)
	PH.traceHumanoid(h, label .. "-h")
	PH.watch(h.StateChanged, label .. "-state")
	PH.watch(h.Climbing, label .. "-speed")
	PH.at(1, function()
		PH.note(label .. "-gap", string.format("%.9g %.9g %.9g %.9g %.9g",
			low.Position.Y + low.Size.Y / 2, high.Position.Y - high.Size.Y / 2,
			root.Position.Y, hip, gap))
	end)
	PH.at(35, function() h:Move(Vector3.xAxis) end)
	local touches = {}
	for _, part in { model.Torso, model.Head } do
		table.insert(touches, part.Touched:Connect(function(other)
			if other == low or other == high then PH.note(label .. "-touch", part.Name .. " " .. other.Name) end
		end))
	end
	PH.at(134, function()
		for _, connection in touches do connection:Disconnect() end
	end)
	if index % 5 == 0 then rs.Heartbeat:Wait() end
end

for step = 0, 50 do
	local lower = -0.5 + step * 0.05
	trial(string.format("slit-%03d", math.round((lower + 3) * 100)), lower, 0.05, 0, 0)
end

PH.watch(rs.PostSimulation, "dt")
PH.run(135)
