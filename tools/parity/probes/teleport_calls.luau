-- TeleportService's calls that answer without the web, on a client and a server: what TeleportAsync, ReserveServer and
-- ReserveServerAsync cast, check and refuse (the side, the options, the place, the list, a thread that cannot yield), and the
-- teleport settings (kept, copied at the write and at each read).
P.sync()
local TS = game:GetService("TeleportService")
-- (in r-engine's server the harness lets the player in)
local Player = game:GetService("Players"):GetPlayers()[1] or Context.Join()
local function Show(V)
	if typeof(V) == "Instance" then
		return "Instance " .. V.ClassName
	elseif type(V) == "table" then
		local Parts = {}
		for K, X in V do
			table.insert(Parts, tostring(K) .. "=" .. Show(X))
		end
		table.sort(Parts)
		return "{" .. table.concat(Parts, ",") .. "}"
	elseif type(V) == "function" or type(V) == "buffer" or type(V) == "thread" then
		return typeof(V)
	end
	return typeof(V) .. " " .. tostring(V)
end
local function Try(Label, F)
	local Results = table.pack(pcall(F))
	local Parts = {}
	for Index = 2, Results.n do
		Parts[#Parts + 1] = Show(Results[Index])
	end
	print(Label .. " | " .. (if Results[1] then "ok " .. table.concat(Parts, ", ") else "error " .. P.err(Results[2])))
end
local function Options(Fields)
	local Made = Instance.new("TeleportOptions")
	for Name, Value in Fields do
		(Made :: any)[Name] = Value
	end
	return Made
end
local Both = Options({ ReservedServerAccessCode = "a", ShouldReserveServer = true })
local Folder = Instance.new("Folder")
local Service: any = TS

-- TeleportAsync's casts
Try("no arguments", function() return Service:TeleportAsync() end)
Try("no players", function() return Service:TeleportAsync(123) end)
for _, Case in { { "nil", nil }, { "string", "abc" }, { "minus string", "-5" }, { "spaced string", " 7 " }, { "hex string", "0x10" }, { "fraction string", "1.5" }, { "array", {} }, { "dictionary", { a = 1 } }, { "0", 0 }, { "-1", -1 }, { "-1.5", -1.5 }, { "0.4", 0.4 }, { "0.5", 0.5 }, { "nan", 0 / 0 }, { "huge", 1e30 }, { "inf", math.huge }, { "true", true }, { "false", false }, { "vector", Vector3.one }, { "enum", Enum.KeyCode.A }, { "instance", workspace }, { "function", print } } do
	Try("place " .. Case[1], function() return Service:TeleportAsync(Case[2], {}) end)
end
for _, Case in { { "nil", nil }, { "player", Player }, { "string", "x" }, { "number", 5 }, { "dictionary", { a = Player } }, { "numbers", { 5 } }, { "strings", { "x" } }, { "false", { false } }, { "folder", { Folder } }, { "player and folder", { Player, Folder } }, { "folder in a mixed table", { Folder, a = 1 } }, { "number in a mixed table", { 5, a = 1 } }, { "hole", { nil, Player } }, { "hole and folder", { nil, Folder } }, { "folder and hole", { Folder, nil, Folder } } } do
	Try("players " .. Case[1], function() return Service:TeleportAsync(-1, Case[2]) end)
	if Case[1] == "folder" or Case[1] == "hole" or string.find(Case[1], "folder", 1, true) then
		Try("players " .. Case[1] .. " to a place", function() return Service:TeleportAsync(123, Case[2]) end)
	end
end
Try("a folder's name", function()
	local Named = Instance.new("Folder")
	Named.Name = "Some Name"
	return Service:TeleportAsync(5, { Named })
end)
for _, Case in { { "number", 5 }, { "string", "x" }, { "table", {} }, { "false", false }, { "folder", Folder } } do
	Try("options " .. Case[1], function() return Service:TeleportAsync(5, {}, Case[2]) end)
end

-- the checks, in their order
Try("options code and new", function() return Service:TeleportAsync(123, { Player }, Both) end)
Try("options code and instance", function() return Service:TeleportAsync(123, { Player }, Options({ ReservedServerAccessCode = "a", ServerInstanceId = "b" })) end)
Try("options instance and new", function() return Service:TeleportAsync(123, { Player }, Options({ ServerInstanceId = "b", ShouldReserveServer = true })) end)
Try("options vip and id", function() return Service:TeleportAsync(123, { Player }, Options({ VipServerId = "b", ReservedServerId = "c" })) end)
Try("both, no players", function() return Service:TeleportAsync(123, {}, Both) end)
Try("both, place -1", function() return Service:TeleportAsync(-1, {}, Both) end)
Try("both, a folder", function() return Service:TeleportAsync(5, { Folder }, Both) end)
Try("both, players nil", function() return Service:TeleportAsync(5, nil, Both) end)
Try("place -1, a folder", function() return Service:TeleportAsync(-1, { Folder }) end)
Try("place 0, no players", function() return Service:TeleportAsync(0, {}) end)
Try("no players", function() return Service:TeleportAsync(123, {}) end)
Try("no players, folder options", function() return Service:TeleportAsync(5, {}, Folder) end)
Try("dot call", function() return Service.TeleportAsync(123, {}) end)

-- a thread that cannot yield
local function CannotYield(Label, F)
	local Thread = coroutine.create(function()
		return setmetatable({}, { __index = function()
			return F()
		end}).Value
	end)
	local _, Message = coroutine.resume(Thread)
	print("cannot yield " .. Label .. " | " .. P.err(Message))
end
CannotYield("no players", function() return Service:TeleportAsync(123, {}) end)
CannotYield("TeleportAsync", function() return Service:TeleportAsync(123, { Player }) end)
CannotYield("ReserveServer", function() return Service:ReserveServer(123) end)
CannotYield("ReserveServerAsync", function() return Service:ReserveServerAsync(123) end)

for _, Name in { "ReserveServer", "ReserveServerAsync" } do
	for _, Case in { { "nil", nil }, { "string", "x" }, { "array", {} }, { "vector", Vector3.one }, { "fraction string", "1.5" } } do
		Try(Name .. " " .. Case[1], function() return Service[Name](Service, Case[2]) end)
	end
end

-- the teleport settings
for _, Case in { { "nil", nil }, { "bool", true }, { "number", 5 }, { "string", "x" }, { "vector", Vector3.new(1, 2, 3) }, { "instance", workspace }, { "enum", Enum.KeyCode.A }, { "function", print }, { "dictionary", { a = 1, b = { c = 2 } } }, { "array", { 1, 2, 3 } }, { "mixed table", { 1, a = 2 } }, { "empty table", {} }, { "cframe", CFrame.identity }, { "thread", coroutine.running() }, { "nan", 0 / 0 }, { "buffer", buffer.create(3) } } do
	Try("setting " .. Case[1], function()
		Service:SetTeleportSetting("of " .. Case[1], Case[2])
		return Service:GetTeleportSetting("of " .. Case[1])
	end)
end
Try("setting name number", function()
	Service:SetTeleportSetting(5, "five")
	return Service:GetTeleportSetting("5")
end)
Try("setting name empty", function()
	Service:SetTeleportSetting("", 1)
	return Service:GetTeleportSetting("")
end)
Try("setting copies", function()
	local Given = { x = 1 }
	Service:SetTeleportSetting("copied", Given)
	Given.x = 2
	local First, Second = Service:GetTeleportSetting("copied"), Service:GetTeleportSetting("copied")
	return First.x, First == Second, First == Given
end)
Try("setting set to nil", function()
	Service:SetTeleportSetting("over", 1)
	local Ok, Message = pcall(function()
		Service:SetTeleportSetting("over", nil)
	end)
	return Ok, P.err(Message), Service:GetTeleportSetting("over")
end)
Try("setting cyclic", function()
	local Given = {}
	Given.x = Given
	Service:SetTeleportSetting("cyclic", Given)
end)
Try("setting name nil", function() return Service:SetTeleportSetting(nil, 5) end)
Try("setting nothing", function() return Service:SetTeleportSetting() end)
Try("setting read of nothing", function() return Service:GetTeleportSetting() end)
Try("setting read of one not set", function() return Service:GetTeleportSetting("never set") end)
