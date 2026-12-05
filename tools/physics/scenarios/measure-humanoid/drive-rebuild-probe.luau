-- physics: frames=45 context=server tags=humanoid,ball-socket,platform-stand,r6 studio-version=0.747
-- Walking R6 rigs at PH30: PlatformStand only, shoulder Motor6Ds swapped for BallSocketConstraints (in PreSimulation or
-- in the Heartbeat before), both, all four limbs swapped and made collidable or left non-collidable, or a part welded to the
-- torso (HUMANOID-O and NEXTGEN-CORE: which write stops the Humanoid's drive in the step it is made in, and whether a freed
-- limb can be its floor; characters/socket-ragdoll's f22 solve had no Humanoid rows).
game:GetService("Players").CharacterAutoLoads = false

local V = Vector3.new
local CF = CFrame.new
local rs = game:GetService("RunService")

PH.part({ Name = "Floor", Size = V(400, 1, 200), CFrame = CF(0, -0.5, 0), Anchored = true })

local function rig(name, position)
	local model = Instance.new("Model")
	model.Name = name
	local function limb(label, size, offset, solid)
		return PH.part({ Name = label, Size = size, Position = position + offset, CanCollide = solid }, model)
	end
	local function motor(label, first, second)
		local m = Instance.new("Motor6D")
		m.Name, m.Part0, m.Part1 = label, first, second
		m.C0 = first.CFrame:ToObjectSpace(second.CFrame)
		m.Parent = first
	end
	local root = limb("HumanoidRootPart", V(2, 2, 1), V(0, 0, 0), false)
	root.RootPriority = 127
	local torso = limb("Torso", V(2, 2, 1), V(0, 0, 0), true)
	motor("RootJoint", root, torso)
	motor("Neck", torso, limb("Head", V(2, 1, 1), V(0, 1.5, 0), true))
	for _, side in { -1, 1 } do
		local prefix = if side < 0 then "Left" else "Right"
		motor(prefix .. " Shoulder", torso, limb(prefix .. " Arm", V(1, 2, 1), V(side * 1.5, 0, 0), false))
		motor(prefix .. " Hip", torso, limb(prefix .. " Leg", V(1, 2, 1), V(side * 0.5, -2, 0), false))
	end
	local h = Instance.new("Humanoid")
	h.RigType = Enum.HumanoidRigType.R6
	h.Parent = model
	model.PrimaryPart = root
	model.Parent = workspace
	return model, h, root
end

local function swap(model, all, solid)
	for _, m in model:GetDescendants() do
		if m:IsA("Motor6D") and (m.Name:find("Shoulder") or all and m.Name:find("Hip")) then
			local first, second = m.Part0, m.Part1
			local at = CF((first.Position + second.Position) / 2)
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.CFrame, a1.CFrame = first.CFrame:ToObjectSpace(at), second.CFrame:ToObjectSpace(at)
			a0.Parent, a1.Parent = first, second
			local socket = Instance.new("BallSocketConstraint")
			socket.Attachment0, socket.Attachment1 = a0, a1
			socket.Parent = first
			m:Destroy()
			if solid then second.CanCollide = true end
		end
	end
end

local lanes = {
	{ "ctrl", function() end },
	{ "ps", function(_, h) h.PlatformStand = true end },
	{ "swap", function(model) swap(model) end },
	{ "swapps", function(model, h) h.PlatformStand = true; swap(model) end },
	{ "swaphb", nil },
	{ "limbscol", function(model) swap(model, true, true) end },
	{ "limbsfree", function(model) swap(model, true, false) end },
	{ "weld", function(model)
		local torso = model.Torso
		local extra = PH.part({ Name = "Extra", Size = V(1, 1, 1), CFrame = torso.CFrame * CF(0, 0, 1), CanCollide = false }, model)
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = torso, extra
		w.Parent = torso
	end },
}

for i, lane in lanes do
	local name, write = lane[1], lane[2]
	local model, h, root = rig(name, V(-150, 3, i * 20 - 90))
	PH.trace(root, name)
	PH.trace(model["Left Leg"], name .. "-leg")
	PH.trace(model["Left Arm"], name .. "-arm")
	PH.watch(h.StateChanged, name .. "-state")
	PH.at(2, function() h:Move(Vector3.xAxis) end)
	if write then
		PH.at(30, function() write(model, h) end)
	else
		PH.at(29, function() rs.Heartbeat:Once(function() swap(model) end) end)
	end
end

PH.watch(rs.PostSimulation, "dt")
PH.run(45)
