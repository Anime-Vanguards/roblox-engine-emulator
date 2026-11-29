-- The order of a value object's events when its Value changes: the property's own signal before Changed for the numbers and the
-- ObjectValue, after it for the rest; `changed` is Changed under another name, the handlers of both in one list, the last
-- connected first. Another property's change fires neither.
local Cases = {
	{ "IntValue", 1 }, { "NumberValue", 1.5 }, { "BoolValue", true }, { "StringValue", "x" }, { "ObjectValue", workspace },
	{ "Color3Value", Color3.new(1, 0, 0) }, { "Vector3Value", Vector3.new(1, 2, 3) }, { "CFrameValue", CFrame.new(1, 2, 3) },
	{ "BrickColorValue", BrickColor.new("Bright red") }, { "RayValue", Ray.new(Vector3.one, Vector3.yAxis) },
	{ "IntConstrainedValue", 1 }, { "DoubleConstrainedValue", 0.5 },
}
for _, Case in Cases do
	local Object = Instance.new(Case[1])
	local Log = {}
	local function On(Name, Signal)
		Signal:Connect(function()
			table.insert(Log, Name)
		end)
	end
	On("C1", Object.Changed)
	On("c1", Object.changed)
	On("P1", Object:GetPropertyChangedSignal("Value"))
	On("C2", Object.Changed)
	On("c2", Object.changed)
	On("P2", Object:GetPropertyChangedSignal("Value"))
	local Once = 0
	Object.changed:Once(function()
		Once += 1
	end)
	task.spawn(function()
		Object.changed:Wait()
		table.insert(Log, "waited")
	end)
	Object.Value = Case[2]
	task.wait()
	local First = table.concat(Log, " ")
	table.clear(Log)
	Object.Name = "Other"
	task.wait()
	print(Case[1] .. ": " .. First .. " | once " .. Once .. " | renamed: " .. table.concat(Log, " ") .. " | " .. tostring(Object.Changed == Object.changed))
end
-- one alone
local Lone = Instance.new("IntValue")
local Seen = {}
local Connection = (Lone :: any).changed:Connect(function(Value)
	table.insert(Seen, Value)
end)
Lone.Value = 4
task.wait()
Connection:Disconnect()
Lone.Value = 5
task.wait()
print("changed alone " .. table.concat(Seen, " ") .. " " .. tostring(Connection.Connected))
