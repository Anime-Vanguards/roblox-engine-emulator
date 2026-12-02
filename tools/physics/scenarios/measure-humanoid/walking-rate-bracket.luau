-- physics: frames=32 context=server tags=humanoid,walking,rotation,stepping studio-version=0.747
local V = Vector3.new
local initialGravity = workspace.Gravity
workspace.Gravity = 196.2

local function makeRig(name, position, speed)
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
	h.WalkSpeed = speed
	h.Parent = m
	m.Parent = workspace
	if game:GetService("RunService"):IsServer() then root:SetNetworkOwner(nil) end
	return h, root, m
end

local direction = V(0.5, 0, -1).Unit
local unit = 2 ^ -19 -- Adjacent binary32 WalkSpeed values between 21 and 22.
local low, high = 0, 524288
local widths = { 32, 32, 32, 16 }
local lanes = {}
local floors = {}

local function add(number, speed, index)
	local column = #lanes
	local position = V(20 * (column % 7), 3.1, 20 * math.floor(column / 7))
	if not floors[column] then
		floors[column] = PH.part({ Name = "Floor", Anchored = true, Position = position - V(0, 3.6, 0),
			Size = V(18, 1, 18), Material = Enum.Material.Plastic,
			CustomPhysicalProperties = PhysicalProperties.new(0.1, 1.2, 1, 100, 0) })
	end
	local name = string.format("p%d-c%d", number, column)
	local h, root, model = makeRig(name, position, speed)
	table.insert(lanes, { name = name, h = h, root = root, model = model, index = index })
	if column <= 2 or column == widths[number] + 2 then
		PH.trace(root, name)
		PH.traceHumanoid(h, name .. "-h")
	end
end

local function start(number)
	table.clear(lanes)
	add(number, 16, -1)
	add(number, 24, -1)
	local width = widths[number]
	for i = 0, width do
		local index = low + math.floor((high - low) * i / width)
		add(number, 21 + index * unit, index)
	end
end

local function note(lane, suffix)
	local r, h = lane.root, lane.h
	local v, w, face = r.AssemblyLinearVelocity, r.AssemblyAngularVelocity, r.CFrame.LookVector
	PH.note(lane.name .. suffix, string.format("%.17g %d %.17g %.17g %.17g %.17g %.17g %.17g %.17g %s %s",
		h.WalkSpeed, lane.index, r.Position.Y, v.X, v.Y, v.Z, w.Y, face.X, face.Z, h:GetState().Name, h.FloorMaterial.Name))
end

local function finish(number)
	local lowSpin, highSpin = lanes[1].root.AssemblyAngularVelocity.Y, lanes[2].root.AssemblyAngularVelocity.Y
	local spread = math.abs(highSpin - lowSpin)
	local lastLow, firstHigh, monotone = nil, nil, spread > 0.1
	for _, lane in lanes do
		note(lane, "-response")
		if lane.index < 0 then continue end
		local w = lane.root.AssemblyAngularVelocity.Y
		local dLow, dHigh = math.abs(w - lowSpin), math.abs(w - highSpin)
		if math.min(dLow, dHigh) > 0.03 * spread then monotone = false end
		if dLow < dHigh then
			if firstHigh then monotone = false end
			lastLow = lane.index
		elseif not firstHigh then
			firstHigh = lane.index
		end
	end
	PH.note("pass-" .. number, string.format("%d %d %d %d %s %.17g %.17g",
		low, high, lastLow or -1, firstHigh or -1, tostring(monotone), lowSpin, highSpin))
	if monotone and lastLow and firstHigh and lastLow < firstHigh then
		low, high = lastLow, firstHigh
	end
end

for number = 1, #widths do
	local first = (number - 1) * 8
	if first == 0 then start(number) else PH.at(first, function() start(number) end) end
	PH.at(first + 2, function()
		for _, lane in lanes do
			note(lane, "-before")
			lane.h:Move(direction, false)
		end
	end)
	PH.at(first + 3, function()
		for _, lane in lanes do note(lane, "-prior") end
	end)
	PH.at(first + 4, function() finish(number) end)
	PH.at(first + 6, function()
		for _, lane in lanes do lane.model:Destroy() end
	end)
end
PH.watch(game:GetService("RunService").PostSimulation, "dt")
PH.run()
workspace.Gravity = initialGravity

