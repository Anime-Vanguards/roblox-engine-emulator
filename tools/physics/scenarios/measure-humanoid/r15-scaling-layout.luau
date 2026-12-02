-- physics: frames=38 context=server tags=humanoid,standing,scaling,attachments studio-version=0.747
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
local layouts = {
	{ name = "base" },
	{ name = "long-shins", shin = 0.8 },
	{ name = "left-shin", leftShin = 0.8 },
	{ name = "ankle-pair", ankleParent = 0.35, ankleChild = 0.35 },
	{ name = "ankle-parent", ankleParent = 0.35 },
	{ name = "ankle-child", ankleChild = 0.35 },
	{ name = "hip-parent", hipParent = 0.35 },
	{ name = "root-parent-up", rootParent = 0.4 },
	{ name = "root-parent-down", rootParent = -0.4 },
	{ name = "root-child", rootChild = 0.4 },
	{ name = "lower-torso", lower = -0.4 },
	{ name = "joint-centers", jointCenters = true },
	{ name = "long-joint-centers", jointCenters = true, shin = 0.8 },
}
local lanes = {}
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
local function trial(layout, enabled, scale)
	local label = layout.name .. "-" .. (if enabled then "on" else "off") .. "-" .. scale
	local c = V(#lanes * 28, 32, 0)
	floorAt("Floor", c - V(0, 1, 0), V(25, 2, 25))
	local h, r, m = makeRig(label, c + V(0, 4, 0), layout, enabled)
	attachments(m, layout)
	table.insert(lanes, { label = label, h = h, r = r, m = m, scale = scale })
	if layout.name == "base" or layout.name == "long-joint-centers" then
		PH.trace(r, label)
		PH.traceHumanoid(h, label .. "-h")
	end
	if #lanes % 2 == 0 then rs.Heartbeat:Wait() end
end
for _, layout in layouts do
	trial(layout, true, 0.75)
	trial(layout, true, 1.5)
end
trial(layouts[1], false, 1.5)
trial(layouts[#layouts], false, 1.5)
for _ = 1, 8 do rs.Heartbeat:Wait() end
PH.at(5, function()
	for _, t in lanes do
		for _, name in { "BodyHeightScale", "BodyWidthScale", "BodyDepthScale", "HeadScale" } do
			local n = t.h:FindFirstChild(name) or Instance.new("NumberValue")
			n.Name, n.Value, n.Parent = name, 1, t.h
			if name == "BodyHeightScale" then t.value = n end
		end
	end
end)
PH.at(18, function() for _, t in lanes do t.value.Value = t.scale end end)
local function attachmentY(part, name)
	local a = part:FindFirstChild(name)
	return if a and a:IsA("Attachment") then string.format("%.9g", a.Position.Y) else "missing"
end
for _, frame in { 4, 6, 12, 17, 19, 23, 36 } do
	PH.at(frame, function()
		for _, t in lanes do
			local h, r, m = t.h, t.r, t.m
			local function localY(part) return r.CFrame:PointToObjectSpace(part.Position).Y end
			PH.note(t.label .. "-height", string.format("%.9g %.9g %.9g %.9g %.9g %.9g %.9g %.9g %s %s",
				h.HipHeight, r.Size.Y, h.HipHeight + r.Size.Y / 2, r.Position.Y - 32, localY(m.LowerTorso),
				m.LeftLowerLeg.Size.Y, localY(m.LeftFoot), localY(m.RightFoot), h.FloorMaterial.Name, h:GetState().Name))
			PH.note(t.label .. "-attachments", table.concat({
				attachmentY(r, "RootRigAttachment"), attachmentY(m.LowerTorso, "RootRigAttachment"),
				attachmentY(m.LowerTorso, "LeftHipRigAttachment"), attachmentY(m.LeftUpperLeg, "LeftHipRigAttachment"),
				attachmentY(m.LeftLowerLeg, "LeftAnkleRigAttachment"), attachmentY(m.LeftFoot, "LeftAnkleRigAttachment")
			}, " "))
		end
	end)
end
PH.watch(rs.PostSimulation, "dt")
PH.run(38)
