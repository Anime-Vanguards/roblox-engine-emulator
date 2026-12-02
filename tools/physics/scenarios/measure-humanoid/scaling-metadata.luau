-- physics: frames=58 context=server tags=humanoid,scaling,metadata studio-version=0.747
local V = Vector3.new

-- Coordinates are relative to the root. All limbs are plain Parts with fixed Motor6D offsets.
local function makeRig(name, position, layout, enabled)
	local m = Instance.new("Model")
	m.Name = name
	local h = Instance.new("Humanoid")
	h.RigType = Enum.HumanoidRigType.R15
	h.HipHeight = 2
	h.AutomaticScalingEnabled = enabled
	local function limb(label, size, offset, parent, joint, collides)
		local p = PH.part({ Name = label, Size = size, CFrame = CFrame.new(position + offset),
			CanCollide = collides == true, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth }, m)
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
	local lower = limb("LowerTorso", V(2, 0.6, 1), V(0, -0.7 + (layout.lower or 0), 0), r, "Root", true)
	local upper = limb("UpperTorso", V(2, 1.4, 1), V(0, 0.3, 0), lower, "Waist", true)
	limb("Head", V(2, 1, 1), V(0, 1.5, 0), upper, "Neck", true)
	for side, sign in { Left = -1, Right = 1 } do
		local arm = limb(side .. "UpperArm", V(1, 0.9, 1), V(sign*1.5, 0.55, 0), upper, side .. "Shoulder")
		local fore = limb(side .. "LowerArm", V(1, 0.8, 1), V(sign*1.5, -0.3, 0), arm, side .. "Elbow")
		limb(side .. "Hand", V(1, 0.3, 1), V(sign*1.5, -0.85, 0), fore, side .. "Wrist")
		local thigh = limb(side .. "UpperLeg", V(1, 0.85, 1), V(sign*0.5, -1.425, 0), lower, side .. "Hip")
		local extra = layout.shin or (if side == "Left" then layout.leftShin or 0 else 0)
		local shin = limb(side .. "LowerLeg", V(1, 0.85 + extra, 1), V(sign*0.5, -2.275 - extra / 2, 0), thigh, side .. "Knee")
		limb(side .. "Foot", V(1, 0.3, 1), V(sign*0.5, -2.85 - extra, 0), shin, side .. "Ankle")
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
local function attachments(m, layout)
	for _, j in m:GetDescendants() do
		if not j:IsA("Motor6D") then continue end
		local parentY, childY = 0, 0
		if j.Name == "Root" then
			parentY, childY = layout.rootParent or 0, layout.rootChild or 0
		elseif j.Name:find("Ankle") then
			parentY, childY = layout.ankleParent or 0, layout.ankleChild or 0
		elseif j.Name:find("Hip") then
			parentY = layout.hipParent or 0
		end
		if layout.jointCenters and (j.Name:find("Hip") or j.Name:find("Knee") or j.Name:find("Ankle")) then
			parentY, childY = j.Part1.Size.Y / 2, j.Part1.Size.Y / 2
		end
		for i, part in { j.Part0, j.Part1 } do
			local a = Instance.new("Attachment")
			a.Name = j.Name .. "RigAttachment"
			a.CFrame = (if i == 1 then j.C0 else j.C1) + V(0, if i == 1 then parentY else childY, 0)
			a.Parent = part
		end
	end
end
local lanes = {}
local function value3(parent, name, vector)
	local v = parent:FindFirstChild(name) or Instance.new("Vector3Value")
	v.Name, v.Value, v.Parent = name, vector, parent
end
local function read(t, phase)
	local sizes, positions = 0, 0
	for _, v in t.m:GetDescendants() do
		if v:IsA("Vector3Value") then
			if v.Name == "OriginalSize" then sizes += 1 end
			if v.Name == "OriginalPosition" then positions += 1 end
		end
	end
	PH.note(t.label .. "-summary", string.format("%s %d %d %.9g %.9g %.9g %.9g", phase, sizes, positions,
		t.h.HipHeight, t.root.Size.Y, t.h.HipHeight + t.root.Size.Y / 2, t.root.Position.Y - 32))
	for _, name in { "HumanoidRootPart", "LowerTorso", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot" } do
		local part = t.m[name]
		local original = part:FindFirstChild("OriginalSize")
		PH.note(t.label .. "-" .. name, string.format("%s %.9g %s", phase, part.Size.Y,
			if original then string.format("%.9g", original.Value.Y) else "none"))
		for _, a in part:GetChildren() do
			if a:IsA("Attachment") then
				local op = a:FindFirstChild("OriginalPosition")
				PH.note(t.label .. "-" .. name .. "-" .. a.Name, string.format("%s %.9g %s", phase,
					a.Position.Y, if op then string.format("%.9g", op.Value.Y) else "none"))
			end
		end
	end
end
local function trial(label, enabled, layout, mode)
	local c = V(#lanes * 23, 32, 0)
	floorAt("Floor", c - V(0, 1, 0), V(20, 2, 20))
	local h, root, m = makeRig(label, c + V(0, 3, 0), layout, enabled)
	if mode ~= "bare" then attachments(m, layout) end
	if mode == "feet" then
		for _, side in { "Left", "Right" } do
			local foot = m[side .. "Foot"]
			local a = Instance.new("Attachment")
			a.Name, a.Position, a.Parent = side .. "FootAttachment", V(0, -foot.Size.Y / 2, 0), foot
		end
	elseif mode == "stored" or mode == "biased" then
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				local scale = if mode == "biased" and d.Name == "LeftLowerLeg" then 1.25 else 1
				value3(d, "OriginalSize", d.Size * scale)
			elseif d:IsA("Attachment") then
				local offset = if mode == "biased" and d.Parent == root then V(0, 0.2, 0) else Vector3.zero
				value3(d, "OriginalPosition", d.Position + offset)
			end
		end
	elseif mode == "rebuild" then
		h:BuildRigFromAttachments()
	end
	local t = { label = label, h = h, root = root, m = m }
	table.insert(lanes, t)
	read(t, "created")
end
trial("bare", true, {}, "bare")
trial("authored", true, {}, "ordinary")
trial("scaling-off", false, {}, "ordinary")
trial("feet", true, {}, "feet")
trial("prepopulated", true, {}, "stored")
trial("perturbed-originals", true, {}, "biased")
trial("anatomical", true, { jointCenters = true, shin = 0.8 }, "ordinary")
trial("rebuilt", true, {}, "rebuild")
PH.at(7, function()
	for _, t in lanes do
		for _, name in { "BodyHeightScale", "BodyWidthScale", "BodyDepthScale", "HeadScale" } do
			local v = t.h:FindFirstChild(name) or Instance.new("NumberValue")
			v.Name, v.Value, v.Parent = name, 1, t.h
			if name == "BodyHeightScale" then t.value = v end
		end
	end
end)
for _, target in { { 18, 1.5 }, { 34, 0.75 }, { 48, 1 } } do
	PH.at(target[1], function() for _, t in lanes do t.value.Value = target[2] end end)
end
for _, frame in { 5, 7, 8, 12, 17, 18, 19, 23, 31, 34, 35, 40, 47, 48, 49, 56 } do
	PH.at(frame, function() for _, t in lanes do read(t, "sample") end end)
end
for _ = 1, 8 do rs.Heartbeat:Wait() end
PH.run(58)
