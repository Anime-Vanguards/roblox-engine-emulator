-- physics: frames=240 context=loopback tags=loopback,ownership,humanoid,auto-ownership
-- Which bodies Roblox gives a player by distance, and when. A player character stands at the origin until PH100, then walks +x until PH230. Fourteen 1-stud balls float at the root's height 6 to 400 studs to the side (+z), each held up by a VectorForce and rising at 0.5 stud/s so it stays awake, with collisions off. Three 2x1x2 blocks rest on the floor 6, 10 and 14 studs to the other side (-z) and fall asleep. A floating ball 6 studs behind the character takes a server velocity write at PH60. The server notes each body's owner when it changes and every 10 frames.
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

local function float(name, position)
	local ball = PH.part({ Name = name, Shape = Enum.PartType.Ball, Size = V(1, 1, 1), Position = position, CanCollide = false, CanTouch = false, Material = Enum.Material.Plastic })
	local attachment = Instance.new("Attachment")
	attachment.Parent = ball
	local lift = Instance.new("VectorForce")
	lift.Attachment0 = attachment
	lift.RelativeTo = Enum.ActuatorRelativeTo.World
	lift.ApplyAtCenterOfMass = true
	lift.Force = V(0, ball:GetMass() * workspace.Gravity, 0)
	lift.Parent = ball
	ball.AssemblyLinearVelocity = V(0, 0.5, 0)
	return ball
end

local watched = {}
for _, d in { 6, 10, 14, 18, 22, 26, 30, 40, 50, 64, 80, 120, 200, 400 } do
	watched[#watched + 1] = float("Float" .. d, V(0, 3, d))
end
for _, d in { 6, 10, 14 } do
	watched[#watched + 1] = PH.part({ Name = "Rest" .. d, Size = V(2, 1, 2), Position = V(0, 0.5, -d), Material = Enum.Material.Plastic })
end
local written = float("Written6", V(-6, 3, 0))
watched[#watched + 1] = written
PH.at(60, function() written.AssemblyLinearVelocity = V(0, 0.6, 0) end)

player:LoadCharacter()
local character = assert(player.Character)
root = assert(character:FindFirstChild("HumanoidRootPart"))
local humanoid = assert(character:FindFirstChildOfClass("Humanoid"))
PH.trace(root, "character")
PH.traceHumanoid(humanoid, "humanoid")
for _, p in watched do PH.trace(p, p.Name) end

local last = {}
local function owner(label, r, always)
	local ok, who = pcall(r.GetNetworkOwner, r)
	local value = if not ok then tostring(who) elseif who == player then "player" elseif who == nil then "server" else "other"
	if always or last[label] ~= value then
		last[label] = value
		PH.note(label, value)
	end
end

local phase = Instance.new("StringValue")
phase.Name, phase.Value = "CharacterControlPhase", "settle"
phase.Parent = workspace
for frame, instruction in { [100] = "walk", [230] = "stop" } do
	PH.at(frame, function() phase.Value = instruction end)
end
for frame = 0, 240 do
	PH.at(frame, function()
		-- (each owner when it changes, and every owner every 10 frames)
		local always = frame % 10 == 0
		owner("character", root, always)
		for _, p in watched do owner(p.Name, p, always) end
	end)
end
PH.run()

--- client
local player = game:GetService("Players").LocalPlayer
local phase = assert(workspace:WaitForChild("CharacterControlPhase", 15))
local character = player.Character or player.CharacterAdded:Wait()
local root = assert(character:WaitForChild("HumanoidRootPart", 10))
local humanoid = assert(character:WaitForChild("Humanoid", 10))
PH.trace(root, "character")
PH.traceHumanoid(humanoid, "humanoid")
for _, d in { 6, 10, 14, 18, 22, 26, 30, 40, 50, 64, 80, 120, 200, 400 } do PH.trace(assert(workspace:WaitForChild("Float" .. d, 10)), "Float" .. d) end
for _, d in { 6, 10, 14 } do PH.trace(assert(workspace:WaitForChild("Rest" .. d, 10)), "Rest" .. d) end
PH.trace(assert(workspace:WaitForChild("Written6", 10)), "Written6")
local previous
for frame = 1, 240 do
	PH.at(frame, function()
		local command = phase.Value
		if command ~= previous then PH.note("command", command) previous = command end
		humanoid:Move(if command == "walk" then Vector3.xAxis else Vector3.zero, false)
	end)
end
PH.run()
