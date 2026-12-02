-- physics: frames=170 context=server tags=humanoid,climbing,contact studio-version=0.747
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

local touchConnections = {}
local layouts = { "flush", "gap-small", "gap-large", "slab", "live", "anchored-rig", "truss" }
local function part(name, center, size)
	return PH.part({ Name = name, Anchored = true, Position = center, Size = size,
		TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth })
end
for index, layout in layouts do
	local c = V(0, 32, index * 36)
	local targetPosition = c + V(7, 3, 0)
	local floor = part("Floor", c - V(0, 0.5, 0), V(110, 1, 30))
	floor.Material = Enum.Material.Concrete
	local h, root, model = makeRig(layout, c + V(0, 3, 0))
	local surfaces = {}
	if layout == "live" or layout == "anchored-rig" then
		local th, tr, tm = makeRig("Target", targetPosition)
		if layout == "anchored-rig" then tr.Anchored = true end
		surfaces[tm.Torso], surfaces[tm.Head] = "torso", "head"
		PH.trace(tr, layout .. "-target")
		PH.traceHumanoid(th, layout .. "-target-h")
	elseif layout == "truss" then
		local truss = PH.part({ ClassName = "TrussPart", Name = "Truss", Anchored = true,
			Size = V(2, 14, 2), Position = c + V(7, 7, 0) })
		surfaces[truss] = "truss"
	elseif layout == "slab" then
		local slab = part("Slab", targetPosition + V(0, 0.5, 0), V(2, 3, 1))
		surfaces[slab] = "slab"
	else
		local gap = if layout == "gap-small" then 0.02 elseif layout == "gap-large" then 0.10 else 0
		local torso = part("Torso", targetPosition, V(2, 2, 1))
		local head = part("Head", targetPosition + V(0, 1.5 + gap, 0), V(2, 1, 1))
		surfaces[torso], surfaces[head] = "torso", "head"
	end
	for _, body in { model.Torso, model.Head } do
		table.insert(touchConnections, body.Touched:Connect(function(other)
			if surfaces[other] then PH.note(layout .. "-touch", body.Name .. " " .. surfaces[other]) end
		end))
	end
	PH.trace(root, layout)
	PH.traceHumanoid(h, layout .. "-h")
	PH.watch(h.StateChanged, layout .. "-state")
	PH.watch(h.Climbing, layout .. "-climb")
	PH.at(35, function() h:Move(Vector3.xAxis) end)
end
local rs = game:GetService("RunService")
for _ = 1, 3 do rs.Heartbeat:Wait() end
PH.watch(rs.PostSimulation, "dt")
PH.run(170)
for _, c in touchConnections do c:Disconnect() end
