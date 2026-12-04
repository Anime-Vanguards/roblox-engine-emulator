-- parity: loopback place=studio web=off
-- A player's character when the avatar's appearance cannot come from Roblox's web (captured with the web unreachable: every
-- request fails to connect): when the joining player's character comes, whether CharacterAppearanceLoaded fires with it, and
-- what the character is made of (its children, colours, the Humanoid's HumanoidDescription), then the same for a LoadCharacter
-- and a LoadCharacterAsync. The web's failure is printed first (a group lookup), so the capture shows it ran without the web.
-- The waits are printed as ranges (two takes: the join's CharacterAdded 127 and 129 frames after PlayerAdded, LoadCharacter's 121
-- and 122 frames after the call).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Frame = 0
RunService.Heartbeat:Connect(function()
	Frame += 1
end)
--- server
local Rows = {}
local function Note(Text)
	table.insert(Rows, Text)
end
local function Range(Value, Low, High)
	return if Value >= Low and Value <= High then ("%d to %d"):format(Low, High) else tostring(Value)
end
local function Describe(Label, Character)
	local Names = {}
	for _, Child in Character:GetChildren() do
		table.insert(Names, Child.ClassName .. ":" .. Child.Name)
	end
	table.sort(Names)
	Note(Label .. " children: " .. table.concat(Names, ","))
	for _, Name in { "Head", "UpperTorso", "LeftUpperArm", "RightUpperArm", "LeftUpperLeg", "RightLowerLeg" } do
		local Part = Character:FindFirstChild(Name)
		if Part then
			Note(("%s %s: color %s size %s mesh %s texture %s"):format(Label, Name, tostring(Part.Color), tostring(Part.Size),
				if Part:IsA("MeshPart") then Part.MeshId else "-", if Part:IsA("MeshPart") then Part.TextureID else "-"))
		end
	end
	local Colors = Character:FindFirstChildOfClass("BodyColors")
	if Colors then
		Note(("%s body colors: head %s torso %s arms %s %s legs %s %s"):format(Label, Colors.HeadColor.Name, Colors.TorsoColor.Name,
			Colors.LeftArmColor.Name, Colors.RightArmColor.Name, Colors.LeftLegColor.Name, Colors.RightLegColor.Name))
	end
	local Humanoid = Character:FindFirstChildOfClass("Humanoid")
	local Description = Humanoid and Humanoid:FindFirstChildOfClass("HumanoidDescription")
	if Description then
		local Values = {}
		for _, Name in { "HeadColor", "TorsoColor", "LeftArmColor", "RightArmColor", "LeftLegColor", "RightLegColor", "BodyTypeScale",
			"DepthScale", "HeadScale", "HeightScale", "ProportionScale", "WidthScale", "Face", "Head", "Torso", "LeftArm", "Shirt",
			"Pants", "GraphicTShirt", "HatAccessory", "HairAccessory", "IdleAnimation", "WalkAnimation" } do
			table.insert(Values, Name .. "=" .. tostring(Description[Name]))
		end
		Note(Label .. " description: " .. table.concat(Values, " "))
		Note(Label .. " description accessories: " .. #Description:GetAccessories(true))
	else
		Note(Label .. " description: none")
	end
	if Humanoid then
		Note(("%s humanoid: rig %s hip %s health %s displayName %s"):format(Label, Humanoid.RigType.Name, tostring(Humanoid.HipHeight),
			tostring(Humanoid.MaxHealth), Humanoid.DisplayName))
	end
	local Face = Character:FindFirstChild("Head") and Character.Head:FindFirstChildOfClass("Decal")
	Note(Label .. " face: " .. (if Face then Face.Name .. " " .. Face.Texture else "none"))
end
local Joined, Added, Appeared
Players.PlayerAdded:Connect(function(Player)
	Joined = Frame
	Player.CharacterAdded:Connect(function()
		Added = Frame
	end)
	Player.CharacterAppearanceLoaded:Connect(function()
		Appeared = Frame
	end)
end)
local Player = P.player()
local Ok, Problem = pcall(function()
	return game:GetService("GroupService"):GetGroupInfoAsync(7)
end)
Note("web: " .. (if Ok then "reachable" else P.err(Problem)))
local Deadline = os.clock() + 60
while os.clock() < Deadline and not Player.Character do
	task.wait()
end
local First = Player.Character
local function Load(Label, Method)
	local Before = Player.Character
	Added, Appeared = nil, nil
	local Started = Frame
	Player[Method](Player)
	Note(("%s: returned after %s frames, character changed %s"):format(Label, Range(Frame - Started, 118, 126),
		tostring(Player.Character ~= Before)))
	local Waited = os.clock() + 30
	while os.clock() < Waited and Player.Character == Before do
		task.wait()
	end
	task.wait(1)
	Note(("%s: CharacterAdded %s frames after the call, CharacterAppearanceLoaded the same frame %s"):format(Label,
		if Added then Range(Added - Started, 118, 126) else "never", tostring(Appeared ~= nil and Appeared == Added)))
	if Player.Character and Player.Character ~= Before then
		Describe(Label, Player.Character)
	end
end
if First then
	Note(("join: CharacterAdded %s frames after PlayerAdded, CharacterAppearanceLoaded the same frame %s"):format(
		Range(Added - Joined, 124, 132), tostring(Appeared == Added)))
	task.wait(1)
	Note("join: appearance loaded " .. tostring(Player:HasAppearanceLoaded()))
	Describe("join", First)
	Players.CharacterAutoLoads = false
	Load("load", "LoadCharacter")
	Load("async", "LoadCharacterAsync")
else
	Note("join: no character in 60 s")
end
P.meet("end")
for _, Row in Rows do
	print(Row)
end
--- client
P.meet("end")
