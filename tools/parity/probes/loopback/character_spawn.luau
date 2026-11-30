-- parity: loopback place=studio
-- Where a loaded character spawns and what CharacterAutoLoads does after a death (src/lua/server.luau "Characters",
-- src/services/players.rs): a StarterCharacter of the probe's own (a 2 x 2 x 1 root, and one with a leg below it) loaded with no
-- spawn, on SpawnLocations small and large, turned, two at once, disabled ones, team ones and neutral ones, the player's
-- RespawnLocation; the spawn's ForceField; the default Health script's regeneration; a death's respawn after RespawnTime, and none
-- with CharacterAutoLoads off. A random point is printed as whether it is the spawn's centre and inside the measured reach.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local Frame = 0
RunService.Heartbeat:Connect(function()
	Frame += 1
end)
--- server
local Me = P.player()
local Deadline = os.clock() + 30
while (Me.Character == nil or not Me:HasAppearanceLoaded()) and os.clock() < Deadline do
	task.wait()
end
task.wait(0.2)
Me.CanLoadCharacterAppearance = false
local function Rig(Leg)
	local M = Instance.new("Model")
	M.Name = "StarterCharacter"
	local Root = Instance.new("Part")
	Root.Name = "HumanoidRootPart"
	Root.Size = Vector3.new(2, 2, 1)
	Root.Position = Vector3.new(0, 3, 0)
	Root.Parent = M
	if Leg then
		local L = Instance.new("Part")
		L.Name = "Leg"
		L.Size = Vector3.new(1, 2, 1)
		L.Position = Vector3.new(0.5, 1, 0)
		L.Parent = M
		local W = Instance.new("Weld")
		W.Part0 = Root
		W.Part1 = L
		W.C0 = CFrame.new(0.5, -2, 0)
		W.Parent = Root
	end
	Instance.new("Humanoid").Parent = M
	M.PrimaryPart = Root
	return M
end
local Custom = Rig(false)
Custom.Parent = StarterPlayer
local function Root()
	return Me.Character.HumanoidRootPart
end
local function Spawn(Name, Position, Size)
	local S = Instance.new("SpawnLocation")
	S.Name = Name
	S.Anchored = true
	S.Size = Size or Vector3.new(6, 1, 6)
	S.Position = Position
	S.Duration = 0
	S.Parent = workspace
	return S
end
Me:LoadCharacter()
print("no spawn: root " .. P.nums(Root().Position.X, Root().Position.Y, Root().Position.Z))
Custom:Destroy()
Custom = Rig(true)
Custom.Parent = StarterPlayer
Me:LoadCharacter()
print("no spawn, a leg below: root " .. P.nums(Root().Position.X, Root().Position.Y, Root().Position.Z))
local A = Spawn("A", Vector3.new(50, 10, 50))
-- (a point of the spawn's top within the root's reach of its edges: printed as whether it is, and its height)
local function Near(Spawn, Root_)
	local Offset = Root_.Position - Spawn.Position
	local Reach = Spawn.Size / 2 - Root_.Size / 2
	return "within the root's reach " .. tostring(math.abs(Offset.X) <= Reach.X + 1e-4 and math.abs(Offset.Z) <= Reach.Z + 1e-4) .. ", height " .. P.num(Root_.Position.Y)
end
Me:LoadCharacter()
print("6 x 6 spawn, a leg below: " .. Near(A, Root()))
Custom:Destroy()
Custom = Rig(false)
Custom.Parent = StarterPlayer
Me:LoadCharacter()
print("6 x 6 spawn: " .. Near(A, Root()))
-- how much of a spawn's top is picked from: its centre up to 64 square studs, a random point a stud in from each edge past that
for _, Size in { Vector3.new(8, 1, 8), Vector3.new(16, 1, 4), Vector3.new(1, 3, 1), Vector3.new(17, 1, 4), Vector3.new(8.5, 1, 8.5), Vector3.new(20, 3, 20), Vector3.new(40, 1, 4) } do
	A.Size = Size
	local Centred, Inside, Heights = 0, 0, {}
	for _ = 1, 6 do
		Me:LoadCharacter()
		local Position = Root().Position
		if Position.X == 50 and Position.Z == 50 then
			Centred += 1
		end
		if math.abs(Position.X - 50) <= Size.X / 2 - 1 + 1e-4 and math.abs(Position.Z - 50) <= Size.Z / 2 - 0.5 + 1e-4 then
			Inside += 1
		end
		Heights[P.num(Position.Y)] = true
	end
	local Listed = {}
	for Height in Heights do
		table.insert(Listed, Height)
	end
	table.sort(Listed)
	print("spawn " .. P.nums(Size.X, Size.Y, Size.Z) .. ": centred " .. Centred .. "/6, within the root's reach " .. Inside .. "/6, heights " .. table.concat(Listed, " "))
end
A.Size = Vector3.new(6, 1, 6)
A.Orientation = Vector3.new(0, 90, 0)
Me:LoadCharacter()
local Turned = { Root().CFrame:GetComponents() }
print("turned spawn: " .. Near(A, Root()) .. ", turned " .. P.nums(table.unpack(Turned, 4, 12)))
A.Orientation = Vector3.new(0, 0, 0)
local B = Spawn("B", Vector3.new(-50, 20, -50))
local Hits = { A = 0, B = 0 }
for _ = 1, 16 do
	Me:LoadCharacter()
	if Root().Position.X > 0 then
		Hits.A += 1
	else
		Hits.B += 1
	end
end
print("two spawns: both picked " .. tostring(Hits.A > 0 and Hits.B > 0))
A.Enabled = false
Me:LoadCharacter()
print("A disabled: " .. (if Root().Position.X < 0 then "at B, " .. Near(B, Root()) else "not at B"))
A.Enabled = true
-- teams
local Teams = game:GetService("Teams")
local Red = Instance.new("Team")
Red.Name = "Red"
Red.TeamColor = BrickColor.new("Bright red")
Red.AutoAssignable = false
Red.Parent = Teams
local Blue = Instance.new("Team")
Blue.Name = "Blue"
Blue.TeamColor = BrickColor.new("Bright blue")
Blue.AutoAssignable = false
Blue.Parent = Teams
A.Neutral = false
A.TeamColor = Red.TeamColor
B.Neutral = false
B.TeamColor = Blue.TeamColor
Me.Neutral = false
Me.Team = Blue
Me:LoadCharacter()
print("team blue: " .. (if Root().Position.X < 0 then "at B" else "at A"))
Me.Team = Red
Me:LoadCharacter()
print("team red: " .. (if Root().Position.X < 0 then "at B" else "at A"))
Me.Neutral = true
Me:LoadCharacter()
print("neutral player, team spawns only: root " .. P.nums(Root().Position.X, Root().Position.Y))
Me.Neutral = false
Me.Team = Red
Me.RespawnLocation = B
Me:LoadCharacter()
print("RespawnLocation of another team: " .. (if Root().Position.X < 0 then "at B" else "at A"))
local N = Spawn("N", Vector3.new(0, 30, 80))
Me.RespawnLocation = N
Me:LoadCharacter()
print("RespawnLocation neutral: " .. (if math.abs(Root().Position.Z - 80) < 3 then "at N" else "not at N"))
N.Parent = game:GetService("ReplicatedStorage")
Me:LoadCharacter()
print("RespawnLocation out of the Workspace: " .. (if Root().Position.X < 0 then "at B" else "at A"))
Me.RespawnLocation = nil
N:Destroy()
A:Destroy()
B:Destroy()
Me.Team = nil
Me.Neutral = true
Red:Destroy()
Blue:Destroy()
-- ForceFields
local F = Spawn("F", Vector3.new(50, 10, 50))
F.Duration = 10
Me:LoadCharacter()
local Field = Me.Character:FindFirstChildOfClass("ForceField")
print("Duration 10: " .. (if Field then "a ForceField " .. Field.Name .. ", visible " .. tostring(Field.Visible) else "none"))
F.Duration = 0
Me:LoadCharacter()
print("Duration 0: " .. tostring(Me.Character:FindFirstChildOfClass("ForceField")))
F.Duration = 1
Me:LoadCharacter()
Field = Me.Character:FindFirstChildOfClass("ForceField")
local T0 = time()
while Field and Field.Parent do
	task.wait()
end
local Took = time() - T0
print("Duration 1: gone after about a second " .. tostring(Took > 0.9 and Took < 1.2))
F:Destroy()
-- the default Health script
Me:LoadCharacter()
local Humanoid = Me.Character:FindFirstChildOfClass("Humanoid")
task.wait(0.5)
local Healths = {}
local Changed = Humanoid.HealthChanged:Connect(function(Health)
	table.insert(Healths, math.floor(Health))
end)
Humanoid.Health = 40
task.wait(3.3)
Changed:Disconnect()
print("regeneration: " .. table.concat(Healths, " "))
-- a death and the respawn
Players.RespawnTime = 1
for _, On in { true, false } do
	Players.CharacterAutoLoads = On
	Me:LoadCharacter()
	local Dead = Me.Character
	local Died, Added = nil, nil
	Dead:FindFirstChildOfClass("Humanoid").Died:Connect(function()
		Died = Frame
	end)
	local Connection = Me.CharacterAdded:Connect(function()
		Added = Frame
	end)
	task.wait(0.3)
	Dead:FindFirstChildOfClass("Humanoid").Health = 0
	task.wait(2)
	Connection:Disconnect()
	local After = if Died and Added then Added - Died else nil
	print("CharacterAutoLoads " .. tostring(On) .. ": died " .. tostring(Died ~= nil) .. ", " .. (if After == nil then "no new character" elseif After >= 58 and After <= 64 then "a new character a second on" else "a new character after " .. After .. " frames") .. ", the dead one still the character " .. tostring(Me.Character == Dead))
end
Players.CharacterAutoLoads = true
--- client
