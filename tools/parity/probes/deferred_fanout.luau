-- How much deferred work a client queues before it stops a fan-out: BindableEvents whose handler fires them several times (each
-- run passes its depth on), wide bursts of fires and task.defer calls from a script and from a handler, two fan-outs at once,
-- and fan-outs before and after a plain chain. Each line gives the runs at each depth and what is logged; every case stops
-- firing after 5,000 runs.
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
local function Case(Label, Build)
	P.sync()
	table.clear(Seen)
	local Runs, ByDepth, Deepest = 0, {}, 0
	local Start = Frame
	local PerFrame = {}
	local function Ran(Depth)
		Runs += 1
		ByDepth[Depth] = (ByDepth[Depth] or 0) + 1
		Deepest = math.max(Deepest, Depth)
		local At = Frame - Start
		PerFrame[At] = (PerFrame[At] or 0) + 1
		return Runs < LIMIT
	end
	local Ok, Problem = pcall(Build, Ran)
	for _ = 1, 4 do
		task.wait()
	end
	local Depths, Frames = {}, {}
	for Depth = 0, Deepest do
		if ByDepth[Depth] then
			table.insert(Depths, "d" .. Depth .. "=" .. ByDepth[Depth])
		end
	end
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
	print(Label .. ": runs " .. Runs .. " frames " .. table.concat(Frames, " ") .. (if Ok then "" else " error " .. P.err(Problem)))
	print(Label .. " depths: " .. table.concat(Depths, " "))
	print(Label .. " logged: [" .. table.concat(Logged, " | ") .. "]")
end

-- One handler that fires its event `Width` times at each run, while `Wide(Depth)` says so (else once)
local function FanOut(Width, Wide)
	return function(Ran)
		local Event = Instance.new("BindableEvent")
		Event.Event:Connect(function(Depth)
			if Ran(Depth) then
				for _ = 1, if Wide(Depth) then Width else 1 do
					Event:Fire(Depth + 1)
				end
			end
		end)
		Event:Fire(1)
	end
end
local function Always()
	return true
end
Case("fan3", FanOut(3, Always))
Case("fan4", FanOut(4, Always))
Case("fan2-three-levels-then-chain", FanOut(2, function(Depth)
	return Depth <= 3
end))
Case("chain-twenty-then-fan2", FanOut(2, function(Depth)
	return Depth > 20
end))

-- A script's burst of fires (one handler that fires nothing)
for _, Count in { 1000, 1024, 1025, 2000 } do
	Case("script-burst-" .. Count, function(Ran)
		local Event = Instance.new("BindableEvent")
		Event.Event:Connect(function(Depth)
			Ran(Depth)
		end)
		for _ = 1, Count do
			Event:Fire(1)
		end
	end)
end

-- A handler's burst of fires
for _, Count in { 500, 1000, 1023, 1024, 2000 } do
	Case("handler-burst-" .. Count, function(Ran)
		local Event = Instance.new("BindableEvent")
		local Kick = Instance.new("BindableEvent")
		Event.Event:Connect(function(Depth)
			Ran(Depth)
		end)
		Kick.Event:Connect(function()
			Ran(1)
			for _ = 1, Count do
				Event:Fire(2)
			end
		end)
		Kick:Fire()
	end)
end

-- A script's and a handler's burst of task.defer
Case("script-defers-2000", function(Ran)
	for _ = 1, 2000 do
		task.defer(Ran, 1)
	end
end)
Case("handler-defers-2000", function(Ran)
	local Kick = Instance.new("BindableEvent")
	Kick.Event:Connect(function()
		Ran(1)
		for _ = 1, 2000 do
			task.defer(Ran, 2)
		end
	end)
	Kick:Fire()
end)

-- Two doubling fan-outs at once, on two events
Case("two-fan2-at-once", function(Ran)
	for _ = 1, 2 do
		local Event = Instance.new("BindableEvent")
		Event.Event:Connect(function(Depth)
			if Ran(Depth) then
				Event:Fire(Depth + 1)
				Event:Fire(Depth + 1)
			end
		end)
		Event:Fire(1)
	end
end)
