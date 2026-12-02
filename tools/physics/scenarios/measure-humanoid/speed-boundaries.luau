-- physics: frames=66 context=server tags=humanoid,events,states studio-version=0.747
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

local function floorAt(name, center, size, material)
	return PH.part({ Name = name, Anchored = true, Size = size, Position = center,
		Material = material or Enum.Material.Concrete, TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth })
end

local rs = game:GetService("RunService")
local cases = {}
local function trial(label, kind, moving, belt)
	local c = V(#cases * 24, 32, 0)
	local floor = floorAt("Floor", c - V(0, 0.5, 0), V(22, 1, 150))
	local h, root = makeRig(label, c + V(0, 3, 0))
	local t = { label = label, kind = kind, moving = moving, belt = belt, floor = floor, h = h, root = root }
	if kind == "climb" then
		t.truss = PH.part({ ClassName = "TrussPart", Name = "Truss", Anchored = true,
			Size = V(2, 45, 2), Position = c + V(0, 22.5, -5) })
	elseif kind == "seat" then
		t.seat = PH.part({ ClassName = "Seat", Name = "Seat", Anchored = true, Size = V(2, 1, 2),
			Position = c + V(8, 2, 0) })
	end
	local function speeds(speed)
		local v, sv = root.AssemblyLinearVelocity, floor.AssemblyLinearVelocity
		return string.format("%.9g %s %.9g %.9g %.9g %.9g %.9g %.9g",
			speed, h:GetState().Name, v.X, v.Y, v.Z, sv.X, sv.Y, sv.Z)
	end
	PH.watch(h.Running, label .. "-running", speeds)
	PH.watch(h.Climbing, label .. "-climbing", speeds)
	PH.watch(h.StateChanged, label .. "-state", function(before, after)
		return before.Name .. " " .. after.Name .. " " .. h:GetState().Name
	end)
	PH.watch(h.Seated, label .. "-seated", function(active, seat) return tostring(active) .. " " .. (if seat then seat.Name else "nil") end)
	PH.trace(root, label)
	PH.traceHumanoid(h, label .. "-h")
	table.insert(cases, t)
end
trial("jump-walk", "jump", true, false)
trial("jump-idle", "jump", false, false)
trial("jump-belt", "jump", false, true)
trial("climb-walk", "climb", true, false)
trial("seat-walk", "seat", true, false)
trial("seat-idle", "seat", false, false)
trial("sit-walk", "sit", true, false)
trial("sit-idle", "sit", false, false)
trial("physics-walk", "physics", true, false)
trial("physics-idle", "physics", false, false)
for _ = 1, 10 do rs.Heartbeat:Wait() end
PH.at(2, function()
	for _, t in cases do
		if t.belt then t.floor.AssemblyLinearVelocity = V(0, 0, -8) end
		if t.moving then t.h:Move(-Vector3.zAxis) end
	end
end)
PH.at(16, function()
	for _, t in cases do
		if t.kind == "jump" then
			t.h.Jump = true
		elseif t.kind == "seat" then
			t.seat.CFrame = CFrame.new(t.root.Position - V(0, 2, 0))
			t.seat:Sit(t.h)
		elseif t.kind == "sit" then
			t.h.Sit = true
		elseif t.kind == "physics" then
			t.h:ChangeState(Enum.HumanoidStateType.Physics)
		end
	end
end)
PH.at(26, function()
	for _, t in cases do
		if t.kind == "seat" or t.kind == "sit" then
			t.h.Sit = false
			if t.seat then t.seat.CFrame = t.seat.CFrame + V(8, 0, 0) end
		elseif t.kind == "climb" then
			t.truss:Destroy()
		elseif t.kind == "physics" then
			t.h:ChangeState(Enum.HumanoidStateType.Running)
		end
	end
end)
PH.run(66)
