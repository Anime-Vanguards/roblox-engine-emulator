-- IntConstrainedValue and DoubleConstrainedValue: a write of Value, or of ConstrainedValue (the same value under another name),
-- is cast, then kept within MinValue and MaxValue as they are at the write, the minimum first; changing a limit moves no value;
-- what a write left as it was is not stored and fires nothing; what the copies, the resets and the tweens keep.
local Names = { "MinValue", "MaxValue", "Value", "ConstrainedValue" }
local function State(Object)
	local Out = {}
	for _, Name in Names do
		table.insert(Out, P.num(Object[Name]))
	end
	return table.concat(Out, " ")
end
local function Make(Class, Min, Max, Value)
	local Object = Instance.new(Class)
	Object.MinValue, Object.MaxValue = Min, Max
	if Value then
		Object.Value = Value
	end
	return Object
end
local Classes = { "IntConstrainedValue", "DoubleConstrainedValue" }
local NaN = 0 / 0
local Written = {
	5, 15, -5, 2.5, 3.5, 4.4, 4.6, 12.5, -0.4, -0.5, 0.5, 1e18, -1e18, 2 ^ 53, 2 ^ 63, 2 ^ 64, 1e300, -1e300, math.huge, -math.huge, NaN, -0,
	"7", "15", "x", "4.6", "0x10", " 5 ", "", true,
}
for _, Class in Classes do
	print("new " .. Class .. ": " .. State(Instance.new(Class)))
	for _, Name in { "Value", "ConstrainedValue" } do
		for _, Case in Written do
			local Object = Make(Class, 0, 10, 3)
			local Outcome = P.try(function()
				(Object :: any)[Name] = Case
			end)
			print(Class .. "." .. Name .. " = " .. typeof(Case) .. " " .. (if type(Case) == "number" then P.num(Case) else tostring(Case)) .. ": " .. Outcome .. " " .. State(Object))
		end
	end
	for _, Case in { 2.5, -0.5, -1.5, -2.5, 1.5, 0.49999999999999994, 4503599627370497.5, 1e16 + 2 } do
		print("wide " .. Class .. " " .. P.num(Case) .. ": " .. State(Make(Class, -1e17, 1e17, Case)))
	end
	for _, Name in { "MinValue", "MaxValue" } do
		for _, Case in { 5, 2.5, 3.5, -2.5, 1e300, math.huge, -math.huge, NaN, 2 ^ 63, -(2 ^ 63), 2 ^ 64, "7", "x", true } do
			local Object = Instance.new(Class)
			local Outcome = P.try(function()
				(Object :: any)[Name] = Case
			end)
			print(Class .. "." .. Name .. " = " .. (if type(Case) == "number" then P.num(Case) else tostring(Case)) .. ": " .. Outcome .. " " .. State(Object))
		end
	end
	-- NaN, crossed and signed-zero limits
	for _, Limits in { { NaN, 10 }, { 0, NaN }, { NaN, NaN }, { 0, -0 }, { -0, 0 }, { math.huge, -math.huge }, { -math.huge, math.huge }, { 50, 20 } } do
		local Out = {}
		for _, Case in { 5, -5, 15, 30, 60, NaN, -0 } do
			table.insert(Out, P.num(Make(Class, Limits[1], Limits[2], Case).Value))
		end
		print("limits " .. Class .. " " .. P.nums(Limits[1], Limits[2]) .. ": " .. table.concat(Out, " "))
	end
	-- a nil, and a value no number can be cast from
	for _, Name in { "Value", "ConstrainedValue", "MinValue" } do
		local Out = {}
		for _, Case in { "nil" :: any, {}, Vector3.one, Enum.Material.Plastic, print } do
			local Object = Make(Class, -3, 10, 3)
			table.insert(Out, P.try(function()
				(Object :: any)[Name] = if Case == "nil" then nil else Case
			end) .. " " .. P.num(Object.Value) .. "/" .. P.num(Object.MinValue))
		end
		print("cast " .. Class .. "." .. Name .. ": " .. table.concat(Out, " | "))
	end
	-- the limits moving round a value
	local Object = Make(Class, 0, 10, 15)
	print("over the maximum: " .. State(Object))
	Object.MaxValue = 100
	print("the maximum up: " .. State(Object))
	Object.Value = 50
	Object.MaxValue = 20
	print("the maximum down: " .. State(Object))
	Object.MinValue = 70
	print("the minimum above: " .. State(Object))
	Object.Value = 80
	print("written with the minimum above the maximum: " .. State(Object))
	Object.MinValue = 0
	print("the minimum down: " .. State(Object))

	-- the events, each step's after its own write
	local Watched, Log = Instance.new(Class), {}
	Watched.MaxValue = 20
	Watched.Changed:Connect(function(Value)
		table.insert(Log, "Changed " .. P.num(Value))
	end)
	for _, Name in Names do
		Watched:GetPropertyChangedSignal(Name):Connect(function()
			table.insert(Log, Name)
		end)
	end;
	(Watched :: any).changed:Connect(function(Value)
		table.insert(Log, "changed " .. P.num(Value))
	end)
	local function Step(Label, Write)
		table.clear(Log)
		Write()
		task.wait()
		print("event " .. Class .. " " .. Label .. ": " .. State(Watched) .. " | " .. table.concat(Log, ", "))
	end
	P.sync()
	for _, Case in { { "MaxValue", 10 }, { "MaxValue", 10 }, { "Value", 5 }, { "Value", 5 }, { "Value", 5.2 }, { "Value", 15 }, { "Value", 16 }, { "Value", 10 }, { "MaxValue", 100 }, { "MaxValue", 8 }, { "MinValue", 20 }, { "MinValue", 0 }, { "ConstrainedValue", 4 }, { "ConstrainedValue", 4 }, { "ConstrainedValue", 44 }, { "Value", -0 }, { "Value", 0 } } do
		Step(Case[1] .. " = " .. P.num(Case[2]), function()
			(Watched :: any)[Case[1]] = Case[2]
		end)
	end
	Step("three writes", function()
		Watched.Value = 3
		Watched.Value = 4
		Watched.Value = 3
	end)
	Step("both limits", function()
		Watched.MinValue = 5
		Watched.MaxValue = 6
	end)
	for _, Name in { "MaxValue", "Value", "ConstrainedValue", "MinValue", "Value" } do
		Step("reset " .. Name, function()
			Watched:ResetPropertyToDefault(Name)
		end)
	end

	-- the copies, the tweens, the properties' names
	local Held = Make(Class, 0, 10, 7)
	Held.MaxValue = 5
	local Copy = Held:Clone()
	local Existing = Instance.fromExisting(Held)
	print("copies " .. Class .. ": " .. State(Held) .. " | " .. State(Copy) .. " | " .. State(Existing))
	Copy.MaxValue = 100
	print("a copy's maximum up: " .. State(Copy))
	local TweenService = game:GetService("TweenService")
	for _, Name in { "Value", "ConstrainedValue" } do
		local Tweened = Make(Class, 0, 10, 1)
		local Outcome = P.try(function()
			local Tween = TweenService:Create(Tweened, TweenInfo.new(0.05), { [Name] = 20 })
			Tween:Play()
			Tween.Completed:Wait()
		end)
		print("tween " .. Class .. "." .. Name .. ": " .. Outcome .. " " .. State(Tweened))
	end
	local Fresh = Instance.new(Class)
	local function Modified()
		local Out = {}
		for _, Name in Names do
			table.insert(Out, tostring(Fresh:IsPropertyModified(Name)))
		end
		return table.concat(Out, " ")
	end
	local Out = { Modified() }
	Fresh.MaxValue = 20
	table.insert(Out, Modified())
	Fresh.Value = 5
	table.insert(Out, Modified())
	print("modified " .. Class .. ": " .. table.concat(Out, " | "))
	print("styled " .. Class .. ": " .. P.try(function()
		return P.num(Fresh:GetStyled("Value")), P.num(Fresh:GetStyled("ConstrainedValue"))
	end))
	print("value " .. Class .. ": " .. P.try(function()
		return P.num((Fresh :: any).value), P.num((Fresh :: any).constrainedValue)
	end) .. " | " .. P.try(function()
		(Fresh :: any).value = 1
	end) .. " | " .. P.try(function()
		return Fresh:GetPropertyChangedSignal("value")
	end) .. " | " .. P.try(function()
		return Fresh:IsPropertyModified("value")
	end))
end

-- what an int64 property makes of a number at the end of its range, a plain IntValue's alike
for _, Case in { 2 ^ 63, 2 ^ 63 - 1024, -(2 ^ 63), 9.3e18, 2 ^ 64, "9223372036854775807", "-9223372036854775808", "1e19" } do
	local Plain = Instance.new("IntValue")
	local Limited = Instance.new("IntConstrainedValue");
	(Plain :: any).Value = Case;
	(Limited :: any).MaxValue = Case
	print("int64 " .. (if type(Case) == "number" then P.num(Case) else Case) .. ": " .. P.nums(Plain.Value, Limited.MaxValue))
end
