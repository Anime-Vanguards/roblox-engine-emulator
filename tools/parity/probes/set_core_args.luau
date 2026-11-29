-- StarterGui:SetCore's casts, on a client and a server: the value's before the name's, and both before the server's warning and the
-- client's look for the name
local StarterGui = game:GetService("StarterGui")
local Warnings = {}
game:GetService("LogService").MessageOut:Connect(function(Message, Kind)
	if Kind == Enum.MessageType.MessageWarning and (string.find(Message, "StarterGui") or string.find(Message, "expects a string")) then
		table.insert(Warnings, (string.gsub(Message, "\n.*", "")))
	end
end)
local Cyclic = {}
Cyclic.Self = Cyclic
local Deep = {}
local At = Deep
for _ = 1, 300 do
	At.n = {}
	At = At.n
end
for _, Case in {
	{ "no arguments" }, { "nil", nil }, { "nil, nil", nil, nil }, { "name", "Nope" }, { "name, nil", "Nope", nil }, { "name, value", "Nope", 1 }, { "number", 5, 1 }, { "bool", true, 1 }, { "table", {}, 1 }, { "nil, value", nil, 1 }, { "nil, cyclic", nil, Cyclic },
	{ "name, cyclic", "Nope", Cyclic }, { "name, bool keys", "Nope", { [true] = 1 } }, { "name, deep", "Nope", Deep }, { "name, function", "Nope", print }, { "name, table of functions", "Nope", { print } }, { "name, proxy", "Nope", newproxy(true) }, { "name, instance keys", "Nope", { [workspace] = 1 } }, { "name, mixed", "Nope", { 1, a = 2 } },
	{ "bool, cyclic", true, Cyclic }, { "name, value, cyclic", "Nope", 1, Cyclic },
} do
	local Results = table.pack(pcall(StarterGui.SetCore, StarterGui, table.unpack(Case, 2, if Case[1] == "no arguments" then 1 else 4)))
	P.sync()
	print(`{Case[1]} | {Results[1]} ({Results.n - 1}) {if Results[1] then "" else P.err(Results[2])} {table.concat(Warnings, " / ")}`)
	table.clear(Warnings)
end
