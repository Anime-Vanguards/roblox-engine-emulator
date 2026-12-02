-- physics: frames=170 context=server tags=humanoid,freefall,contact,gravity studio-version=0.747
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
local hstep = 1 / 240
local material = PhysicalProperties.new(0.7, 0, 0, 100, 100)
local initialGravity = workspace.Gravity
local active = {}

local function bottom(part)
	local cf, s = part.CFrame, part.Size
	return cf.Y - 0.5 * (math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y
		+ math.abs(cf.LookVector.Y) * s.Z)
end

local function floorTop(t)
	return t.catch.Position.Y + t.catch.Size.Y / 2
end

local function moveFloor(t, y)
	t.catch.Position = V(t.center.X, y - 0.5, t.center.Z)
end

local function observe(t, tag)
	local r, torso = t.root, t.torso
	local v = r.AssemblyLinearVelocity
	local overlaps = table.find(torso:GetTouchingParts(), t.catch) ~= nil
	PH.note(t.label .. tag, string.format("%.17g %.17g %.17g %.17g %.17g %.17g %.17g %s %s %s",
		r.Position.X, r.Position.Y, r.Position.Z, v.X, v.Y, v.Z, floorTop(t) - bottom(torso),
		tostring(overlaps), t.h:GetState().Name, t.h.FloorMaterial.Name))
	return overlaps
end

local function lane(block, gravity, name, speed, depth, offset, mode)
	local i = #active
	local c = V((i % 8) * 70, 40, math.floor(i / 8) * 70)
	local label = "g" .. block .. "-" .. name
	local h, root, rig = makeRig(label, c)
	for _, part in rig:GetChildren() do
		if part:IsA("BasePart") then part.CustomPhysicalProperties = material end
	end
	local catch = PH.part({ Name = "Catch", Anchored = true, Size = V(64, 1, 64),
		Position = c - V(0, 170.5, 0), Material = Enum.Material.Brick, CustomPhysicalProperties = material })
	local deck = PH.part({ Name = "Deck", Anchored = true, Size = V(16, 1, 16),
		Position = c - V(0, 3.5, 0), Material = Enum.Material.Concrete })
	local t = { label = label, h = h, root = root, rig = rig, torso = rig.Torso, catch = catch, deck = deck,
		center = c, gravity = gravity, speed = speed, depth = depth, offset = offset, mode = mode,
		firstContact = nil, firstTouch = nil, placed = false }
	if mode == "natural" then
		moveFloor(t, c.Y - 15)
		t.placed = true
	end
	t.touchConnection = t.torso.Touched:Connect(function(other)
		if other == catch and not t.firstTouch then
			t.firstTouch = PH.frame()
			observe(t, "-touch")
		end
	end)
	PH.trace(root, label)
	PH.traceHumanoid(h, label .. "-h")
	table.insert(active, t)
	PH.note(label .. "-config", string.format("%.9g %.9g %.9g %d %s %.9g %.9g %.9g",
		gravity, speed, depth, offset, mode, root.AssemblyMass, t.torso.CurrentPhysicalProperties.Friction,
		catch.CurrentPhysicalProperties.Friction))
end

for block, gravity in { 196.2, 0 } do
	local first = 1 + (block - 1) * 85
	local gate = first + 32
	PH.at(first, function()
		workspace.Gravity = gravity
		for si, speed in { 0, 12, 48, 96 } do
			for di, depth in { -0.0625, 0, 0.015625, 0.046875, 0.125 } do
				local prefix = "v" .. si .. "-d" .. di
				lane(block, gravity, prefix .. "-p0", speed, depth, 0, "placed")
				if (di == 3 and speed > 0) or (di == 4 and speed == 48) then
					for phase = 1, 7 do
						lane(block, gravity, prefix .. "-p" .. phase, speed, depth, phase, "placed")
					end
				end
			end
		end
		for _, mode in { "sham", "velocity", "shallow", "deep", "deep-velocity" } do
			lane(block, gravity, "retouch-" .. mode, 48, 0.015625, 0, mode)
		end
		lane(block, gravity, "natural", 0, 0, 0, "natural")
		lane(block, gravity, "air", 0, 0, 0, "air")
		lane(block, gravity, "air-speed", 48, 0, 0, "air-speed")
	end)
	PH.at(first + 10, function()
		for _, t in active do
			t.h:SetStateEnabled(states.Landed, false)
			t.deck:Destroy()
			if t.mode ~= "natural" and t.mode ~= "air" then t.h:ChangeState(states.Freefall) end
		end
	end)
	-- Complete a free physical callback after the velocity write. Every approach has a measured incoming velocity.
	PH.at(gate - 1, function()
		for _, t in active do
			if t.mode ~= "natural" and t.mode ~= "air" then
				observe(t, "-before-write")
				t.root.AssemblyLinearVelocity = V(0, -t.speed + gravity * hstep * (4 + t.offset), 0)
			end
		end
	end)
	PH.at(gate, function()
		for _, t in active do
			if t.mode ~= "natural" and t.mode ~= "air" and t.mode ~= "air-speed" then
				local n = t.offset
				-- Phase copies intersect the same plane n ballistic fine ticks later.
				moveFloor(t, bottom(t.torso) + n * hstep * t.root.AssemblyLinearVelocity.Y
					- gravity * hstep * hstep * n * (n + 1) / 2 + t.depth)
				t.placed = true
			end
			observe(t, "-gate")
			if t.placed then PH.note(t.label .. "-top", string.format("%.17g", floorTop(t))) end
		end
	end)
	for frame = gate + 1, gate + 24 do
		PH.at(frame, function()
			for _, t in active do
				local mode = t.mode
				if (mode == "sham" or mode == "velocity" or mode == "shallow" or mode == "deep" or mode == "deep-velocity")
					and t.firstContact and frame == t.firstContact + 5 then
					observe(t, "-before-retouch")
					if mode == "shallow" then moveFloor(t, bottom(t.torso) + 0.015625) end
					if mode == "deep" or mode == "deep-velocity" then moveFloor(t, bottom(t.torso) + 0.125) end
					if mode == "velocity" or mode == "deep-velocity" then
						local v = t.root.AssemblyLinearVelocity
						t.root.AssemblyLinearVelocity = V(v.X, -12, v.Z)
					end
					observe(t, "-retouch")
				end
			end
		end)
	end
	PH.at(first + 83, function()
		for _, t in active do
			t.touchConnection:Disconnect()
			t.rig:Destroy()
			t.catch:Destroy()
		end
		table.clear(active)
	end)
end
local post = run.PostSimulation:Connect(function()
	for _, t in active do
		if t.placed and observe(t, "-post") and not t.firstContact then t.firstContact = PH.frame() end
	end
end)
PH.watch(run.PostSimulation, "dt")
PH.run(170)
post:Disconnect()
workspace.Gravity = initialGravity
