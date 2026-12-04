-- physics: frames=360 context=loopback tags=humanoid,ownership,replication
-- Compare client input methods and direct velocity writes on one player character.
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
local phases = {
	[24] = "server-humanoid", [66] = "stop-humanoid", [95] = "server-player", [137] = "stop-player",
	[165] = "automatic", [196] = "automatic-write", [250] = "explicit-server", [279] = "server-write",
	[339] = "done",
}
for frame, instruction in phases do
	PH.at(frame, function()
		if instruction == "server-humanoid" or instruction == "explicit-server" then root:SetNetworkOwner(nil)
		elseif instruction == "automatic" then root:SetNetworkOwnershipAuto() end
		phase.Value = instruction
		owner(instruction, root)
	end)
end
for _, frame in { 1, 18, 45, 80, 120, 154, 185, 206, 238, 266, 290, 330, 355 } do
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
for frame = 1, 360 do
	PH.at(frame, function()
		local command = phase.Value
		local first = previous ~= command
		if first then PH.note("command", command) previous = command end
		if command == "server-humanoid" then humanoid:Move(Vector3.xAxis, false)
		elseif command == "server-player" then player:Move(Vector3.xAxis, false)
		elseif command == "stop-humanoid" then humanoid:Move(Vector3.zero, false)
		elseif command == "stop-player" then player:Move(Vector3.zero, false)
		elseif first and (command == "automatic-write" or command == "server-write") then
			local function record(label)
				local p, v = root.Position, root.AssemblyLinearVelocity
				PH.note(label, string.format("%.9g %.9g %.9g %.9g %.9g %.9g", p.X, p.Y, p.Z, v.X, v.Y, v.Z))
			end
			record("write-before")
			root.AssemblyLinearVelocity = Vector3.new(0, 48, 24)
			record("write-after")
		end
	end)
end
PH.run()
