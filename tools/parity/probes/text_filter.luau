-- The text filter (public issue 76): TextService:FilterStringAsync on a client (refused) and on a server, where a Studio session's filter
-- answers the text as it is and at once; the TextFilterResult it answers (its methods, locks and copies); and the Chat service's
-- FilterStringAsync, FilterStringForBroadcast and FilterStringForPlayerAsync. Each outcome, what each argument is cast to and in which
-- order, whether a call yields and whether it may where a thread cannot, and what each logs. What GetChatForUserAsync answers two
-- players who may chat and what the web answers FilterStringForPlayerAsync are the account's (the capture's player has none), so only
-- their refusals are printed.
local Players = game:GetService("Players")
local LogService = game:GetService("LogService")
local ScriptContext = game:GetService("ScriptContext")
local TextService = game:GetService("TextService")
local Chat = game:GetService("Chat")
if Context and Players.LocalPlayer == nil then
	Context.Join()
end
while #Players:GetPlayers() == 0 do
	task.wait()
end
local Player = Players:GetPlayers()[1]
local Id = Player.UserId
local function Show(Value)
	if typeof(Value) == "Instance" then
		return Value.ClassName .. " " .. Value.Name
	elseif type(Value) == "string" then
		return string.format("%q", P.text(Value))
	end
	return typeof(Value) .. " " .. tostring(Value)
end
-- a call's outcome as text, with "yielded" after one that did (a thread deferred before it has run when it returns)
local function Outcome(Function)
	local Ran = false
	task.defer(function()
		Ran = true
	end)
	local Results = table.pack(pcall(Function))
	local Parts = {}
	for Index = 2, Results.n do
		table.insert(Parts, if Results[1] then Show(Results[Index]) else P.err(Results[Index]))
	end
	return (if Results[1] then "ok " else "error ") .. table.concat(Parts, ", ") .. (if Ran then " yielded" else "")
end
local function Try(Name, Function)
	print(Name .. ": " .. Outcome(Function))
end
-- the same where the thread cannot yield
local function Unyielding(Name, Function)
	local Line
	table.sort({ 1, 2 }, function(A, B)
		Line = Outcome(Function)
		return A < B
	end)
	print(Name .. " in a sort: " .. Line)
end
local function Filter(...)
	return TextService:FilterStringAsync(...)
end
local function Filtered(...)
	return TextService:FilterStringAsync(...):GetNonChatStringForBroadcastAsync()
end

-- FilterStringAsync's arguments
Try("none", function()
	return Filter()
end)
Try("text alone", function()
	return Filter("a")
end)
Try("no text", function()
	return Filter(nil, Id)
end)
Try("no text, other sender", function()
	return Filter(nil, Id + 1000)
end)
Try("all wrong", function()
	return Filter({}, {}, {})
end)
Try("text nil, sender wrong", function()
	return Filter(nil, {})
end)
Try("sender nil, context wrong", function()
	return Filter("a", nil, "zz")
end)
Try("more", function()
	return Filtered("a", Id, nil, 5)
end)
local Values = {
	{ "true", true }, { "0.1", 0.1 }, { "nan", 0 / 0 }, { "inf", math.huge }, { "2^63", 2 ^ 63 }, { "1e300", 1e300 }, { "string", "x" }, { "empty string", "" },
	{ "whole string", tostring(Id) }, { "spaced string", " " .. Id .. " " }, { "signed string", "+" .. Id }, { "fraction string", Id .. ".0" }, { "long string", Id .. "x" },
	{ "table", {} }, { "array", { 1 } }, { "dictionary", { A = 1 } }, { "function", print }, { "thread", coroutine.create(function() end) }, { "newproxy", newproxy() },
	{ "Instance", workspace }, { "Player", Player }, { "Vector3", Vector3.new(0.1, 2, 3) }, { "CFrame", CFrame.identity }, { "EnumItem", Enum.Font.Arial }, { "Enum", Enum.Font },
	{ "Color3", Color3.new(1, 0, 0) }, { "UDim2", UDim2.new(0, 1, 0, 1) }, { "context", Enum.TextFilterContext.PublicChat },
}
for _, Entry in Values do
	Try("text " .. Entry[1], function()
		return Filtered(Entry[2], Id)
	end)
	if Entry[1] ~= "true" then
		Try("sender " .. Entry[1], function()
			return Filtered("a", Entry[2])
		end)
	end
	Try("context " .. Entry[1], function()
		return Filtered("a", Id, Entry[2])
	end)
end
for _, Offset in { -0.6, -0.5, -0.4, 0, 0.4, 0.49, 0.5, 0.6, 1000 } do
	Try("sender " .. Offset .. " off", function()
		return Filtered("a", Id + Offset)
	end)
end
for _, Value in { 0, 1, 1.5, 2, 2.5, 3, -1, "PublicChat", "PrivateChat", "publicchat", "1", Enum.TextFilterContext.PrivateChat } do
	Try("context " .. tostring(Value), function()
		return Filtered("a", Id, Value)
	end)
end
Try("with a dot", function()
	return TextService.FilterStringAsync("a", Id)
end)
Try("of another", function()
	return (TextService :: any).FilterStringAsync(workspace, "a", Id)
end)
Try("of the service", function()
	return TextService.FilterStringAsync(TextService, "a", Id)
end)
Try("lower case", function()
	return (TextService :: any):filterStringAsync("a", Id)
end)

-- where it may be called
Unyielding("filter", function()
	return Filter("a", Id)
end)
Unyielding("no sender", function()
	return Filter("a", Id + 1000)
end)
Unyielding("no argument", function()
	return Filter("a")
end)
Try("in a metamethod", function()
	return (setmetatable({}, {
		__index = function()
			return Filter("a", Id)
		end,
	}) :: any).A
end)
local Order = {}
task.spawn(function()
	pcall(Filter, "a", Id)
	table.insert(Order, "filtered")
end)
table.insert(Order, "after")
print("order: " .. table.concat(Order, " "))

-- FilterAndTranslateStringAsync's refusals
Try("translate none", function()
	return TextService:FilterAndTranslateStringAsync()
end)
Try("translate text", function()
	return TextService:FilterAndTranslateStringAsync("a", Id, "es")
end)
Try("translate no sender", function()
	return TextService:FilterAndTranslateStringAsync("a", Id + 1000, { "es" })
end)

-- a result
local Made, Result = pcall(Filter, "hello", Id)
if Made then
	print("each call's own", Result == Filter("hello", Id))
	print("result", Result.Name, Result.ClassName, Result.Parent, Result.Archivable, Result:GetFullName(), tostring(Result), #Result:GetChildren(), Result:IsA("Instance"), Result.Sandboxed)
	Try("broadcast", function()
		return Result:GetNonChatStringForBroadcastAsync()
	end)
	Try("broadcast, more", function()
		return Result:GetNonChatStringForBroadcastAsync(5, {})
	end)
	for _, Member in { "GetNonChatStringForUserAsync", "GetChatForUserAsync" } do
		Try(Member .. " none", function()
			return Result[Member](Result)
		end)
		for _, Entry in Values do
			-- (the sender's own chat is the account's)
			if Entry[1] ~= "true" and (Member == "GetNonChatStringForUserAsync" or not string.find(Entry[1], "^whole") and not string.find(Entry[1], "^spaced")) then
				Try(Member .. " " .. Entry[1], function()
					return Result[Member](Result, Entry[2])
				end)
			end
		end
		for _, Offset in { -0.6, 0.5, 0.6, 1000 } do
			Try(Member .. " " .. Offset .. " off", function()
				return Result[Member](Result, Id + Offset)
			end)
		end
		Try(Member .. " of another", function()
			return Result[Member](workspace, Id)
		end)
		Unyielding(Member .. " of no one", function()
			return Result[Member](Result, Id + 1000)
		end)
	end
	Try("for the sender", function()
		return Result:GetNonChatStringForUserAsync(Id)
	end)
	Try("for the sender, more", function()
		return Result:GetNonChatStringForUserAsync(Id, {})
	end)
	Try("for the sender, 0.4 off", function()
		return Result:GetNonChatStringForUserAsync(Id + 0.4)
	end)
	Unyielding("for the sender", function()
		return Result:GetNonChatStringForUserAsync(Id)
	end)
	Unyielding("broadcast", function()
		return Result:GetNonChatStringForBroadcastAsync()
	end)
	Try("broadcast of another", function()
		return Result.GetNonChatStringForBroadcastAsync(workspace)
	end)
	Try("broadcast in lower case", function()
		return Result:getNonChatStringForBroadcastAsync()
	end)
	for _, Member in { "Text", "UserId", "Value", "GetNonChatStringForBroadcast" } do
		Try("read " .. Member, function()
			return Result[Member]
		end)
		Try("write " .. Member, function()
			Result[Member] = "x"
		end)
		Try("modified " .. Member, function()
			return Result:IsPropertyModified(Member)
		end)
		Try("signal of " .. Member, function()
			return Result:GetPropertyChangedSignal(Member)
		end)
	end
	local Fired = {}
	Result.Changed:Connect(function(Name)
		table.insert(Fired, Name)
	end)
	Result.Destroying:Connect(function()
		table.insert(Fired, "Destroying")
	end)
	Try("rename", function()
		Result.Name = "Other"
		return Result.Name
	end)
	Try("unarchivable", function()
		Result.Archivable = false
		return Result.Archivable
	end)
	Result.Archivable = true
	for Name, Parent in { workspace = workspace, storage = game:GetService("ReplicatedStorage"), folder = Instance.new("Folder"), itself = Result } do
		Try("parent in " .. Name, function()
			Result.Parent = Parent
		end)
	end
	Try("parent nil", function()
		Result.Parent = nil
	end)
	Try("child", function()
		local Folder = Instance.new("Folder")
		Folder.Parent = Result
		return Folder.Parent, #Result:GetChildren()
	end)
	Try("clone", function()
		return Result:Clone()
	end)
	Try("fromExisting", function()
		return Instance.fromExisting(Result)
	end)
	Try("reset Name", function()
		return Result:ResetPropertyToDefault("Name")
	end)
	Try("reset Archivable", function()
		return Result:ResetPropertyToDefault("Archivable")
	end)
	Try("reset Foo", function()
		return Result:ResetPropertyToDefault("Foo")
	end)
	Try("attribute", function()
		Result:SetAttribute("A", 1)
		return Result:GetAttribute("A")
	end)
	Try("tag", function()
		Result:AddTag("A")
		return Result:HasTag("A")
	end)
	Try("destroy", function()
		Result:Destroy()
		return Result.Parent, Result.Name
	end)
	Try("parent of a destroyed one", function()
		Result.Parent = workspace
	end)
	Try("broadcast of a destroyed one", function()
		return Result:GetNonChatStringForBroadcastAsync()
	end)
	Try("for the sender of a destroyed one", function()
		return Result:GetNonChatStringForUserAsync(Id)
	end)
	task.wait()
	print("fired: " .. table.concat(Fired, " "))
	for _, Text in { "", " ", "a\0b", "\255\254", "\u{E9}", "a\nb", "  pad  ", "<b>x</b>", "0123456789", string.rep("x", 1000), string.rep("y", 200000) } do
		local Out = Filtered(Text, Id)
		print("kept", #Text, Out == Text)
	end
	local Answered = 0
	for Index = 1, 400 do
		if pcall(Filter, "t" .. Index, Id) then
			Answered += 1
		end
	end
	print("answered", Answered)
end
for _, Class in { "TextFilterResult", "TextFilterTranslatedResult" } do
	Try("Instance.new " .. Class, function()
		return Instance.new(Class)
	end)
end

-- Chat's
local Logged = {}
LogService.MessageOut:Connect(function(Message, Kind)
	if string.find(Message, "Filter", 1, true) then
		table.insert(Logged, Kind.Name .. " " .. P.err(Message))
	end
end)
ScriptContext.Error:Connect(function(Message)
	if string.find(Message, "Filter", 1, true) then
		table.insert(Logged, "ScriptContext.Error " .. P.err(Message))
	end
end)
local function Logs(Name)
	task.wait(0.2)
	print(Name .. " logged " .. #Logged)
	for _, Line in Logged do
		print("  " .. Line)
	end
	table.clear(Logged)
end
Try("broadcast first", function()
	return Chat:FilterStringForBroadcast("hello", Player)
end)
Logs("broadcast first")
Try("player to player", function()
	return Chat:FilterStringAsync("hello", Player, Player)
end)
Logs("player to player")
Try("for player", function()
	return Chat:FilterStringForPlayerAsync("", Player)
end)
Logs("for player")
Try("for player again", function()
	return Chat:FilterStringForPlayerAsync("", Player)
end)
Logs("for player again")
local Folder = Instance.new("Folder")
local Strange = Instance.new("Folder")
for _, Member in { "FilterStringAsync", "FilterStringForBroadcast", "FilterStringForPlayerAsync" } do
	local function Call(Name, ...)
		local Arguments = table.pack(...)
		local function Run()
			return (Chat :: any)[Member](Chat, table.unpack(Arguments, 1, Arguments.n))
		end
		if Member == "FilterStringForPlayerAsync" then
			local Ok, Message = pcall(Run)
			print(Member .. " " .. Name .. ": " .. (if Ok then "passes" else "error " .. P.err(Message)))
		else
			Try(Member .. " " .. Name, Run)
		end
	end
	Call("none")
	Call("text alone", "a")
	Call("two", "a", Player)
	Call("no text", nil, Player, Player)
	Call("no second", "a", nil, Player)
	Call("folder second", "a", Folder, Player)
	Call("folder third", "a", Player, Strange)
	Call("number second", "a", 5, Player)
	Call("number third", "a", Player, 5)
	Call("both wrong", "a", "x", 5)
	Call("table text", {}, Player, Player)
	Call("number text", 0.1, Player, Player)
	Call("bool text", true, Player, Player)
	Call("empty", "", Player, Player)
	Call("bytes", "a\0\255", Player, Player)
	Unyielding(Member, function()
		return (Chat :: any)[Member](Chat, if Member == "FilterStringForPlayerAsync" then "" else "a", Player, Player)
	end)
	Try(Member .. " with a dot", function()
		return (Chat :: any)[Member]("a", Player, Player)
	end)
end
Try("lower case broadcast", function()
	return (Chat :: any):filterStringForBroadcast("a", Player)
end)
