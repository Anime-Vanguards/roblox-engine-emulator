-- physics: frames=32 context=client tags=humanoid,r15,scale,attachments studio-version=0.747
local V = Vector3.new
local cases = {}

local function build(name, owner, longSide, leftHipY, rightHipY)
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
		local joint = Instance.new("Motor6D")
		joint.Part0, joint.Part1 = p0, part
		joint.C0, joint.C1 = a0.CFrame, a1.CFrame
		local rightLeg = isLeg and jointName:sub(1, 5) == "Right"
		local childOwns = owner == "all"
			or (owner == "root-right" and (jointName == "Root" or rightLeg))
			or (owner == "root-left" and (jointName == "Root" or (isLeg and not rightLeg)))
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
		local shift = if side == "Left" then leftHipY else rightHipY
		local thigh = limb(side .. "UpperLeg", V(1, 0.85, 1), V(sign * 0.5, -1.425 + shift, 0), lower, side .. "Hip")
		local shin = limb(side .. "LowerLeg", V(1, 0.85 + extra, 1), V(sign * 0.5, -2.275 - extra / 2 + shift, 0), thigh, side .. "Knee")
		limb(side .. "Foot", V(1, 0.3, 1), V(sign * 0.5, -2.85 - extra + shift, 0), shin, side .. "Ankle")
	end
	PH.part({ Name = "Floor", Size = V(22, 1, 22), Position = position - V(0, 3.5, 0), Anchored = true })
	local humanoid = Instance.new("Humanoid")
	humanoid.RigType, humanoid.HipHeight = Enum.HumanoidRigType.R15, 2
	model.PrimaryPart = root
	humanoid.Parent, model.Parent = model, workspace
	if game:GetService("RunService"):IsServer() then root:SetNetworkOwner(nil) end
	table.insert(cases, { model = model, h = humanoid, root = root })
end

local rs = game:GetService("RunService")
local layouts = {
	{ "level", "all", "Right", 0, 0 },
	{ "short-left-low", "all", "Right", -0.3, 0 },
	{ "short-right-low", "all", "Left", 0, -0.3 },
	{ "both-low", "all", "Right", -0.3, -0.3 },
	{ "both-high", "all", "Right", 0.3, 0.3 },
	{ "long-right-high", "all", "Right", 0, 0.6 },
	{ "left-only-left-low", "root-left", "Right", -0.3, 0 },
	{ "left-only-right-low", "root-left", "Right", 0, -0.3 },
	{ "right-only-left-low", "root-right", "Left", -0.3, 0 },
	{ "right-only-right-low", "root-right", "Left", 0, -0.3 },
	{ "shifted-level", "all", "Right", 0, 0, true },
	{ "shifted-low", "all", "Right", -0.3, 0, true },
}
local function numbers(...)
	local list = { ... }
	for i, x in list do list[i] = string.format("%.9g", x) end
	return table.concat(list, " ")
end
local function vec(v)
	return numbers(v.X, v.Y, v.Z)
end
local function measure(t, stage)
	local r, lower, h = t.root, t.model.LowerTorso, t.h
	local a0, a1 = r.RootRigAttachment, lower.RootRigAttachment
	local motor = lower:FindFirstChild("Root") or r:FindFirstChild("Root")
	local prefix = t.model.Name .. "-" .. stage .. "-"
	PH.note(prefix .. "height", numbers(if t.scale then t.scale.Value else 0, h.HipHeight, r.Size.Y, lower.Size.Y,
		lower.LeftHipRigAttachment.Position.Y, lower.RightHipRigAttachment.Position.Y))
	for name, attachment in { rootAttachment = a0, torsoAttachment = a1 } do
		local original = attachment:FindFirstChild("OriginalPosition")
		PH.note(prefix .. name, numbers(attachment.CFrame:GetComponents()) .. " / " .. (if original then vec(original.Value) else "none"))
	end
	for name, cf in { C0 = motor.C0, C1 = motor.C1, transform = motor.Transform,
		torsoInRoot = r.CFrame:ToObjectSpace(lower.CFrame), rootWorld = r.CFrame } do
		PH.note(prefix .. name, numbers(cf:GetComponents()))
	end
end
for _, layout in layouts do
	build(layout[1], layout[2], layout[3], layout[4], layout[5])
	local t = cases[#cases]
	if layout[6] then
		local r, lower = t.root, t.model.LowerTorso
		local extra = CFrame.new(0.11, 0.23, -0.17) * CFrame.Angles(0.19, -0.24, 0.31)
		local a0, a1 = r.RootRigAttachment, lower.RootRigAttachment
		a0.CFrame, a1.CFrame = a0.CFrame * extra, a1.CFrame * extra
		local m = lower.Root
		m.C0, m.C1 = a0.CFrame, a1.CFrame
	end
	measure(t, "created")
	rs.Heartbeat:Wait()
end
for i, t in cases do
	local first = 3 + math.floor((i - 1) / 2)
	PH.at(first, function()
		local value = Instance.new("NumberValue")
		value.Name, value.Value = "BodyHeightScale", 1
		t.scale = value
		measure(t, "before")
		value.Parent = t.h
		measure(t, "height")
	end)
	for j, c in { { 0.75, "short" }, { 1.5, "tall" }, { 1, "restored" } } do
		PH.at(first + 7 * j, function()
			t.scale.Value = c[1]
			measure(t, c[2])
		end)
	end
end
for _ = 1, 10 do rs.Heartbeat:Wait() end
PH.run(32)
