-- physics: frames=73 context=server tags=humanoid,death,ragdoll,collision,phase studio-version=0.747
local V = Vector3.new

-- Coordinates are relative to the root. All limbs are plain Parts with fixed Motor6D offsets.
local authoredBody = {
	Head = false, Torso = false, LowerTorso = false, UpperTorso = false,
	["Left Arm"] = true, ["Right Leg"] = true,
	LeftUpperArm = true, LeftLowerArm = false, LeftHand = true,
	RightUpperLeg = true, RightLowerLeg = false, RightFoot = true,
}
local function makeRig(name, position, fifteen, options, authored)
	local m = Instance.new("Model")
	m.Name = name
	local h = Instance.new("Humanoid")
	h.RigType = if fifteen then Enum.HumanoidRigType.R15 else Enum.HumanoidRigType.R6
	for key, value in options or {} do
		h[key] = value
	end
	local function limb(label, size, offset, parent, joint, collides)
		local p = PH.part({ Name = label, Size = size, CFrame = CFrame.new(position + offset),
			CanCollide = if authored and authoredBody[label] ~= nil then authoredBody[label] else collides == true, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, m)
		if parent then
			local j = Instance.new("Motor6D")
			j.Name, j.Part0, j.Part1 = joint, parent, p
			j.C0 = parent.CFrame:ToObjectSpace(p.CFrame)
			j.Parent = parent
		end
		return p
	end
	local r = limb("HumanoidRootPart", V(2, 2, 1), Vector3.zero)
	r.RootPriority = 127
	if fifteen then
		local lower = limb("LowerTorso", V(2, 0.6, 1), V(0, -0.7, 0), r, "Root", true)
		local upper = limb("UpperTorso", V(2, 1.4, 1), V(0, 0.3, 0), lower, "Waist", true)
		limb("Head", V(2, 1, 1), V(0, 1.5, 0), upper, "Neck", true)
		for side, sign in { Left = -1, Right = 1 } do
			local arm = limb(side .. "UpperArm", V(1, 0.9, 1), V(sign*1.5, 0.55, 0), upper, side .. "Shoulder")
			local fore = limb(side .. "LowerArm", V(1, 0.8, 1), V(sign*1.5, -0.3, 0), arm, side .. "Elbow")
			limb(side .. "Hand", V(1, 0.3, 1), V(sign*1.5, -0.85, 0), fore, side .. "Wrist")
			local thigh = limb(side .. "UpperLeg", V(1, 0.85, 1), V(sign*0.5, -1.425, 0), lower, side .. "Hip")
			local shin = limb(side .. "LowerLeg", V(1, 0.85, 1), V(sign*0.5, -2.275, 0), thigh, side .. "Knee")
			limb(side .. "Foot", V(1, 0.3, 1), V(sign*0.5, -2.85, 0), shin, side .. "Ankle")
		end
	else
		local torso = limb("Torso", V(2, 2, 1), Vector3.zero, r, "RootJoint", true)
		limb("Head", V(2, 1, 1), V(0, 1.5, 0), torso, "Neck", true)
		for side, sign in { Left = -1, Right = 1 } do
			limb(side .. " Arm", V(1, 2, 1), V(sign * 1.5, 0, 0), torso, side .. " Shoulder")
			limb(side .. " Leg", V(1, 2, 1), V(sign * 0.5, -2, 0), torso, side .. " Hip")
		end
	end
	if authored then
		local fields = {}
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") then table.insert(fields, p.Name .. "=" .. tostring(p.CanCollide)) end
		end
		table.sort(fields)
		PH.note(name .. "-pre-humanoid", table.concat(fields, "|"))
	end
	m.PrimaryPart = r
	h.Parent = m
	m.Parent = workspace
	if game:GetService("RunService"):IsServer() then
		r:SetNetworkOwner(nil)
	end
	return h, r, m
end

local function floorAt(name, center, size, material)
	return PH.part({ Name = name, Anchored = true, Size = size, Position = center,
		Material = material or Enum.Material.Concrete, TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth })
end

local rs = game:GetService("RunService")
local rigs, connections = {}, {}
local cycle, serial, active = 0, 0, false

local function addExtras(t)
	local head = t.model.Head
	for kindIndex, kind in { "Loose", "Welded", "Accessory" } do
		for i, initiallyOn in { false, true } do
			local key = kind .. (if initiallyOn then "On" else "Off")
			local offset = if kind == "Loose" then V(5 + i, 0, 0) else V((i - 1.5) * 0.4, 1 + kindIndex * 0.2, 0)
			local part = Instance.new("Part")
			part.Name = if kind == "Accessory" then "Handle" else key
			part.Size = V(0.13, 0.13, 0.13)
			part.Massless, part.CanCollide, part.CFrame = true, initiallyOn, head.CFrame * CFrame.new(offset)
			local container = t.model
			if kind == "Accessory" then
				container = Instance.new("Accessory")
				container.Name = key
			end
			part.Parent = container
			if kind ~= "Loose" then
				local weld = Instance.new("Weld")
				weld.Name = if kind == "Accessory" then "AccessoryWeld" else "AdornmentWeld"
				weld.Part0, weld.Part1, weld.C0, weld.Parent = head, part, CFrame.new(offset), part
			end
			if kind == "Accessory" then container.Parent = t.model end
			table.insert(t.slots, { key, part })
		end
	end
end

local function observe(t, where, force)
	if not active then return end
	local bits = table.create(#t.slots)
	for i, item in t.slots do bits[i] = if item[2].CanCollide then "1" else "0" end
	local state = if t.h.Parent then t.h:GetState().Name else "removed"
	local value = state .. " " .. table.concat(bits)
	if force or value ~= t.last then
		serial += 1
		PH.note(t.name .. "-mask", string.format("%d %d %s %s", serial, cycle, where, value))
	end
	t.last = value
end
local function all(where, force)
	for _, t in rigs do observe(t, where, force) end
end
local function write(t, where, head, root)
	observe(t, where .. "-before", true)
	t.model.Head.CanCollide = head
	t.root.CanCollide = root
	observe(t, where .. "-after", true)
end
local function connect(signal, fn)
	table.insert(connections, signal:Connect(fn))
end
local function setNamed(t, where)
	observe(t, where .. "-before", true)
	for _, item in t.slots do
		local wanted = authoredBody[item[1]]
		if wanted ~= nil then item[2].CanCollide = wanted end
	end
	observe(t, where .. "-after", true)
end
local modes = { "rest", "moving", "break", "keep", "keep-on",
	"authored", "walking-write", "entry-write", "ragdoll-write", "running-only" }
for _, fifteen in { false, true } do
	for _, mode in modes do
		local name = (if fifteen then "r15-" else "r6-") .. mode
		local c = V((#rigs % 5) * 58, 32, math.floor(#rigs / 5) * 54)
		floorAt("Floor", c - V(0, 0.5, 0), V(52, 1, 50))
		local h, root, model = makeRig(name, c + V(0, 3, 0), fifteen, {
			HipHeight = if fifteen then 2 else 0, AutomaticScalingEnabled = false,
			BreakJointsOnDeath = mode == "break", AutoRotate = false,
		}, mode == "authored")
		if mode == "ragdoll-write" then h:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false) end
		local t = { name = name, mode = mode, h = h, root = root, model = model, slots = {} }
		for _, p in model:GetChildren() do
			if p:IsA("BasePart") then table.insert(t.slots, { p.Name, p }) end
		end
		addExtras(t)
		table.sort(t.slots, function(a, b) return a[1] < b[1] end)
		local keys = {}
		for i, item in t.slots do keys[i] = item[1] end
		PH.note(name .. "-order", table.concat(keys, "|"))
		connect(h.StateChanged, function(old, new)
			observe(t, "state-" .. old.Name .. "-" .. new.Name, true)
		end)
		for _, item in t.slots do
			if item[2] == root or item[2] == model.Head then
				connect(item[2]:GetPropertyChangedSignal("CanCollide"), function()
					observe(t, "signal-" .. item[1], true)
				end)
			end
		end
		table.insert(rigs, t)
		rs.Heartbeat:Wait()
	end
end
for _ = 1, 8 do rs.Heartbeat:Wait() end

local function dense()
	local f = PH.frame()
	return (f >= 12 and f <= 15) or (f >= 21 and f <= 32)
end
connect(rs.Stepped, function()
	if not active then return end
	cycle += 1
	all("stepped", dense())
	if PH.frame() == 24 then
		for _, t in rigs do
			if t.mode == "break" or t.mode == "keep" or t.mode == "keep-on" then write(t, "stepped-write", false, false) end
		end
	end
end)
connect(rs.PreSimulation, function() all("pre-early", dense()) end)
connect(rs.PostSimulation, function() all("post", dense()) end)
connect(rs.Heartbeat, function()
	all("heartbeat", dense())
	if PH.frame() == 27 then
		for _, t in rigs do
			if t.mode == "break" or t.mode == "keep" or t.mode == "keep-on" then write(t, "heartbeat-write", false, false) end
		end
	end
end)
PH.at(1, function()
	active = true
	all("first", true)
	connect(rs.PreSimulation, function() all("pre-late", dense()) end)
end)
PH.at(2, function()
	for _, t in rigs do if t.mode == "moving" then t.h:Move(Vector3.xAxis) end end
end)
PH.at(4, function()
	for _, t in rigs do
		if t.mode == "walking-write" or t.mode == "running-only" then setNamed(t, "walking-write") end
	end
end)
PH.at(13, function()
	for _, t in rigs do
		observe(t, "state-request-before", true)
		if t.mode == "running-only" then
			observe(t, "continued-running", true)
		elseif t.mode ~= "break" and t.mode ~= "keep" and t.mode ~= "keep-on" then
			if t.mode == "entry-write" then setNamed(t, "entry-write") end
			t.h:ChangeState(Enum.HumanoidStateType.Ragdoll)
		else
			if t.mode == "keep-on" then write(t, "seed-true", true, true) end
			t.h.Health = 0
		end
		observe(t, "state-request-after", true)
	end
end)
PH.at(16, function()
	for _, t in rigs do if t.mode == "ragdoll-write" then setNamed(t, "ragdoll-write") end end
end)
PH.at(20, function()
	for _, t in rigs do
		if t.mode == "moving" then t.h:Move(Vector3.zero) end
		if t.mode == "ragdoll-write" then
			observe(t, "allow-getting-up-before", true)
			t.h:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
			observe(t, "allow-getting-up-after", true)
		end
	end
end)
for _, f in { 22, 24, 27, 30, 32 } do
	PH.at(f, function()
		for _, t in rigs do
			if t.mode == "break" or t.mode == "keep" or t.mode == "keep-on" then
				if f == 30 then
					t.h:Destroy()
					observe(t, "destroyed", true)
				else
					local value = f == 24 or f == 27
					write(t, if value then "pre-true" else "pre-false", value, value)
				end
			end
		end
	end)
end
PH.at(72, function() all("end", true) end)
PH.watch(rs.PostSimulation, "dt")
PH.run(73)
active = false
for _, connection in connections do connection:Disconnect() end
