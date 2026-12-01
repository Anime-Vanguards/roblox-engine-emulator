-- parity: clips
-- Clips made for the tests (tools/parity/clips, ids 7000000000000001 up), played by a running engine: which
-- KeyframeSequences are packed (NumberPoses, keyframes at one time, keys before 0 s, one keyframe), the poses of
-- rotations and easings without Studio's edit-session axis and angle, what a sequence poses before its first key and
-- what one of Length 0 fires, every Motor6D and Bone a Pose names, FaceControls on a server, a stopped looped track's
-- drift, and the copies KeyframeSequenceProvider and AnimationClipProvider keep of an asset. A running game refuses
-- RegisterKeyframeSequence, so the capture serves the clips offline as the asset delivery's answers (capture_sim.py).
P.sync()
local RunService = game:GetService("RunService")
local function Id(N)
	return "http://www.roblox.com/asset/?id=" .. string.format("%d", 7000000000000000 + N)
end
local function Rig(Options)
	Options = Options or {}
	local Model = Instance.new("Model")
	Model.Name = "Rig"
	local Root = Instance.new("Part")
	Root.Name = "Root"
	Root.Anchored = true
	Root.CFrame = CFrame.new(0, 500, 0)
	Root.Parent = Model
	local Bones = {}
	local function MakeBone(Where)
		local Bone = Instance.new("Bone")
		Bone.Name = "Arm"
		Bone.Parent = if Where == "root" then Root elseif Where == "chain" then Bones[1] else Model:FindFirstChild("Arm")
		table.insert(Bones, Bone)
	end
	for _, Where in Options.BonesFirst or {} do
		MakeBone(Where)
	end
	local Joints = {}
	for _ = 1, Options.Arms or 1 do
		local Arm = Instance.new("Part")
		Arm.Name = "Arm"
		Arm.Parent = Model
		local J = Instance.new("Motor6D")
		J.Name = "J"
		J.Part0, J.Part1 = Root, Arm
		J.Parent = Arm
		table.insert(Joints, J)
	end
	for _, Where in Options.Bones or {} do
		MakeBone(Where)
	end
	local Face
	if Options.Face then
		Face = Instance.new("FaceControls")
		Face.Parent = Joints[1].Part1
	end
	local Controller = Instance.new("AnimationController")
	Controller.Parent = Model
	local Animator = Instance.new("Animator")
	Animator.Parent = Controller
	Model.Parent = workspace
	return { Model = Model, J = Joints[1], Joints = Joints, Bones = Bones, Face = Face, Animator = Animator }
end
local function Load(R, N)
	local Animation = Instance.new("Animation")
	Animation.AnimationId = Id(N)
	local Track = R.Animator:LoadAnimation(Animation)
	local Frames = 0
	while Track.Length == 0 and Frames < 60 do
		task.wait()
		Frames += 1
	end
	return Track
end
local function Set(Track, Time)
	Track.TimePosition = Time
	task.wait()
	task.wait()
end
-- waits `Seconds` of the engine's frames
local function Run(Seconds)
	local Total = 0
	while Total < Seconds do
		Total += task.wait()
	end
end
local function Angle(C)
	local _, A = C:ToAxisAngle()
	return A
end
local function Done(R, Track)
	Track:Stop(0)
	task.wait()
	R.Model:Destroy()
end
-- a track's events while it plays at speed 1 for `Seconds`
local function Events(Track, Seconds, Marks)
	local Out = {}
	local Conns = {
		Track.KeyframeReached:Connect(function(Name) table.insert(Out, "kf:" .. Name) end),
		Track.DidLoop:Connect(function() table.insert(Out, "loop") end),
		Track.Stopped:Connect(function() table.insert(Out, "stopped") end),
		Track.Ended:Connect(function() table.insert(Out, "ended") end),
	}
	for _, Mark in Marks or {} do
		table.insert(Conns, Track:GetMarkerReachedSignal(Mark):Connect(function(Value) table.insert(Out, Mark .. "=" .. tostring(Value)) end))
	end
	Track:Play(0, 1, 1)
	Run(Seconds)
	for _, Conn in Conns do
		Conn:Disconnect()
	end
	return table.concat(Out, " ")
end

-- packed or not (a joint 1000 studs out: packed, its 4 studs read 3.9979248), and the rotations a running engine writes
for _, Case in {
	{ 1, "even", { 0, 0.25, 0.5, 1, 1.5 } },
	{ 2, "uneven", { 0, 0.25, 0.5, 1, 1.5, 2 } },
	{ 3, "even, cubic number poses", { 0, 0.25, 0.5, 1, 1.5 } },
	{ 10, "rotations uneven", { 0, 0.25, 0.5, 1, 1.5, 2.2 } },
	{ 11, "rotations of a curve", { 0, 0.1, 0.5, 1, 1.25, 1.9 } },
	{ 12, "rotations packed", { 0, 0.25, 0.5, 1, 1.5, 1.9 } },
} do
	local R = Rig({ Face = Case[1] == 3 })
	local Track = Load(R, Case[1])
	print(Case[2], "length", P.f32(Track.Length), "looped", Track.Looped, "priority", Track.Priority.Name)
	Track:Play(0, 1, 0)
	for _, Time in Case[3] do
		Set(Track, Time)
		local C = R.J.Transform
		print(Case[2], "at", Time, P.f32s(C.X, C.Y, C.Z, Angle(C)), if R.Face then "jaw " .. P.f32(R.Face.JawDrop) else "")
	end
	Done(R, Track)
end

-- NumberPoses: their weights and easing, and packing (a server drives no FaceControls)
for _, Case in {
	{ 13, "faces linear" }, { 14, "faces cubic, weight 0" }, { 15, "faces constant" }, { 16, "a face missing" }, { 17, "one face cubic" },
	{ 18, "faces of a curve" }, { 25, "faces linear, weight 0" }, { 26, "a face of weight 0" }, { 27, "faces constant, weight 0" },
	{ 28, "faces linear out" }, { 29, "a face in the first keyframe" },
} do
	local R = Rig({ Face = true })
	local Track = Load(R, Case[1])
	Track:Play(0, 1, 0)
	-- (1.5 s is past the end of the curve clip's 1 s, whose fade out a frame's length sets)
	for _, Time in if Case[1] == 18 then { 0, 0.25, 0.5 } else { 0, 0.25, 0.5, 1.5 } do
		Set(Track, Time)
		print(Case[2], "at", Time, P.f32s(R.J.Transform.X, R.J.Transform.Y), "jaw", P.f32(R.Face.JawDrop))
	end
	Done(R, Track)
end

-- keys before 0 s, keyframes at one time, one keyframe: times, poses, and what plays fires
for _, Case in {
	{ 4, "keys before 0", 1.7 }, { 5, "keys before 0, looped", 1.2 }, { 6, "keys only before 0", 0.4 }, { 7, "keys before 0, even", 1.7 },
	{ 19, "three before 0", 0.4 }, { 20, "one at -1", 0.4 }, { 21, "two at -1", 0.4 }, { 22, "keys before 0, uneven", 0.4 },
	{ 23, "two before 0, looped", 0.4 }, { 24, "two at 0 and one at 1", 0.7 }, { 30, "one at 0.5", 0.7 }, { 31, "one at -1, marked", 0.4 },
	{ 32, "two at 0", 0.4 }, { 33, "two at 1", 0.7 }, { 34, "two at 1 and one at 2", 0.7 }, { 35, "three before 0, marked", 0.4 },
	{ 36, "two before 0, looped, marked", 0.4 }, { 37, "one at 0", 0.4 }, { 38, "the joint from the second keyframe", 0.7 },
} do
	local R = Rig()
	local Track = Load(R, Case[1])
	local Times = {}
	for _, Name in { "Neg", "Zero", "One", "Q", "A", "B", "C" } do
		local Ok, Time = pcall(Track.GetTimeOfKeyframe, Track, Name)
		table.insert(Times, Name .. "=" .. (if Ok then P.f32(Time) else "none"))
	end
	print(Case[2], "length", P.f32(Track.Length), "looped", Track.Looped, "times", table.concat(Times, " "))
	print(Case[2], "time of none", P.try(Track.GetTimeOfKeyframe, Track, "Nope"))
	Track:Play(0, 1, 0)
	for _, Time in { 0, 0.1, 0.5 } do
		Set(Track, Time)
		print(Case[2], "at", Time, P.f32s(R.J.Transform.X, R.J.Transform.Y, Angle(R.J.Transform)), "time", P.f32(Track.TimePosition))
	end
	Track:Stop(0)
	task.wait()
	task.wait()
	print(Case[2], "played", Events(Track, Case[3], { "mA", "mB", "mC" }))
	Done(R, Track)
end

-- every Motor6D and Bone a Pose names (the Pose Arm under Root): Motor6Ds joining Root to parts named Arm, Bones named Arm
-- under Root; a Bone under the Arm part or under another Bone is no Root's
for _, Case in {
	{ { Arms = 2 }, "two motors" }, { { Bones = { "root" } }, "a bone after the motor" }, { { BonesFirst = { "root" } }, "a bone before the motor" },
	{ { Bones = { "root", "root" } }, "two bones" }, { { Bones = { "arm" } }, "a bone under the arm" }, { { Bones = { "root", "chain" } }, "a bone under a bone" },
} do
	for _, N in { 1, 8 } do
		local R = Rig(Case[1])
		local Track = Load(R, N)
		Track:Play(0, 1, 0)
		Set(Track, 0.5)
		local Read = {}
		for _, J in R.Joints do
			table.insert(Read, P.f32s(J.Transform.X, J.Transform.Y))
		end
		for _, Bone in R.Bones do
			table.insert(Read, P.f32s(Bone.Transform.X, Bone.Transform.Y))
		end
		print(Case[2], if N == 8 then "curve" else "sequence", table.concat(Read, " | "))
		Done(R, Track)
	end
end

-- a stopped looped track drifts round its clip, firing nothing
do
	local R = Rig()
	local Track = Load(R, 9)
	Track:Play(0, 1, 1)
	task.wait()
	Track.TimePosition = 0.9
	task.wait()
	local Fired = {}
	Track.KeyframeReached:Connect(function(Name) table.insert(Fired, Name) end)
	Track.DidLoop:Connect(function() table.insert(Fired, "loop") end)
	Track.Ended:Connect(function() table.insert(Fired, "ended") end)
	Track:Stop(0.5)
	Run(0.3)
	print("drift", "round", Track.TimePosition < 0.5, "fired", table.concat(Fired, " "), "playing", Track.IsPlaying)
	R.Model:Destroy()
end

-- the providers' copies of an asset: one each, kept, the first given after a yield and the rest at once
do
	local KSP = game:GetService("KeyframeSequenceProvider")
	local ACP = game:GetService("AnimationClipProvider")
	local function Yields(F, ...)
		local Flag = false
		task.defer(function() Flag = true end)
		local Ok, Got = pcall(F, ...)
		return Flag, if Ok then Got else P.err(Got)
	end
	local function Describe(I)
		local Attributes = {}
		for _, Name in { "Kind", "N" } do
			local Value = I:GetAttribute(Name)
			if Value ~= nil then
				table.insert(Attributes, Name .. "=" .. tostring(Value))
			end
		end
		return I.ClassName .. " " .. I.Name .. " [" .. table.concat(Attributes, ",") .. "] {" .. table.concat(I:GetTags(), ",") .. "} " .. #I:GetChildren()
	end
	for _, N in { 2, 8, 60 } do
		local Y1, A = Yields(KSP.GetKeyframeSequenceAsync, KSP, Id(N))
		local Y2, B = Yields(KSP.GetKeyframeSequenceAsync, KSP, Id(N))
		local Y3, C = Yields(ACP.GetAnimationClipAsync, ACP, Id(N))
		local Y4, D = Yields(ACP.GetAnimationClipAsync, ACP, Id(N))
		print("copies of", N, "yields", Y1, Y2, Y3, Y4, "same", A == B, C == D, "two", A ~= C, "parents", A.Parent, C.Parent)
		print("copies of", N, "ksp", Describe(A), "acp", Describe(C))
		local KA, KC = A:FindFirstChild("A"), C:FindFirstChild("A")
		print("copies of", N, "keyframes", KA and Describe(KA), KC and Describe(KC))
	end
	local A = KSP:GetKeyframeSequenceAsync(Id(2))
	A.Name = "Renamed"
	A:ClearAllChildren()
	local B = KSP:GetKeyframeSequenceAsync(Id(2))
	A:Destroy()
	local C = KSP:GetKeyframeSequenceAsync(Id(2))
	print("changed copy", B == A, C == A, C.Name, #C:GetChildren())
	local R = Rig()
	local Track = Load(R, 2)
	print("a track after the copy changed", P.f32(Track.Length))
	R.Model:Destroy()
	local R2 = Rig()
	Load(R2, 9)
	local Y1 = Yields(KSP.GetKeyframeSequenceAsync, KSP, Id(9))
	local Y2 = Yields(ACP.GetAnimationClipAsync, ACP, Id(9))
	print("first copies after a track loaded it", Y1, Y2)
	R2.Model:Destroy()
	-- a curve that arrives whole takes its channels by the names it arrives with (renamed before anything asked)
	local Clip = ACP:GetAnimationClipAsync(Id(8))
	local Position = Clip.Root.Arm.Position
	local X = Position:FindFirstChild("X")
	X.Name = "Was"
	local Y = Position:FindFirstChild("Y")
	print("arrived renamed", Position:X() == X, Position:X() and Position:X().Name, Position:Y() == Y)
	local Copy = Clip:Clone()
	local CP = Copy.Root.Arm.Position
	local CX, CY = CP:FindFirstChild("Was"), CP:FindFirstChild("Y")
	CY.Name = "X"
	print("a clone of it", CP:X() == CX, CP:X() and CP:X().Name, CP:Y() == CY, CP:Y() and CP:Y().Name)
end

-- easing: X goes 0 to 1 over the first second of an unevenly keyed clip, read at each 0.05 s
for Index, Label in { "CubicIn", "CubicOut", "CubicInOut", "ElasticIn", "ElasticOut", "ElasticInOut", "BounceIn", "BounceOut", "BounceInOut", "CubicV2In", "CubicV2Out", "CubicV2InOut" } do
	local R = Rig()
	local Track = Load(R, 39 + Index)
	Track:Play(0, 1, 0)
	local Read = {}
	for Step = 1, 19 do
		Set(Track, Step * 0.05)
		table.insert(Read, P.f32(R.J.Transform.X))
	end
	print("ease", Label, table.concat(Read, " "))
	Done(R, Track)
end
