-- physics: frames=66 context=server tags=humanoid,death,events,states studio-version=0.747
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

local state = Enum.HumanoidStateType
local rs = game:GetService("RunService")
local cases = {
	{ "idle", 0, true, true },
	{ "cruise", 16, true, true },
	{ "slow", 0.125, true, true },
	{ "no-jump", 16, true, false },
	{ "death-only", 16, false, false },
}
local partNames = { "HumanoidRootPart", "Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }
local function snapshot(h, root, model)
	local mask = {}
	for i, name in partNames do mask[i] = if model[name].CanCollide then "1" else "0" end
	local v = root.AssemblyLinearVelocity
	return string.format("%s %s %.9g %.9g %.9g %.9g %.9g %s %s", h:GetState().Name, h.FloorMaterial.Name,
		v.X, v.Y, v.Z, h.MoveDirection.X, h.Health, tostring(h.Jump), table.concat(mask))
end

for index, case in cases do
	local label, speed, reenter, jump = table.unpack(case)
	local c = V(0, 32, index * 16)
	PH.part({ Name = "Floor", Anchored = true, Position = c - V(0, 0.5, 0),
		Size = V(70, 1, 14), Material = Enum.Material.Concrete })
	local h, root, model = makeRig(label, c + V(0, 3, 0))
	h.BreakJointsOnDeath = false
	h.WalkSpeed = speed
	PH.trace(root, label)
	PH.traceHumanoid(h, label .. "-h")
	PH.watch(h.Running, label .. "-running", function(v)
		return string.format("%.12g ", v) .. snapshot(h, root, model)
	end)
	PH.watch(h.StateChanged, label .. "-state", function(before, after)
		return before.Name .. " " .. after.Name .. " " .. snapshot(h, root, model)
	end)
	PH.watch(h.Died, label .. "-died", function() return snapshot(h, root, model) end)
	local function sample(tag) PH.note(label .. "-" .. tag, snapshot(h, root, model)) end
	PH.at(20, function() if speed > 0 then h:Move(Vector3.xAxis) end end)
	PH.at(49, function()
		sample("before-health")
		h.Health = 0
		sample("after-health")
	end)
	PH.at(51, function()
		sample("before-request")
		if reenter then
			if jump then h.Jump = true end
			h:ChangeState(state.Running)
		end
		sample("after-request")
	end)
	for frame = 48, 56 do PH.at(frame, function() sample("pre") end) end
end
for _ = 1, 3 do rs.Heartbeat:Wait() end
PH.watch(rs.PostSimulation, "dt")
PH.run(66)
