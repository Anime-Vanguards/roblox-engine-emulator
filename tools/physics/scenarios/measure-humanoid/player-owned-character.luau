-- physics: frames=210 context=loopback tags=humanoid,ownership,replication
-- Each role samples its local root pose, velocity, Humanoid state and MoveDirection.
--- server
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
local player = assert(Players:GetPlayers()[1])
Players.CharacterAutoLoads = false
player.CanLoadCharacterAppearance = false

local template = Instance.new("Model")
template.Name = "StarterCharacter"
local function part(name, size, offset, solid)
	local p = PH.part({ Name = name, Size = size, Position = Vector3.new(0, 3, 0) + offset,
		CanCollide = solid, Material = Enum.Material.Plastic }, template)
	return p
end
local function motor(name, parent, child)
	local joint = Instance.new("Motor6D")
	joint.Name = name
	joint.Part0, joint.Part1 = parent, child
	joint.C0 = parent.CFrame:ToObjectSpace(child.CFrame)
	joint.Parent = parent
end
local root = part("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.zero, false)
root.RootPriority = 127
local torso = part("Torso", Vector3.new(2, 2, 1), Vector3.zero, true)
motor("RootJoint", root, torso)
motor("Neck", torso, part("Head", Vector3.new(2, 1, 1), Vector3.new(0, 1.5, 0), true))
for side, sign in { Left = -1, Right = 1 } do
	motor(side .. " Shoulder", torso, part(side .. " Arm", Vector3.new(1, 2, 1), Vector3.new(1.5 * sign, 0, 0), false))
	motor(side .. " Hip", torso, part(side .. " Leg", Vector3.new(1, 2, 1), Vector3.new(.5 * sign, -2, 0), false))
end
local humanoid = Instance.new("Humanoid")
humanoid.Parent = template
template.PrimaryPart = root
template.Parent = StarterPlayer

PH.part({ Name = "WalkFloor", Anchored = true, Size = Vector3.new(256, 1, 128),
	Position = Vector3.new(0, -.5, 0), Material = Enum.Material.Concrete })
local spawn = PH.part({ ClassName = "SpawnLocation", Name = "WalkSpawn", Anchored = true,
	Size = Vector3.new(3, 1, 3), Position = Vector3.new(0, -.5, 0), Duration = 0 })
player.RespawnLocation = spawn

local npc = template:Clone()
npc.Name = "ServerWalker"
npc:PivotTo(CFrame.new(0, 3, 16))
npc.Parent = workspace
npc.PrimaryPart:SetNetworkOwner(nil)

local function owner(label, r)
	local ok, who = pcall(r.GetNetworkOwner, r)
	PH.note(label, if not ok then tostring(who) elseif who == player then "player" elseif who == nil then "server" else "other")
	local autoOk, auto = pcall(r.GetNetworkOwnershipAuto, r)
	PH.note(label .. "-auto", if autoOk then auto else tostring(auto))
end
player.CharacterAdded:Connect(function(character)
	local r = character:FindFirstChild("HumanoidRootPart")
	if r then owner("character-added", r) end
end)
player:LoadCharacter()
local character = assert(player.Character)
root = assert(character:FindFirstChild("HumanoidRootPart"))
humanoid = assert(character:FindFirstChildOfClass("Humanoid"))
owner("loaded", root)
owner("npc", npc.PrimaryPart)
PH.trace(root, "character")
PH.traceHumanoid(humanoid, "humanoid")
PH.trace(npc.PrimaryPart, "npc")
PH.traceHumanoid(npc.Humanoid, "npc-h")

local phase = Instance.new("StringValue")
phase.Name, phase.Value = "CharacterControlPhase", "settle"
phase.Parent = workspace
for frame, instruction in { [20] = "walk", [65] = "stop", [85] = "server", [125] = "manual-client", [165] = "auto", [190] = "done" } do
	PH.at(frame, function()
		if instruction == "server" then root:SetNetworkOwner(nil)
		elseif instruction == "manual-client" then root:SetNetworkOwner(player)
		elseif instruction == "auto" then root:SetNetworkOwnershipAuto() end
		phase.Value = instruction
		owner(instruction, root)
	end)
end
for _, frame in { 1, 5, 18, 55, 80, 110, 150, 180, 205 } do
	PH.at(frame, function() owner("observed", root) end)
end
PH.run()

--- client
local player = game:GetService("Players").LocalPlayer
local phase = assert(workspace:WaitForChild("CharacterControlPhase", 15))
local character = player.Character or player.CharacterAdded:Wait()
local root = assert(character:WaitForChild("HumanoidRootPart", 10))
local humanoid = assert(character:WaitForChild("Humanoid", 10))
local npc = assert(workspace:WaitForChild("ServerWalker", 10))
local npcRoot = assert(npc:WaitForChild("HumanoidRootPart", 10))
local npcHumanoid = assert(npc:WaitForChild("Humanoid", 10))
PH.trace(root, "character")
PH.traceHumanoid(humanoid, "humanoid")
PH.trace(npcRoot, "npc")
PH.traceHumanoid(npcHumanoid, "npc-h")
local previous
for frame = 1, 210 do
	PH.at(frame, function()
		local command = phase.Value
		if command ~= previous then PH.note("command", command) previous = command end
		if command == "walk" or command == "server" or command == "manual-client" or command == "auto" then
			if command == "walk" then humanoid:Move(Vector3.xAxis, false)
			else player:Move(-Vector3.zAxis, false) end
			npcHumanoid:Move(Vector3.xAxis, false)
		else
			humanoid:Move(Vector3.zero, false)
			npcHumanoid:Move(Vector3.zero, false)
		end
	end)
end
PH.run()
