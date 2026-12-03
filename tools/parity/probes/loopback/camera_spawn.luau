-- parity: loopback place=studio
-- What a client's camera takes when its own character comes: its CameraSubject and CameraType at the first spawn, at a
-- respawn after a script made the camera Scriptable and pointed it at a part, when the character goes (Character nil), when
-- the character comes without a Humanoid; the first spawn's changes printed with the frames since the Character's Changed and
-- in their order, the rest as the states they leave (a respawn's arrival and a script's writes fall on frames that vary).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
--- server
Players.CharacterAutoLoads = false
local Me = P.player()
Me.CanLoadCharacterAppearance = false
local Spawn = Instance.new("SpawnLocation")
Spawn.Anchored = true
Spawn.Size = Vector3.new(4, 1, 4)
Spawn.CFrame = CFrame.new(0, 0.5, 0)
Spawn.Duration = 0
Spawn.Parent = workspace
P.meet("ready")
Me:LoadCharacter()
P.meet("first")
Me:LoadCharacter()
P.meet("second")
Me.Character = nil
P.meet("unset")
local Model = Instance.new("Model")
Model.Name = "NoHumanoid"
local Root = Instance.new("Part")
Root.Name = "HumanoidRootPart"
Root.Anchored = true
Root.Parent = Model
Model.PrimaryPart = Root
Model.Parent = workspace
Me.Character = Model
P.meet("no humanoid")
Me:LoadCharacter()
P.meet("third")
P.meet("end")
--- client
local Me = P.player()
local Camera = workspace.CurrentCamera
local Frame = 0
RunService.Heartbeat:Connect(function()
	Frame += 1
end)
local Since = 0
local Watching = {}
table.insert(Watching, Me:GetPropertyChangedSignal("Character"):Connect(function()
	Since = Frame
	print("character " .. (if Me.Character then Me.Character.Name else "nil"))
end))
local function Name(X)
	if X == nil then
		return "nil"
	end
	return X.Name .. (if X.Parent then " in " .. X.Parent.Name else "")
end
for _, Property in { "CameraSubject", "CameraType" } do
	table.insert(Watching, Camera:GetPropertyChangedSignal(Property):Connect(function()
		local Value = Camera[Property]
		print(string.format("+%d %s %s", Frame - Since, Property, if typeof(Value) == "EnumItem" then Value.Name else Name(Value)))
	end))
end
local function State(Tag)
	print(Tag .. ": " .. Camera.CameraType.Name .. " " .. Name(Camera.CameraSubject))
end
State("start")
P.meet("ready")
P.meet("first")
for _, Connection in Watching do
	Connection:Disconnect()
end
task.wait(0.1)
State("first")
Camera.CameraType = Enum.CameraType.Scriptable
local Pointer = Instance.new("Part")
Pointer.Name = "Pointer"
Pointer.Anchored = true
Pointer.Parent = workspace
Camera.CameraSubject = Pointer
task.wait()
State("set by the script")
P.meet("second")
task.wait(0.1)
State("second")
P.meet("unset")
task.wait(0.1)
State("unset")
P.meet("no humanoid")
task.wait(0.1)
State("no humanoid")
P.meet("third")
task.wait(0.1)
State("third")
P.meet("end")
