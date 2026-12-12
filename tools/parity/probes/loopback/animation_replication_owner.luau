-- parity: loopback clients=2 place=studio
-- What a client does to the AnimationTracks of its own character, as the server and the other client see it: the copy each plays
-- of the owner's tracks (the first player's character joined by AnimationConstraints, the second's by Motor6Ds), what of their
-- changes it follows, and that a client's track on the server's rig or on the other player's character plays for it alone; then a
-- server's track on a character, and a Transform a client writes to its own character. Each side prints each rig's pose, its
-- playing tracks and the events its Animator and tracks fired; with the tracks frozen, whether the pose is the owner's. The assets
-- are Roblox's R15 idles by URL; parity runs play their stand-ins (tools/parity/animations).
local IDLE = "http://www.roblox.com/asset/?id=507766666"
local IDLE2 = "http://www.roblox.com/asset/?id=507766951"
local JOINTS = {
	{ "Root", "HumanoidRootPart", "LowerTorso", Vector3.new(0, -0.2, 0) },
	{ "Waist", "LowerTorso", "UpperTorso", Vector3.new(0, 0.6, 0) },
	{ "Neck", "UpperTorso", "Head", Vector3.new(0, 1, 0) },
	{ "RightShoulder", "UpperTorso", "RightUpperArm", Vector3.new(1.5, 0.5, 0) },
	{ "RightElbow", "RightUpperArm", "RightLowerArm", Vector3.new(0, -0.6, 0) },
	{ "RightWrist", "RightLowerArm", "RightHand", Vector3.new(0, -0.6, 0) },
	{ "LeftShoulder", "UpperTorso", "LeftUpperArm", Vector3.new(-1.5, 0.5, 0) },
	{ "LeftElbow", "LeftUpperArm", "LeftLowerArm", Vector3.new(0, -0.6, 0) },
	{ "LeftWrist", "LeftLowerArm", "LeftHand", Vector3.new(0, -0.6, 0) },
	{ "RightHip", "LowerTorso", "RightUpperLeg", Vector3.new(0.5, -0.5, 0) },
	{ "RightKnee", "RightUpperLeg", "RightLowerLeg", Vector3.new(0, -0.8, 0) },
	{ "RightAnkle", "RightLowerLeg", "RightFoot", Vector3.new(0, -0.8, 0) },
	{ "LeftHip", "LowerTorso", "LeftUpperLeg", Vector3.new(-0.5, -0.5, 0) },
	{ "LeftKnee", "LeftUpperLeg", "LeftLowerLeg", Vector3.new(0, -0.8, 0) },
	{ "LeftAnkle", "LeftLowerLeg", "LeftFoot", Vector3.new(0, -0.8, 0) },
}
local function MakeRig(Name, Kind, Controller, X)
	local M = Instance.new("Model")
	M.Name = Name
	local Parts = {}
	local Root = Instance.new("Part")
	Root.Name = "HumanoidRootPart"
	Root.Size = Vector3.new(2, 2, 1)
	Root.Anchored = true
	Root.CanCollide = false
	Root.CFrame = CFrame.new(X, 60, 0)
	Root.Parent = M
	Parts.HumanoidRootPart = Root
	M.PrimaryPart = Root
	for _, J in JOINTS do
		local Part = Instance.new("Part")
		Part.Name = J[3]
		Part.Size = Vector3.new(1, 1, 1)
		Part.CanCollide = false
		Part.CFrame = Parts[J[2]].CFrame * CFrame.new(J[4])
		Part.Parent = M
		Parts[J[3]] = Part
		if Kind == "Motor6D" then
			local Joint = Instance.new("Motor6D")
			Joint.Name = J[1]
			Joint.Part0 = Parts[J[2]]
			Joint.Part1 = Part
			Joint.C0 = CFrame.new(J[4])
			Joint.Parent = Part
		else
			local A0 = Instance.new("Attachment")
			A0.Name = J[1] .. "RigAttachment"
			A0.CFrame = CFrame.new(J[4])
			A0.Parent = Parts[J[2]]
			local A1 = Instance.new("Attachment")
			A1.Name = J[1] .. "RigAttachment"
			A1.Parent = Part
			local Joint = Instance.new("AnimationConstraint")
			Joint.Name = J[1]
			Joint.IsKinematic = true
			Joint.Attachment0 = A0
			Joint.Attachment1 = A1
			Joint.Parent = Part
		end
	end
	local Owner = Instance.new(Controller)
	Owner.Parent = M
	Instance.new("Animator").Parent = Owner
	return M
end
local function Animator(Rig)
	local Owner = Rig:FindFirstChildOfClass("Humanoid") or Rig:FindFirstChildOfClass("AnimationController")
	return Owner:WaitForChild("Animator", 10)
end
local function Most(A, B)
	local X, Y = { A:GetComponents() }, { B:GetComponents() }
	local Worst = 0
	for I = 1, 12 do
		Worst = math.max(Worst, math.abs(X[I] - Y[I]))
	end
	return Worst
end
local function Joints(Rig)
	local List = {}
	for _, X in Rig:GetDescendants() do
		if X:IsA("Motor6D") or X:IsA("AnimationConstraint") then
			table.insert(List, X)
		end
	end
	table.sort(List, function(A, B)
		return A.Name < B.Name
	end)
	return List
end
-- Where the joints put a joint's lower part
local function Wanted(X)
	if X:IsA("Motor6D") then
		return X.Part1.CFrame, X.Part0.CFrame * X.C0 * X.Transform * X.C1:Inverse()
	end
	return X.Attachment1.Parent.CFrame, X.Attachment0.Parent.CFrame * X.Attachment0.CFrame * X.Transform * X.Attachment1.CFrame:Inverse()
end
local function Pose(Rig)
	local Out = {}
	for _, X in Joints(Rig) do
		local C = { X.Transform:GetComponents() }
		for I = 1, 12 do
			C[I] = string.format("%.4f", C[I])
		end
		table.insert(Out, X.Name .. "=" .. table.concat(C, ","))
	end
	return table.concat(Out, ";")
end
local function SamePose(A, B)
	local X, Y = string.split(A, ";"), string.split(B, ";")
	if #X ~= #Y then
		return false
	end
	for I = 1, #X do
		local U, V = string.split(X[I], ","), string.split(Y[I], ",")
		if string.split(U[1], "=")[1] ~= string.split(V[1], "=")[1] then
			return false
		end
		U[1], V[1] = string.split(U[1], "=")[2], string.split(V[1], "=")[2]
		for K = 1, 12 do
			if math.abs(tonumber(U[K]) - tonumber(V[K])) > 2e-4 then
				return false
			end
		end
	end
	return true
end
local function Fixed(Value)
	return string.format("%.3f", Value)
end
local Events = {}
local Seen = {}
local function Watch(Rig)
	local Count = { played = 0, stopped = 0, ended = 0, again = 0 }
	Events[Rig.Name] = Count
	Animator(Rig).AnimationPlayed:Connect(function(T)
		Count.played += 1
		if Seen[T] then
			Count.again += 1
		end
		if not Seen[T] then
			Seen[T] = true
			T.Stopped:Connect(function()
				Count.stopped += 1
			end)
			T.Ended:Connect(function()
				Count.ended += 1
			end)
		end
	end)
end
-- A rig as this side has it: its pose, its playing tracks (frozen: their times and weights), the events since the last view
local function View(Stage, Name, Frozen)
	local Rig = workspace:FindFirstChild(Name)
	local Posed, Placed = 0, true
	for _, X in Joints(Rig) do
		if Most(X.Transform, CFrame.identity) > 1e-5 then
			Posed += 1
		end
		local At, Want = Wanted(X)
		Placed = Placed and Most(At, Want) < 2e-4
	end
	local Tracks = Animator(Rig):GetPlayingAnimationTracks()
	print(Stage, Name, "posed", Posed, "placed", Placed, "tracks", #Tracks)
	for _, T in Tracks do
		local A = T.Animation
		local Of = if A then string.format("%s %s %s parent %s", A.ClassName, A.Name, string.sub(A.AnimationId, -9), tostring(A.Parent)) else "nil"
		local Line = string.format("%s %s   %s of %s playing %s looped %s speed %s target %s", Stage, Name, T.Name, Of, tostring(T.IsPlaying), tostring(T.Looped), Fixed(T.Speed), Fixed(T.WeightTarget))
		if Frozen then
			Line ..= string.format(" weight %s time %s action2 %s", Fixed(T.WeightCurrent), Fixed(T.TimePosition), tostring(T.Priority == Enum.AnimationPriority.Action2))
		else
			Line ..= " time above 0 " .. tostring(T.TimePosition > 0)
		end
		print(Line)
	end
	local Count = Events[Name]
	if Count then
		print(Stage, Name, "played", Count.played, "again", Count.again, "stopped", Count.stopped, "ended", Count.ended)
		Count.played, Count.again, Count.stopped, Count.ended = 0, 0, 0, 0
	end
	if Frozen then
		local Server = Rig:GetAttribute("Pose")
		if Server and P.side ~= "server" then
			print(Stage, Name, "pose as the server's", SamePose(Pose(Rig), Server))
		end
	end
end
local function Play(Rig, Name, Id, Fade, Weight)
	local A = Instance.new("Animation")
	A.Name = Name
	A.AnimationId = Id
	local T = Animator(Rig):LoadAnimation(A)
	T:Play(Fade or 0, Weight or 1)
	return T
end
-- How far a track's weight has come 0.25 s after its AnimationPlayed: "none", "part" or "full"
local Fades = {}
local function SampleFade(Rig)
	Animator(Rig).AnimationPlayed:Connect(function(T)
		task.delay(0.25, function()
			table.insert(Fades, if T.WeightCurrent < 0.05 then "none" elseif T.WeightCurrent < 0.95 then "part" else "full")
		end)
	end)
end
local function Moved(Rig, Joint)
	local X = Rig:FindFirstChild(Joint, true)
	local At = Wanted(X)
	local Rest = if X:IsA("Motor6D") then X.Part0.CFrame * X.C0 * X.C1:Inverse() else X.Attachment0.Parent.CFrame * X.Attachment0.CFrame * X.Attachment1.CFrame:Inverse()
	return string.format("%s transform identity %s part at rest %s", X.ClassName, tostring(Most(X.Transform, CFrame.identity) < 1e-6), tostring(Most(At, Rest) < 1e-4))
end
local function Rest(Stage)
	print(Stage, "RigS", Moved(workspace.RigS, "RightShoulder"))
	print(Stage, "RigT", Moved(workspace.RigT, "RightShoulder"))
	local Bone = workspace.RigS.Head:FindFirstChild("Bone1")
	print(Stage, "bone transform identity", Bone ~= nil and Most(Bone.Transform, CFrame.identity) < 1e-6)
end
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
local Storage = game:GetService("ReplicatedStorage")
local function Character(Number)
	return P.players()[Number].Character
end
local function ViewOf(Stage, Label, Rig, Frozen)
	local Name = Rig.Name
	local Posed, Placed = 0, true
	for _, X in Joints(Rig) do
		if Most(X.Transform, CFrame.identity) > 1e-5 then
			Posed += 1
		end
		local At, Want = Wanted(X)
		Placed = Placed and Most(At, Want) < 2e-4
	end
	local Tracks = Animator(Rig):GetPlayingAnimationTracks()
	print(Stage, Label, "posed", Posed, "placed", Placed, "tracks", #Tracks)
	for _, T in Tracks do
		local A = T.Animation
		local Of = if A then string.format("%s %s %s parent %s", A.ClassName, A.Name, string.sub(A.AnimationId, -9), tostring(A.Parent)) else "nil"
		local Line = string.format("%s %s   %s of %s playing %s looped %s speed %s target %s", Stage, Label, T.Name, Of, tostring(T.IsPlaying), tostring(T.Looped), Fixed(T.Speed), Fixed(T.WeightTarget))
		if Frozen then
			Line ..= string.format(" weight %s time %s", Fixed(T.WeightCurrent), Fixed(T.TimePosition))
		else
			Line ..= " time above 0 " .. tostring(T.TimePosition > 0)
		end
		print(Line)
	end
	local Count = Events[Name]
	if Count then
		print(Stage, Label, "played", Count.played, "again", Count.again, "stopped", Count.stopped, "ended", Count.ended)
		Count.played, Count.again, Count.stopped, Count.ended = 0, 0, 0, 0
	end
	local Owner = Rig:GetAttribute("Pose")
	if Frozen and Owner then
		print(Stage, Label, "pose as the owner's", SamePose(Pose(Rig), Owner))
	end
end
local function All(Stage, Frozen)
	ViewOf(Stage, "C1", Character(1), Frozen)
	ViewOf(Stage, "C2", Character(2), Frozen)
	ViewOf(Stage, "RigM", workspace.RigM, Frozen)
end
local function Shoulder(Stage)
	local X = Character(2):FindFirstChild("RightShoulder", true)
	print(Stage, "C2", X.ClassName, "transform is client 2's write", Most(X.Transform, CFrame.Angles(0, 0, 0.5)) < 1e-4)
end
-- Both assets fetched before anything plays, each side saying whether they arrived (a session whose fetch failed reads Failure here)
local function Preload()
	local Items, Status = {}, {}
	for _, Id in { IDLE, IDLE2 } do
		local A = Instance.new("Animation")
		A.AnimationId = Id
		table.insert(Items, A)
	end
	game:GetService("ContentProvider"):PreloadAsync(Items, function(_, Fetched)
		table.insert(Status, Fetched.Name)
	end)
	print("assets", table.concat(Status, " "))
end
--- server
Players.CharacterAutoLoads = false
local Stub = Instance.new("LocalScript")
Stub.Name = "Animate"
Stub.Disabled = true
Stub.Parent = StarterPlayer:FindFirstChildOfClass("StarterCharacterScripts")
local Share = Instance.new("RemoteEvent")
Share.Name = "PoseShare"
Share.OnServerEvent:Connect(function(Player, Text)
	Player.Character:SetAttribute("Pose", Text)
end)
Share.Parent = Storage
local Ps = P.players()
Preload()
for _, Player in Ps do
	Player.CanLoadCharacterAppearance = false
end
P.meet("ready")
Ps[1]:LoadCharacter()
Ps[2]:LoadCharacter()
for Number, Player in Ps do
	Player.Character.Name = "C" .. Number
	-- (its client plays no mood beside the probe's tracks: character_mood.luau)
	Player.Character.Animate.mood:Destroy()
	Player.Character.HumanoidRootPart.Anchored = true
	Player.Character:PivotTo(CFrame.new(Number * 10, 60, 30))
end
-- the second player's character joined by Motor6Ds in place of its AnimationConstraints
for _, X in Ps[2].Character:GetDescendants() do
	if X:IsA("AnimationConstraint") then
		local M = Instance.new("Motor6D")
		M.Name = X.Name
		M.Part0 = X.Attachment0.Parent
		M.Part1 = X.Attachment1.Parent
		M.C0 = X.Attachment0.CFrame
		M.C1 = X.Attachment1.CFrame
		M.Parent = X.Parent
		X:Destroy()
	elseif X:IsA("BallSocketConstraint") then
		X:Destroy()
	end
end
MakeRig("RigM", "Motor6D", "Humanoid", 0).Parent = workspace
Watch(Ps[1].Character)
Watch(Ps[2].Character)
Watch(workspace.RigM)
P.meet("characters")
P.meet("watching")
P.meet("D1")
All("D1")
P.meet("D1 seen")
P.meet("D2")
All("D2")
P.meet("D2 seen")
P.meet("D3 shared")
P.meet("D3")
All("D3", true)
P.meet("D3 seen")
P.meet("D4")
All("D4")
P.meet("D4 seen")
SampleFade(Ps[1].Character)
P.meet("D5 sampling")
P.meet("D5")
print("D5 fades", table.concat(Fades, " "))
P.meet("D5 seen")
Play(Ps[1].Character, "ServerOnC1", IDLE2, 0, 0.5)
task.wait(1.5)
P.meet("D6")
ViewOf("D6", "C1", Ps[1].Character)
P.meet("D6 seen")
P.meet("T")
Shoulder("T")
P.meet("end")
--- client
Preload()
local C1, C2
P.meet("ready")
P.meet("characters")
local Ps = P.players()
for _, Player in Ps do
	while not (Player.Character and Player.Character.Name == "C" .. Player.UserId) do
		task.wait()
	end
end
C1, C2 = Ps[1].Character, Ps[2].Character
local RigM = workspace:WaitForChild("RigM", 10)
Watch(C1)
Watch(C2)
Watch(RigM)
P.meet("watching")
-- the owner plays on its own character and on the server's rig; the other client on its own (Motor6D) character
local Own, Other, Theirs
if P.client == 1 then
	Own = Play(C1, "OwnIdle", IDLE)
	Other = Play(RigM, "ClientOnRigM", IDLE)
else
	Own = Play(C2, "Own2", IDLE2)
end
task.wait(1.5)
P.meet("D1")
All("D1")
P.meet("D1 seen")
-- the second client plays on the first's character
if P.client == 2 then
	Theirs = Play(C1, "ObserverOnC1", IDLE2, 0, 0.5)
end
task.wait(1.5)
P.meet("D2")
All("D2")
P.meet("D2 seen")
-- each freezes its own track at a written time (the first at half weight) and stops what it plays on others' rigs
Own:AdjustSpeed(0)
if P.client == 1 then
	Own.TimePosition = 1
	Own:AdjustWeight(0.5, 0)
	Other:Stop(0)
else
	Own.TimePosition = 2
	Theirs:Stop(0)
end
task.wait(0.5)
Storage:WaitForChild("PoseShare"):FireServer(Pose(if P.client == 1 then C1 else C2))
P.meet("D3 shared")
P.meet("D3")
All("D3", true)
P.meet("D3 seen")
if P.client == 1 then
	Own:Stop(0.3)
else
	Own:Stop(0)
end
task.wait(1)
P.meet("D4")
All("D4")
P.meet("D4 seen")
-- the owner plays its track's asset again with a fade of 1 s (its copies faded out to 0)
SampleFade(C1)
P.meet("D5 sampling")
if P.client == 1 then
	Play(C1, "FadeOwn", IDLE, 1)
end
task.wait(1.5)
P.meet("D5")
print("D5 fades", table.concat(Fades, " "))
P.meet("D5 seen")
P.meet("D6")
ViewOf("D6", "C1", C1)
P.meet("D6 seen")
-- the second client writes a Transform of its own character
if P.client == 2 then
	C2:FindFirstChild("RightShoulder", true).Transform = CFrame.Angles(0, 0, 0.5)
end
task.wait(0.5)
P.meet("T")
Shoulder("T")
P.meet("end")
