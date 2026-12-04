-- parity: loopback
-- Attributes of every type an attribute may hold, as a client gets them: values that test what the wire keeps (NaN with its
-- sign and payload, -0, infinities, subnormals, a colour out of range, a scaled CFrame, NUL bytes and invalid UTF-8, a long
-- string), on a folder there before the player joins (the join's copy) and written on one after it (as changes). Then rewrites
-- that may or may not be changes (NaN again, 0 over -0, the same text), a removal, an attribute set and removed in one frame
-- and one that changes type: what the server's own AttributeChanged hears and what reaches the client.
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
local function C3(C)
	return Ns(C.R, C.G, C.B)
end
local Describers = {
	number = N,
	boolean = tostring,
	string = function(V)
		return #V .. " " .. Hex(string.sub(V, 1, 16))
	end,
	Vector3 = function(V)
		return Ns(V.X, V.Y, V.Z)
	end,
	Vector2 = function(V)
		return Ns(V.X, V.Y)
	end,
	CFrame = function(V)
		return Ns(V:GetComponents())
	end,
	Color3 = C3,
	UDim = function(V)
		return Ns(V.Scale, V.Offset)
	end,
	UDim2 = function(V)
		return Ns(V.X.Scale, V.X.Offset, V.Y.Scale, V.Y.Offset)
	end,
	BrickColor = function(V)
		return V.Number .. " " .. V.Name
	end,
	NumberRange = function(V)
		return Ns(V.Min, V.Max)
	end,
	NumberSequence = function(V)
		local Parts = {}
		for _, Key in V.Keypoints do
			table.insert(Parts, Ns(Key.Time, Key.Value, Key.Envelope))
		end
		return "[" .. table.concat(Parts, ", ") .. "]"
	end,
	ColorSequence = function(V)
		local Parts = {}
		for _, Key in V.Keypoints do
			table.insert(Parts, N(Key.Time) .. " " .. C3(Key.Value))
		end
		return "[" .. table.concat(Parts, ", ") .. "]"
	end,
	Rect = function(V)
		return Ns(V.Min.X, V.Min.Y, V.Max.X, V.Max.Y)
	end,
	Font = function(V)
		return V.Family .. " " .. V.Weight.Name .. " " .. V.Style.Name
	end,
	EnumItem = function(V)
		return tostring(V.EnumType) .. "." .. V.Name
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
local NSK, CSK = NumberSequenceKeypoint.new, ColorSequenceKeypoint.new
local function Values()
	return {
		{ "StrEmpty", "" },
		{ "StrNul", "a\0b\0" },
		{ "StrBad", "\255\254\237\160\128" },
		{ "StrLong", string.rep("ab", 10000) },
		{ "Bool", true },
		{ "NumNaN", 0 / 0 },
		{ "NumNegNaN", -(0 / 0) },
		{ "NumPayloadNaN", (string.unpack("<d", "\1\0\0\0\0\0\248\127")) },
		{ "NumNegZero", -0 },
		{ "NumInf", -math.huge },
		{ "NumSub", 5e-324 },
		{ "NumBig", 2 ^ 53 + 2 },
		{ "NumThird", 1 / 3 },
		{ "UDim", UDim.new(1 / 3, 2147483647) },
		{ "UDim2", UDim2.new(0.1, -2147483648, -0, 5) },
		{ "BrickColor", BrickColor.new(1032) },
		{ "Color3", Color3.new(2, -1, 0 / 0) },
		{ "Vector2", Vector2.new(0.1, -0) },
		{ "Vector3", Vector3.new(0 / 0, -0, 1e-45) },
		{ "CFrameScaled", CFrame.new(1, 2, 3, 2, 0, 0, 0, 1, 0, 0, 0, 1) },
		{ "CFrameTurned", CFrame.new(0.1, 1e30, -0) * CFrame.Angles(0.1, 0.2, 0.3) },
		{ "NumberSequence", NumberSequence.new({ NSK(0, 1 / 3, 0.1), NSK(1, -2, 0) }) },
		{ "ColorSequence", ColorSequence.new({ CSK(0, Color3.new(0.1, 0.2, 0.3)), CSK(1 / 3, Color3.new(1, 1 / 3, 0)), CSK(1, Color3.new(0, 0, 1)) }) },
		{ "NumberRange", NumberRange.new(1 / 3, 2 / 3) },
		{ "Rect", Rect.new(0.1, -0, 1e30, -1e30) },
		{ "Font", Font.new("rbxasset://fonts/families/Arial.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic) },
		{ "EnumItem", Enum.Material.Wood },
	}
end
-- (types an attribute may not hold: the server prints what SetAttribute raises)
local Refused = {
	{ "Vector3int16", Vector3int16.new(1, 2, 3) },
	{ "Ray", Ray.new(Vector3.zero, Vector3.xAxis) },
	{ "Table", { 1 } },
	{ "Region3", Region3.new(Vector3.zero, Vector3.one) },
}
local function Fill(Holder, Label)
	for _, Case in Values() do
		local Ok, Problem = pcall(Holder.SetAttribute, Holder, Case[1], Case[2])
		if not Ok then
			print(Label .. " cannot set " .. Case[1] .. ": " .. P.err(Problem))
		end
	end
end
-- each attribute a holder has, by name, beside the value the case sets
local function List(Holder, Label)
	local Expected = {}
	for _, Case in Values() do
		Expected[Case[1]] = Case[2]
	end
	local Names = {}
	for Name in Holder:GetAttributes() do
		table.insert(Names, Name)
	end
	table.sort(Names)
	print(Label .. " has " .. #Names .. " attributes")
	for _, Name in Names do
		local Value = Holder:GetAttribute(Name)
		local Same = if Expected[Name] == nil then "" elseif Value == Expected[Name] then " equal" else " differs"
		print(Label .. " " .. Name .. " " .. Describe(Value) .. Same)
	end
end
local function Rewrite(Holder)
	Holder:SetAttribute("NumNaN", 0 / 0)
	Holder:SetAttribute("NumNegZero", 0)
	Holder:SetAttribute("StrEmpty", "")
	Holder:SetAttribute("Bool", true)
	Holder:SetAttribute("Vector3", Vector3.new(0 / 0, -0, 1e-45))
	Holder:SetAttribute("Color3", Color3.new(2, -1, 0 / 0))
	Holder:SetAttribute("NumThird", nil)
	Holder:SetAttribute("Passing", 1)
	Holder:SetAttribute("Passing", nil)
	Holder:SetAttribute("NumInf", "a string now")
	Holder:SetAttribute("Absent", nil)
end
local function Heard(Holder)
	local Names = {}
	Holder.AttributeChanged:Connect(function(Name)
		table.insert(Names, Name)
	end)
	return Names
end
local function Report(Label, Names)
	local Sorted = table.clone(Names)
	table.sort(Sorted)
	print(Label .. " " .. #Names .. " changes: " .. table.concat(Sorted, " "))
end
--- server
local Joined = Instance.new("Folder")
Joined.Name = "Joined"
Fill(Joined, "joined")
for _, Case in Refused do
	print("refused " .. Case[1] .. ": " .. P.try(Joined.SetAttribute, Joined, Case[1], Case[2]))
end
Joined.Parent = Storage
local Existing = Instance.new("Folder")
Existing.Name = "Existing"
Existing.Parent = Storage
P.player()
P.meet("ready")
local Mine = Heard(Existing)
Fill(Existing, "existing")
P.meet("set")
P.meet("listed")
table.clear(Mine)
Rewrite(Existing)
task.wait()
Report("server rewrites heard", Mine)
P.meet("rewritten")
--- client
local Joined = Storage:WaitForChild("Joined", 60)
local Existing = Storage:WaitForChild("Existing", 60)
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
print("rewrites order " .. table.concat(Changes, " "))
for _, Name in { "NumNaN", "NumNegZero", "StrEmpty", "Vector3", "Color3", "NumThird", "Passing", "NumInf", "Absent" } do
	print("rewritten " .. Name .. " " .. Describe(Existing:GetAttribute(Name)))
end
