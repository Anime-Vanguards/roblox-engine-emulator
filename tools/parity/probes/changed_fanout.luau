-- Deferred work that fans out: handlers whose runs each fire the signal they run for more than once between them (two handlers
-- that fight over a value, one handler that writes twice, a BindableEvent fired twice from its handler), and the same across two
-- signals. Each run knows its depth in the chain (a value's Changed passes the value, which carries it; a BindableEvent passes
-- it), so the lines give the runs at each depth, where the chain stops and what is logged. Every case stops writing after
-- 5,000 runs.
local RunService = game:GetService("RunService")
local LogService = game:GetService("LogService")
P.sync()
local Frame = 0
RunService.Heartbeat:Connect(function()
	Frame += 1
end)
local Seen = {}
LogService.MessageOut:Connect(function(Message, Kind)
	if Kind ~= Enum.MessageType.MessageOutput then
		local Line = string.gsub(string.split(Message, "\n")[1], " on line %d+ in .*$", "")
		Seen[Line] = (Seen[Line] or 0) + 1
	end
end)
local LIMIT = 5000
local SCALE = 1000000
local function Case(Label, Build)
	P.sync()
	table.clear(Seen)
	local Runs, ByDepth, ByName, Deepest = 0, {}, {}, 0
	local Start = Frame
	local PerFrame = {}
	-- a run of handler `Name` at `Depth`: true while the case may still fire
	local function Ran(Name, Depth)
		Runs += 1
		ByDepth[Depth] = (ByDepth[Depth] or 0) + 1
		ByName[Name] = (ByName[Name] or 0) + 1
		Deepest = math.max(Deepest, Depth)
		local At = Frame - Start
		PerFrame[At] = (PerFrame[At] or 0) + 1
		return Runs < LIMIT
	end
	local Ok, Problem = pcall(Build, Ran)
	for _ = 1, 4 do
		task.wait()
	end
	local Depths, Names, Frames = {}, {}, {}
	for Depth = 0, Deepest do
		if ByDepth[Depth] then
			table.insert(Depths, "d" .. Depth .. "=" .. ByDepth[Depth])
		end
	end
	for Name, Count in ByName do
		table.insert(Names, Name .. "=" .. Count)
	end
	table.sort(Names)
	for At = 0, Frame - Start do
		if PerFrame[At] then
			table.insert(Frames, At .. "=" .. PerFrame[At])
		end
	end
	local Logged = {}
	for Line, Count in Seen do
		table.insert(Logged, Line .. " x" .. Count)
	end
	table.sort(Logged)
	print(Label .. ": runs " .. Runs .. " (" .. table.concat(Names, " ") .. ") frames " .. table.concat(Frames, " ") .. (if Ok then "" else " error " .. P.err(Problem)))
	print(Label .. " depths: " .. table.concat(Depths, " "))
	print(Label .. " logged: [" .. table.concat(Logged, " | ") .. "]")
end

-- A value's number carries the depth of the write that made it (its millions) and a count below that, odd for "on"
local Count = 0
local function Encode(Depth, On)
	Count += 1
	if (Count % 2 == 1) ~= On then
		Count += 1
	end
	return Depth * SCALE + Count
end
local function DepthOf(Value)
	return Value // SCALE
end
local function IsOn(Value)
	return Value % 2 == 1
end

-- Two handlers fight over a NumberValue: one turns it off whenever it is on, the other on whenever it is off
Case("fight", function(Ran)
	local Value = Instance.new("NumberValue")
	Value.Changed:Connect(function(New)
		local Depth = DepthOf(New) + 1
		if Ran("off", Depth) and IsOn(Value.Value) then
			Value.Value = Encode(Depth, false)
		end
	end)
	Value.Changed:Connect(function(New)
		local Depth = DepthOf(New) + 1
		if Ran("on", Depth) and not IsOn(Value.Value) then
			Value.Value = Encode(Depth, true)
		end
	end)
	Value.Value = Encode(0, false)
end)

-- The same with a third handler that only reads
Case("fight-and-reader", function(Ran)
	local Value = Instance.new("NumberValue")
	Value.Changed:Connect(function(New)
		Ran("reader", DepthOf(New) + 1)
	end)
	Value.Changed:Connect(function(New)
		local Depth = DepthOf(New) + 1
		if Ran("off", Depth) and IsOn(Value.Value) then
			Value.Value = Encode(Depth, false)
		end
	end)
	Value.Changed:Connect(function(New)
		local Depth = DepthOf(New) + 1
		if Ran("on", Depth) and not IsOn(Value.Value) then
			Value.Value = Encode(Depth, true)
		end
	end)
	Value.Value = Encode(0, false)
end)

-- One handler that writes its value twice at each run
Case("one-handler-two-writes", function(Ran)
	local Value = Instance.new("NumberValue")
	Value.Changed:Connect(function(New)
		local Depth = DepthOf(New) + 1
		if Ran("twice", Depth) then
			Value.Value = Encode(Depth, true)
			Value.Value = Encode(Depth, false)
		end
	end)
	Value.Value = Encode(0, false)
end)

-- A BindableEvent whose one handler fires it twice
Case("bindable-fires-twice", function(Ran)
	local Event = Instance.new("BindableEvent")
	Event.Event:Connect(function(Depth)
		if Ran("twice", Depth + 1) then
			Event:Fire(Depth + 1)
			Event:Fire(Depth + 1)
		end
	end)
	Event:Fire(0)
end)

-- A BindableEvent with two handlers that each fire it once
Case("bindable-two-handlers", function(Ran)
	local Event = Instance.new("BindableEvent")
	for _, Name in { "a", "b" } do
		Event.Event:Connect(function(Depth)
			if Ran(Name, Depth + 1) then
				Event:Fire(Depth + 1)
			end
		end)
	end
	Event:Fire(0)
end)

-- Two values whose handlers each write the other twice
Case("two-values-twice", function(Ran)
	local A, B = Instance.new("NumberValue"), Instance.new("NumberValue")
	A.Changed:Connect(function(New)
		local Depth = DepthOf(New) + 1
		if Ran("a", Depth) then
			B.Value = Encode(Depth, true)
			B.Value = Encode(Depth, false)
		end
	end)
	B.Changed:Connect(function(New)
		local Depth = DepthOf(New) + 1
		if Ran("b", Depth) then
			A.Value = Encode(Depth, true)
			A.Value = Encode(Depth, false)
		end
	end)
	A.Value = Encode(0, false)
end)

-- Two BindableEvents, each handler firing the other twice
Case("two-bindables-twice", function(Ran)
	local A, B = Instance.new("BindableEvent"), Instance.new("BindableEvent")
	A.Event:Connect(function(Depth)
		if Ran("a", Depth + 1) then
			B:Fire(Depth + 1)
			B:Fire(Depth + 1)
		end
	end)
	B.Event:Connect(function(Depth)
		if Ran("b", Depth + 1) then
			A:Fire(Depth + 1)
			A:Fire(Depth + 1)
		end
	end)
	A:Fire(0)
end)

-- task.defer fanning out: each deferred function defers two more
Case("defer-twice", function(Ran)
	local function Step(Depth)
		if Ran("defer", Depth) then
			task.defer(Step, Depth + 1)
			task.defer(Step, Depth + 1)
		end
	end
	task.defer(Step, 1)
end)

-- A fight that starts from a deferred handler of another event (does the cut count from that event's depth?)
Case("fight-from-handler", function(Ran)
	local Value = Instance.new("NumberValue")
	local Kick = Instance.new("BindableEvent")
	Value.Changed:Connect(function(New)
		local Depth = DepthOf(New) + 1
		if Ran("off", Depth) and IsOn(Value.Value) then
			Value.Value = Encode(Depth, false)
		end
	end)
	Value.Changed:Connect(function(New)
		local Depth = DepthOf(New) + 1
		if Ran("on", Depth) and not IsOn(Value.Value) then
			Value.Value = Encode(Depth, true)
		end
	end)
	Kick.Event:Connect(function()
		Value.Value = Encode(0, false)
	end)
	Kick:Fire()
end)
