-- The edges of a client's cut of growing deferred work: fan-outs started from enough fires that the work two rounds back holds
-- 96 to 128 runs, growth by half and by a quarter at each round, a growth that pauses for a round, a jump followed by doubling,
-- and a doubling whose rounds fall in frames of their own. Each line gives the runs at each depth; every case stops firing
-- after 6,000 runs.
local RunService = game:GetService("RunService")
P.sync()
local LIMIT = 6000
local function Case(Label, Build)
	P.sync()
	local Runs, ByDepth, Deepest = 0, {}, 0
	local function Ran(Depth)
		Runs += 1
		ByDepth[Depth] = (ByDepth[Depth] or 0) + 1
		Deepest = math.max(Deepest, Depth)
		return Runs < LIMIT
	end
	local Ok, Problem = pcall(Build, Ran)
	for _ = 1, 16 do
		task.wait()
	end
	local Depths = {}
	for Depth = 0, Deepest do
		if ByDepth[Depth] then
			table.insert(Depths, ByDepth[Depth])
		end
	end
	print(Label .. ": runs " .. Runs .. " depths " .. table.concat(Depths, ",") .. (if Ok then "" else " error " .. P.err(Problem)))
end

-- One handler firing its event Width(Depth, Run) times at each run (Run: the run's number at its depth), started by Roots fires
local function Fan(Roots, Width)
	return function(Ran)
		local Event = Instance.new("BindableEvent")
		local AtDepth = {}
		Event.Event:Connect(function(Depth)
			if Ran(Depth) then
				AtDepth[Depth] = (AtDepth[Depth] or 0) + 1
				for _ = 1, Width(Depth, AtDepth[Depth]) do
					Event:Fire(Depth + 1)
				end
			end
		end)
		for _ = 1, Roots do
			Event:Fire(1)
		end
	end
end
local function Widths(List, After)
	return function(Depth)
		return List[Depth] or After
	end
end

for _, Roots in { 24, 25, 26, 28, 30, 31, 32 } do
	Case(("fan2-roots%d"):format(Roots), Fan(Roots, Widths({}, 2)))
end
-- Growth by half (every second run fires twice) and by a quarter (every fourth)
Case("grow-half-roots100", Fan(100, function(_, Run)
	return if Run % 2 == 0 then 2 else 1
end))
Case("grow-quarter-roots100", Fan(100, function(_, Run)
	return if Run % 4 == 0 then 2 else 1
end))
-- Doubling that pauses for one round, then doubles on
Case("double-pause-double", Fan(8, Widths({ 2, 2, 1, 2, 2, 2, 2, 2, 2, 2, 2 }, 1)))
Case("double-double-pause", Fan(8, Widths({ 2, 2, 2, 1, 2, 2, 2, 2, 2, 2 }, 1)))
-- A jump, then doubling
Case("x2-x2-x64-x2-x2", Fan(1, Widths({ 2, 2, 64, 2, 2, 2 }, 1)))
Case("x128-x2-x2-x2", Fan(1, Widths({ 128, 2, 2, 2, 2 }, 1)))
Case("x2-x64-x2-x2-x2", Fan(1, Widths({ 2, 64, 2, 2, 2, 2 }, 1)))
-- Doubling whose every round waits for the next frame first
Case("double-across-frames", function(Ran)
	local Event = Instance.new("BindableEvent")
	Event.Event:Connect(function(Depth)
		if Ran(Depth) and Depth < 12 then
			task.wait()
			Event:Fire(Depth + 1)
			Event:Fire(Depth + 1)
		end
	end)
	Event:Fire(1)
end)
