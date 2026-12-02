-- physics: frames=106 context=server tags=humanoid,floor,reach,jump studio-version=0.747
local V = Vector3.new

-- Coordinates are relative to the root. All limbs are plain Parts with fixed Motor6D offsets.
local function makeRig(name, position, fifteen, options)
	local m = Instance.new("Model")
	m.Name = name
	local h = Instance.new("Humanoid")
	h.RigType = if fifteen then Enum.HumanoidRigType.R15 else Enum.HumanoidRigType.R6
	for key, value in options or {} do
		h[key] = value
	end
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

local function watch(h, r, name)
	PH.trace(r, name)
	PH.traceHumanoid(h, name .. "-h")
	PH.watch(h.StateChanged, name .. "-state")
end

local lane = 0
local scans = {}
local function trial(label, fifteen, clearance, mode, speed)
	lane += 1
	local c = V(lane * 14, 32, 0)
	local ground = floorAt("Floor", c - V(0, 0.5, 0), V(12, 1, 16), Enum.Material.Metal)
	local h, r, model = makeRig(label, c + V(0, clearance, 0), fifteen, {
		HipHeight = clearance - (if fifteen then 1 else 3), AutomaticScalingEnabled = false,
		UseJumpPower = true, JumpPower = 50 })
	watch(h, r, label)
	if mode == "outward" or mode == "inward" then
		local attachment = Instance.new("Attachment", r)
		local hold = Instance.new("AlignPosition")
		hold.Attachment0 = attachment
		hold.Mode = Enum.PositionAlignmentMode.OneAttachment
		hold.Position = r.Position
		hold.ApplyAtCenterOfMass = true
		hold.RigidityEnabled = true
		hold.Parent = r
		PH.trace(ground, label .. "-floor")
		table.insert(scans, { floor = ground, cf = ground.CFrame, root = r, humanoid = h,
			label = label, outward = mode == "outward", lo = 0, hi = 16, mid = 8 })
	else
		PH.at(9, function()
			if mode == "jump" then
				h.Jump = true
			elseif mode == "rise" then
				r.AssemblyLinearVelocity = V(0, speed, 0)
			else
				model:PivotTo(model:GetPivot() + V(0, 10, 0))
				r.AssemblyLinearVelocity = V(0, -speed, 0)
			end
		end)
	end
end
for _, fifteen in { false, true } do
	local prefix = if fifteen then "r15" else "r6"
	for _, clearance in { 3, 5 } do
		for _, side in { "outward", "inward" } do
			trial(prefix .. "-" .. side .. "-" .. clearance, fifteen, clearance, side, 0)
		end
		trial(prefix .. "-jump-" .. clearance, fifteen, clearance, "jump", 0)
	end
	for _, speed in { 0, 25, 65 } do trial(prefix .. "-drop-" .. speed, fifteen, 3, "drop", speed) end
	for _, speed in { 14, 40 } do trial(prefix .. "-rise-" .. speed, fifteen, 3, "rise", speed) end
end
-- For each trial, approach the candidate either from a supported floor or from open air.
for trial = 1, 10 do
	local start = 2 + (trial - 1) * 10
	PH.at(start, function()
		for _, t in scans do
			t.floor.CFrame = t.cf - V(0, if t.outward then 0 else 16, 0)
		end
	end)
	PH.at(start + 4, function()
		for _, t in scans do
			PH.note(t.label .. "-baseline", string.format("%d %s", trial, t.humanoid.FloorMaterial.Name))
			t.mid = (t.lo + t.hi) / 2
			t.floor.CFrame = t.cf - V(0, t.mid, 0)
		end
	end)
	PH.at(start + 9, function()
		for _, t in scans do
			local material = t.humanoid.FloorMaterial
			if material == Enum.Material.Metal then t.lo = t.mid else t.hi = t.mid end
			PH.note(t.label .. "-bracket", string.format("%d %.7g %.7g %.7g %.9g %.9g %s %s",
				trial, t.mid, t.lo, t.hi, t.root.Position.Y - (t.floor.Position.Y + 0.5),
				t.root.AssemblyLinearVelocity.Y, material.Name, t.humanoid:GetState().Name))
		end
	end)
end
local rs = game:GetService("RunService")
for _ = 1, 16 do rs.Heartbeat:Wait() end
PH.watch(rs.PostSimulation, "dt")
PH.run(106)
