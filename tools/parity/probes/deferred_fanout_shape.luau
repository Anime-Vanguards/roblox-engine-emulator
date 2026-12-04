-- Where a client stops a fan-out of deferred events, by its shape: a BindableEvent whose handler fires it K times at each run,
-- started by M fires from a script; the same with the fan-out made by K handlers that each fire once; fan-outs whose width
-- changes from one depth to the next. Each line gives the runs at each depth; every case stops firing after 6,000 runs.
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
local LIMIT = 6000
local function Case(Label, Build)
	P.sync()
	table.clear(Seen)
	local Runs, ByDepth, Deepest = 0, {}, 0
	local function Ran(Depth)
		Runs += 1
		ByDepth[Depth] = (ByDepth[Depth] or 0) + 1
		Deepest = math.max(Deepest, Depth)
		return Runs < LIMIT
	end
	local Ok, Problem = pcall(Build, Ran)
	for _ = 1, 3 do
		task.wait()
	end
	local Depths = {}
	for Depth = 0, Deepest do
		if ByDepth[Depth] then
			table.insert(Depths, ByDepth[Depth])
		end
	end
	local Logged = 0
	for _, Count in Seen do
		Logged += Count
	end
	print(Label .. ": runs " .. Runs .. " depths " .. table.concat(Depths, ",") .. " logged " .. Logged .. (if Ok then "" else " error " .. P.err(Problem)))
end

-- One handler firing its event Width(Depth) times at each run, started by Roots fires
local function Fan(Roots, Width)
	return function(Ran)
		local Event = Instance.new("BindableEvent")
		Event.Event:Connect(function(Depth)
			if Ran(Depth) then
				for _ = 1, Width(Depth) do
					Event:Fire(Depth + 1)
				end
			end
		end)
		for _ = 1, Roots do
			Event:Fire(1)
		end
	end
end
-- Handlers handlers on one event, each firing it once at each run
local function Handlers(Roots, Count)
	return function(Ran)
		local Event = Instance.new("BindableEvent")
		for _ = 1, Count do
			Event.Event:Connect(function(Depth)
				if Ran(Depth) then
					Event:Fire(Depth + 1)
				end
			end)
		end
		for _ = 1, Roots do
			Event:Fire(1)
		end
	end
end
local function Fixed(Width)
	return function()
		return Width
	end
end

for _, Width in { 2, 3, 4, 6, 8 } do
	for _, Roots in { 1, 5, 40, 300 } do
		Case(("fan%d-roots%d"):format(Width, Roots), Fan(Roots, Fixed(Width)))
	end
end
for _, Count in { 2, 3, 4 } do
	for _, Roots in { 1, 40 } do
		Case(("handlers%d-roots%d"):format(Count, Roots), Handlers(Roots, Count))
	end
end
-- Widths that change with depth
Case("fan1-then-4-alternating", Fan(1, function(Depth)
	return if Depth % 2 == 0 then 4 else 1
end))
Case("fan4-then-1-alternating", Fan(1, function(Depth)
	return if Depth % 2 == 1 then 4 else 1
end))
Case("fan2-to-depth5-then-4", Fan(1, function(Depth)
	return if Depth <= 5 then 2 else 4
end))
Case("fan4-to-depth3-then-2", Fan(1, function(Depth)
	return if Depth <= 3 then 4 else 2
end))
Case("fan2-to-depth8-then-1", Fan(1, function(Depth)
	return if Depth <= 8 then 2 else 1
end))
Case("fan8-to-depth3-then-1", Fan(1, function(Depth)
	return if Depth <= 3 then 8 else 1
end))
