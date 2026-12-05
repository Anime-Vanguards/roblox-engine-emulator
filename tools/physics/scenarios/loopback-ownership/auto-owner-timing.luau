-- physics: frames=420 context=loopback tags=loopback,ownership,auto-ownership
-- When automatic ownership by distance reacts. A player character stands at the origin. Floating awake 1-stud balls (VectorForce, collisions off): Late8 made at PH50 and Late8b at PH150, 8 studs away; Fly made 60 studs out at PH0 and moving through the character at 10 stud/s; Vel8 (server velocity write at PH30), Pose8 (server CFrame write at PH30), Color8 (server Color write at PH30) and Still8 (no write), each 8 studs away. The server notes each body's owner and auto flag when they change and every 10 frames.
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

local function float(name, position, velocity)
	local ball = PH.part({ Name = name, Shape = Enum.PartType.Ball, Size = V(1, 1, 1), Position = position, CanCollide = false, CanTouch = false, Material = Enum.Material.Plastic })
	local attachment = Instance.new("Attachment")
	attachment.Parent = ball
	local lift = Instance.new("VectorForce")
	lift.Attachment0 = attachment
	lift.RelativeTo = Enum.ActuatorRelativeTo.World
	lift.ApplyAtCenterOfMass = true
	lift.Force = V(0, ball:GetMass() * workspace.Gravity, 0)
	lift.Parent = ball
	ball.AssemblyLinearVelocity = velocity or V(0, 0.5, 0)
	return ball
end

local watched = {}
local fly = float("Fly", V(3, 3, 60), V(0, 0, -10))
watched[#watched + 1] = fly
local vel = float("Vel8", V(-8, 3, 0))
local pose = float("Pose8", V(0, 3, -8))
local color = float("Color8", V(8, 3, -1))
local still = float("Still8", V(-6, 3, -5))
for _, p in { vel, pose, color, still } do watched[#watched + 1] = p end
PH.at(30, function()
	vel.AssemblyLinearVelocity = V(0, 0.6, 0)
	pose.CFrame = pose.CFrame + V(0, 0.01, 0)
	color.Color = Color3.new(1, 0, 0)
end)
PH.at(50, function() watched[#watched + 1] = float("Late8", V(8, 3, 3)) end)
PH.at(150, function() watched[#watched + 1] = float("Late8b", V(-3, 3, 8)) end)

player:LoadCharacter()
local character = assert(player.Character)
root = assert(character:FindFirstChild("HumanoidRootPart"))
PH.trace(root, "character")
PH.trace(fly, "Fly")

local last = {}
local function owner(label, r, always)
	local ok, who = pcall(r.GetNetworkOwner, r)
	local value = if not ok then tostring(who) elseif who == player then "player" elseif who == nil then "server" else "other"
	local autoOk, auto = pcall(r.GetNetworkOwnershipAuto, r)
	value ..= if autoOk then (if auto then " auto" else " manual") else " ?"
	if always or last[label] ~= value then
		last[label] = value
		PH.note(label, value)
	end
end
for frame = 0, 420 do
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
local character = player.Character or player.CharacterAdded:Wait()
local root = assert(character:WaitForChild("HumanoidRootPart", 10))
PH.trace(root, "character")
PH.trace(assert(workspace:WaitForChild("Fly", 10)), "Fly")
PH.run()
