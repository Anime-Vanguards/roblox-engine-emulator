-- parity: loopback place=studio
-- Players:CreateHumanoidModelFromDescription(Async) on a server and a client (src/lua/rigs.luau, "Characters" in
-- docs/engine.md): the R15 and R6 rigs a blank HumanoidDescription builds, every instance with its class and values (the
-- Animate's too), the name a rig takes before any player has joined, and whether the call yields (a deferred thread runs
-- meanwhile) or takes a frame.
local Players = game:GetService("Players")
local function Value(X)
	local Kind = typeof(X)
	if Kind == "number" then
		return P.f32(X)
	elseif Kind == "Vector3" then
		return P.f32s(X.X, X.Y, X.Z)
	elseif Kind == "CFrame" then
		return P.f32s(X:GetComponents())
	elseif Kind == "Color3" then
		return P.f32s(X.R, X.G, X.B)
	elseif Kind == "EnumItem" then
		return X.Name
	elseif Kind == "Instance" then
		return X.Name
	elseif Kind == "string" then
		return "'" .. X .. "'"
	end
	return tostring(X)
end
-- a placement to a thousandth (a server's placement leaves float noise near 1e-5 at y 103, its rotation near 1e-7)
local function Place(X)
	local Parts = {}
	for _, N in { X:GetComponents() } do
		local Text = string.format("%.3f", N)
		table.insert(Parts, if Text == "-0.000" then "0.000" else Text)
	end
	return table.concat(Parts, " ")
end
local function Read(X, Name)
	local Ok, Got = pcall(function()
		return X[Name]
	end)
	return if Ok then Value(Got) else "-"
end
-- the properties printed for each kind of instance, the first kind it is
local KINDS = {
	{ "MeshPart", { "Size", "Transparency", "CanCollide", "CanQuery", "CanTouch", "Massless", "Anchored", "Locked", "Material", "Color", "CastShadow", "RootPriority", "MeshId", "TextureID", "RenderFidelity", "CollisionFidelity" } },
	{ "BasePart", { "Size", "Transparency", "CanCollide", "CanQuery", "CanTouch", "Massless", "Anchored", "Locked", "Material", "Color", "CastShadow", "RootPriority", "Shape" } },
	{ "JointInstance", { "Part0", "Part1", "C0", "C1", "Enabled" } },
	{ "Attachment", { "CFrame", "Visible" } },
	{ "Constraint", { "Attachment0", "Attachment1", "Enabled" } },
	{ "WrapTarget", { "CageMeshId", "CageOrigin", "ImportOrigin", "Stiffness" } },
	{ "NoCollisionConstraint", { "Part0", "Part1", "Enabled" } },
	{ "ValueBase", { "Value" } },
	{ "Decal", { "Texture", "Face", "Transparency", "Color3" } },
	{ "DataModelMesh", { "MeshType", "MeshId", "TextureId", "Scale", "Offset" } },
	{ "BodyColors", { "HeadColor3", "TorsoColor3", "LeftArmColor3", "RightArmColor3", "LeftLegColor3", "RightLegColor3" } },
	{ "HumanoidDescription", { "HeightScale", "WidthScale", "DepthScale", "HeadScale", "BodyTypeScale", "ProportionScale", "HeadColor", "TorsoColor", "Face", "Head" } },
	{ "Animation", { "AnimationId" } },
	{ "Humanoid", { "RigType", "HipHeight", "AutomaticScalingEnabled", "BreakJointsOnDeath", "RequiresNeck", "UseJumpPower", "JumpPower", "JumpHeight", "WalkSpeed", "MaxSlopeAngle", "Health", "MaxHealth", "DisplayDistanceType", "HealthDisplayType", "NameOcclusion", "AutoRotate", "AutoJumpEnabled", "EvaluateStateMachine", "DisplayName" } },
}
local EXTRA = {
	Motor6D = { "MaxVelocity", "Transform" },
	BallSocketConstraint = { "LimitsEnabled", "UpperAngle", "TwistLimitsEnabled", "TwistLowerAngle", "TwistUpperAngle", "MaxFrictionTorque", "Restitution" },
	AnimationConstraint = { "IsKinematic", "MaxForce", "MaxTorque", "Transform" },
}
local function Path(X, Root)
	local Names = {}
	while X and X ~= Root do
		table.insert(Names, 1, X.Name)
		X = X.Parent
	end
	return table.concat(Names, ".")
end
local function Describe(X, C, Root)
	local Parts = { Path(X, C), X.ClassName }
	for _, Kind in KINDS do
		if X:IsA(Kind[1]) then
			for _, Name in Kind[2] do
				table.insert(Parts, Name .. "=" .. Read(X, Name))
			end
			break
		end
	end
	for _, Name in EXTRA[X.ClassName] or {} do
		table.insert(Parts, Name .. "=" .. Read(X, Name))
	end
	if X:IsA("BasePart") and Root then
		table.insert(Parts, "at=" .. Place(Root.CFrame:ToObjectSpace(X.CFrame)))
	end
	-- (a constraint's attachments by their parts)
	if X:IsA("Constraint") then
		for _, Name in { "Attachment0", "Attachment1" } do
			local A = X[Name]
			table.insert(Parts, Name .. ".Parent=" .. (if A and A.Parent then A.Parent.Name else "none"))
		end
	end
	return table.concat(Parts, " ")
end
-- every instance of the model, its scripts' children too (a script's source is not read)
local function Dump(C, Tag)
	local Root = C:FindFirstChild("HumanoidRootPart")
	print(Tag .. " model " .. C.Name .. " " .. C.ClassName .. " parent " .. tostring(C.Parent) .. " archivable " .. tostring(C.Archivable) .. " primary " .. tostring(C.PrimaryPart) .. " root at " .. (if Root then Place(Root.CFrame) else "none"))
	for _, X in C:GetDescendants() do
		print(Tag .. " " .. Describe(X, C, Root))
	end
end
local RunService = game:GetService("RunService")
local function Build(Name, Kind)
	local Frames, Deferred = 0, false
	local Counter = RunService.Heartbeat:Connect(function()
		Frames += 1
	end)
	task.defer(function()
		Deferred = true
	end)
	local Ok, Got = pcall(function()
		return Players[Name](Players, Instance.new("HumanoidDescription"), Kind)
	end)
	Counter:Disconnect()
	print(Name .. " " .. Kind.Name .. " frames " .. Frames .. " deferred ran " .. tostring(Deferred) .. " " .. (if Ok then typeof(Got) else "error " .. P.err(Got)))
	return if Ok and typeof(Got) == "Instance" then Got else nil
end
local function Rigs(Side)
	local Rig = Build("CreateHumanoidModelFromDescriptionAsync", Enum.HumanoidRigType.R15)
	if Rig then
		Dump(Rig, Side .. " r15")
	end
	local Old = Build("CreateHumanoidModelFromDescription", Enum.HumanoidRigType.R15)
	if Old and Rig then
		print(Side .. " r15 again " .. Old.Name .. " " .. #Old:GetDescendants() .. " " .. #Rig:GetDescendants())
	end
	local R6 = Build("CreateHumanoidModelFromDescriptionAsync", Enum.HumanoidRigType.R6)
	if R6 then
		Dump(R6, Side .. " r6")
	end
end
--- server
Players.CharacterAutoLoads = false
-- (before any player is in the game)
local First = Players:CreateHumanoidModelFromDescription(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
local Players0 = #Players:GetPlayers()
local Me = P.player()
print("before the join " .. First.Name .. " " .. Players0 .. " players")
P.meet("ready")
Rigs("server")
P.meet("end")
--- client
local Me = P.player()
P.meet("ready")
Rigs("client")
P.meet("end")
