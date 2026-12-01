-- RigidConstraints beside the landed AnimationConstraints, and how exactly a step places animated parts. A RigidConstraint between an
-- anchored part R and a part L: where it puts L (Part0 * Attachment0.CFrame * Attachment1.CFrame:Inverse()), the assembly, Active,
-- and when each change places L (at once, or with the step after PreSimulation that applies Motor6D.Transform). Then the order a
-- part between two anchored parts takes its links in (each kind against each), Active through anchored and parallel joints, a
-- part's GetJoints and GetConnectedParts through Enabled, IsKinematic and attachment writes, BreakJoints, homes, mass; and parts
-- placed by slowly turned Transforms (Motor6D, AnimationConstraint), a slow legacy Motor and an Animator, each within 3e-6 of where
-- its joint puts it after PostSimulation (a client's to 5e-7). The parts sit near the origin, where a float's step is small.
local RunService = game:GetService("RunService")
local IDLE = "http://www.roblox.com/asset/?id=507766666"
P.sync()
workspace.Gravity = 0
local function Most(A, B)
	local X, Y = { A:GetComponents() }, { B:GetComponents() }
	local Worst = 0
	for I = 1, 12 do
		Worst = math.max(Worst, math.abs(X[I] - Y[I]))
	end
	return Worst
end
local function Place(C)
	local Parts = {}
	for _, N in { C:GetComponents() } do
		local Text = string.format("%.4f", N)
		table.insert(Parts, if Text == "-0.0000" then "0.0000" else Text)
	end
	return table.concat(Parts, " ")
end
local A0CF = CFrame.new(0.5, -1, 0.25) * CFrame.Angles(0.1, 0.2, 0.3)
local A1CF = CFrame.new(0, 0.5, 0) * CFrame.Angles(-0.2, 0, 0.1)

print("made", P.try(function()
	local J = Instance.new("RigidConstraint")
	return tostring(J.Active) .. " " .. tostring(J.Enabled) .. " " .. tostring(J.Visible)
end))

local Count = 0
-- R anchored, L joined to it by a RigidConstraint, made in the world in that order
local function Scene()
	Count += 1
	local M = Instance.new("Model")
	local R = Instance.new("Part")
	R.Name = "R"
	R.Size = Vector3.new(2, 2, 1)
	R.Anchored = true
	R.CanCollide = false
	R.CFrame = CFrame.new(Count * 10, 50, -2) * CFrame.Angles(0, 0.7, 0)
	R.Parent = M
	local L = Instance.new("Part")
	L.Name = "L"
	L.Size = Vector3.new(1, 1, 1)
	L.CanCollide = false
	L.CFrame = R.CFrame * CFrame.new(4, 0, 0)
	L.Parent = M
	local A0 = Instance.new("Attachment")
	A0.CFrame = A0CF
	A0.Parent = R
	local A1 = Instance.new("Attachment")
	A1.CFrame = A1CF
	A1.Parent = L
	M.Parent = workspace
	local J = Instance.new("RigidConstraint")
	J.Attachment0 = A0
	J.Attachment1 = A1
	J.Parent = L
	return M, R, L, A0, A1, J
end
local function Placed(R, L, A0, A1)
	return Most(L.CFrame, R.CFrame * A0.CFrame * A1.CFrame:Inverse()) < 1e-5
end
-- the check at once, then at each of these phases up to two resumptions later
local function Phased(Label, Check)
	local Out = { "now " .. Check() }
	local Conns = {}
	for _, Event in { "PreAnimation", "PreSimulation", "PostSimulation" } do
		table.insert(Conns, RunService[Event]:Connect(function()
			table.insert(Out, Event .. " " .. Check())
		end))
	end
	task.wait()
	task.wait()
	for _, Conn in Conns do
		Conn:Disconnect()
	end
	print(Label, table.concat(Out, " | "))
end

do
	local M, R, L, A0, A1, J = Scene()
	print("joined root", L.AssemblyRootPart.Name, "active", J.Active, "placed", Placed(R, L, A0, A1), "at", Place(R.CFrame:ToObjectSpace(L.CFrame)))
	task.wait()
	local Fired = 0
	J.Changed:Connect(function()
		Fired += 1
	end)
	local function Check()
		return tostring(Placed(R, L, A0, A1)) .. " " .. L.AssemblyRootPart.Name
	end
	A0.CFrame = A0CF * CFrame.new(0, 0.5, 0)
	Phased("attachment0 written", Check)
	A1.CFrame = A1CF * CFrame.new(0.25, 0, 0) * CFrame.Angles(0, 0.3, 0)
	Phased("attachment1 written", Check)
	J.Enabled = false
	task.wait()
	L.CFrame = L.CFrame * CFrame.new(0, 2, 0)
	print("disabled", Check(), "active", J.Active)
	J.Enabled = true
	Phased("enabled", Check)
	J.Attachment1 = nil
	task.wait()
	L.CFrame = L.CFrame * CFrame.new(0, 2, 0)
	print("no attachment1", Check(), "active", J.Active)
	J.Attachment1 = A1
	Phased("attachment1 back", Check)
	-- a Position write to the root carries L; one to L (Position, Orientation) leaves it where the joint holds it
	local Was = R.CFrame
	R.Position += Vector3.new(0, 1, 0)
	print("root position moved", P.f32(Most(R.CFrame, Was)), "placed", Check())
	local LWas, A0Was, A1Was = L.CFrame, A0.CFrame, A1.CFrame
	L.Orientation += Vector3.new(0, 30, 0)
	print("part orientation moved", Most(L.CFrame, LWas) > 1e-5, "placed", Check(), "attachments kept", A0.CFrame == A0Was and A1.CFrame == A1Was)
	L.Position += Vector3.new(0, 1, 0)
	print("part position moved", Most(L.CFrame, LWas) > 1e-5, "placed", Check(), "attachments kept", A0.CFrame == A0Was and A1.CFrame == A1Was)
	-- a CFrame write to L moves the assembly, the anchored root too
	L.CFrame = L.CFrame * CFrame.new(0, 0, 2)
	print("part cframe root moved", Most(R.CFrame, Was) > 1e-5, "placed", Check())
	-- the constraint outside the world, its attachments in it
	J.Parent = game:GetService("ReplicatedStorage")
	print("outside", L.AssemblyRootPart.Name, "active", J.Active)
	J.Parent = L
	print("back", L.AssemblyRootPart.Name, "active", J.Active, "placed", Check())
	-- Attachment1 under another part, then both attachments under one part
	local N = Instance.new("Part")
	N.Name = "N"
	N.Size = Vector3.new(1, 1, 1)
	N.CanCollide = false
	N.CFrame = R.CFrame * CFrame.new(-5, 0, 0)
	N.Parent = M
	A1.Parent = N
	print("attachment1 moved", N.AssemblyRootPart.Name, L.AssemblyRootPart.Name, "placed", Placed(R, N, A0, A1))
	A1.Parent = R
	print("one part", J.Active, R.AssemblyRootPart.Name, "changed fired", Fired)
	M:Destroy()
end
do
	-- the root's pick; a Motor6D below it; a weld beside it; two anchored parts
	local M, R, L, A0, A1, J = Scene()
	R.Anchored = false
	L.Size = Vector3.new(3, 3, 3)
	print("root by size", L.AssemblyRootPart.Name)
	R.Name = "HumanoidRootPart"
	print("root by name", L.AssemblyRootPart.Name)
	local N = Instance.new("Part")
	N.Size = Vector3.new(1, 1, 1)
	N.CanCollide = false
	N.Parent = M
	local Motor = Instance.new("Motor6D")
	Motor.Part0 = L
	Motor.Part1 = N
	Motor.C0 = CFrame.new(0, -0.5, 0) * CFrame.Angles(0, 0, 0.2)
	Motor.C1 = CFrame.new(0, 0.5, 0)
	Motor.Parent = N
	task.wait()
	Motor.Transform = CFrame.Angles(0.3, 0, 0)
	task.wait()
	print("chain placed", Placed(R, L, A0, A1), Most(N.CFrame, L.CFrame * Motor.C0 * Motor.Transform * Motor.C1:Inverse()) < 1e-5, "root", N.AssemblyRootPart.Name)
	M:Destroy()
end

local Spot = 0
local function Brick(Name, Anchored, Parent, Size)
	Spot += 1
	local B = Instance.new("Part")
	B.Name = Name
	B.Size = Size or Vector3.new(1, 1, 1)
	B.Anchored = Anchored
	B.CanCollide = false
	B.CFrame = CFrame.new(400 + Spot * 2, 70, 50)
	B.Parent = Parent or workspace
	return B
end
-- P1 linked to P0 by a joint of `Kind` (a constraint's attachments at P1's place on P0 and at P1's origin), parented to `Home` or P1
local function Link(Kind, P0, P1, Name, Home)
	local X = Instance.new(Kind)
	X.Name = Name or Kind
	if X:IsA("JointInstance") then
		X.Part0, X.Part1 = P0, P1
		X.C0 = P0.CFrame:ToObjectSpace(P1.CFrame)
	elseif X:IsA("WeldConstraint") then
		X.Part0, X.Part1 = P0, P1
	else
		local A0 = Instance.new("Attachment")
		A0.CFrame = P0.CFrame:ToObjectSpace(P1.CFrame)
		A0.Parent = P0
		local A1 = Instance.new("Attachment")
		A1.Parent = P1
		X.Attachment0, X.Attachment1 = A0, A1
		if Kind == "AnimationConstraint" then
			X.IsKinematic = true
		end
	end
	X.Parent = Home or P1
	return X
end

-- the order links are taken in: anchored A and B, U between; the first kind links A-U and is made first, the second B-U: U's root
-- read at once and a frame later
local KINDS = { "Weld", "Snap", "Glue", "RigidConstraint", "WeldConstraint", "Motor", "Motor6D", "AnimationConstraint" }
for _, First in KINDS do
	local Line = {}
	for _, Second in KINDS do
		local F = Instance.new("Folder")
		F.Parent = workspace
		local A, U, B = Brick("A", true, F), Brick("U", false, F), Brick("B", true, F)
		Link(First, A, U)
		Link(Second, B, U)
		local Now = U.AssemblyRootPart.Name
		task.wait()
		table.insert(Line, Second .. "=" .. Now .. U.AssemblyRootPart.Name)
		F:Destroy()
	end
	print("union first", First, table.concat(Line, " "))
end

-- Active: between two anchored parts, and beside a parallel Weld or Motor6D
for _, Kind in { "AnimationConstraint", "RigidConstraint" } do
	local F = Instance.new("Folder")
	F.Parent = workspace
	local A, B = Brick("A", true, F), Brick("B", true, F)
	local X = Link(Kind, A, B)
	print("active", Kind, "anchored pair", X.Active, B.AssemblyRootPart.Name)
	B.Anchored = false
	print("active", Kind, "unanchored pair", X.Active, B.AssemblyRootPart.Name)
	local W = Link("Weld", A, B, "W")
	print("active", Kind, "parallel weld", X.Active, W.Active)
	W:Destroy()
	print("active", Kind, "parallel weld gone", X.Active)
	local M6 = Link("Motor6D", A, B, "M6")
	print("active", Kind, "parallel motor6d", X.Active, M6.Active)
	F:Destroy()
end

-- a part's lists: GetJoints, GetConnectedParts and its recursive walk, Active, through Enabled, IsKinematic and attachment writes
local function Names(List)
	local Out = {}
	for _, X in List do
		table.insert(Out, X.Name)
	end
	return "{" .. table.concat(Out, ",") .. "}"
end
local function Lists(Label, Pp, Joints)
	local Active = {}
	for _, X in Joints do
		table.insert(Active, X.Name .. "=" .. tostring(X.Active))
	end
	print(Label, "joints", Names(Pp:GetJoints()), "cp", Names(Pp:GetConnectedParts()), "cpt", Names(Pp:GetConnectedParts(true)), "root", Pp.AssemblyRootPart.Name, table.concat(Active, " "))
end
do
	local F = Instance.new("Folder")
	F.Parent = workspace
	local Pp = Brick("P", false, F)
	local Q = {}
	for I = 1, 5 do
		Q[I] = Brick("Q" .. I, false, F)
	end
	local J = { Link("Weld", Pp, Q[1], "W1"), Link("AnimationConstraint", Pp, Q[2], "AC2"), Link("RigidConstraint", Pp, Q[3], "RC3"), Link("Weld", Pp, Q[4], "W4") }
	Lists("lists made", Pp, J)
	J[2].IsKinematic = false
	Lists("lists ac dynamic", Pp, J)
	J[2].IsKinematic = true
	Lists("lists ac kinematic", Pp, J)
	J[2].Enabled = false
	Lists("lists ac off", Pp, J)
	J[2].Enabled = true
	Lists("lists ac on", Pp, J)
	J[3].Attachment1 = nil
	Lists("lists rc no attachment1", Pp, J)
	J[3].Attachment1 = Q[3]:FindFirstChildOfClass("Attachment")
	Lists("lists rc attachment1 back", Pp, J)
	-- one that is not kinematic in the middle of the list, made kinematic
	local D = Link("AnimationConstraint", Pp, Q[5], "ACd5")
	D.IsKinematic = false
	table.insert(J, D)
	J[1].Enabled = false
	J[1].Enabled = true
	Lists("lists dynamic made", Pp, J)
	D.IsKinematic = true
	Lists("lists dynamic kinematic", Pp, J)
	print("lists q2", Names(Q[2]:GetJoints()), Names(Q[2]:GetConnectedParts()), "q3", Names(Q[3]:GetJoints()), Names(Q[3]:GetConnectedParts()))
	F:Destroy()
end

-- BreakJoints: which leave the tree (Parent nil), the order their AncestryChanged fire in, and one put back
for Round, Kinds in {
	{ "Weld", "AnimationConstraint", "WeldConstraint", "RigidConstraint", "dynamic", "Motor6D" },
	{ "AnimationConstraint", "WeldConstraint", "Weld", "dynamic", "RigidConstraint" },
} do
	local F = Instance.new("Folder")
	F.Parent = workspace
	local Pp = Brick("P", false, F)
	local J = {}
	local Order = {}
	for I, Kind in Kinds do
		local Q = Brick("Q" .. I, false, F)
		local X = Link(if Kind == "dynamic" then "AnimationConstraint" else Kind, Pp, Q, (if Kind == "dynamic" then "ACd" else Kind) .. I)
		if Kind == "dynamic" then
			X.IsKinematic = false
		end
		X.AncestryChanged:Connect(function()
			table.insert(Order, X.Name)
		end)
		table.insert(J, X)
	end
	print("break", Round, "before", Names(Pp:GetJoints()))
	Pp:BreakJoints()
	local Kept = {}
	for _, X in J do
		table.insert(Kept, X.Name .. "=" .. tostring(X.Parent ~= nil))
	end
	print("break", Round, "kept", table.concat(Kept, " "), "after", Names(Pp:GetJoints()))
	task.wait()
	print("break", Round, "fired", table.concat(Order, ","))
	for _, X in J do
		if X:IsA("AnimationConstraint") and X.IsKinematic and X.Parent == nil then
			X.Parent = F
			print("break", Round, "put back", X.Name, X.Active, Names(Pp:GetJoints()))
		end
	end
	F:Destroy()
end
do
	-- Model:BreakJoints on a rig of each kind
	for _, Kind in { "AnimationConstraint", "RigidConstraint", "Motor6D" } do
		local M = Instance.new("Model")
		local Parts = { Brick("Root", true, M) }
		local Joints = {}
		for I = 1, 4 do
			Parts[I + 1] = Brick("Limb" .. I, false, M)
			table.insert(Joints, Link(Kind, Parts[I], Parts[I + 1]))
		end
		M.Parent = workspace
		M:BreakJoints()
		local Left = 0
		for _, X in Joints do
			if X.Parent ~= nil then
				Left += 1
			end
		end
		print("model break", Kind, Left, "of", #Joints, "root", Parts[5].AssemblyRootPart.Name)
		M:Destroy()
	end
end

-- homes: the joint in JointsService (its parts in the Workspace), in a Folder, and its parts in a WorldModel with it, or it outside
for _, Kind in { "AnimationConstraint", "RigidConstraint", "Weld" } do
	local F = Instance.new("Folder")
	F.Parent = workspace
	local A, B = Brick("A", true, F), Brick("B", false, F)
	local X = Link(Kind, A, B, "X", game:GetService("JointsService"))
	print("home", Kind, "jointsservice", X.Active, B.AssemblyRootPart.Name)
	X.Parent = F
	print("home", Kind, "folder", X.Active, B.AssemblyRootPart.Name)
	X:Destroy()
	F:Destroy()
	local W = Instance.new("WorldModel")
	W.Parent = workspace
	local A2, B2 = Brick("A", true, W), Brick("B", false, W)
	local X2 = Link(Kind, A2, B2, "X")
	print("home", Kind, "worldmodel", X2.Active, B2.AssemblyRootPart.Name)
	X2.Parent = workspace
	print("home", Kind, "worldmodel joint outside", X2.Active, B2.AssemblyRootPart.Name)
	W:Destroy()
end
do
	local F = Instance.new("Folder")
	F.Parent = workspace
	local A, B = Brick("A", false, F, Vector3.new(2, 1, 1)), Brick("B", false, F)
	Link("RigidConstraint", A, B)
	print("mass", P.f32(A.AssemblyMass), P.f32(B.AssemblyMass), A.AssemblyRootPart.Name)
	F:Destroy()
end

-- slow steps: a chain from an anchored part through three parts by Motor6Ds ("M") or kinematic AnimationConstraints ("C"), each
-- Transform turned a little more each PreAnimation; at each PostSimulation every part within 3e-6 of where its joint puts it
local SMALL = 3e-6
local function Chain(Kind)
	Count += 1
	local M = Instance.new("Model")
	local Parts = {}
	local Base = CFrame.new(1 + Count * 0.01, 3, -1) * CFrame.Angles(0.3, 0.5, 0.1)
	for I = 0, 3 do
		local X = Instance.new("Part")
		X.Name = "P" .. I
		X.Size = Vector3.new(1, 1, 1)
		X.CanCollide = false
		X.Anchored = I == 0
		X.CFrame = Base * CFrame.new(0, -2 * I, 0)
		X.Parent = M
		Parts[I] = X
	end
	local Joints = {}
	local C0 = CFrame.new(0.2, -1.1, 0.2) * CFrame.Angles(0.1, 0.2, 0.05)
	local C1 = CFrame.new(0, 0.9, -0.1) * CFrame.Angles(0, 0.1, 0)
	for I = 1, 3 do
		local X
		if Kind == "M" then
			X = Instance.new("Motor6D")
			X.Part0, X.Part1, X.C0, X.C1 = Parts[I - 1], Parts[I], C0, C1
		else
			local A0 = Instance.new("Attachment")
			A0.CFrame = C0
			A0.Parent = Parts[I - 1]
			local A1 = Instance.new("Attachment")
			A1.CFrame = C1
			A1.Parent = Parts[I]
			X = Instance.new("AnimationConstraint")
			X.Attachment0, X.Attachment1, X.IsKinematic = A0, A1, true
		end
		X.Parent = Parts[I]
		table.insert(Joints, { X, Parts[I - 1], Parts[I], C0, C1 })
	end
	M.Parent = workspace
	return M, Joints
end
local function Worst(Joints)
	local W = 0
	for _, Entry in Joints do
		local X, P0, P1, C0, C1 = table.unpack(Entry)
		local T = if X:IsA("RigidConstraint") then CFrame.identity else X.Transform
		W = math.max(W, Most(P1.CFrame, P0.CFrame * C0 * T * C1:Inverse()))
	end
	return W
end
for _, Rate in { 1e-6, 1e-5, 1e-4 } do
	for _, Kind in { "M", "C" } do
		local M, Joints = Chain(Kind)
		task.wait()
		local Step, Max = 0, 0
		local Pre = RunService.PreAnimation:Connect(function()
			Step += 1
			for _, Entry in Joints do
				Entry[1].Transform = CFrame.Angles(Step * Rate, Step * Rate * 0.5, -Step * Rate * 0.25)
			end
		end)
		local Post = RunService.PostSimulation:Connect(function()
			Max = math.max(Max, Worst(Joints))
		end)
		for _ = 1, 40 do
			task.wait()
		end
		Pre:Disconnect()
		Post:Disconnect()
		print("slow", Kind, "rate", Rate, "placed", Max < SMALL, "turned", Step > 30)
		M:Destroy()
	end
end
do
	-- a legacy Motor turning 1e-5 rad a frame
	Count += 1
	local M = Instance.new("Model")
	local Base = CFrame.new(1 + Count * 0.01, 3, -1) * CFrame.Angles(0.3, 0.5, 0.1)
	local R = Instance.new("Part")
	R.Anchored, R.CanCollide, R.Size, R.CFrame, R.Parent = true, false, Vector3.new(1, 1, 1), Base, M
	local L = Instance.new("Part")
	L.CanCollide, L.Size, L.CFrame, L.Parent = false, Vector3.new(1, 1, 1), Base * CFrame.new(0, -2, 0), M
	local Mo = Instance.new("Motor")
	Mo.Part0, Mo.Part1, Mo.C0, Mo.C1 = R, L, CFrame.new(0.2, -1.1, 0.2) * CFrame.Angles(0.1, 0.2, 0.05), CFrame.new(0, 0.9, -0.1)
	Mo.MaxVelocity = 1e-5
	Mo.DesiredAngle = 1
	Mo.Parent = L
	M.Parent = workspace
	local Max = 0
	local Post = RunService.PostSimulation:Connect(function()
		Max = math.max(Max, Most(L.CFrame, R.CFrame * Mo.C0 * CFrame.Angles(0, 0, Mo.CurrentAngle) * Mo.C1:Inverse()))
	end)
	for _ = 1, 40 do
		task.wait()
	end
	Post:Disconnect()
	print("slow motor placed", Max < SMALL, "turned", Mo.CurrentAngle > 1e-4)
	M:Destroy()
end

-- an Animator on R15-named rigs playing the idle: Motor6Ds, AnimationConstraints, and Motor6Ds with a RigidConstraint for the
-- LeftElbow (which it does not pose)
local JOINTS = {
	{ "HumanoidRootPart", "LowerTorso", "Root", Vector3.new(0, -1, 0), Vector3.new(0, 0, 0), Vector3.new(0, -0.2, 0) },
	{ "LowerTorso", "UpperTorso", "Waist", Vector3.new(0, 0.2, 0), Vector3.new(0.05, 0, 0), Vector3.new(0, -0.8, 0) },
	{ "UpperTorso", "Head", "Neck", Vector3.new(0, 0.8, 0), Vector3.new(0, 0.1, 0), Vector3.new(0, -0.5, 0) },
	{ "UpperTorso", "LeftUpperArm", "LeftShoulder", Vector3.new(-1, 0.56, 0), Vector3.new(0, 0, 0.1), Vector3.new(0.25, 0.4, 0) },
	{ "LeftUpperArm", "LeftLowerArm", "LeftElbow", Vector3.new(0, -0.33, 0), Vector3.new(0.1, 0, 0), Vector3.new(0, 0.26, 0) },
	{ "LeftLowerArm", "LeftHand", "LeftWrist", Vector3.new(0, -0.5, 0), Vector3.new(0, 0, 0), Vector3.new(0, 0.125, 0) },
	{ "UpperTorso", "RightUpperArm", "RightShoulder", Vector3.new(1, 0.56, 0), Vector3.new(0, 0, -0.1), Vector3.new(-0.25, 0.4, 0) },
	{ "RightUpperArm", "RightLowerArm", "RightElbow", Vector3.new(0, -0.33, 0), Vector3.new(0.1, 0, 0), Vector3.new(0, 0.26, 0) },
	{ "RightLowerArm", "RightHand", "RightWrist", Vector3.new(0, -0.5, 0), Vector3.new(0, 0, 0), Vector3.new(0, 0.125, 0) },
	{ "LowerTorso", "LeftUpperLeg", "LeftHip", Vector3.new(-0.5, -0.2, 0), Vector3.new(0, 0, 0), Vector3.new(0, 0.42, 0) },
	{ "LeftUpperLeg", "LeftLowerLeg", "LeftKnee", Vector3.new(0, -0.4, 0), Vector3.new(0, 0, 0), Vector3.new(0, 0.3, 0) },
	{ "LeftLowerLeg", "LeftFoot", "LeftAnkle", Vector3.new(0, -0.55, 0), Vector3.new(0, 0, 0), Vector3.new(0, 0.1, 0) },
	{ "LowerTorso", "RightUpperLeg", "RightHip", Vector3.new(0.5, -0.2, 0), Vector3.new(0, 0, 0), Vector3.new(0, 0.42, 0) },
	{ "RightUpperLeg", "RightLowerLeg", "RightKnee", Vector3.new(0, -0.4, 0), Vector3.new(0, 0, 0), Vector3.new(0, 0.3, 0) },
	{ "RightLowerLeg", "RightFoot", "RightAnkle", Vector3.new(0, -0.55, 0), Vector3.new(0, 0, 0), Vector3.new(0, 0.1, 0) },
}
local function Rig(Kind)
	Count += 1
	local M = Instance.new("Model")
	local Parts = {}
	local function Part(Name)
		local X = Instance.new("Part")
		X.Name = Name
		X.Size = if Name == "HumanoidRootPart" then Vector3.new(2, 2, 1) else Vector3.new(1, 1, 1)
		X.CanCollide = false
		X.Anchored = Name == "HumanoidRootPart"
		X.CFrame = CFrame.new(Count * 0.01, 4, 1)
		X.Parent = M
		Parts[Name] = X
		return X
	end
	Part("HumanoidRootPart")
	local Joints = {}
	for _, Entry in JOINTS do
		local P0, P1 = Parts[Entry[1]], Parts[Entry[2]] or Part(Entry[2])
		local A0 = Instance.new("Attachment")
		A0.Name = Entry[3] .. "RigAttachment"
		A0.CFrame = CFrame.new(Entry[4]) * CFrame.Angles(Entry[5].X, Entry[5].Y, Entry[5].Z)
		A0.Parent = P0
		local A1 = Instance.new("Attachment")
		A1.Name = Entry[3] .. "RigAttachment"
		A1.CFrame = CFrame.new(Entry[6])
		A1.Parent = P1
		local X
		local K = Kind(Entry[3])
		if K == "M" then
			X = Instance.new("Motor6D")
			X.Part0, X.Part1, X.C0, X.C1 = P0, P1, A0.CFrame, A1.CFrame
		elseif K == "R" then
			X = Instance.new("RigidConstraint")
			X.Attachment0, X.Attachment1 = A0, A1
		else
			X = Instance.new("AnimationConstraint")
			X.Attachment0, X.Attachment1, X.IsKinematic = A0, A1, true
		end
		X.Name = Entry[3]
		X.Parent = P1
		table.insert(Joints, { X, P0, P1, A0.CFrame, A1.CFrame })
	end
	local Owner = Instance.new("AnimationController")
	Owner.Parent = M
	local Animator = Instance.new("Animator")
	Animator.Parent = Owner
	M.Parent = workspace
	return { Model = M, Parts = Parts, Joints = Joints, Animator = Animator }
end
do
	local Rigs = {
		Rig(function()
			return "M"
		end),
		Rig(function()
			return "C"
		end),
		Rig(function(Name)
			return if Name == "LeftElbow" then "R" else "M"
		end),
	}
	local Tracks = {}
	for _, R in Rigs do
		local A = Instance.new("Animation")
		A.AnimationId = IDLE
		local T = R.Animator:LoadAnimation(A)
		T:Play(0)
		table.insert(Tracks, T)
	end
	local Max = { 0, 0, 0 }
	local Post = RunService.PostSimulation:Connect(function()
		for I, R in Rigs do
			Max[I] = math.max(Max[I], Worst(R.Joints))
		end
	end)
	for _ = 1, 60 do
		task.wait()
	end
	Post:Disconnect()
	print("idle moved", Tracks[1].TimePosition > 0, Tracks[2].TimePosition > 0, Tracks[3].TimePosition > 0)
	print("idle placed motors", Max[1] < SMALL, "constraints", Max[2] < SMALL, "with rigid", Max[3] < SMALL)
	local Elbow = Rigs[3].Joints[5][1]
	print("idle rigid elbow", Elbow.ClassName, "active", Elbow.Active, "root", Rigs[3].Parts.LeftHand.AssemblyRootPart.Name)
	for _, R in Rigs do
		R.Model:Destroy()
	end
end
workspace.Gravity = 196.2
