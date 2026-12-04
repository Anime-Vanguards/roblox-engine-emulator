-- parity: loopback
-- Every datatype a RemoteEvent carries, each way, with values that test what the wire keeps: components a float holds only
-- rounded, out of range (a colour of 2 or -1, an int16 past 32767, an offset at 2^31), NaN with its sign and payload, -0,
-- infinities and subnormals, sequences of 20 keypoints, datatypes inside a table, and types a remote may refuse or drop
-- (SharedTable, OverlapParams, Content). Each case is one FireClient / FireServer, all in one frame; the receiver prints each
-- value's components exactly (a NaN's bits as hex) and whether it equals the value as the receiver makes it.
local Storage = game:GetService("ReplicatedStorage")
local function Hex(Text)
	return (string.gsub(Text, ".", function(Byte)
		return string.format("%02x", string.byte(Byte))
	end))
end
local function N(X)
	if type(X) == "number" and X ~= X then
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
local function C3(C)
	return Ns(C.R, C.G, C.B)
end
local Describe
local Describers = {
	number = N,
	boolean = tostring,
	string = function(V)
		return #V .. " " .. Hex(string.sub(V, 1, 16))
	end,
	Vector3 = V3,
	Vector2 = function(V)
		return Ns(V.X, V.Y)
	end,
	Vector3int16 = V3,
	Vector2int16 = function(V)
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
		return #Parts .. " [" .. table.concat(Parts, ", ") .. "]"
	end,
	ColorSequence = function(V)
		local Parts = {}
		for _, Key in V.Keypoints do
			table.insert(Parts, N(Key.Time) .. " " .. C3(Key.Value))
		end
		return #Parts .. " [" .. table.concat(Parts, ", ") .. "]"
	end,
	NumberSequenceKeypoint = function(Key)
		return Ns(Key.Time, Key.Value, Key.Envelope)
	end,
	ColorSequenceKeypoint = function(Key)
		return N(Key.Time) .. " " .. C3(Key.Value)
	end,
	Rect = function(V)
		return Ns(V.Min.X, V.Min.Y, V.Max.X, V.Max.Y)
	end,
	Region3 = function(V)
		return Ns(V.CFrame:GetComponents()) .. " / " .. V3(V.Size)
	end,
	Region3int16 = function(V)
		return V3(V.Min) .. " / " .. V3(V.Max)
	end,
	Ray = function(V)
		return V3(V.Origin) .. " / " .. V3(V.Direction)
	end,
	PhysicalProperties = function(V)
		return Ns(V.Density, V.Friction, V.Elasticity, V.FrictionWeight, V.ElasticityWeight)
	end,
	Font = function(V)
		return V.Family .. " " .. V.Weight.Name .. " " .. V.Style.Name
	end,
	DateTime = function(V)
		return N(V.UnixTimestampMillis)
	end,
	Faces = function(V)
		local On = {}
		for _, Face in { "Top", "Bottom", "Left", "Right", "Back", "Front" } do
			if V[Face] then
				table.insert(On, Face)
			end
		end
		return table.concat(On, ",")
	end,
	Axes = function(V)
		local On = {}
		for _, Axis in { "X", "Y", "Z", "Top", "Bottom", "Left", "Right", "Back", "Front" } do
			if V[Axis] then
				table.insert(On, Axis)
			end
		end
		return table.concat(On, ",")
	end,
	PathWaypoint = function(V)
		return V3(V.Position) .. " " .. V.Action.Name .. " " .. V.Label
	end,
	EnumItem = function(V)
		return tostring(V.EnumType) .. "." .. V.Name .. " " .. V.Value
	end,
	Enum = tostring,
	Content = function(V)
		return V.SourceType.Name .. " " .. tostring(V.Uri)
	end,
	FloatCurveKey = function(V)
		return Ns(V.Time, V.Value) .. " " .. V.Interpolation.Name
	end,
	table = function(V)
		local Keys = {}
		for Key in V do
			table.insert(Keys, Key)
		end
		table.sort(Keys, function(A, B)
			return tostring(A) < tostring(B)
		end)
		local Parts = {}
		for _, Key in Keys do
			table.insert(Parts, tostring(Key) .. "=" .. Describe(V[Key]))
		end
		return "{" .. table.concat(Parts, "; ") .. "}"
	end,
}
function Describe(Value)
	local Kind = typeof(Value)
	local Describer = Describers[Kind]
	if not Describer then
		return Kind
	end
	local Ok, Text = pcall(Describer, Value)
	return Kind .. " " .. (if Ok then Text else "? " .. P.err(Text))
end
local NSK, CSK = NumberSequenceKeypoint.new, ColorSequenceKeypoint.new
local function Twenty(Make)
	local Keys = {}
	for Index = 0, 19 do
		table.insert(Keys, Make(Index / 19, Index))
	end
	return Keys
end
-- the cases, each a function giving the arguments
local Cases = {
	{ "nan-bits", function() return 0 / 0, -(0 / 0), (string.unpack("<d", "\1\0\0\0\0\0\248\127")), (string.unpack("<d", "\1\0\0\0\0\0\240\255")) end },
	{ "number-edges", function() return -0, 5e-324, -2.2250738585072009e-308, 1.7976931348623157e308, -2 ^ 63, 2 ^ 64 end },
	{ "Vector3-rounded", function() return Vector3.new(0.1, 1 / 3, 16777217) end },
	{ "Vector3-edges", function() return Vector3.new(0 / 0, -0, math.huge), Vector3.new(1e39, -1e39, 1e-46) end },
	{ "Vector3-subnormal", function() return Vector3.new(1e-45, -1.1754942e-38, 3.4028234e38) end },
	{ "Vector2", function() return Vector2.new(0.1, -0), Vector2.new(0 / 0, -math.huge) end },
	{ "Vector3int16", function() return Vector3int16.new(32767, -32768, 0), Vector3int16.new(40000, -40000, 1.7) end },
	{ "Vector2int16", function() return Vector2int16.new(-1, 70000) end },
	{ "CFrame-scaled", function() return CFrame.new(1, 2, 3, 2, 0, 0, 0, 1, 0, 0, 0, 1) end },
	{ "CFrame-skewed", function() return CFrame.fromMatrix(Vector3.zero, Vector3.new(1, 1, 0), Vector3.new(0, 1, 0)) end },
	{ "CFrame-edges", function() return CFrame.new(0 / 0, math.huge, -0), CFrame.new(1e30, -1e-40, 0.1) end },
	{ "CFrame-zero-rotation", function() return CFrame.new(0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0) end },
	{ "Color3-range", function() return Color3.new(2, -1, 0.5), Color3.new(0 / 0, math.huge, -0) end },
	{ "Color3-made", function() return Color3.fromRGB(255, 128, 1), Color3.fromHSV(0.7, 0.3, 0.9) end },
	{ "UDim", function() return UDim.new(1 / 3, 2147483647), UDim.new(-0, -2147483648), UDim.new(0 / 0, 2 ^ 31) end },
	{ "UDim2", function() return UDim2.new(0.1, 2147483647, -0.5, -2147483648), UDim2.fromScale(math.huge, -math.huge) end },
	{ "BrickColor", function() return BrickColor.new(1032), BrickColor.new(194), BrickColor.palette(5), BrickColor.new(Color3.new(0.3, 0.6, 0.9)) end },
	{ "NumberRange", function() return NumberRange.new(1 / 3, 2 / 3), NumberRange.new(-0), NumberRange.new(-math.huge, math.huge) end },
	{ "NumberSequence", function() return NumberSequence.new({ NSK(0, 1 / 3, 0.1), NSK(0.5, -2, 0), NSK(1, 1e10, 0.5) }) end },
	{ "NumberSequence-20", function() return NumberSequence.new(Twenty(function(Time, Index) return NSK(Time, Index * 0.1, Index / 7) end)) end },
	{ "ColorSequence", function() return ColorSequence.new({ CSK(0, Color3.new(0.1, 0.2, 0.3)), CSK(0.3, Color3.new(2, -1, 0)), CSK(1, Color3.new(1, 1, 1)) }) end },
	{ "ColorSequence-20", function() return ColorSequence.new(Twenty(function(Time, Index) return CSK(Time, Color3.new(Index / 19, 1 / 3, 0.1)) end)) end },
	{ "keypoints", function() return NSK(0.25, 3, 1), CSK(0.5, Color3.new(0.1, 0.2, 0.3)) end },
	{ "Rect", function() return Rect.new(0.1, -0, 1e30, -1e30), Rect.new(Vector2.new(0 / 0, 1), Vector2.new(2, 3)) end },
	{ "Region3", function() return Region3.new(Vector3.new(-1, -2, -3), Vector3.new(1.1, 2, 3)) end },
	{ "Region3int16", function() return Region3int16.new(Vector3int16.new(-5, 0, 5), Vector3int16.new(10, 20, 30)) end },
	{ "Ray", function() return Ray.new(Vector3.new(0.1, 0, 0), Vector3.new(0, 1e30, 0 / 0)) end },
	{ "PhysicalProperties", function() return PhysicalProperties.new(Enum.Material.Ice), PhysicalProperties.new(0.7, 0.3, 0.5, 2, 0.25) end },
	{ "Font", function() return Font.new("rbxasset://fonts/families/Arial.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic), Font.fromName("Roboto"), Font.fromEnum(Enum.Font.Code) end },
	{ "DateTime", function() return DateTime.fromUnixTimestampMillis(1234567890123), DateTime.fromUnixTimestampMillis(-62135596800000), DateTime.fromUnixTimestamp(1.0015) end },
	{ "Faces-Axes", function() return Faces.new(Enum.NormalId.Top, Enum.NormalId.Front), Axes.new(Enum.Axis.X, Enum.NormalId.Top) end },
	{ "PathWaypoint", function() return PathWaypoint.new(Vector3.new(1, 2, 3), Enum.PathWaypointAction.Jump, "label") end },
	{ "EnumItems", function() return Enum.Material.Plastic, Enum.UserInputType.MouseButton1, Enum.AccessoryType.Hat, Enum.KeyCode.Unknown end },
	{ "Content", function() return Content.fromUri("rbxassetid://5"), Content.none, 1 end },
	{ "FloatCurveKey", function() return FloatCurveKey.new(0.5, 1 / 3, Enum.KeyInterpolationMode.Cubic), 2 end },
	{ "SharedTable", function() return SharedTable.new({ a = 1 }), 3 end },
	{ "OverlapParams", function() return OverlapParams.new(), 4 end },
	{ "CatalogSearchParams", function() return CatalogSearchParams.new(), 5 end },
	{ "dictionary-of-datatypes", function()
		return { a = Vector3.new(0.1, 0, 0), b = Color3.new(2, -1, 0), c = NumberSequence.new(1 / 3), d = 0 / 0, e = UDim.new(1 / 3, -1), f = Vector3int16.new(1, 2, 3) }
	end },
	{ "array-of-datatypes", function()
		return { BrickColor.new(1032), Font.fromEnum(Enum.Font.Code), NumberRange.new(1 / 3), Rect.new(1, 2, 3, 4), -0, Enum.Material.Wood }
	end },
}
local function Receive(Index, ...)
	local Parts = { Cases[Index][1], "n=" .. select("#", ...) }
	-- (the values the case sends, made here again: a datatype is compared with its own)
	local Made, Sent = pcall(function()
		return table.pack(Cases[Index][2]())
	end)
	for Position = 1, select("#", ...) do
		local Value = select(Position, ...)
		local Same = if Made and typeof(Value) ~= "table" then (if Value == Sent[Position] then " equal" else " differs") else ""
		table.insert(Parts, Describe(Value) .. Same)
	end
	return "case " .. Index .. " " .. table.concat(Parts, " | ")
end
local function Send(Fire)
	for Index, Case in Cases do
		local Ok, Problem = pcall(function()
			Fire(Index, Case[2]())
		end)
		if not Ok then
			print("send " .. Index .. " " .. Case[1] .. " error " .. P.err(Problem))
		end
	end
end
--- server
local Player = P.player()
local Event = Instance.new("RemoteEvent")
Event.Name = "Datatypes"
Event.Parent = Storage
local Got = {}
Event.OnServerEvent:Connect(function(_, Index, ...)
	table.insert(Got, Receive(Index, ...))
end)
P.meet("ready")
Send(function(...)
	Event:FireClient(Player, ...)
end)
P.meet("sent")
P.meet("client sent")
for _ = 1, 10 do
	task.wait()
end
for _, Line in Got do
	print(Line)
end
--- client
local Event = Storage:WaitForChild("Datatypes")
local Got = {}
Event.OnClientEvent:Connect(function(Index, ...)
	table.insert(Got, Receive(Index, ...))
end)
P.meet("ready")
P.meet("sent")
for _ = 1, 10 do
	task.wait()
end
for _, Line in Got do
	print(Line)
end
Send(function(...)
	Event:FireServer(...)
end)
P.meet("client sent")
