-- parity: loopback
-- IntConstrainedValue and DoubleConstrainedValue across the network: a copy holds the server's value as it is (past a limit that
-- moved since, or past the client's own), no limit of the client's holds a replicated value back, and its events are a change's.
local Storage = game:GetService("ReplicatedStorage")
local Classes = { "IntConstrainedValue", "DoubleConstrainedValue" }
local function State(Object)
	return P.nums(Object.MinValue, Object.MaxValue, Object.Value, Object.ConstrainedValue)
end
--- server
local function Make(Class, Name)
	local Object = Instance.new(Class)
	Object.Name = Class .. Name
	Object.MinValue, Object.MaxValue = 0, 10
	Object.Value = 7
	return Object
end
for _, Class in Classes do
	-- in the join's copy, with the limit below the value
	local Early = Make(Class, "Early")
	Early.MaxValue = 5
	Early.Parent = Storage
	Make(Class, "Live").Parent = Storage
end
P.player()
P.meet("ready")
for _, Class in Classes do
	local Late = Make(Class, "Late")
	Late.MaxValue = 5
	Late.Parent = Storage
end
P.meet("late")
P.meet("watching")
for Step, Write in {
	function(Object) Object.Value = 9 end,
	function(Object) Object.Value = 99 end,
	function(Object)
		Object.MaxValue = 100
		Object.Value = 50
	end,
	function(Object)
		Object.Value = 80
		Object.MaxValue = 60
	end,
	function(Object) Object.ConstrainedValue = 55 end,
} do
	for _, Class in Classes do
		Write(Storage[Class .. "Live"])
	end
	P.meet("step" .. Step)
	P.meet("seen" .. Step)
end
P.meet("limited")
for _, Class in Classes do
	Storage[Class .. "Live"].Value = 40
end
P.meet("written")
P.meet("done")
--- client
for _, Class in Classes do
	print("in the join's copy " .. Class .. ": " .. State(Storage:WaitForChild(Class .. "Early")))
end
P.meet("ready")
P.meet("late")
for _, Class in Classes do
	print("made later " .. Class .. ": " .. State(Storage:WaitForChild(Class .. "Late")))
end
local Logs = {}
for _, Class in Classes do
	local Log, Object = {}, Storage:WaitForChild(Class .. "Live")
	Logs[Class] = Log
	Object.Changed:Connect(function(Value)
		table.insert(Log, "Changed " .. P.num(Value))
	end)
	for _, Name in { "Value", "ConstrainedValue", "MinValue", "MaxValue" } do
		Object:GetPropertyChangedSignal(Name):Connect(function()
			table.insert(Log, Name)
		end)
	end
end
P.meet("watching")
local function Show(Label)
	for _ = 1, 10 do
		task.wait()
	end
	for _, Class in Classes do
		print(Label .. " " .. Class .. ": " .. State(Storage[Class .. "Live"]) .. " | " .. table.concat(Logs[Class], ", "))
		table.clear(Logs[Class])
	end
end
for Step = 1, 5 do
	P.meet("step" .. Step)
	Show("step " .. Step)
	P.meet("seen" .. Step)
end
-- the client's own limits, then a replicated value past them, then a write of the client's
for _, Class in Classes do
	Storage[Class .. "Live"].MaxValue = 20
end
Show("the client's own maximum")
P.meet("limited")
P.meet("written")
Show("a replicated value past it")
for _, Class in Classes do
	Storage[Class .. "Live"].Value = 33
end
Show("the client's own write")
P.meet("done")
