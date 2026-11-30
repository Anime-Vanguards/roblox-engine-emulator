-- AnimationConstraints as rig joints. First a kinematic one (IsKinematic, as an R15 rig's) between an anchored part R and a part L,
-- written by script: where it puts L (Part1 = Part0 * Attachment0.CFrame * Transform * Attachment1.CFrame:Inverse()), the
-- assembly, and when each change places L (at once, or with the step after PreSimulation that applies Motor6D.Transform). Then an
-- Animator on R15-named rigs joined by AnimationConstraints, by Motor6Ds, and by both (each joint's Attachment0 the Motor6D's C0,
-- Attachment1 its C1), playing one animation alike: the time moves, the constraints are posed and their parts placed, each
-- constraint's Transform is its Motor6D twin's turned once more through an axis and an angle (the client's arc cosine: Abramowitz
-- and Stegun 4.4.45), and the parts sit where the twins' do; through priorities, weights and fades, with an unanchored root and a
-- Humanoid's Animator. The asset is Roblox's R15 idle by URL; parity runs play its stand-in (tools/parity/animations), so the lines
-- are what holds for any clip. Placements print to 1e-4, or as within 2e-4 of where the joints put the parts (a client places them
-- to a few 1e-6; ree's step keeps a part already within 1e-4 there, as it does a Motor6D's, so a slow clip leaves it that far behind).
local RunService = game:GetService("RunService")
local IDLE = "http://www.roblox.com/asset/?id=507766666"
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
local T1 = CFrame.new(0.1, 0.2, 0.3) * CFrame.fromAxisAngle(Vector3.new(1, 2, 3).Unit, 0.7)
workspace.Gravity = 0

print("made", P.try(function()
	local J = Instance.new("AnimationConstraint")
	return table.concat({ tostring(J.IsKinematic), P.num(J.MaxForce), P.num(J.MaxTorque), tostring(J.Transform == CFrame.identity), tostring(J.Active), tostring(J.Enabled) }, " ")
end))

local Count = 0
-- R anchored, L joined to it by J (kinematic unless `Dynamic`), made in the world in that order
local function Scene(Dynamic)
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
	local J = Instance.new("AnimationConstraint")
	J.Attachment0 = A0
	J.Attachment1 = A1
	J.IsKinematic = not Dynamic
	J.MaxForce = 0
	J.MaxTorque = 3000
	J.Parent = L
	return M, R, L, A0, A1, J
end
-- where the joint puts L now (whatever its Transform)
local function Placed(R, L, A0, A1, J)
	return Most(L.CFrame, R.CFrame * A0.CFrame * J.Transform * A1.CFrame:Inverse()) < 2e-4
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
	local M, R, L, A0, A1, J = Scene(false)
	print("joined root", L.AssemblyRootPart.Name, "active", J.Active, "placed", Placed(R, L, A0, A1, J), "at", Place(R.CFrame:ToObjectSpace(L.CFrame)))
	task.wait()
	local Fired = 0
	J.Changed:Connect(function()
		Fired += 1
	end)
	local function Check()
		return tostring(Placed(R, L, A0, A1, J)) .. " " .. L.AssemblyRootPart.Name
	end
	J.Transform = T1
	print("transform reads", Place(J.Transform), "changed", Fired)
	Phased("transform", Check)
	print("transform at", Place(R.CFrame:ToObjectSpace(L.CFrame)), "changed", Fired)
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
	J.IsKinematic = false
	print("not kinematic", Check(), "active", J.Active)
	J.IsKinematic = true
	Phased("kinematic again", Check)
	-- a Position write to the root carries L; one to L (Position, Orientation) leaves it where the joint holds it
	local Was = R.CFrame
	R.Position += Vector3.new(0, 1, 0)
	print("root position moved", P.f32(Most(R.CFrame, Was)), "placed", Check())
	local LWas, A0Was, A1Was = L.CFrame, A0.CFrame, A1.CFrame
	L.Orientation += Vector3.new(0, 30, 0)
	print("part orientation moved", Most(L.CFrame, LWas) > 1e-5, "placed", Check(), "attachments kept", A0.CFrame == A0Was and A1.CFrame == A1Was)
	L.Position += Vector3.new(0, 1, 0)
	print("part position moved", Most(L.CFrame, LWas) > 1e-5, "placed", Check())
	-- a CFrame write to L moves the assembly, the anchored root too
	L.CFrame = L.CFrame * CFrame.new(0, 0, 2)
	print("part cframe root moved", Most(R.CFrame, Was) > 1e-5, "placed", Check())
	-- the constraint outside the world, its attachments in it
	J.Parent = game:GetService("ReplicatedStorage")
	print("outside", L.AssemblyRootPart.Name, "active", J.Active)
	J.Parent = L
	print("back", L.AssemblyRootPart.Name, "active", J.Active)
	-- Attachment1 under another part, then both attachments under one part
	local N = Instance.new("Part")
	N.Name = "N"
	N.Size = Vector3.new(1, 1, 1)
	N.CanCollide = false
	N.CFrame = R.CFrame * CFrame.new(-5, 0, 0)
	N.Parent = M
	A1.Parent = N
	print("attachment1 moved", N.AssemblyRootPart.Name, L.AssemblyRootPart.Name, "placed", Placed(R, N, A0, A1, J))
	A1.Parent = R
	print("one part", J.Active, R.AssemblyRootPart.Name)
	M:Destroy()
end
do
	local M, R, L, A0, A1, J = Scene(true)
	print("not kinematic made", L.AssemblyRootPart.Name, "active", J.Active, "moved", Most(L.CFrame, R.CFrame * CFrame.new(4, 0, 0)) > 1e-5)
	M:Destroy()
end
do
	-- the root's pick: the larger part, then one named HumanoidRootPart
	local M, R, L, A0, A1, J = Scene(false)
	R.Anchored = false
	L.Size = Vector3.new(3, 3, 3)
	print("root by size", L.AssemblyRootPart.Name)
	R.Name = "HumanoidRootPart"
	print("root by name", L.AssemblyRootPart.Name)
	J.Transform = T1
	task.wait()
	print("unanchored placed", Placed(R, L, A0, A1, J), "root moved", Most(R.CFrame, CFrame.new(Count * 10, 50, -2) * CFrame.Angles(0, 0.7, 0)) > 1e-5)
	-- a Motor6D below it, and a BallSocketConstraint beside it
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
	local B = Instance.new("BallSocketConstraint")
	B.Attachment0 = A0
	B.Attachment1 = A1
	B.Parent = L
	task.wait()
	Motor.Transform = CFrame.Angles(0.3, 0, 0)
	J.Transform = T1:Inverse()
	task.wait()
	print("chain placed", Placed(R, L, A0, A1, J), Most(N.CFrame, L.CFrame * Motor.C0 * Motor.Transform * Motor.C1:Inverse()) < 2e-4, "root", N.AssemblyRootPart.Name, "socket active", B.Active)
	M:Destroy()
end

-- An Animator: R15-named rigs. {Part0, Part1, joint, Attachment0's position, its turn, Attachment1's position}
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
-- Kind(joint name): "C" a kinematic AnimationConstraint, "D" one that is not, "M" a Motor6D
local function Rig(Kind, Anchored, Controller)
	Count += 1
	local M = Instance.new("Model")
	local Parts = {}
	local function Part(Name)
		local X = Instance.new("Part")
		X.Name = Name
		X.Size = if Name == "HumanoidRootPart" then Vector3.new(2, 2, 1) else Vector3.new(1, 1, 1)
		X.CanCollide = false
		X.Anchored = Name == "HumanoidRootPart" and Anchored
		X.CFrame = CFrame.new(Count * 12, 60, 0)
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
		if Kind(Entry[3]) == "M" then
			X = Instance.new("Motor6D")
			X.Part0, X.Part1, X.C0, X.C1 = P0, P1, A0.CFrame, A1.CFrame
		else
			X = Instance.new("AnimationConstraint")
			X.Attachment0, X.Attachment1, X.IsKinematic, X.MaxForce, X.MaxTorque = A0, A1, Kind(Entry[3]) == "C", 0, 3000
		end
		X.Name = Entry[3]
		X.Parent = P1
		table.insert(Joints, { X, P0, P1, A0, A1 })
	end
	local Owner = Instance.new(Controller or "AnimationController")
	Owner.Parent = M
	local Animator = Instance.new("Animator")
	Animator.Parent = Owner
	M.Parent = workspace
	return { Model = M, Parts = Parts, Joints = Joints, Animator = Animator }
end
local function Constraints()
	return "C"
end
local function Motors()
	return "M"
end
local function Mixed(Name)
	return if Name == "Root" or Name == "Waist" or Name:find("Arm") or Name:find("Shoulder") or Name:find("Elbow") or Name:find("Wrist") then "C" else "M"
end
local function Play(R, Priority, Fade, Weight, Speed)
	local A = Instance.new("Animation")
	A.AnimationId = IDLE
	local Track = R.Animator:LoadAnimation(A)
	if Priority then
		Track.Priority = Priority
	end
	Track:Play(Fade or 0, Weight, Speed)
	return Track
end
-- A rotation turned through its axis and angle as a client turns a sampled one: its quaternion's angle by Abramowitz and Stegun's
-- arc cosine of w (good to 7e-5 rad), the axis its x, y, z divided through sqrt(1 - w^2)
local function Turned(C)
	local X, Y, Z, R00, R01, R02, R10, R11, R12, R20, R21, R22 = C:GetComponents()
	local QX, QY, QZ, QW
	local Trace = R00 + R11 + R22
	if Trace > 0 then
		local S = math.sqrt(Trace + 1) * 2
		QX, QY, QZ, QW = (R21 - R12) / S, (R02 - R20) / S, (R10 - R01) / S, S / 4
	elseif R00 > R11 and R00 > R22 then
		local S = math.sqrt(1 + R00 - R11 - R22) * 2
		QX, QY, QZ, QW = S / 4, (R01 + R10) / S, (R02 + R20) / S, (R21 - R12) / S
	elseif R11 > R22 then
		local S = math.sqrt(1 + R11 - R00 - R22) * 2
		QX, QY, QZ, QW = (R01 + R10) / S, S / 4, (R12 + R21) / S, (R02 - R20) / S
	else
		local S = math.sqrt(1 + R22 - R00 - R11) * 2
		QX, QY, QZ, QW = (R02 + R20) / S, (R12 + R21) / S, S / 4, (R10 - R01) / S
	end
	if QW < 0 then
		QX, QY, QZ, QW = -QX, -QY, -QZ, -QW
	end
	local W = math.min(QW, 1)
	local Sine = math.sqrt(1 - W * W)
	if not (Sine > 0) then
		return C
	end
	local Half = (((-0.0187293 * W + 0.0742610) * W - 0.2121144) * W + 1.5707288) * math.sqrt(1 - W)
	local K = math.sin(Half) / Sine
	return CFrame.new(X, Y, Z, QX * K, QY * K, QZ * K, math.cos(Half))
end
-- each constraint joint of A against its Motor6D twin in B: whether its Transform is the twin's turned (and differs from the twin's
-- as it is), and whether every part of A sits where B's does about the root
local function Twins(Label, A, B)
	local Turn, Raw, Parts = 0, 0, 0
	for I, Entry in A.Joints do
		local X, Twin = Entry[1], B.Joints[I][1]
		if X:IsA("AnimationConstraint") and Twin:IsA("Motor6D") then
			Turn = math.max(Turn, Most(X.Transform, Turned(Twin.Transform)))
			Raw = math.max(Raw, Most(X.Transform, Twin.Transform))
		end
	end
	for Name, Part in A.Parts do
		Parts = math.max(Parts, Most(A.Parts.HumanoidRootPart.CFrame:ToObjectSpace(Part.CFrame), B.Parts.HumanoidRootPart.CFrame:ToObjectSpace(B.Parts[Name].CFrame)))
	end
	print(Label, "turned", Turn < 2e-6, "differs", Raw > 2e-6, "parts", Parts < 1e-4)
end
-- each joint: posed (its Transform not the identity) and placed (its Part1 where Part0 * C0 * Transform * C1^-1 puts it)
local function Posed(Label, R)
	local Count, Worst = 0, 0
	for _, Entry in R.Joints do
		local X, P0, P1, A0, A1 = table.unpack(Entry)
		if Most(X.Transform, CFrame.identity) > 1e-5 then
			Count += 1
		end
		Worst = math.max(Worst, Most(P1.CFrame, P0.CFrame * A0.CFrame * X.Transform * A1.CFrame:Inverse()))
	end
	print(Label, "posed", Count, "placed", Worst < 2e-4, "root", R.Parts.LeftHand.AssemblyRootPart.Name)
end
local function Track(Label, T)
	print(Label, "length", P.f32(T.Length), "playing", T.IsPlaying, "moved", T.TimePosition > 0, "weight", P.f32(T.WeightCurrent))
end

local C, Mo, X = Rig(Constraints, true), Rig(Motors, true), Rig(Mixed, true)
local Firsts = { Play(C), Play(Mo), Play(X) }
task.wait(1.2)
Track("constraints", Firsts[1])
Track("motors", Firsts[2])
Track("mixed", Firsts[3])
print("times alike", Firsts[1].TimePosition == Firsts[2].TimePosition, Firsts[2].TimePosition == Firsts[3].TimePosition)
Posed("constraints", C)
Posed("motors", Mo)
Posed("mixed", X)
Twins("constraints playing", C, Mo)
Twins("mixed playing", X, Mo)
-- held at 2 s: posed by the Animator after PreAnimation, placed after PreSimulation
for _, T in Firsts do
	T:AdjustSpeed(0)
	T.TimePosition = 2
end
local Phases, Conns = {}, {}
for _, Event in { "PreAnimation", "PreSimulation", "PostSimulation" } do
	table.insert(Conns, RunService[Event]:Connect(function()
		local Worst = 0
		for _, Entry in C.Joints do
			Worst = math.max(Worst, Most(Entry[3].CFrame, Entry[2].CFrame * Entry[4].CFrame * Entry[1].Transform * Entry[5].CFrame:Inverse()))
		end
		table.insert(Phases, Event .. " " .. tostring(Worst < 2e-4))
	end))
end
task.wait()
task.wait()
for _, Conn in Conns do
	Conn:Disconnect()
end
print("held placed", table.concat(Phases, " | "))
Twins("constraints held", C, Mo)
Twins("mixed held", X, Mo)
-- a second track over it: Action, at half speed, weight 0.5 fading in over 0.3 s; then adjusted and the first stopped
local Seconds = {}
for I, R in { C, Mo, X } do
	table.insert(Seconds, Play(R, Enum.AnimationPriority.Action, 0.3, 0.5, 0.5))
	Firsts[I]:AdjustSpeed(1)
end
task.wait(0.15)
Twins("constraints fading", C, Mo)
Twins("mixed fading", X, Mo)
for I = 1, 3 do
	Seconds[I]:AdjustWeight(0.2, 0.2)
	Firsts[I]:Stop(0.25)
end
task.wait(0.1)
Twins("constraints adjusting", C, Mo)
Twins("mixed adjusting", X, Mo)
task.wait(0.4)
Twins("constraints stopped", C, Mo)
Track("constraints first", Firsts[1])
Track("constraints second", Seconds[1])
-- a script's write to a joint is put back by the next step while a track plays
C.Joints[6][1].Transform = CFrame.new(0, 1, 0)
task.wait()
print("written joint put back", Most(C.Joints[6][1].Transform, CFrame.identity) < 1e-5)
for I = 1, 3 do
	Seconds[I]:Stop(0)
end
task.wait(0.1)
Posed("constraints after stop", C)
for _, R in { C, Mo, X } do
	R.Model:Destroy()
end
-- constraints that are not kinematic: the time moves, the joints are posed, the parts not joined
do
	local D = Rig(function()
		return "D"
	end, true)
	local T = Play(D)
	task.wait(1.2)
	Track("not kinematic", T)
	print("not kinematic posed", Most(D.Joints[1][1].Transform, CFrame.identity) > 1e-5, "root", D.Parts.LeftHand.AssemblyRootPart.Name)
	D.Model:Destroy()
end
-- unanchored roots, and a Humanoid's Animator
local CU, MU, CH, MH = Rig(Constraints, false), Rig(Motors, false), Rig(Constraints, true, "Humanoid"), Rig(Motors, true, "Humanoid")
local More = { Play(CU), Play(MU), Play(CH), Play(MH) }
task.wait(1.2)
Track("unanchored", More[1])
Track("humanoid", More[3])
Posed("unanchored", CU)
Posed("humanoid", CH)
for _, T in More do
	T:AdjustSpeed(0)
	T.TimePosition = 3
end
task.wait()
task.wait()
Twins("unanchored held", CU, MU)
Twins("humanoid held", CH, MH)
for _, R in { CU, MU, CH, MH } do
	R.Model:Destroy()
end
workspace.Gravity = 196.2
