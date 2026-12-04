-- parity: loopback
-- Value objects and a few properties of each type, as a client gets them: values that test what the wire keeps (NaN with its
-- sign and payload, -0, infinities, subnormals, a 64-bit integer, NUL bytes and invalid UTF-8, a long string, a colour out of
-- range, a scaled CFrame, a part's colour and size), on a folder there before the player joins (the join's copy) and on one
-- written after it (as changes), and ObjectValues that point at an instance the client has, one it never gets, a parentless
-- one, the value itself and one destroyed later. Each side prints what it reads; then rewrites that may or may not be changes
-- (NaN again, 0 over -0, the same text) and what Changed fires for them on each side.
local Storage = game:GetService("ReplicatedStorage")
local function Hex(Text)
	return (string.gsub(Text, ".", function(Byte)
		return string.format("%02x", string.byte(Byte))
	end))
end
local function N(X)
	if X ~= X then
		return "nan" .. Hex(string.pack(">d", X))
	end
	return P.num(X)
end
local function Ns(...)
	local Parts = table.pack(...)
	for Index = 1, Parts.n do
		Parts[Index] = N(Parts[Index])
	end
	return table.concat(Parts, " ", 1, Parts.n)
end
local function V3(V)
	return Ns(V.X, V.Y, V.Z)
end
local Describers = {
	number = N,
	boolean = tostring,
	string = function(V)
		return #V .. " " .. Hex(string.sub(V, 1, 16))
	end,
	Vector3 = V3,
	CFrame = function(V)
		return Ns(V:GetComponents())
	end,
	Color3 = function(V)
		return Ns(V.R, V.G, V.B)
	end,
	BrickColor = function(V)
		return V.Number .. " " .. V.Name
	end,
	Ray = function(V)
		return V3(V.Origin) .. " / " .. V3(V.Direction)
	end,
	Instance = function(V)
		return V.Name .. " in " .. tostring(V.Parent)
	end,
}
local function Describe(Value)
	local Kind = typeof(Value)
	local Describer = Describers[Kind]
	if not Describer then
		return Kind
	end
	local Ok, Text = pcall(Describer, Value)
	return Kind .. " " .. (if Ok then Text else "? " .. P.err(Text))
end
-- each case: a name, the class made, the property written and the value (instances named by Targets' keys)
local Cases = {
	{ "StrEmpty", "StringValue", "Value", "" },
	{ "StrNul", "StringValue", "Value", "a\0b\0" },
	{ "StrBad", "StringValue", "Value", "\255\254\237\160\128" },
	{ "StrLong", "StringValue", "Value", string.rep("xy", 50000) },
	{ "NumNaN", "NumberValue", "Value", 0 / 0 },
	{ "NumNegNaN", "NumberValue", "Value", -(0 / 0) },
	{ "NumPayloadNaN", "NumberValue", "Value", (string.unpack("<d", "\1\0\0\0\0\0\248\127")) },
	{ "NumNegZero", "NumberValue", "Value", -0 },
	{ "NumInf", "NumberValue", "Value", -math.huge },
	{ "NumSub", "NumberValue", "Value", 5e-324 },
	{ "NumBig", "NumberValue", "Value", 2 ^ 53 + 2 },
	{ "NumThird", "NumberValue", "Value", 1 / 3 },
	{ "IntBig", "IntValue", "Value", 2 ^ 53 },
	{ "IntNeg", "IntValue", "Value", -2 ^ 62 },
	{ "IntOver", "IntValue", "Value", 2 ^ 63 },
	{ "IntFraction", "IntValue", "Value", -2.7 },
	{ "Vector3", "Vector3Value", "Value", Vector3.new(0.1, 0 / 0, -0) },
	{ "CFrameScaled", "CFrameValue", "Value", CFrame.new(1, 2, 3, 2, 0, 0, 0, 1, 0, 0, 0, 1) },
	{ "CFrameNaN", "CFrameValue", "Value", CFrame.new(0 / 0, 1e30, -0) },
	{ "Color3", "Color3Value", "Value", Color3.new(2, -1, 0 / 0) },
	{ "BrickColor", "BrickColorValue", "Value", BrickColor.new(1032) },
	{ "Ray", "RayValue", "Value", Ray.new(Vector3.new(0.1, 0, 0), Vector3.new(0 / 0, 1, -0)) },
	{ "PartColor", "Part", "Color", Color3.new(0.1, 0.2, 0.3) },
	{ "PartTransparency", "Part", "Transparency", 1 / 3 },
	{ "PartSizeSmall", "Part", "Size", Vector3.new(0.0001, 1 / 3, 3000) },
	{ "PartName", "Part", "Name", "a\0b\255" },
	{ "LabelText", "TextLabel", "Text", "a\0b\255\237\160\128" },
	{ "ObjShared", "ObjectValue", "Value", "Shared" },
	{ "ObjServerOnly", "ObjectValue", "Value", "ServerOnly" },
	{ "ObjLoose", "ObjectValue", "Value", "Loose" },
	{ "ObjSelf", "ObjectValue", "Value", "Self" },
	{ "ObjDoomed", "ObjectValue", "Value", "Doomed" },
}
-- a case's instance in a folder, found by its Case attribute (as one case renames its part)
local function Find(Folder, Index)
	for _, Child in Folder:GetChildren() do
		if Child:GetAttribute("Case") == Index then
			return Child
		end
	end
	return nil
end
-- each case's instance written once in its folder
local function Fill(Folder, Targets)
	for Index, Case in Cases do
		local Item = Find(Folder, Index)
		local Value = Case[4]
		if Case[2] == "ObjectValue" then
			Value = if Value == "Self" then Item else Targets[Value]
		end
		local Ok, Problem = pcall(function()
			Item[Case[3]] = Value
		end)
		if not Ok then
			print(Folder.Name .. " cannot write " .. Case[1] .. ": " .. P.err(Problem))
		end
	end
end
local function Empty(Folder)
	for Index, Case in Cases do
		local Item = Instance.new(Case[2])
		Item.Name = tostring(Index)
		Item:SetAttribute("Case", Index)
		if Case[2] == "Part" then
			Item.Anchored = true
		end
		Item.Parent = Folder
	end
end
local function List(Folder, Label)
	for Index, Case in Cases do
		local Item = Find(Folder, Index)
		if not Item then
			print(Label .. " " .. Case[1] .. " missing")
			continue
		end
		local Ok, Value = pcall(function()
			return Item[Case[3]]
		end)
		print(Label .. " " .. Case[1] .. " " .. (if Ok then Describe(Value) else "unreadable " .. P.err(Value)))
	end
end
-- Changed of each case's instance, by case name
local function Heard(Folder)
	local Names = {}
	for Index, Case in Cases do
		local Item = Find(Folder, Index)
		if Item then
			Item.Changed:Connect(function(Property)
				if Item:IsA("ValueBase") or Property == Case[3] then
					table.insert(Names, Case[1])
				end
			end)
		end
	end
	return Names
end
local function Report(Label, Names)
	local Count = {}
	for _, Name in Names do
		Count[Name] = (Count[Name] or 0) + 1
	end
	local Parts = {}
	for _, Case in Cases do
		if Count[Case[1]] then
			table.insert(Parts, Case[1] .. "x" .. Count[Case[1]])
		end
	end
	print(Label .. " " .. #Names .. " changes: " .. table.concat(Parts, " "))
end
local function Rewritten(Folder, Label)
	for Index, Case in Cases do
		if table.find({ "NumNaN", "NumNegZero", "StrEmpty", "Vector3", "Color3", "PartColor", "ObjServerOnly", "ObjDoomed" }, Case[1]) then
			local Item = Find(Folder, Index)
			print(Label .. " " .. Case[1] .. " " .. Describe(Item and Item[Case[3]]))
		end
	end
end
local function Rewrite(Folder, Targets)
	for Index, Case in Cases do
		local Item = Find(Folder, Index)
		local Name = Case[1]
		if Name == "NumNaN" then
			Item.Value = 0 / 0
		elseif Name == "NumNegZero" then
			Item.Value = 0
		elseif Name == "StrEmpty" then
			Item.Value = ""
		elseif Name == "Vector3" then
			Item.Value = Vector3.new(0.1, 0 / 0, -0)
		elseif Name == "Color3" then
			Item.Value = Color3.new(2, -1, 0 / 0)
		elseif Name == "PartColor" then
			-- (a colour the part already holds once rounded to bytes)
			Item.Color = Color3.new(0.1, 0.2, 0.3)
		elseif Name == "ObjServerOnly" then
			Item.Value = Targets.Shared
		end
	end
	Targets.Doomed:Destroy()
end
--- server
local Shared = Instance.new("Part")
Shared.Name = "Shared"
Shared.Anchored = true
Shared.Parent = workspace
local ServerOnly = Instance.new("Folder")
ServerOnly.Name = "ServerOnly"
ServerOnly.Parent = game:GetService("ServerStorage")
local Doomed = Instance.new("Folder")
Doomed.Name = "Doomed"
Doomed.Parent = Storage
local Targets = { Shared = Shared, ServerOnly = ServerOnly, Loose = Instance.new("Folder"), Doomed = Doomed }
local Joined = Instance.new("Folder")
Joined.Name = "Joined"
Empty(Joined)
Fill(Joined, Targets)
Joined.Parent = Storage
local Existing = Instance.new("Folder")
Existing.Name = "Existing"
Empty(Existing)
Existing.Parent = Storage
P.player()
P.meet("ready")
Fill(Existing, Targets)
P.meet("set")
List(Joined, "server joined")
local Mine = Heard(Existing)
P.meet("listed")
Rewrite(Existing, Targets)
task.wait()
Report("server rewrites heard", Mine)
Rewritten(Existing, "server rewritten")
P.meet("rewritten")
--- client
local Joined = Storage:WaitForChild("Joined", 60)
local Existing = Storage:WaitForChild("Existing", 60)
-- (each case's instance is there once the folder is: a folder's children come with it)
local Changes = Heard(Existing)
P.meet("ready")
P.meet("set")
for _ = 1, 30 do
	task.wait()
end
List(Joined, "joined")
List(Existing, "existing")
Report("existing heard", Changes)
table.clear(Changes)
P.meet("listed")
P.meet("rewritten")
for _ = 1, 30 do
	task.wait()
end
Report("rewrites heard", Changes)
Rewritten(Existing, "rewritten")
