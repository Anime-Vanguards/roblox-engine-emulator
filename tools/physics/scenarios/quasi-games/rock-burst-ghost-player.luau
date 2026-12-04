-- physics: frames=90 context=server tags=quasi-games,debris,collision-groups,velocity,burst,shrink,humanoid,r6
-- Seven 0.6x0.8x0.4 rocks get Velocity writes forward and up from in front of a placed unit, fly through a player rig whose collision group ignores theirs, land, shrink to nothing from PH58 and are removed at PH88.
local V = Vector3.new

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
	local rootAttachment = Instance.new("Attachment")
	rootAttachment.Name = "RootAttachment"
	rootAttachment.Parent = root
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
	return model, h, root, torso
end

local function watchRig(model, h, label)
	PH.traceModel(model, label)
	PH.traceHumanoid(h, label .. "-humanoid")
	PH.watch(h.StateChanged, label .. "-state", function(_, new) return new.Name end)
end

PH.part({ Name = "Floor", Size = V(200, 1, 200), CFrame = CFrame.new(0, -0.5, 0), Anchored = true })
local PhysicsService = game:GetService("PhysicsService")
for _, group in { "CovVisuals", "CovPlayer", "CovUnits" } do PhysicsService:RegisterCollisionGroup(group) end
PhysicsService:CollisionGroupSetCollidable("CovPlayer", "CovVisuals", false)
PhysicsService:CollisionGroupSetCollidable("CovPlayer", "CovPlayer", false)
local unit, unitHumanoid, unitRoot = rig("Unit", V(-2, 3, 0))
unitHumanoid.EvaluateStateMachine = false
for _, p in unit:GetDescendants() do
	if p:IsA("BasePart") then
		p.CanCollide, p.CanTouch, p.Massless, p.CollisionGroup = false, false, true, "CovUnits"
	end
end
unitRoot.Anchored = true
local player, h = rig("Player", V(4.4, 3, 3.3))
for _, p in player:GetDescendants() do
	if p:IsA("BasePart") then p.CollisionGroup = "CovPlayer" end
end
watchRig(player, h, "player")
local origin = CFrame.lookAlong(V(-0.4, 1, 1.2), V(0.8, 0, 0.6))
local rocks = {}
PH.at(10, function()
	do
		local rock = Instance.new("Part")
		rock.Anchored = false
		rock.Name = "Rock1"
		rock.Shape = Enum.PartType.Block
		rock.Size = V(0.6, 0.8, 0.4)
		rock.CanCollide = true
		rock.CollisionGroup = "CovVisuals"
		rock.CFrame = origin + V(-0.2822, 0, -0.7882)
		rock.Velocity = V(27.2328, 18.769, 8.8069)
		rock.CFrame = rock.CFrame * CFrame.Angles(math.rad(36.0201), math.rad(30.4998), math.rad(39.3277))
		rock.Parent = workspace
		rock:SetNetworkOwner(nil)
		rocks[1] = rock
		PH.trace(rock)
	end
	do
		local rock = Instance.new("Part")
		rock.Anchored = false
		rock.Name = "Rock2"
		rock.Shape = Enum.PartType.Block
		rock.Size = V(0.6, 0.8, 0.4)
		rock.CanCollide = true
		rock.CollisionGroup = "CovVisuals"
		rock.CFrame = origin + V(-0.1337, 0, 0.095)
		rock.Velocity = V(22.7624, 9.6066, 24.9423)
		rock.CFrame = rock.CFrame * CFrame.Angles(math.rad(36.7896), math.rad(32.0468), math.rad(34.9613))
		rock.Parent = workspace
		rock:SetNetworkOwner(nil)
		rocks[2] = rock
		PH.trace(rock)
	end
	do
		local rock = Instance.new("Part")
		rock.Anchored = false
		rock.Name = "Rock3"
		rock.Shape = Enum.PartType.Block
		rock.Size = V(0.6, 0.8, 0.4)
		rock.CanCollide = true
		rock.CollisionGroup = "CovVisuals"
		rock.CFrame = origin + V(-0.4765, 0, 0.6997)
		rock.Velocity = V(14.1814, 14.9414, 26.1297)
		rock.CFrame = rock.CFrame * CFrame.Angles(math.rad(45.1768), math.rad(46.2531), math.rad(47.977))
		rock.Parent = workspace
		rock:SetNetworkOwner(nil)
		rocks[3] = rock
		PH.trace(rock)
	end
	do
		local rock = Instance.new("Part")
		rock.Anchored = false
		rock.Name = "Rock4"
		rock.Shape = Enum.PartType.Block
		rock.Size = V(0.6, 0.8, 0.4)
		rock.CanCollide = true
		rock.CollisionGroup = "CovVisuals"
		rock.CFrame = origin + V(0.7792, 0, 0.0594)
		rock.Velocity = V(15.8135, 9.8251, 26.6245)
		rock.CFrame = rock.CFrame * CFrame.Angles(math.rad(43.0631), math.rad(46.9924), math.rad(44.9579))
		rock.Parent = workspace
		rock:SetNetworkOwner(nil)
		rocks[4] = rock
		PH.trace(rock)
	end
	do
		local rock = Instance.new("Part")
		rock.Anchored = false
		rock.Name = "Rock5"
		rock.Shape = Enum.PartType.Block
		rock.Size = V(0.6, 0.8, 0.4)
		rock.CanCollide = true
		rock.CollisionGroup = "CovVisuals"
		rock.CFrame = origin + V(-0.0159, 0, -0.6973)
		rock.Velocity = V(29.1068, 5.7334, 13.9284)
		rock.CFrame = rock.CFrame * CFrame.Angles(math.rad(46.4227), math.rad(49.6068), math.rad(46.3994))
		rock.Parent = workspace
		rock:SetNetworkOwner(nil)
		rocks[5] = rock
		PH.trace(rock)
	end
	do
		local rock = Instance.new("Part")
		rock.Anchored = false
		rock.Name = "Rock6"
		rock.Shape = Enum.PartType.Block
		rock.Size = V(0.6, 0.8, 0.4)
		rock.CanCollide = true
		rock.CollisionGroup = "CovVisuals"
		rock.CFrame = origin + V(-0.856, 0, -0.2219)
		rock.Velocity = V(16.1889, 14.4749, 7.6363)
		rock.CFrame = rock.CFrame * CFrame.Angles(math.rad(48.9408), math.rad(37.2154), math.rad(33.0727))
		rock.Parent = workspace
		rock:SetNetworkOwner(nil)
		rocks[6] = rock
		PH.trace(rock)
	end
	do
		local rock = Instance.new("Part")
		rock.Anchored = false
		rock.Name = "Rock7"
		rock.Shape = Enum.PartType.Block
		rock.Size = V(0.6, 0.8, 0.4)
		rock.CanCollide = true
		rock.CollisionGroup = "CovVisuals"
		rock.CFrame = origin + V(0.2125, 0, 0.3493)
		rock.Velocity = V(25.806, 7.6973, 23.4299)
		rock.CFrame = rock.CFrame * CFrame.Angles(math.rad(40.2201), math.rad(33.3158), math.rad(39.5487))
		rock.Parent = workspace
		rock:SetNetworkOwner(nil)
		rocks[7] = rock
		PH.trace(rock)
	end
end)
for k = 1, 30 do
	PH.at(58 + k, function()
		for _, rock in rocks do rock.Size = V(0.6, 0.8, 0.4):Lerp(Vector3.zero, k / 30) end
	end)
end
PH.at(88, function()
	for _, rock in rocks do rock:Destroy() end
end)

PH.run()
for _, group in { "CovVisuals", "CovPlayer", "CovUnits" } do PhysicsService:UnregisterCollisionGroup(group) end
