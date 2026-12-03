-- parity: identity=4
-- What an Actor's script gets where its thread cannot yield (a table.sort comparator, a gsub callback, an __index metamethod),
-- in its serial phase and after task.desynchronize: task.synchronize and task.desynchronize, task.wait, and a yielding method's
-- argument checks against the refusal to wait (CreateEditableMeshAsync given nothing and a table). A client lets a job write
-- Source at identity 4; the worker is a LocalScript in an Actor in the player's PlayerScripts, and logs through a SharedTable.
local Home = game:GetService("Players").LocalPlayer:WaitForChild("PlayerScripts")
local Shared = SharedTable.new()
game:GetService("SharedTableRegistry"):SetSharedTable("ParityParallelYield", Shared)
Shared.N = 0
Shared.Done = false
local Actor = Instance.new("Actor")
Actor.Name = "ParityParallelYield"
local Worker = Instance.new("LocalScript")
Worker.Name = "Worker"
Worker.Source = [==[
local Shared = game:GetService("SharedTableRegistry"):GetSharedTable("ParityParallelYield")
local Assets = game:GetService("AssetService")
local function Add(Text)
	local Index = SharedTable.increment(Shared, "N", 1) + 1
	Shared["L" .. Index] = Text
end
-- (an error's text without its position)
local function Plain(Message)
	return (string.gsub(tostring(Message), "^[^\n]-:%d+: ", ""))
end
local function Refused(Context, Call)
	local Result = "ran"
	local Ok, Message
	if Context == "sort" then
		Ok, Message = pcall(table.sort, { 2, 1 }, function(A, B)
			Call()
			return A < B
		end)
	elseif Context == "gsub" then
		Ok, Message = pcall(string.gsub, "a", "a", function()
			Call()
			return "b"
		end)
	else
		Ok, Message = pcall(function()
			return setmetatable({}, { __index = function()
				Call()
				return 1
			end }).x
		end)
	end
	if not Ok then
		Result = "error " .. Plain(Message)
	end
	return Result
end
local Calls = {
	{ "synchronize", function() task.synchronize() end },
	{ "desynchronize", function() task.desynchronize() end },
	{ "task.wait", function() task.wait() end },
	{ "CreateEditableMeshAsync-none", function() Assets:CreateEditableMeshAsync() end },
	{ "CreateEditableMeshAsync-table", function() Assets:CreateEditableMeshAsync({}) end },
}
for _, Phase in { "serial", "parallel" } do
	if Phase == "parallel" then
		task.desynchronize()
	end
	for _, Context in { "sort", "gsub", "index" } do
		for _, Call in Calls do
			Add(`{Phase} {Context}-{Call[1]} {Refused(Context, Call[2])}`)
		end
	end
	if Phase == "parallel" then
		task.synchronize()
	end
end
Shared.Done = true
]==]
Worker.Parent = Actor
Actor.Parent = Home
local Waited = 0
while not Shared.Done and Waited < 300 do
	task.wait()
	Waited += 1
end
if not Shared.Done then
	print("the worker did not finish")
end
for Index = 1, Shared.N do
	print(Shared["L" .. Index])
end
Actor:Destroy()
