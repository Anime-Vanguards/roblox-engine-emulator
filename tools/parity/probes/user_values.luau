-- The User library and its values: what fromId and fromString take, a User's members, text, equality and errors, where one is
-- copied, and what a method's "User" argument takes (a place with no GameId, as a session of a local place is; a client's own
-- player, a server's is loopback/user_remotes.luau's, with a User's way over the network). DebuggerManager and PluginManager, the
-- globals of Studio's own tools
P.sync()
local Players = game:GetService("Players")
local Player: any = Players.LocalPlayer
local fromId: any, fromString: any = (User :: any).fromId, (User :: any).fromString
local Experience, OAuth = Enum.DomainType:FromValue(1), Enum.DomainType:FromValue(3)
local function show(Value)
	local Kind = typeof(Value)
	if Kind == "User" then
		return tostring(Value) .. " " .. P.num(Value.Id) .. " " .. P.num(Value.DomainId) .. " " .. tostring(Value.DomainType.Value)
	elseif Kind == "Instance" then
		return "Instance " .. Value.ClassName
	end
	return Kind .. " " .. tostring(Value)
end
-- (the user id a method takes a value for, as a thumbnail's address names it)
local function taken(Value)
	return P.try(function()
		local Address = Players:GetUserThumbnailAsync(Value, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
		return string.match(Address, "id=(%-?%d+)")
	end)
end
local function found(Value)
	return P.try(function()
		local Found = Players:GetPlayerByUserId(Value)
		return if Found then "found" else "none"
	end)
end

-- globals
for _, Name in { "DebuggerManager", "PluginManager", "User" } do
	print("global", Name, type(getfenv(1)[Name]), P.try(function() return (getfenv(1)[Name] :: any)() end))
end
local Names = {}
for Name, Value in User :: any do
	table.insert(Names, Name .. "=" .. type(Value) .. " " .. P.try(function() return debug.info(Value, "snla") end))
end
table.sort(Names)
print("library", typeof(User), table.isfrozen(User :: any), table.concat(Names, " | "))
print("library write", P.try(function() (User :: any).x = 1 end), P.try(function() return (User :: any).new end), P.try(function() return getmetatable(User :: any) end))

-- fromId's arguments
local Values: { { any } } = {
	{ "0", 0 }, { "1", 1 }, { "156", 156 }, { "-1", -1 }, { "-5", -5 }, { "1.5", 1.5 }, { "0.5", 0.5 }, { "-0.5", -0.5 }, { "-1.5", -1.5 }, { "nan", 0 / 0 }, { "inf", math.huge }, { "-inf", -math.huge },
	{ "2^31", 2 ^ 31 }, { "2^32+1", 2 ^ 32 + 1 }, { "2^53", 2 ^ 53 }, { "2^62", 2 ^ 62 }, { "2^63", 2 ^ 63 }, { "-2^63", -2 ^ 63 }, { "1e20", 1e20 }, { "true", true }, { "false", false }, { "text 5", "5" },
	{ "text x", "x" }, { "text empty", "" }, { "text spaces", " 5 " }, { "text 5.5", "5.5" }, { "text 0x10", "0x10" }, { "text 1e2", "1e2" }, { "text -7", "-7" }, { "table", {} }, { "dictionary", { a = 1 } },
	{ "function", print }, { "Instance", workspace }, { "EnumItem", OAuth }, { "Enum", Enum.DomainType }, { "Vector3", Vector3.zero }, { "CFrame", CFrame.identity }, { "buffer", buffer.create(1) }, { "newproxy", newproxy(true) },
	{ "thread", coroutine.create(print) }, { "nil", nil },
}
for _, Case in Values do
	local Name, Value = Case[1], Case[2]
	print("fromId", Name, P.try(function() return show(fromId(Value, OAuth, 7)) end), P.try(function() return show(fromId(5, OAuth, Value)) end), P.try(function() return show(fromId(5, Value, 7)) end))
end
-- (a session no place was set for has no universe: a Studio playtest of an unpublished place, and r-engine, have one of the id 0)
print("fromId alone", P.try(function() return fromId(5) end))
print("fromId alone refused", P.try(function() return fromId("x") end), P.try(function() return fromId({}) end), P.try(function() return fromId(nil) end))
print("fromId counts", P.try(function() return fromId() end), P.try(function() return fromId(5, OAuth) end), P.try(function() return fromId(5, nil) end), P.try(function() return fromId(5, OAuth, 7, 9) end), P.try(function() return fromId("x", "y") end))
print("fromId order", P.try(function() return fromId("x", "y", "z") end), P.try(function() return fromId(5, "y", "z") end), P.try(function() return fromId(5, OAuth, "z") end), P.try(function() return fromId(nil, nil, nil) end))
for _, Value in { "EXPERIENCE", "OAUTH", "1", 1, 3, 2, Enum.Material.Plastic, Enum.DomainType, true } :: { any } do
	print("fromId domain", tostring(Value), P.try(function() return show(fromId(5, Value, 7)) end))
end
print("fromId pcall", P.try(fromId, "x"), P.try(fromId), P.try(fromString, {}), P.try(fromString))

-- members
local Made = fromId(156, OAuth, 5)
for _, Key in { "Id", "DomainId", "DomainType", "ToString", "id", "Domain", "UserId", "Name", "toString", "__index", "", "1" } do
	print("member", Key, P.try(function() return typeof(Made[Key]) .. " " .. (if type(Made[Key]) == "function" then "" else tostring(Made[Key])) end), P.try(function() return Made[Key](Made) end))
end
for _, Key in { 1, true, {}, Vector3.zero } :: { any } do
	print("key", typeof(Key), P.try(function() return Made[Key] end), P.try(function() Made[Key] = 1 end))
end
print("key nil", P.try(function() return Made[nil] end), P.try(function() Made[nil] = 1 end), P.try(function() Made[1.5] = 1 end))
for _, Key in { "Id", "DomainId", "DomainType", "ToString", "X" } do
	print("write", Key, P.try(function() Made[Key] = 1 end))
end
print("ToString", P.try(function() return Made:ToString() end), P.try(function() return Made:ToString(1, 2) end), P.try(function() return Made.ToString(Made) end), P.try(function() return Made.ToString() end), P.try(function() return Made.ToString(5) end), P.try(function() return Made.ToString(workspace) end))
print("ToString function", P.try(function() return debug.info(Made.ToString, "snla") end), Made.ToString == Made.ToString)
print("methods", P.try(function() return Made:Id() end), P.try(function() return Made:Foo() end), P.try(function() return Made:IsA("User") end))
print("type", type(Made), typeof(Made), tostring(Made), `{Made}`, string.format("%*", Made), P.try(function() return getmetatable(Made) end))
print("equal", Made == fromId(156, OAuth, 5), Made == fromId(157, OAuth, 5), Made == fromId(156, Experience, 5), Made == fromId(156, OAuth, 6), Made ~= fromId(156, OAuth, 5), rawequal(Made, fromId(156, OAuth, 5)), Made == 156, Made == tostring(Made))
print("as a key", P.try(function() local Table = { [Made] = 1 } return Table[Made], Table[fromId(156, OAuth, 5)] end), table.find({ fromId(156, OAuth, 5) }, Made))
for _, Case in {
	{ "<", function() return Made < Made end }, { "<=", function() return Made <= Made end }, { "..", function() return Made .. "x" end }, { "+", function() return Made + 1 end }, { "-", function() return -Made end }, { "#", function() return #Made end },
	{ "()", function() return Made() end }, { "for", function() for _ in Made do end end }, { "rawget", function() return rawget(Made, "Id") end }, { "setmetatable", function() return setmetatable(Made, {}) end }, { "%s", function() return string.format("%s", Made) end },
	{ "%d", function() return string.format("%d", Made) end }, { "tonumber", function() return tonumber(Made) end }, { "table.concat", function() return table.concat({ Made }) end }, { "clone", function() return table.clone(Made) end },
} :: { { any } } do
	print("operator", Case[1], P.try(Case[2]))
end

-- fromString
for _, Text in {
	"U1.AwAAAAAAAAAFAAAAAAAAAJw", "U1.AQAAAAAAAAAFAAAAAAAAAJw", "U1.AAAAAAAAAAAFAAAAAAAAAJw", "U1.AgAAAAAAAAAFAAAAAAAAAJw", "U1.BAAAAAAAAAAFAAAAAAAAAJw", "U1._wAAAAAAAAAFAAAAAAAAAJw", "u1.AwAAAAAAAAAFAAAAAAAAAJw",
	"U2.AwAAAAAAAAAFAAAAAAAAAJw", "", "U", "U1", "U1.", "U1.A", "U1.AA", "U1.AwAAAAAAAAAFAAAAAAAAAJ", "U1.AwAAAAAAAAAFAAAAAAAAAJwA", "U1.AwAAAAAAAAAFAAAAAAAAAJw=", "U1.AwAAAAAAAAAFAAAAAAAAAJw====", "U1.AwAAAAAAAAAFAAAAAAAAAJw=A!",
	"U1.AwAAAAAAAAAFAAAAAAAAAJx", "U1.AwAAAAAAAAAFAAAAAAAAAJz", " U1.AwAAAAAAAAAFAAAAAAAAAJw", "U1.AwAAAAAAAAAFAAAAAAAAAJw ", "U1.AwAAAAAAAAAFAAAAAAAAAJw\0", "U1.AwAAAAAAAAAFAAAAAAAAAJw\0A", "U1.AwAAAAAAAAAFAAAAAAAAA+w",
	"U1.AwAAAAAAAAAFAAAAAAAAA/w", "U1.AwAAAAAAAAAFAAAAAAAAA-w", "U1.AwAAAAAAAAAFAAAAAAAAA_w", "U1.AwAAAAAAAAAFAAAAAAAAA!w", "U1.AwAAAAAAAAAF=AAAAAAAAAJw", "U1.AwAAAAAAAAAF\0AAAAAAAAAJw", "U1.=", "U1.\0", "U1.Af__________AAAAAAAAAJw",
	"U1.AQAAAAAAAAAFgAAAAAAAAAA", "U1.AQAAAAAAAAAF__________8", "U1.AQAAAAAAAAAAAAAAAAAAAAA", "156",
} do
	print("fromString", string.format("%q", Text), P.try(function() return show(fromString(Text)) end))
end
local Body = "AwECAwQFBgcICQoLDA0ODxA"
for _, At in { 0, 1, 4, 12, 22, 23 } do
	local Line = {}
	for Count = 0, 9 do
		local Text = string.sub(Body, 1, At) .. string.rep("!", Count) .. string.sub(Body, At + 1)
		for _, End in { "", "=" } do
			local Ok, Read = pcall(fromString, "U1." .. Text .. End)
			table.insert(Line, if Ok then (if tostring(Read) == "U1." .. Body then "read" else tostring(Read)) else "refused")
		end
	end
	print("skipped at", At, table.concat(Line, " "))
end
for Length = 18, 28 do
	print("digits", Length, P.try(function() return show(fromString("U1." .. string.sub(string.rep(Body, 2), 1, Length))) end))
end
for _, Value in { 5, true, {}, print, workspace, OAuth, Made } :: { any } do
	print("fromString of", typeof(Value), P.try(function() return fromString(Value) end))
end
print("fromString none", P.try(function() return fromString() end), P.try(function() return fromString(nil) end), P.try(function() return show(fromString("U1." .. Body, 5)) end))

-- the user id a User is taken for
print("taken", taken(fromId(5, OAuth, 7)), taken(fromId(-5, OAuth, 7)), taken(fromId(556755813887, Experience, 7)), taken(fromId(556755813888, Experience, 7)), taken(fromId(0, Experience, 7)), taken(fromString(tostring(fromId(5, OAuth, 7)))))
if Player then
	local Id = Player.UserId
	print("found", found(fromId(Id, OAuth, 7)), found(fromId(Id, Experience, 0)), found(fromId(Id + 1, Experience, 0)), found(fromString(tostring(fromId(Id, OAuth, 7)))))
	print("found number", found(Id), found(Id + 0.4), found(Id + 0.5), found(Id - 0.4), found(Id - 0.5), found(tostring(Id)), found(" " .. Id .. " "), found(Id .. ".0"), found(Id .. "e0"))
	local Own = Player.User
	print("Player.User", show(Own), Own:ToString(), Own == fromId(0, Experience, 0), Own == Player.User, taken(Own), found(Own), found(fromString(tostring(Own))))
	print("friends", P.try(function() return Player:IsFriendsWith(fromId(-5, Experience, 5)) end), P.try(function() return Player:IsFriendsWith(0 / 0) end), P.try(function() return Player:IsFriendsWith("-5") end))
end
for _, Case in {
	{ "number", 987654 }, { "half", 987654.4 }, { "nan", 0 / 0 }, { "text", "987654" }, { "text spaces", " 987654 " }, { "false", false }, { "text x", "x" }, { "text 1.0", "1.0" }, { "table", {} }, { "list", { 1 } }, { "dictionary", { a = 1 } },
	{ "function", print }, { "thread", coroutine.create(print) }, { "newproxy", newproxy(true) }, { "buffer", buffer.create(1) }, { "Instance", workspace }, { "Player", Player }, { "EnumItem", OAuth }, { "Enum", Enum.DomainType }, { "Enums", Enum }, { "Vector3", Vector3.zero },
	{ "CFrame", CFrame.identity }, { "Rect", Rect.new() }, { "BrickColor", BrickColor.Red() }, { "signal", workspace.ChildAdded }, { "InstanceHandle", InstanceHandle.new(workspace) }, { "DateTime", DateTime.fromUnixTimestamp(5) }, { "nil", nil },
} :: { { any } } do
	local Value = Case[2]
	print("User argument", Case[1], taken(Value), found(Value))
	if Player and not tonumber(Value) and Value ~= false then
		print("friends", Case[1], P.try(function() return Player:IsFriendsWith(Value) end), P.try(function() return game:GetService("KeyframeSequenceProvider"):GetAnimationsAsync(Value) end))
	end
end
print("other arguments", P.try(function() return game:GetService("HttpService"):JSONEncode({ Made }) end), P.try(function() return workspace:Raycast(Made, Made) end), P.try(function() return Instance.new("Folder", Made) end), P.try(function() return game:GetService("BadgeService"):GetBadgeInfoAsync(Made) end), P.try(function() return task.wait(Made) end), P.try(function() return Random.new(Made) end))

-- copies
local Function = Instance.new("BindableFunction")
Function.OnInvoke = function(...)
	return ...
end
local Copy = Function:Invoke(Made)
local Tabled = Function:Invoke({ Made, 5 })
print("bindable", show(Copy), Copy == Made, rawequal(Copy, Made), show(Tabled[1]), rawequal(Tabled[1], Made), taken(Copy), P.try(function() return next(Function:Invoke({ [Made] = 1 })) end))
local Event = Instance.new("BindableEvent")
local Got
Event.Event:Connect(function(...)
	Got = table.pack(...)
end)
Event:Fire(Made, { Made })
task.wait()
print("event", show(Got[1]), rawequal(Got[1], Made), show(Got[2][1]), rawequal(Got[2][1], Made))
print("shared table", P.try(function() SharedTable.new().x = Made end))
print("attribute", P.try(function() workspace:SetAttribute("UserValue", Made) end))
for _, Case in { { "Part", "Position" }, { "Part", "Material" }, { "Part", "Color" }, { "Folder", "Name" }, { "StringValue", "Value" }, { "ObjectValue", "Value" }, { "Decal", "Texture" }, { "ImageLabel", "ImageContent" }, { "Frame", "Size" } } do
	print("property", Case[1], Case[2], P.try(function() (Instance.new(Case[1] :: any) :: any)[Case[2]] = Made end))
end
if Player then
	print("property Player.User", P.try(function() Player.User = Made end))
end
print("property number", P.try(function() local Value = Instance.new("NumberValue") Value.Value = 9 (Value :: any).Value = Made return Value.Value end), P.try(function() local Part = Instance.new("Part") Part.Anchored = false (Part :: any).Anchored = Made return Part.Anchored end))
