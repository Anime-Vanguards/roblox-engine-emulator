-- parity: loopback place=studio joints=off
-- Players:CreateHumanoidModelFromDescription(Async) in a place with StarterPlayer.AvatarJointUpgrade Disabled (src/lua/rigs.luau,
-- "Characters" in docs/engine.md): the R15 rig a blank HumanoidDescription builds on a server and a client, its joints
-- Motor6Ds; description_rigs.luau has the place that upgrades them.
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
local function Rig(Side)
	local Ok, Got = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
	end)
	if Ok then
		Dump(Got, Side .. " r15")
	else
		print(Side .. " error " .. P.err(Got))
	end
end
--- server
Players.CharacterAutoLoads = false
local Me = P.player()
P.meet("ready")
Rig("server")
P.meet("end")
--- client
local Me = P.player()
P.meet("ready")
Rig("client")
P.meet("end")
