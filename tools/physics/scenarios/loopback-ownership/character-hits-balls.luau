-- physics: frames=160 context=loopback tags=loopback,ownership,humanoid,push,ball
-- A player character walks +x from PH20 to PH125 through two 1-stud Plastic balls in its lane: one on the floor at foot height (x 8), one at hip height (x 16) resting on an anchored shelf that only balls collide with. Both roles trace the root and both balls; the server notes owners every 5 frames. The root also passes over the shelf (top y 2.5, below the floor ray's start at y 3), so this scene also tests whether the Humanoid floor sensor honours collision groups: a divergence there is not a push bug.
--- server
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
local V = Vector3.new
local player = assert(Players:GetPlayers()[1])
Players.CharacterAutoLoads = false
player.CanLoadCharacterAppearance = false

local template = Instance.new("Model")
template.Name = "StarterCharacter"
local function limb(name, size, offset, solid)
	return PH.part({ Name = name, Size = size, Position = V(0, 3, 0) + offset, CanCollide = solid, Material = Enum.Material.Plastic }, template)
end
local function motor(name, parent, child)
	local joint = Instance.new("Motor6D")
	joint.Name = name
	joint.Part0, joint.Part1 = parent, child
	joint.C0 = parent.CFrame:ToObjectSpace(child.CFrame)
	joint.Parent = parent
end
local root = limb("HumanoidRootPart", V(2, 2, 1), Vector3.zero, false)
root.RootPriority = 127
local torso = limb("Torso", V(2, 2, 1), Vector3.zero, true)
motor("RootJoint", root, torso)
motor("Neck", torso, limb("Head", V(2, 1, 1), V(0, 1.5, 0), true))
for side, sign in { Left = -1, Right = 1 } do
	motor(side .. " Shoulder", torso, limb(side .. " Arm", V(1, 2, 1), V(1.5 * sign, 0, 0), false))
	motor(side .. " Hip", torso, limb(side .. " Leg", V(1, 2, 1), V(0.5 * sign, -2, 0), false))
end
Instance.new("Humanoid").Parent = template
template.PrimaryPart = root
template.Parent = StarterPlayer

PH.part({ Name = "WalkFloor", Anchored = true, Size = V(256, 1, 128), Position = V(0, -0.5, 0), Material = Enum.Material.Concrete })
local spawn = PH.part({ ClassName = "SpawnLocation", Name = "WalkSpawn", Anchored = true, CanCollide = false, Size = V(3, 1, 3), Position = V(0, -0.5, 0), Duration = 0 })
player.RespawnLocation = spawn

local function owner(label, r)
	local ok, who = pcall(r.GetNetworkOwner, r)
	PH.note(label, if not ok then tostring(who) elseif who == player then "player" elseif who == nil then "server" else "other")
	local autoOk, auto = pcall(r.GetNetworkOwnershipAuto, r)
	PH.note(label .. "-auto", if autoOk then auto else tostring(auto))
end

local PhysicsService = game:GetService("PhysicsService")
PhysicsService:RegisterCollisionGroup("LoopShelf")
PhysicsService:RegisterCollisionGroup("LoopBall")
PhysicsService:CollisionGroupSetCollidable("LoopShelf", "Default", false)
PhysicsService:CollisionGroupSetCollidable("LoopShelf", "LoopBall", true)
PH.part({ Name = "Shelf", Size = V(2, 0.2, 2), Position = V(16, 2.4, 0), Anchored = true, CollisionGroup = "LoopShelf" })
PH.part({ Name = "FootBall", Shape = Enum.PartType.Ball, Size = V(1, 1, 1), Position = V(8, 0.5, 0), Material = Enum.Material.Plastic, CollisionGroup = "LoopBall" })
PH.part({ Name = "HipBall", Shape = Enum.PartType.Ball, Size = V(1, 1, 1), Position = V(16, 3, 0), Material = Enum.Material.Plastic, CollisionGroup = "LoopBall" })
player:LoadCharacter()
local character = assert(player.Character)
root = assert(character:FindFirstChild("HumanoidRootPart"))
local humanoid = assert(character:FindFirstChildOfClass("Humanoid"))
owner("character", root)
PH.trace(root, "character")
PH.traceHumanoid(humanoid, "humanoid")
local watched = { "FootBall", "HipBall" }
for _, name in watched do
	local p = workspace:FindFirstChild(name)
	PH.trace(p, name)
	owner(name, p)
end

local phase = Instance.new("StringValue")
phase.Name, phase.Value = "CharacterControlPhase", "settle"
phase.Parent = workspace
for frame, instruction in { [20] = "walk", [125] = "stop", [155] = "done" } do
	PH.at(frame, function() phase.Value = instruction end)
end
for frame = 5, 160, 5 do
	PH.at(frame, function()
		owner("character", root)
		for _, name in watched do owner(name, workspace:FindFirstChild(name)) end
	end)
end
PH.run()
PhysicsService:UnregisterCollisionGroup("LoopShelf")
PhysicsService:UnregisterCollisionGroup("LoopBall")

--- client
local player = game:GetService("Players").LocalPlayer
local phase = assert(workspace:WaitForChild("CharacterControlPhase", 15))
local character = player.Character or player.CharacterAdded:Wait()
local root = assert(character:WaitForChild("HumanoidRootPart", 10))
local humanoid = assert(character:WaitForChild("Humanoid", 10))
PH.trace(root, "character")
PH.traceHumanoid(humanoid, "humanoid")
for _, name in { "FootBall", "HipBall" } do PH.trace(assert(workspace:WaitForChild(name, 10)), name) end
local previous
for frame = 1, 160 do
	PH.at(frame, function()
		local command = phase.Value
		if command ~= previous then PH.note("command", command) previous = command end
		humanoid:Move(if command == "walk" then Vector3.xAxis else Vector3.zero, false)
	end)
end
PH.run()
