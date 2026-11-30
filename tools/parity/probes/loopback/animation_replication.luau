-- parity: loopback clients=2 place=studio
-- A server's AnimationTracks seen by its two clients: the copy a client's own Animator plays of each, and what of a track's changes it
-- follows. Rigs of R15's parts and joint names joined by Motor6Ds or by kinematic AnimationConstraints, under a Humanoid or an
-- AnimationController: one whose track plays from the server's start, before the clients join; three played after, one of them two
-- tracks of one asset, one two of two assets. Each side prints each rig's pose (how many joints posed, whether its parts sit where
-- the joints put them), its playing tracks and the events its Animator and tracks fired; with the tracks frozen (speed 0 at a written
-- time) whether its pose is the server's; then Transforms the server writes with no track playing (a Motor6D's, an
-- AnimationConstraint's, a Bone's). The assets are Roblox's R15 idles by URL; parity runs play their stand-ins
-- (tools/parity/animations).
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
Preload()
-- a track playing from the server's start, before the clients join
local RigJ = MakeRig("RigJ", "Motor6D", "Humanoid", -20)
RigJ.Parent = workspace
local TJ = Play(RigJ, "IdleJ", IDLE)
P.meet("ready")
task.wait(1)
RigJ:SetAttribute("T", TJ.TimePosition)
P.meet("J")
View("J", "RigJ")
P.meet("J seen")
local Rigs = {
	MakeRig("RigM", "Motor6D", "Humanoid", 0),
	MakeRig("RigC", "AnimationConstraint", "Humanoid", 20),
	MakeRig("RigA", "Motor6D", "AnimationController", 40),
	MakeRig("RigS", "Motor6D", "Humanoid", 60),
	MakeRig("RigT", "AnimationConstraint", "Humanoid", 80),
}
for _, Rig in Rigs do
	Rig.Parent = workspace
end
for _, Name in { "RigM", "RigC", "RigA" } do
	Watch(workspace[Name])
end
SampleFade(workspace.RigA)
P.meet("rigs")
P.meet("rigs seen")
-- RigM: two tracks of one asset; RigC: two of two assets, the second at half weight
local TM = Play(workspace.RigM, "IdleM", IDLE)
local TM2 = Play(workspace.RigM, "IdleM2", IDLE, 0, 0.5)
local TC = Play(workspace.RigC, "IdleC", IDLE)
local TC2 = Play(workspace.RigC, "Idle2C", IDLE2, 0, 0.5)
local TA = Play(workspace.RigA, "IdleA", IDLE)
task.wait(1.5)
P.meet("A")
for _, Name in { "RigM", "RigC", "RigA" } do
	View("A", Name)
end
P.meet("A seen")
-- frozen: speed 0 at a written time; RigC's first track at half weight and a higher priority; one of RigM's two not looped
TM:AdjustSpeed(0)
TM.TimePosition = 1
TM.Looped = false
TM2:AdjustSpeed(0)
TM2.TimePosition = 3
TC:AdjustSpeed(0)
TC.TimePosition = 2
TC:AdjustWeight(0.5, 0)
TC.Priority = Enum.AnimationPriority.Action2
TC2:AdjustSpeed(0)
TC2.TimePosition = 1
TA:AdjustSpeed(0)
TA.TimePosition = 0.5
task.wait(0.5)
for _, Name in { "RigM", "RigC", "RigA" } do
	workspace[Name]:SetAttribute("Pose", Pose(workspace[Name]))
end
P.meet("B")
for _, Name in { "RigM", "RigC", "RigA" } do
	View("B", Name, true)
end
P.meet("B seen")
-- RigA: stopped with a fade of 0, then its asset played again with a fade of 1 s (the client's copy, reused, keeps the weight it has)
TA:Stop(0)
task.wait(0.1)
local TF = Play(workspace.RigA, "FadeA", IDLE, 1)
task.wait(1.5)
P.meet("F")
View("F", "RigA")
print("F fades", table.concat(Fades, " "))
P.meet("F seen")
-- stops: both of RigM's in one frame, RigC's first with a fade, RigA's with a fade; RigC's second plays on
TM:Stop(0)
TM2:Stop(0)
TC:Stop(0.5)
TF:Stop(0.3)
task.wait(1)
P.meet("C")
for _, Name in { "RigM", "RigC", "RigA" } do
	View("C", Name)
end
P.meet("C seen")
-- Transforms written with no track playing: a Motor6D's, an AnimationConstraint's, a Bone's
workspace.RigS:FindFirstChild("RightShoulder", true).Transform = CFrame.Angles(0, 0.5, 0)
workspace.RigT:FindFirstChild("RightShoulder", true).Transform = CFrame.Angles(0.5, 0, 0)
local Bone = Instance.new("Bone")
Bone.Name = "Bone1"
Bone.Parent = workspace.RigS.Head
task.wait(0.5)
Bone.Transform = CFrame.new(0, 1, 0)
task.wait(0.5)
P.meet("E")
Rest("E")
P.meet("end")
--- client
Preload()
P.meet("ready")
local RigJ = workspace:WaitForChild("RigJ", 10)
task.wait(1)
P.meet("J")
View("J", "RigJ")
local Own = Animator(RigJ):GetPlayingAnimationTracks()[1]
print("J time near the server's", Own ~= nil and math.abs(Own.TimePosition - RigJ:GetAttribute("T")) < 0.5)
P.meet("J seen")
P.meet("rigs")
for _, Name in { "RigM", "RigC", "RigA", "RigS", "RigT" } do
	workspace:WaitForChild(Name, 10)
end
for _, Name in { "RigM", "RigC", "RigA" } do
	Watch(workspace[Name])
end
SampleFade(workspace.RigA)
P.meet("rigs seen")
P.meet("A")
for _, Name in { "RigM", "RigC", "RigA" } do
	View("A", Name)
end
P.meet("A seen")
P.meet("B")
for _, Name in { "RigM", "RigC", "RigA" } do
	View("B", Name, true)
end
P.meet("B seen")
P.meet("F")
View("F", "RigA")
print("F fades", table.concat(Fades, " "))
P.meet("F seen")
P.meet("C")
for _, Name in { "RigM", "RigC", "RigA" } do
	View("C", Name)
end
P.meet("C seen")
P.meet("E")
Rest("E")
P.meet("end")
