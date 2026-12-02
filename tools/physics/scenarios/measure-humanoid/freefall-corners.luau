-- physics: frames=142 context=server tags=humanoid,freefall,friction,contact studio-version=0.747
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

local state = Enum.HumanoidStateType
local rs = game:GetService("RunService")
local layouts = { "broad", "positive-corner", "negative-corner", "four-outer", "center", "four-inner" }
local index = 0

for _, layout in layouts do
	for _, friction in { 0, 1 } do
		for _, evaluated in { true, false } do
			index += 1
			local label = layout .. "-" .. (if friction == 0 then "smooth" else "rough")
				.. "-" .. (if evaluated then "on" else "off")
			local c = V(((index - 1) % 6) * 70, 20, math.floor((index - 1) / 6) * 70)
			local h, root, model = makeRig(label, c + V(0, 15, 0))
			local torso = model.Torso
			local coefficients = PhysicalProperties.new(0.7, friction, 0, 100, 100)
			for _, body in model:GetChildren() do
				if body:IsA("BasePart") then body.CustomPhysicalProperties = coefficients end
			end
			local sites = {}
			local function pad(x, z, width, depth)
				local part = PH.part({ Name = "Catch" .. (#sites + 1), Anchored = true,
					Size = V(width, 1, depth), Position = c + V(x, -0.5, z),
					TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth,
					Material = Enum.Material.Brick, CustomPhysicalProperties = coefficients })
				table.insert(sites, part)
			end
			if layout == "broad" then
				pad(0, 0, 60, 60)
			elseif layout == "positive-corner" or layout == "negative-corner" then
				local sign = if layout == "positive-corner" then 1 else -1
				pad(sign * 10.91, 10.41, 20, 20)
			elseif layout == "center" then
				pad(0, 0, 0.18, 0.18)
			else
				local outer = layout == "four-outer"
				for _, sx in { -1, 1 } do
					for _, sz in { -1, 1 } do
						pad(sx * (if outer then 0.96 else 0.8), sz * (if outer then 0.46 else 0.4), 0.10, 0.10)
					end
				end
			end
			local deck = PH.part({ Name = "Deck", Anchored = true, Size = V(16, 1, 16),
				Position = c + V(0, 11.5, 0), Material = Enum.Material.Concrete })
			PH.trace(root, label)
			PH.trace(torso, label .. "-torso")
			PH.traceHumanoid(h, label .. "-h")
			PH.at(0, function()
				PH.note(label .. "-center", string.format("%.9g %.9g %.9g %.9g %.9g", c.X, c.Z,
					torso.CurrentPhysicalProperties.Friction, sites[1].CurrentPhysicalProperties.Friction,
					root.AssemblyMass))
				for _, site in sites do
					PH.note(label .. "-site", string.format("%.9g %.9g %.9g %.9g", site.Position.X - c.X,
						site.Position.Z - c.Z, site.Size.X, site.Size.Z))
				end
			end)
			PH.at(36, function()
				h:SetStateEnabled(state.Landed, false)
				h.EvaluateStateMachine = evaluated
			end)
			PH.at(40, function() deck:Destroy() end)
			for frame = 55, 110 do
				PH.at(frame, function()
					local mask = 0
					for _, other in torso:GetTouchingParts() do
						local site = table.find(sites, other)
						if site then mask += 2 ^ (site - 1) end
					end
					PH.note(label .. "-touch", mask)
				end)
			end
			if index % 4 == 0 then rs.Heartbeat:Wait() end
		end
	end
end

PH.watch(rs.PostSimulation, "dt")
PH.run(142)
