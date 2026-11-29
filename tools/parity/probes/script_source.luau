-- A game script's access to a script's Source, on each class that has it (LocalScript's is Script's own): a read, a write of a
-- string, of a number and of nil, a read with a child named Source, the property's changed signal and Changed's firing on another
-- write, and the check a game's code makes of its own context (a plugin may read Source, a playing game's script may not).
local function try(F)
	local Ok, Result = pcall(F)
	return if Ok then "ok " .. typeof(Result) else "E(" .. P.err(Result) .. ")"
end
for _, Class in { "Script", "LocalScript", "ModuleScript" } do
	local S = Instance.new(Class)
	print(Class, "read", try(function() return S.Source end))
	print(Class, "write", try(function() S.Source = "return 1" end))
	print(Class, "number", try(function() S.Source = 5 end))
	print(Class, "nil", try(function() S.Source = nil end))
	print(Class, "signal", try(function() return S:GetPropertyChangedSignal("Source") end))
	local Child = Instance.new("Folder")
	Child.Name = "Source"
	Child.Parent = S
	print(Class, "child", try(function() return S.Source end))
	local Changed = {}
	S.Changed:Connect(function(Name) table.insert(Changed, Name) end)
	S.Name = "Renamed"
	task.wait()
	print(Class, "changed", table.concat(Changed, " "))
end
print("plugin context", (pcall(function() return (Instance.new("ModuleScript")).Source end)))
