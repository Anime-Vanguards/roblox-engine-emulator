-- ContextActionService's arguments, on a client and a server: what each method casts, in which order, and what it answers and warns
local CAS = game:GetService("ContextActionService")
local LogService = game:GetService("LogService")
local function Show(Value)
	local Kind = typeof(Value)
	if Kind == "table" then
		local Keys = {}
		for Key in Value do
			table.insert(Keys, Key)
		end
		table.sort(Keys, function(A, B)
			return tostring(A) < tostring(B)
		end)
		local Parts = {}
		for _, Key in Keys do
			table.insert(Parts, `{if type(Key) == "string" then "" else typeof(Key) .. ":"}{tostring(Key)}={Show(Value[Key])}`)
		end
		return "{" .. table.concat(Parts, ", ") .. "}"
	elseif Kind == "string" then
		return `"{Value}"`
	elseif Kind == "number" then
		return P.num(Value)
	end
	return tostring(Value)
end
local Warnings = {}
LogService.MessageOut:Connect(function(Message, Kind)
	if Kind == Enum.MessageType.MessageWarning and (string.find(Message, "ContextAction") or string.find(Message, "expects a string")) then
		table.insert(Warnings, (string.gsub(Message, "\n.*", "")))
	end
end)
local function Try(Label, F, ...)
	local Results = table.pack(pcall(F, ...))
	local Parts = {}
	for Index = 2, Results.n do
		table.insert(Parts, if Results[1] then Show(Results[Index]) else P.err(Results[Index]))
	end
	P.sync()
	print(`{Label} | {Results[1]} ({Results.n - 1}) {table.concat(Parts, ", ")}{if #Warnings > 0 then " WARN " .. table.concat(Warnings, " // ") else ""}`)
	table.clear(Warnings)
end
local function H()
	return Enum.ContextActionResult.Sink
end
local K = Enum.KeyCode.F1
local Values = {
	{ "5", 5 }, { "true", true }, { "text", "x" }, { "empty", {} }, { "array", { 1 } }, { "dict", { a = 1 } }, { "fn", H }, { "Part", Instance.new("Part") }, { "Vector3", Vector3.one }, { "UDim2", UDim2.new() },
	{ "item", Enum.Material.Plastic }, { "proxy", newproxy(true) }, { "callable", setmetatable({}, { __call = function() end }) }, { "enum", Enum.KeyCode }, { "thread", coroutine.create(H) }, { "buffer", buffer.create(1) }, { "CFrame", CFrame.new() },
}
for _, Method in { "BindAction", "BindActionToInputTypes", "BindActionAtPriority" } do
	local M = CAS[Method]
	local function B(...)
		return M(CAS, ...)
	end
	local P4 = Method == "BindActionAtPriority"
	local Fourth = if P4 then 5 else K
	CAS:UnbindAllActions()
	Try(`{Method}()`, B)
	for N = 1, 4 do
		local Args = { "A", H, false, 7 }
		Try(`{Method} {N} args`, B, table.unpack(Args, 1, N))
	end
	Try(`{Method} all nil with key`, B, nil, nil, nil, K)
	Try(`{Method} nil name`, B, nil, H, false, Fourth, K)
	Try(`{Method} nil fn`, B, "A", nil, false, Fourth, K)
	Try(`{Method} nil touch`, B, "A", H, nil, Fourth, K)
	Try(`{Method} nil priority`, B, "A", H, false, nil, K)
	for _, V in Values do
		Try(`{Method} name {V[1]}`, B, V[2], H, false, Fourth, K)
		Try(`{Method} function {V[1]}`, B, "A", V[2], false, Fourth, K)
		Try(`{Method} touch {V[1]}`, B, "A", H, V[2], Fourth, K)
		if P4 then
			Try(`{Method} priority {V[1]}`, B, "A", H, false, V[2], K)
			Try(`{Method} input {V[1]}`, B, "A", H, false, 5, V[2])
		else
			Try(`{Method} input {V[1]}`, B, "A", H, false, V[2])
		end
	end
	Try(`{Method} bad touch, fn`, B, "A", 5, "x", Fourth, K)
	Try(`{Method} bad fn, nil name`, B, nil, 5, false, Fourth, K)
	Try(`{Method} bad fn, name cast`, B, {}, 5, false, Fourth, K)
	Try(`{Method} empty name`, B, "", H, false, Fourth, K)
	Try(`{Method} empty name, bad key`, B, "", H, false, if P4 then 5 else 7, 7)
end
CAS:UnbindAllActions()
-- the priority, and the flag's texts
for _, Value in { 1.5, -1.5, 2.5, 0.5, -0.5, 1.4999, 5e-10, 1e10, -1e10, 0 / 0, 1 / 0, 2 ^ 31, -2 ^ 31, 2 ^ 31 - 1, 2147483647.4, 2147483646.5, -2147483648.6, "5", "5.5", " 5", "5 ", "+5", "0x10", "5a", "1e3", "-7", "nan", "", "true", true, false, Enum.ContextActionPriority.High, Enum.ContextActionPriority.High.Value } do
	CAS:UnbindAllActions()
	Try(`priority {typeof(Value)} {Value}`, CAS.BindActionAtPriority, CAS, "A", H, false, Value, K)
	local Info = CAS:GetBoundActionInfo("A")
	print(`  {Info.priorityLevel and P.num(Info.priorityLevel)}`)
end
for _, Value in { 0, 2, 0 / 0, "true", "True", "false", "1", "0", "" } do
	CAS:UnbindAllActions()
	Try(`touch {typeof(Value)} {Value}`, CAS.BindAction, CAS, "A", H, Value, K)
	print(`  {CAS:GetBoundActionInfo("A").createTouchButton}`)
end
-- the inputs
local function Input(Label, ...)
	Try(`input {Label}`, CAS.BindAction, CAS, "A", H, false, ...)
	Try("  info", CAS.GetBoundActionInfo, CAS, "A")
end
Input("none")
Input("nil", nil)
Input("nil, key", nil, K)
Input("key, nil", K, nil)
Input("two", K, Enum.KeyCode.F2)
Input("same twice", K, K)
Input("type", Enum.UserInputType.MouseButton1)
Input("none type", Enum.UserInputType.None)
Input("unknown key", Enum.KeyCode.Unknown)
Input("player action", Enum.PlayerActions.CharacterJump)
Input("state", Enum.UserInputState.Begin)
Input("strings", "a", "F", "Space", "", "nope", "ab")
Input("number string", "5")
Input("key, bad", K, 5)
Input("bad, key", 5, K)
Input("table of keys", { K, Enum.KeyCode.F2 })
Input("item number", K.Value)
Input("input action", Instance.new("InputAction"))
CAS:UnbindAllActions()
-- the others
pcall(CAS.BindAction, CAS, "S", H, false, K)
for _, Method in { "SetTitle", "SetImage", "SetDescription", "SetPosition", "GetButton", "GetBoundActionInfo", "GetAllBoundActionInfo", "GetCurrentLocalToolIcon", "UnbindAction", "UnbindAllActions" } do
	local M = CAS[Method]
	Try(`{Method}()`, M, CAS)
	Try(`{Method}(nil, nil)`, M, CAS, nil, nil)
	Try(`{Method}(name)`, M, CAS, "S")
	Try(`{Method}(nil, x)`, M, CAS, nil, "x")
	Try(`{Method}(5, nil)`, M, CAS, 5, nil)
	Try(`{Method}(none, x)`, M, CAS, "none", "x")
	Try(`{Method}(none, UDim2)`, M, CAS, "none", UDim2.new())
	Try(`{Method}(empty, x)`, M, CAS, "", "x")
	for _, V in Values do
		Try(`{Method}({V[1]}, UDim2)`, M, CAS, V[2], UDim2.new())
		Try(`{Method}(S, {V[1]})`, M, CAS, "S", V[2])
	end
	Try("  info", CAS.GetBoundActionInfo, CAS, "S")
	Try(`{Method} dot call`, M)
end
local Pad = Enum.UserInputType.Gamepad1
for _, Method in { "BindActivate", "UnbindActivate" } do
	local M = CAS[Method]
	Try(`{Method}()`, M, CAS)
	for _, V in Values do
		Try(`{Method}({V[1]})`, M, CAS, V[2])
		Try(`{Method}(Gamepad1, {V[1]})`, M, CAS, Pad, V[2])
		Try(`{Method}(Gamepad1, R2, {V[1]})`, M, CAS, Pad, Enum.KeyCode.ButtonR2, V[2])
	end
	Try(`{Method}(None)`, M, CAS, Enum.UserInputType.None)
	Try(`{Method}(None, 5)`, M, CAS, Enum.UserInputType.None, 5)
	Try(`{Method}(Gamepad1 text)`, M, CAS, "Gamepad1")
	Try(`{Method}(Gamepad1, nil)`, M, CAS, Pad, nil)
	Try(`{Method}(Gamepad1, R2, L2)`, M, CAS, Pad, Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonL2)
	Try(`{Method}(Keyboard, F)`, M, CAS, Enum.UserInputType.Keyboard, Enum.KeyCode.F)
end
Try("all", CAS.GetAllBoundActionInfo, CAS)
for _, Member in { "bindAction", "unbindAction", "bindActionToInputTypes" } do
	Try(Member, function()
		return typeof(CAS[Member])
	end)
end
