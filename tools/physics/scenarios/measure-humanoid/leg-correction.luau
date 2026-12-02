-- physics: frames=32 context=server tags=humanoid,scaling,attachments studio-version=0.747
local V = Vector3.new
local cases = {}

local function build(name, constraint, owner, longSide)
	local model = Instance.new("Model")
	model.Name = name
	local position = V(#cases * 24, 35, 0)
	local function limb(label, size, offset, p0, jointName)
		local part = PH.part({ Name = label, Size = size, Position = position + offset,
			CanCollide = label == "LowerTorso" or label == "UpperTorso" or label == "Head" }, model)
		if not p0 then return part end

		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Name, a1.Name = jointName .. "RigAttachment", jointName .. "RigAttachment"
		-- Hip, knee and ankle pivots sit at the top of the child. Both attachments share a world point.
		local isLeg = jointName:find("Hip") or jointName:find("Knee") or jointName:find("Ankle")
		a1.Position = V(0, if isLeg then size.Y / 2 else 0, 0)
		a0.CFrame = p0.CFrame:ToObjectSpace(part.CFrame * a1.CFrame)
		a0.Parent, a1.Parent = p0, part
		local joint
		if constraint then
			joint = Instance.new("AnimationConstraint")
			joint.Attachment0, joint.Attachment1, joint.IsKinematic = a0, a1, true
		else
			joint = Instance.new("Motor6D")
			joint.Part0, joint.Part1 = p0, part
			joint.C0, joint.C1 = a0.CFrame, a1.CFrame
		end
		local rightLeg = isLeg and jointName:sub(1, 5) == "Right"
		local childOwns = owner == "all" or (owner == "right" and rightLeg)
			or (owner == "root" and jointName == "Root")
			or (owner == "root-right" and (jointName == "Root" or rightLeg))
		joint.Name = jointName
		joint.Parent = if childOwns then part else p0
		return part
	end

	local root = limb("HumanoidRootPart", V(2, 2, 1), Vector3.zero)
	root.RootPriority = 127
	local lower = limb("LowerTorso", V(2, 0.6, 1), V(0, -0.7, 0), root, "Root")
	local upper = limb("UpperTorso", V(2, 1.4, 1), V(0, 0.3, 0), lower, "Waist")
	limb("Head", V(2, 1, 1), V(0, 1.5, 0), upper, "Neck")
	for side, sign in { Left = -1, Right = 1 } do
		local arm = limb(side .. "UpperArm", V(1, 0.9, 1), V(sign * 1.5, 0.55, 0), upper, side .. "Shoulder")
		local fore = limb(side .. "LowerArm", V(1, 0.8, 1), V(sign * 1.5, -0.3, 0), arm, side .. "Elbow")
		limb(side .. "Hand", V(1, 0.3, 1), V(sign * 1.5, -0.85, 0), fore, side .. "Wrist")
		local extra = if side == longSide then 0.4 else 0
		local thigh = limb(side .. "UpperLeg", V(1, 0.85, 1), V(sign * 0.5, -1.425, 0), lower, side .. "Hip")
		local shin = limb(side .. "LowerLeg", V(1, 0.85 + extra, 1), V(sign * 0.5, -2.275 - extra / 2, 0), thigh, side .. "Knee")
		limb(side .. "Foot", V(1, 0.3, 1), V(sign * 0.5, -2.85 - extra, 0), shin, side .. "Ankle")
	end
	PH.part({ Name = "Floor", Size = V(22, 1, 22), Position = position - V(0, 3.5, 0), Anchored = true })
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType, humanoid.HipHeight = Enum.HumanoidRigType.R15, 2
	model.PrimaryPart = root
	humanoid.Parent, model.Parent = model, workspace
	if game:GetService("RunService"):IsServer() then root:SetNetworkOwner(nil) end
	table.insert(cases, { model = model, h = humanoid, root = root })
end

local function attachments(model, side)
	local lower = model.LowerTorso
	local thigh, shin, foot = model[side .. "UpperLeg"], model[side .. "LowerLeg"], model[side .. "Foot"]
	local hip, knee, ankle = side .. "HipRigAttachment", side .. "KneeRigAttachment", side .. "AnkleRigAttachment"
	return { lower[hip], thigh[hip], thigh[knee], shin[knee], shin[ankle], foot[ankle] }
end

local function vector(v)
	return string.format("%.9g %.9g %.9g", v.X, v.Y, v.Z)
end
local function original(obj, name)
	local value = obj:FindFirstChild(name)
	return if value then vector(value.Value) else "none"
end
local function read(t, phase)
	local model, root = t.model, t.root
	local prefix = model.Name .. "-" .. phase .. "-"
	local chain = -root.RootRigAttachment.Position.Y + model.LowerTorso.RootRigAttachment.Position.Y
	local targets = {}
	for _, side in { "Left", "Right" } do
		local nodes = t.sides[side]
		local target = chain + model[side .. "Foot"].Size.Y / 2
		for i, a in nodes do target += (if i % 2 == 1 then -1 else 1) * a.Position.Y end
		table.insert(targets, target)
	end
	PH.note(prefix .. "summary", string.format("%.9g %.9g %.9g %.9g %.9g %.9g",
		if t.value then t.value.Value else 0, t.h.HipHeight, root.Size.Y, targets[1], targets[2], t.h.Health))
	for _, p in t.parts do
		PH.note(prefix .. p.Name, vector(p.Size) .. " / " .. original(p, "OriginalSize") .. " / "
			.. vector(root.CFrame:PointToObjectSpace(p.Position)))
	end
	for _, a in t.endpoints do
		PH.note(prefix .. a.Parent.Name .. "." .. a.Name, vector(a.Position) .. " / " .. original(a, "OriginalPosition"))
	end
	for _, j in t.joints do
		local c0, c1
		if j:IsA("Motor6D") then c0, c1 = j.C0, j.C1
		else c0, c1 = j.Attachment0.CFrame, j.Attachment1.CFrame end
		PH.note(prefix .. "joint." .. j.Name, j.Parent.Name .. " / " .. vector(c0.Position)
			.. " / " .. vector(c1.Position) .. " / " .. vector(j.Transform.Position))
	end
end

local rs = game:GetService("RunService")
build("motor-all", false, "all", "Right")
rs.Heartbeat:Wait()
build("motor-root-right", false, "root-right", "Right")
rs.Heartbeat:Wait()
build("motor-none", false, "none", "Right")
rs.Heartbeat:Wait()
build("constraint-all", true, "all", "Right")
rs.Heartbeat:Wait()
build("motor-left-long", false, "all", "Left")
rs.Heartbeat:Wait()
build("motor-equal", false, "all", nil)
rs.Heartbeat:Wait()
build("motor-stored", false, "all", "Right")
rs.Heartbeat:Wait()
for _, t in cases do
	local m = t.model
	t.parts = { t.root, m.LowerTorso }
	t.endpoints = { t.root.RootRigAttachment, m.LowerTorso.RootRigAttachment }
	t.sides = {}
	for _, side in { "Left", "Right" } do
		for _, suffix in { "UpperLeg", "LowerLeg", "Foot" } do table.insert(t.parts, m[side .. suffix]) end
		t.sides[side] = attachments(m, side)
		for _, a in t.sides[side] do table.insert(t.endpoints, a) end
	end
	t.joints = {}
	for _, v in m:GetDescendants() do
		if (v:IsA("Motor6D") or v:IsA("AnimationConstraint"))
			and (v.Name == "Root" or v.Name:find("Hip") or v.Name:find("Knee") or v.Name:find("Ankle")) then
			table.insert(t.joints, v)
		end
		if m.Name == "motor-stored" and (v:IsA("BasePart") or v:IsA("Attachment")) then
			local old = Instance.new("Vector3Value")
			if v:IsA("BasePart") then old.Name, old.Value = "OriginalSize", v.Size
			else old.Name, old.Value = "OriginalPosition", v.Position end
			old.Parent = v
		end
	end
	read(t, "created")
	rs.Heartbeat:Wait()
end
for i, t in cases do
	local first = 3 + i - 1
	PH.at(first, function()
		local v = Instance.new("NumberValue")
		v.Name, v.Value = "BodyHeightScale", 1
		t.value = v
		v.Parent = t.h
		read(t, "height")
		for _, name in { "BodyWidthScale", "BodyDepthScale", "HeadScale" } do
			local scale = Instance.new("NumberValue")
			scale.Name, scale.Value, scale.Parent = name, 1, t.h
		end
		read(t, "all-scales")
	end)
	for j, target in { { 0.75, "short" }, { 1.5, "tall" }, { 1, "restored" } } do
		PH.at(first + 6 * j, function()
			t.value.Value = target[1]
			read(t, target[2])
		end)
	end
	PH.at(first + 20, function() read(t, "settled") end)
end
for _ = 1, 10 do rs.Heartbeat:Wait() end
PH.run(32)
