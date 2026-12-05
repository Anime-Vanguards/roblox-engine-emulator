-- physics: frames=330 context=loopback tags=loopback,ownership,auto-ownership
-- When SetNetworkOwnershipAuto gives a player's standing R6 character back to that player, and when a playing client's
-- script and PH clock start against its character's arrival. The server takes the root (SetNetworkOwner(nil)) and gives
-- it back to automatic ownership at frames of different phases (and once from a manual grant to the player, once two
-- frames after taking it, once while already automatic), notes the owner right before and after each call, and the owner
-- after physics in every frame for 40 frames from each call (S server, P player). The client never waits before PH.run
-- (the birth witness times it): it notes whether its character is there when its script starts and the root's height
-- then, the height after each of its first physics steps, the step at which each wait the player-owned scenes make
-- (Character or CharacterAdded, the root, the Humanoid) resumes in a thread of its own, the step its PH clock starts at,
-- the step each server call's number arrives at, and whether it simulates the root (ReceiveAge 0) in each step.
--- server
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
local RunService = game:GetService("RunService")
local player = assert(Players:GetPlayers()[1])
Players.CharacterAutoLoads = false
player.CanLoadCharacterAppearance = false

local template = Instance.new("Model")
template.Name = "StarterCharacter"
local function part(name, size, offset, solid)
	return PH.part({ Name = name, Size = size, Position = Vector3.new(0, 3, 0) + offset,
		CanCollide = solid, Material = Enum.Material.Plastic }, template)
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

local steps = Instance.new("Folder")
steps.Name = "OwnershipSteps"
steps:SetAttribute("Step", 0)
steps.Parent = workspace
player:LoadCharacter()
local character = assert(player.Character)
root = assert(character:FindFirstChild("HumanoidRootPart"))
PH.trace(root, "character")

local function owner()
	local ok, who = pcall(root.GetNetworkOwner, root)
	return if not ok then "E" elseif who == player then "P" elseif who == nil then "S" else "O"
end
local tick, after = 0, {}
local counting = RunService.PostSimulation:Connect(function()
	tick += 1
	after[tick] = owner()
end)
local calls = {}
local schedule = {
	[20] = "server", [40] = "auto", [70] = "server", [91] = "auto", [120] = "server", [143] = "auto",
	[170] = "server", [197] = "auto", [225] = "player", [240] = "auto", [260] = "server", [262] = "auto", [290] = "auto",
}
for frame, act in schedule do
	PH.at(frame, function()
		local before = owner()
		if act == "server" then root:SetNetworkOwner(nil)
		elseif act == "player" then root:SetNetworkOwner(player)
		else root:SetNetworkOwnershipAuto() end
		-- (a call runs before its frame's physics: that frame's owner after physics is after[tick + 1])
		table.insert(calls, { frame = frame, act = act, before = before, now = owner(), at = tick + 1 })
		steps:SetAttribute("Step", #calls)
	end)
end
local started = tick
PH.run()
counting:Disconnect()
PH.note("clock", started)
table.sort(calls, function(a, b) return a.frame < b.frame end)
for _, call in calls do
	local seen = {}
	for f = call.at, call.at + 39 do table.insert(seen, after[f] or "-") end
	PH.note(string.format("call %03d %s", call.frame, call.act), call.before .. ">" .. call.now .. " " .. table.concat(seen))
end

--- client
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local player = Players.LocalPlayer
local function rootPart()
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end
local function height()
	local r = rootPart()
	return if r then string.format("%.4f", r.Position.Y) else "-"
end
PH.note("start", (if player.Character then "character " else "none ") .. height())
local count, heights, simulated, arrivals = 0, {}, {}, {}
local steps, known = nil, 0
local counting = RunService.PostSimulation:Connect(function()
	count += 1
	if count <= 12 then table.insert(heights, height()) end
	local r = rootPart()
	local ok, age = pcall(function() return r and r.ReceiveAge end)
	simulated[count] = if not r then "-" elseif not ok then "E" elseif age == 0 then "L" else "R"
	steps = steps or workspace:FindFirstChild("OwnershipSteps")
	local step = steps and steps:GetAttribute("Step") or 0
	for n = known + 1, step do arrivals[n] = count end
	known = math.max(known, step)
end)
-- the waits the player-owned scenes make before their PH.run, in a thread of their own
local resumed = {}
task.spawn(function()
	local character = player.Character or player.CharacterAdded:Wait()
	table.insert(resumed, "character " .. count)
	character:WaitForChild("HumanoidRootPart", 10)
	table.insert(resumed, "root " .. count)
	character:WaitForChild("Humanoid", 10)
	table.insert(resumed, "humanoid " .. count)
end)
local started = count
PH.run()
counting:Disconnect()
PH.note("clock", started)
PH.note("heights", table.concat(heights, " "))
PH.note("resumed", table.concat(resumed, ", "))
local list = {}
for n = 1, known do table.insert(list, arrivals[n] or "-") end
PH.note("arrivals", table.concat(list, " "))
local runs, last, from = {}, nil, nil
for n = 1, count do
	local s = simulated[n]
	if s ~= last then
		if last then table.insert(runs, last .. from .. "-" .. (n - 1)) end
		last, from = s, n
	end
end
if last then table.insert(runs, last .. from .. "-" .. count) end
PH.note("simulated", table.concat(runs, " "))
