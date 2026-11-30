-- parity: loopback place=studio
-- The default R15 character a server loads without the avatar's appearance (src/lua/server.luau R15Rig, "Characters" in
-- docs/engine.md): every instance it holds, in its order, with its class and the values a server gives it (sizes, the CFrames
-- relative to the root part, the joints' C0 and C1, the attachments', the Humanoid's), read in the frame the load returns, before
-- the client moves anything; then a tool with a handle equipped on it, held by the RightHand's RightGripAttachment. The client
-- prints what it holds of the same character and its grip.
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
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
-- a placement to a thousandth (a server's placement leaves float noise near 1e-5 at y 103, its rotation near 1e-7): what
-- the rig puts where, not the solver's last bits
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
	{ "Humanoid", { "RigType", "HipHeight", "AutomaticScalingEnabled", "BreakJointsOnDeath", "RequiresNeck", "UseJumpPower", "JumpPower", "JumpHeight", "WalkSpeed", "MaxSlopeAngle", "Health", "MaxHealth", "DisplayDistanceType", "HealthDisplayType", "NameOcclusion", "AutoRotate", "AutoJumpEnabled", "EvaluateStateMachine" } },
}
local EXTRA = {
	Motor6D = { "MaxVelocity" },
	BallSocketConstraint = { "LimitsEnabled", "UpperAngle", "TwistLimitsEnabled", "TwistLowerAngle", "TwistUpperAngle", "MaxFrictionTorque", "Restitution" },
	AnimationConstraint = { "IsKinematic", "MaxForce", "MaxTorque" },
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
-- every instance but a script's own children (character_load prints those)
local function Dump(C)
	local Root = C:FindFirstChild("HumanoidRootPart")
	print("model " .. C.Name .. " primary " .. tostring(C.PrimaryPart) .. " root at " .. (if Root then Place(Root.CFrame) else "none"))
	for _, X in C:GetDescendants() do
		if not X:FindFirstAncestorWhichIsA("LuaSourceContainer") then
			print(Describe(X, C, Root))
		end
	end
end
local function Tool()
	local T = Instance.new("Tool")
	T.Name = "Held"
	local Handle = Instance.new("Part")
	Handle.Name = "Handle"
	Handle.Size = Vector3.new(1, 1, 2)
	Handle.Parent = T
	T.Grip = CFrame.new(0, 0, -0.5)
	return T
end
local function Grip(C)
	local Hand = C:FindFirstChild("RightHand")
	local Weld = Hand and Hand:FindFirstChild("RightGrip")
	if not Weld then
		return "none"
	end
	return Weld.ClassName .. " " .. tostring(Weld.Part0) .. ">" .. tostring(Weld.Part1) .. " C0 " .. Value(Weld.C0) .. " C1 " .. Value(Weld.C1)
end
--- server
Players.CharacterAutoLoads = false
local Me = P.player()
print("AvatarJointUpgrade", P.try(function()
	return StarterPlayer.AvatarJointUpgrade.Name
end))
Me.CanLoadCharacterAppearance = false
P.meet("ready")
Me:LoadCharacter()
local C = Me.Character
Dump(C)
P.meet("loaded")
local T = Tool()
T.Parent = Me:FindFirstChildOfClass("Backpack")
C:FindFirstChildOfClass("Humanoid"):EquipTool(T)
print("equipped in " .. tostring(T.Parent))
task.wait(0.5)
print("grip " .. Grip(C))
P.meet("equipped")
P.meet("end")
--- client
local Me = P.player()
P.meet("ready")
P.meet("loaded")
local C = Me.Character or Me.CharacterAdded:Wait()
task.wait(0.5)
local Counts = {}
local Sounds = 0
for _, X in C:GetDescendants() do
	if X:IsA("Sound") then
		Sounds += 1
	elseif not (X:FindFirstAncestorWhichIsA("LuaSourceContainer") or X:IsA("Tool") or X:FindFirstAncestorWhichIsA("Tool") or X.Name == "RightGrip") then
		Counts[X.ClassName] = (Counts[X.ClassName] or 0) + 1
	end
end
local Names = {}
for Name, Count in Counts do
	table.insert(Names, Name .. " " .. Count)
end
table.sort(Names)
print("holds " .. table.concat(Names, ", "))
-- (the sounds the client's own character sounds script puts in the root part)
print("sounds " .. Sounds)
P.meet("equipped")
print("grip " .. Grip(C))
P.meet("end")
