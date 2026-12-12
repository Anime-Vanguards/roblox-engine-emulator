-- parity: loopback place=studio
-- The default R15 character a server load builds (its joints AnimationConstraints, a BallSocketConstraint beside each) animated by
-- the side that owns the playback: the server plays a track on a copy of it (a rig it owns, anchored at its root), the client on
-- its own character. Each side prints what it sees of both rigs: how many constraints are posed and whether their parts sit where
-- they put them, the limbs' assembly root, and the Animator's playing tracks (each track's name and whether its time moved). Then a
-- tool equipped on the server's rig: its grip holds the handle to the posed hand as the hand moves. The asset is Roblox's R15 idle
-- by URL; parity runs play its stand-in (tools/parity/animations).
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
local IDLE = "http://www.roblox.com/asset/?id=507766666"
local function Most(A, B)
	local X, Y = { A:GetComponents() }, { B:GetComponents() }
	local Worst = 0
	for I = 1, 12 do
		Worst = math.max(Worst, math.abs(X[I] - Y[I]))
	end
	return Worst
end
local function Pose(Label, Rig)
	local Posed, Count, Worst = 0, 0, 0
	for _, X in Rig:GetDescendants() do
		if X:IsA("AnimationConstraint") then
			Count += 1
			if Most(X.Transform, CFrame.identity) > 1e-5 then
				Posed += 1
			end
			Worst = math.max(Worst, Most(X.Attachment1.Parent.CFrame, X.Attachment0.Parent.CFrame * X.Attachment0.CFrame * X.Transform * X.Attachment1.CFrame:Inverse()))
		end
	end
	print(Label, "constraints", Count, "posed", Posed, "placed", Worst < 2e-4, "root", Rig.LeftHand.AssemblyRootPart and Rig.LeftHand.AssemblyRootPart.Name)
	local Tracks = {}
	for _, T in Rig:FindFirstChildOfClass("Humanoid"):FindFirstChildOfClass("Animator"):GetPlayingAnimationTracks() do
		table.insert(Tracks, T.Name .. " " .. tostring(T.TimePosition > 0))
	end
	print(Label, "tracks", #Tracks, table.concat(Tracks, ", "))
end
local function Play(Rig)
	local A = Instance.new("Animation")
	A.Name = "Idle"
	A.AnimationId = IDLE
	local T = Rig:WaitForChild("Humanoid"):WaitForChild("Animator"):LoadAnimation(A)
	T:Play(0)
	return T
end
--- server
Players.CharacterAutoLoads = false
local Me = P.player()
Me.CanLoadCharacterAppearance = false
-- (no Animate script plays on the character: one of that name stands in StarterCharacterScripts, disabled)
local Stub = Instance.new("LocalScript")
Stub.Name = "Animate"
Stub.Disabled = true
Stub.Parent = StarterPlayer:FindFirstChildOfClass("StarterCharacterScripts")
P.meet("ready")
Me:LoadCharacter()
-- (nor does its client play a mood: character_mood.luau)
Me.Character.Animate.mood:Destroy()
local C = Me.Character
C.HumanoidRootPart.Anchored = true
C.Archivable = true
local N = C:Clone()
for _, X in N:GetDescendants() do
	if X:IsA("LuaSourceContainer") then
		X:Destroy()
	end
end
N.Name = "Rig"
N:PivotTo(CFrame.new(20, 60, 0))
N.Parent = workspace
N.HumanoidRootPart.Anchored = true
Pose("rig at rest", N)
local T = Play(N)
task.wait(1.5)
Pose("rig", N)
-- a tool on the rig: its grip weld holds the handle to the posed hand, also once the pose moves
local Tool = Instance.new("Tool")
local Handle = Instance.new("Part")
Handle.Name = "Handle"
Handle.Size = Vector3.new(1, 1, 2)
Handle.Parent = Tool
Tool.Parent = workspace
N.Humanoid:EquipTool(Tool)
task.wait()
local Grip = N.RightHand:FindFirstChild("RightGrip")
local function Held()
	return Grip ~= nil and Most(Handle.CFrame, N.RightHand.CFrame * Grip.C0 * Grip.C1:Inverse()) < 1e-4
end
print("grip", Grip and Grip.ClassName, "held", Held(), "root", Handle.AssemblyRootPart and Handle.AssemblyRootPart.Name)
local Hand = N.RightHand.CFrame
T:AdjustSpeed(0)
T.TimePosition = 1
task.wait()
task.wait()
print("grip after the pose moved", "held", Held(), "hand moved", Most(N.RightHand.CFrame, Hand) > 1e-4)
P.meet("server played")
P.meet("client played")
task.wait(0.5)
Pose("own", C)
P.meet("end")
--- client
local Me = P.player()
P.meet("ready")
P.meet("server played")
local N = workspace:WaitForChild("Rig", 10)
task.wait(0.5)
Pose("rig", N)
local C = Me.Character or Me.CharacterAdded:Wait()
Play(C)
task.wait(1.5)
Pose("own", C)
P.meet("client played")
P.meet("end")
