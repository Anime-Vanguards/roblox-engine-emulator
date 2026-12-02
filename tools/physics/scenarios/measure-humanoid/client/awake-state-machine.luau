-- physics: frames=786 context=client tags=humanoid,sleep,state-machine,anchoring studio-version=0.747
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

local function floorAt(name, center, size, material)
	return PH.part({ Name = name, Anchored = true, Size = size, Position = center,
		Material = material or Enum.Material.Concrete, TopSurface = Enum.SurfaceType.Smooth,
		BottomSurface = Enum.SurfaceType.Smooth })
end

local rs = game:GetService("RunService")
floorAt("Floor", V(0, 31.5, 0), V(90, 1, 90))
local characters = 0
for _, player in game:GetService("Players"):GetPlayers() do
	if player.Character and player.Character:IsDescendantOf(workspace) then characters += 1 end
end
PH.note("empty-awake", workspace:GetNumAwakeParts())
PH.note("player-characters", characters)
local h, root, rig = makeRig("StandingR6", V(0, 35, 0))
local warm = 0
for _ = 1, 180 do warm += rs.PostSimulation:Wait() end
PH.note("settling-seconds", warm)

local stage = "initial"
local elapsed = 0
local function read(where)
	local v, w = root.AssemblyLinearVelocity, root.AssemblyAngularVelocity
	PH.note("awake", string.format("%s %s %.9g %d %d %d %d %d %s %s %.9g %.9g %.9g %.9g",
		stage, where, elapsed, workspace:GetNumAwakeParts(), if h.EvaluateStateMachine then 1 else 0,
		if h.Parent == rig then 1 else 0, if root.Anchored then 1 else 0, if h.RootPart == root then 1 else 0,
		h:GetState().Name, h.FloorMaterial.Name, root.Position.Y, v.Magnitude, w.Magnitude, root.CFrame.UpVector.Y))
end
local function change(frame, nextStage, write)
	PH.at(frame, function()
		read("before-" .. nextStage)
		stage = nextStage
		write()
		read("after-" .. nextStage)
	end)
end
PH.trace(root, "rig")
PH.traceHumanoid(h, "humanoid")
PH.watch(h.StateChanged, "state")
change(31, "disabled", function() h.EvaluateStateMachine = false end)
change(211, "enabled", function() h.EvaluateStateMachine = true end)
change(301, "removed", function() h.Parent = nil end)
change(481, "returned", function() h.Parent = rig end)
change(571, "anchored", function() root.Anchored = true end)
change(616, "released", function() root.Anchored = false end)
PH.watch(rs.PostSimulation, "dt", function(dt)
	elapsed += dt
	read("post")
	return dt
end)
PH.run(786)
