-- parity: loopback
-- PlayerModule sends the analog direction and camera-relative flag to Player:Move.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Warnings = {}
game:GetService("LogService").MessageOut:Connect(function(Message, Kind)
	if (Kind == Enum.MessageType.MessageWarning or Kind == Enum.MessageType.MessageError)
		and (string.find(Message, "Player:Move", 1, true) or string.find(Message, "Player.Move", 1, true)) then
		table.insert(Warnings, Kind.Name .. " " .. Message)
	end
end)
local function Flush(Label)
	for _ = 1, 2 do Run.Heartbeat:Wait() end
	print(Label .. " messages " .. #Warnings .. " " .. table.concat(Warnings, " | "))
	table.clear(Warnings)
end
local function Move(Receiver, Direction, Relative)
	if Relative == nil then return Receiver:Move(Direction) end
	return Receiver:Move(Direction, Relative)
end
local function Read(H)
	local V = H.MoveDirection
	return P.f32s(V.X, V.Y, V.Z)
end
local function Missing(Me, Label)
	assert(if Label == "no character" then Me.Character == nil else Me.Character and Me.Character:FindFirstChildOfClass("Humanoid") == nil, Label)
	print(Label .. " result " .. P.try(Move, Me, Vector3.xAxis))
	Flush(Label)
end
local function Directions(Me, H, Label)
	assert(Me.Character == H.Parent and (H.Health > 0) == (Label == "alive"), Label)
	local Camera = workspace.CurrentCamera
	if not Camera then
		Camera = Instance.new("Camera")
		Camera.Parent = workspace
		workspace.CurrentCamera = Camera
	end
	Camera.CameraType = Enum.CameraType.Scriptable
	Camera.CFrame = CFrame.Angles(0, math.rad(90), 0)
	print(Label .. " alive " .. tostring(H.Health > 0))
	for _, Input in {
		{ "default", Vector3.new(0.3, 0, -0.4) },
		{ "world", -Vector3.zAxis, false },
		{ "camera", -Vector3.zAxis, true },
		{ "stop", Vector3.zero, false },
	} do
		H:Move(Vector3.yAxis)
		local Result = P.try(Move, Me, Input[2], Input[3])
		local Forwarded = Read(H)
		H:Move(Vector3.yAxis)
		local Direct = P.try(Move, H, Input[2], Input[3])
		print(Label, Input[1], Result, Forwarded, Direct, Read(H))
	end
	Flush(Label)
end

--- server
Players.CharacterAutoLoads = false
local Me = P.player()
Me.Character = nil
P.meet("start")
Missing(Me, "no character")
P.meet("no character complete")
local Model = Instance.new("Model")
Model.Name = "MoveCharacter"
local Root = Instance.new("Part")
Root.Name, Root.Anchored, Root.CanCollide = "HumanoidRootPart", true, false
Root.Parent = Model
Model.PrimaryPart = Root
Model.Parent = workspace
Me.Character = Model
P.meet("empty character")
Missing(Me, "no Humanoid")
P.meet("empty character complete")
local H = Instance.new("Humanoid")
H.RequiresNeck, H.BreakJointsOnDeath, H.Parent = false, false, Model
P.meet("alive")
Directions(Me, H, "alive")
P.meet("alive complete")
H.Health = 0
P.meet("dead")
Directions(Me, H, "dead")
P.meet("done")

--- client
local Me = P.player()
P.meet("start")
Missing(Me, "no character")
P.meet("no character complete")
P.meet("empty character")
local Model = Me.Character or Me.CharacterAdded:Wait()
Missing(Me, "no Humanoid")
P.meet("empty character complete")
P.meet("alive")
local H = Model:WaitForChild("Humanoid", 10)
Directions(Me, H, "alive")
P.meet("alive complete")
P.meet("dead")
local Deadline = os.clock() + 10
while H.Health > 0 and os.clock() < Deadline do Run.Heartbeat:Wait() end
Directions(Me, H, "dead")
P.meet("done")
