-- physics: frames=300 context=loopback clients=2 tags=loopback,ownership,humanoid,awake-count
-- Workspace:GetNumAwakeParts on a playing client and on its server, frame by frame, while the client's own character and
-- then another client's stand on a floor 40 studs apart: an R6 StarterCharacter of 7 parts plus a massless hat welded
-- to its head. The client asks the server through a RemoteEvent to load its character at PH10 and the other player's at
-- PH100, and to remove them at PH190 and PH250; the server's handler numbers each step in an attribute. A step reaches the
-- client a varying 3-6 frames later in Studio's lockstep session (network time), so each side notes its own count from 2
-- frames before to 36 frames after the step: the server from the frame its handler ran, the client from the frame the
-- step's number arrived.
--- server
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local V = Vector3.new
-- (the recording client names itself first: a session's player order is not its clients' order)
local recorder, other
PH.note("players", #Players:GetPlayers())
Players.CharacterAutoLoads = false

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
local head = limb("Head", V(2, 1, 1), V(0, 1.5, 0), true)
motor("Neck", torso, head)
for side, sign in { Left = -1, Right = 1 } do
	motor(side .. " Shoulder", torso, limb(side .. " Arm", V(1, 2, 1), V(1.5 * sign, 0, 0), false))
	motor(side .. " Hip", torso, limb(side .. " Leg", V(1, 2, 1), V(0.5 * sign, -2, 0), false))
end
local hat = limb("Hat", V(1, 0.4, 1), V(0, 2.2, 0), false)
hat.Massless = true
local weld = Instance.new("WeldConstraint")
weld.Part0, weld.Part1, weld.Parent = head, hat, head
Instance.new("Humanoid").Parent = template
template.PrimaryPart = root
template.Parent = StarterPlayer

PH.part({ Name = "Floor", Anchored = true, Size = V(256, 1, 128), Position = V(0, -0.5, 20), Material = Enum.Material.Concrete })
local spawns = {}
for i = 1, 2 do
	spawns[i] = PH.part({ ClassName = "SpawnLocation", Name = "Spawn" .. i, Anchored = true, CanCollide = false,
		Size = V(3, 1, 3), Position = V(0, -0.5, (i - 1) * 40), Duration = 0 })
end
local marker = Instance.new("Folder")
marker.Name = "OwnershipSteps"
marker:SetAttribute("Step", 0)
marker.Parent = workspace
local tick, counts, steps = 0, {}, {}
local counting = RunService.PostSimulation:Connect(function()
	tick += 1
	counts[tick] = workspace:GetNumAwakeParts()
end)

local done = false
local remote = Instance.new("RemoteEvent")
remote.Name = "OwnershipAction"
local listening = remote.OnServerEvent:Connect(function(player, action, who)
	if action == "hello" and not recorder then
		recorder = player
		for _, someone in Players:GetPlayers() do if someone ~= player then other = someone end end
		for i, someone in { recorder, other } do
			someone.CanLoadCharacterAppearance = false
			someone.RespawnLocation = spawns[i]
		end
		return
	end
	if player ~= recorder then return end
	if action == "done" then done = true return end
	local at = tick + 1
	local target = if who == "recorder" then recorder else other
	if action == "spawn" then target:LoadCharacter()
	elseif target.Character then target.Character:Destroy() end
	-- (the handler runs before the next frame's physics; LoadCharacter may yield, so the step is the frame it began in)
	table.insert(steps, { action .. " " .. who, at })
	marker:SetAttribute("Step", #steps)
end)
remote.Parent = workspace
PH.run()
local waited = 0
while (not done or #steps > 0 and tick < steps[#steps][2] + 36) and waited < 900 do task.wait() waited += 1 end
listening:Disconnect()
counting:Disconnect()
for _, step in steps do
	local around = {}
	for f = step[2] - 2, step[2] + 36 do table.insert(around, counts[f] or -1) end
	PH.note("server " .. step[1], table.concat(around, " "))
end
template:Destroy()
for _, player in { recorder, other } do
	if player.Character then player.Character:Destroy() end
	player.RespawnLocation = nil
end

--- client
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local marker = workspace:WaitForChild("OwnershipSteps", 15)
local remote = workspace:WaitForChild("OwnershipAction", 15)
remote:FireServer("hello")
PH.note("initial", workspace:GetNumAwakeParts())
PH.note("character", tostring(Players.LocalPlayer.Character))
local tick, counts, arrivals = 0, {}, {}
local known = marker:GetAttribute("Step") or 0
local counting = RunService.PostSimulation:Connect(function()
	tick += 1
	counts[tick] = workspace:GetNumAwakeParts()
	local step = marker:GetAttribute("Step") or 0
	for n = known + 1, step do arrivals[n] = tick end
	known = math.max(known, step)
end)
local schedule = { { 10, "spawn", "recorder" }, { 100, "spawn", "other" }, { 190, "despawn", "recorder" }, { 250, "despawn", "other" } }
for _, entry in schedule do
	PH.at(entry[1], function() remote:FireServer(entry[2], entry[3]) end)
end
PH.run()
local function last()
	local latest = 0
	for _, at in arrivals do latest = math.max(latest, at) end
	return latest
end
local waited = 0
while (#arrivals < #schedule or tick < last() + 36) and waited < 900 do task.wait() waited += 1 end
counting:Disconnect()
for n, entry in schedule do
	local values = {}
	if arrivals[n] then for f = arrivals[n] - 2, arrivals[n] + 36 do table.insert(values, counts[f] or -1) end end
	PH.note("client " .. entry[2] .. " " .. entry[3], if arrivals[n] then table.concat(values, " ") else "never arrived")
end
remote:FireServer("done")
