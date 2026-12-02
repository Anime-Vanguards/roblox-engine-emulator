-- physics: frames=815 context=server tags=humanoid,climbing,geometry studio-version=0.747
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
local lanes = {}
local opened = { { "slit", 0.01 }, { "gap", 0.05 }, { "flush", 0 }, { "overlap", -0.05 } }
local dimensions = {
	{ "standard", 2, 2, 0, 35 }, { "hip", 2, 2, 0.5, 35.5 },
	{ "root-tall", 3, 2, 0, 35.5 }, { "torso-tall", 2, 3, 0, 35 },
}
local shards = 5
local function pose(t, distance)
	local cf = CFrame.new(t.x, t.y, distance)
	t.hold.Position = cf:PointToWorldSpace(t.center)
	t.rig:PivotTo(cf)
	t.root.AssemblyLinearVelocity, t.root.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	t.h:Move(-Vector3.zAxis)
end
local function setBox(part, x, low, high)
	part.Size = V(1, high - low, 2)
	part.Position = V(x, (low + high) / 2, -1)
end

for _, dim in dimensions do
	for _, layout in opened do
		for shard = 1, shards do
			local x = (#lanes + 1) * 10
			local name = dim[1] .. "-" .. layout[1] .. "-" .. shard
			PH.part({ Name = "Floor", Anchored = true, Position = V(x, 31.5, 1),
				Size = V(8, 1, 16), Material = Enum.Material.Concrete })
			local low = PH.part({ Name = "Lower", Anchored = true, Position = V(x, 34, -1) })
			local high = PH.part({ Name = "Upper", Anchored = true, Position = V(x, 37, -1) })
			setBox(low, x, 32.5, 35)
			setBox(high, x, 35 + layout[2], 38.1)
			local h, root, rig = makeRig(name, V(x, dim[5], 3))
			root.Size, rig.Torso.Size = V(2, dim[2], 1), V(2, dim[3], 1)
			h.AutoRotate, h.HipHeight = false, dim[4]
			local center = root.CFrame:PointToObjectSpace(root.AssemblyCenterOfMass)
			local a = Instance.new("Attachment")
			a.Position, a.Parent = center, root
			local hold = Instance.new("AlignPosition")
			hold.Mode, hold.Attachment0 = Enum.PositionAlignmentMode.OneAttachment, a
			hold.ApplyAtCenterOfMass, hold.RigidityEnabled = true, true
			hold.Position, hold.Parent = a.WorldPosition, root
			local face = Instance.new("AlignOrientation")
			face.Mode, face.Attachment0 = Enum.OrientationAlignmentMode.OneAttachment, a
			face.RigidityEnabled, face.CFrame, face.Parent = true, CFrame.identity, root
			local t = { name = name, x = x, y = dim[5], shard = shard, gap = layout[2], low = low, high = high,
				h = h, root = root, rig = rig, center = center, hold = hold, firstEntry = -1, live = false }
			t.connection = h.StateChanged:Connect(function(_, state)
				if t.live and state == states.Climbing and t.firstEntry == -1 then t.firstEntry = PH.frame() end
			end)
			table.insert(lanes, t)
		end
		run.Heartbeat:Wait()
	end
end

-- The floor and both outer bounds stay fixed in world coordinates for every rig.
local firstIndex, lastIndex = -190, 210
for batch = 0, math.floor((lastIndex - firstIndex) / shards) do
	local first = 5 + batch * 10
	PH.at(first, function()
		for _, t in lanes do
			t.live, t.firstEntry = false, -1
			pose(t, 3)
			local index = firstIndex + shards * batch + t.shard - 1
			t.index = index
			if index <= lastIndex then
				local lowerTop = 35 + index / 100
				setBox(t.low, t.x, 32.5, lowerTop)
				setBox(t.high, t.x, lowerTop + t.gap, 38.1)
				t.h:ChangeState(states.Running)
			end
		end
	end)
	PH.at(first + 3, function()
		for _, t in lanes do
			if t.index <= lastIndex then
				t.outside, t.live = t.h:GetState().Name, true
				pose(t, 0.55)
			end
		end
	end)
	PH.at(first + 9, function()
		for _, t in lanes do
			if t.live then
				local contacts = 0
				for _, part in { t.rig.Torso, t.rig.Head } do
					for _, touching in part:GetTouchingParts() do
						if touching == t.low or touching == t.high then contacts += 1 end
					end
				end
				PH.note(t.name, string.format("%d %s %s %d %.9g %.9g %.9g %.9g %.9g %.9g %d",
					t.index, t.outside, t.h:GetState().Name, t.firstEntry, t.root.Position.Y, t.root.Position.Z,
					t.root.CFrame.LookVector.Y, t.root.CFrame.LookVector.Z,
					t.low.Position.Y + t.low.Size.Y / 2, t.high.Position.Y - t.high.Size.Y / 2, contacts))
			end
		end
	end)
end
PH.watch(run.PostSimulation, "dt")
PH.run(815)
for _, t in lanes do t.connection:Disconnect() end
