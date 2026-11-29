-- parity: identity=4
-- ScriptEditorService's two calls for a script no editor has open (issue 78), as Studio's own code in a play session makes them (the
-- command bar's identity 4: the capture's job; a plugin's 5: a Studio 0.748 playtest's local plugin): GetEditorSource's text,
-- UpdateSourceAsync's callback (what it is given, how often and when it runs, what it may return: a string, nil, an error, a yield,
-- another value, a write of Source from inside it), the property, signals and require afterwards (a module not yet required, one
-- required before), what a game script requiring the module afterwards runs, the calls' argument errors, and a game script that
-- reaches the service through an ObjectValue.
local RS = game:GetService("ReplicatedStorage")
local IS_SERVER = game:GetService("RunService"):IsServer()
local Holder = game:GetService(if IS_SERVER then "ServerScriptService" else "ReplicatedFirst")
for _, Old in { "SeLog", "SeRef", "SeGame", "Se1", "Se2", "Se3", "Se4", "Se5", "Se6", "Se7", "Se8" } do
	local Found = RS:FindFirstChild(Old) or Holder:FindFirstChild(Old)
	if Found then
		Found:Destroy()
	end
end
local function clean(Message)
	return (string.gsub(P.err(Message), ' "[^"]*"', ""))
end
local Log = Instance.new("Folder")
Log.Name = "SeLog"
Log.Parent = RS
local function waitFor(Name)
	local Since = os.clock()
	while Log:GetAttribute(Name) == nil and os.clock() - Since < 8 do
		task.wait()
	end
	return Log:GetAttribute(Name)
end
local Made = { Log }
local function module(Name, Source, Class)
	local M = Instance.new(Class or "ModuleScript")
	M.Name = Name
	M.Source = Source
	M.Parent = if Class then nil else RS
	table.insert(Made, M)
	return M
end
local Frames = 0
local Beat = game:GetService("RunService").Heartbeat:Connect(function()
	Frames += 1
end)

local Got, SES = pcall(game.GetService, game, "ScriptEditorService")
print("service " .. (if Got then typeof(SES) else "error " .. clean(SES)))
if Got and typeof(SES) == "Instance" then
	local function update(Module, Callback)
		local Calls, Order = 0, {}
		local Before = Frames
		local Results = table.pack(pcall(SES.UpdateSourceAsync, SES, Module, function(...)
			Calls += 1
			table.insert(Order, "callback")
			return Callback(...)
		end))
		table.insert(Order, "returned")
		local Text = if Results[1] then "ok n=" .. (Results.n - 1) else "error " .. clean(Results[2])
		return Text .. " | calls " .. Calls .. " | yielded " .. tostring(Frames > Before) .. " | " .. table.concat(Order, ",")
	end
	local function source(Module)
		return P.try(function() return Module.Source end)
	end

	local M1 = module("Se1", "return 1")
	print("get " .. P.try(SES.GetEditorSource, SES, M1))
	local Changed, SourceSignal = {}, 0
	M1.Changed:Connect(function(Name)
		table.insert(Changed, Name)
	end)
	M1:GetPropertyChangedSignal("Source"):Connect(function()
		SourceSignal += 1
	end)
	local Given
	print("update " .. update(M1, function(...)
		Given = select("#", ...) .. " " .. type((...)) .. " " .. tostring((...))
		return "return 7"
	end))
	print("update given " .. tostring(Given))
	print("update after source " .. source(M1) .. " | editor " .. P.try(SES.GetEditorSource, SES, M1) .. " | require " .. P.try(require, M1))
	task.wait()
	task.wait()
	print("update signals changed " .. table.concat(Changed, ",") .. " | source " .. SourceSignal)

	local M2 = module("Se2", "return 2")
	print("nil " .. update(M2, function() return nil end) .. " | " .. source(M2))
	print("none " .. update(M2, function() end) .. " | " .. source(M2))
	print("error " .. update(M2, function() error("bad callback") end) .. " | " .. source(M2))
	print("error-table " .. update(M2, function() error({}) end) .. " | " .. source(M2))
	print("yield " .. update(M2, function() task.wait() return "return 22" end) .. " | " .. source(M2))
	print("number " .. update(M2, function() return 5 end) .. " | " .. source(M2))
	print("table " .. update(M2, function() return {} end) .. " | " .. source(M2))
	print("array " .. update(M2, function() return { 1, "two" } end) .. " | " .. source(M2))
	print("dictionary " .. update(M2, function() return { a = 1 } end) .. " | " .. source(M2))
	print("boolean " .. update(M2, function() return true end) .. " | " .. source(M2))
	print("vector " .. update(M2, function() return Vector3.new(1, 2, 3) end) .. " | " .. source(M2))
	print("instance " .. update(M2, function() return workspace end) .. " | " .. source(M2))
	print("function " .. update(M2, function() return print end) .. " | " .. source(M2))
	print("float " .. update(M2, function() return 0.1 end) .. " | " .. source(M2))
	print("two " .. update(M2, function() return "return 23", "extra" end) .. " | " .. source(M2))
	print("empty " .. update(M2, function() return "" end) .. " | " .. source(M2))
	print("same " .. update(M2, function(Text) return Text end) .. " | " .. source(M2))

	-- a module required before the update
	local M3 = module("Se3", "return { v = 1 }")
	print("required before " .. P.try(function() return require(M3).v end))
	print("required update " .. update(M3, function() return "return { v = 2 }" end) .. " | " .. source(M3))
	print("required again " .. P.try(function() return require(M3).v end))
	M3.Source = "return { v = 3 }"
	print("required property again " .. P.try(function() return require(M3).v end))

	-- a write of Source from inside the callback
	local M5 = module("Se5", "return 'start'")
	print("inner " .. update(M5, function(Text)
		M5.Source = "return 'inner'"
		return "return 'outer'"
	end) .. " | " .. source(M5))
	-- the property written, then read through the service
	local M6 = module("Se6", "return 6")
	M6.Source = "return 66"
	print("property then editor " .. P.try(SES.GetEditorSource, SES, M6))

	-- a Script and a LocalScript, not running
	local S = module("SeS", "local x = 1", "Script")
	print("script get " .. P.try(SES.GetEditorSource, SES, S) .. " | update " .. update(S, function() return "local x = 2" end) .. " | " .. source(S))
	local L = module("SeL", "local y = 1", "LocalScript")
	print("localscript get " .. P.try(SES.GetEditorSource, SES, L) .. " | update " .. update(L, function() return "local y = 2" end) .. " | " .. source(L))

	-- argument errors
	local Part = Instance.new("Part")
	print("args update nil " .. P.try(SES.UpdateSourceAsync, SES, nil, function() return "" end))
	print("args update part " .. P.try(SES.UpdateSourceAsync, SES, Part, function() return "" end))
	print("args update string " .. P.try(SES.UpdateSourceAsync, SES, "Se1", function() return "" end))
	print("args update nofn " .. P.try(SES.UpdateSourceAsync, SES, M1))
	print("args update textfn " .. P.try(SES.UpdateSourceAsync, SES, M1, "return 1"))
	print("args update self " .. P.try(SES.UpdateSourceAsync, M1, function() return "" end))
	print("args get nil " .. P.try(SES.GetEditorSource, SES, nil))
	print("args get part " .. P.try(SES.GetEditorSource, SES, Part))
	print("args get none " .. P.try(SES.GetEditorSource, SES))
	print("args get self " .. P.try(SES.GetEditorSource, M1, M1))
	print("after args " .. source(M1))

	-- what a game script requiring the modules afterwards runs, and the service handed to it
	local M4 = module("Se4", "return 'old'")
	local M7 = module("Se7", "return 'first'")
	local M8 = module("Se8", "return 'eight'")
	print("game-update " .. update(M4, function() return "return 'new'" end))
	local Ref = Instance.new("ObjectValue")
	Ref.Name = "SeRef"
	Ref.Value = SES
	Ref.Parent = RS
	table.insert(Made, Ref)
	local Game = Instance.new(if IS_SERVER then "Script" else "LocalScript")
	Game.Name = "SeGame"
	Game.Source = [==[
local RS = game:GetService("ReplicatedStorage")
local Log = RS:WaitForChild("SeLog")
local function clean(Message)
	local Text = string.gsub(tostring(Message), "^.-:%d+: ", "")
	return (string.gsub(Text, ' "[^"]*"', ""))
end
local function try(F, ...)
	local R = table.pack(pcall(F, ...))
	return if R[1] then "ok " .. tostring(R[2]) else "error " .. clean(R[2])
end
Log:SetAttribute("GameM4", try(require, RS.Se4))
Log:SetAttribute("GameM7a", try(require, RS.Se7))
Log:SetAttribute("GameReady", true)
while not Log:GetAttribute("GameGo") do task.wait() end
Log:SetAttribute("GameM7b", try(require, RS.Se7))
local Ref = RS.SeRef.Value
Log:SetAttribute("GameRef", typeof(Ref))
if typeof(Ref) == "Instance" then
	Log:SetAttribute("GameUpdate", try(Ref.UpdateSourceAsync, Ref, RS.Se8, function() return "return 'game'" end))
	Log:SetAttribute("GameEditor", try(Ref.GetEditorSource, Ref, RS.Se8))
end
Log:SetAttribute("GameDone", true)
]==]
	Game.Parent = Holder
	table.insert(Made, Game)
	waitFor("GameReady")
	print("game-update first " .. update(M7, function() return "return 'second'" end))
	Log:SetAttribute("GameGo", true)
	waitFor("GameDone")
	for _, Name in { "GameM4", "GameM7a", "GameM7b", "GameRef", "GameUpdate", "GameEditor" } do
		print("game " .. Name .. " " .. tostring(Log:GetAttribute(Name)))
	end
	print("game after " .. source(M8) .. " | tooling require " .. P.try(require, M7))
end
Beat:Disconnect()
for _, Each in Made do
	Each:Destroy()
end
