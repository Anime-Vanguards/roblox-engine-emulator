-- How many values a C function may put on the stack (Luau's LUAI_MAXCSTACK, 8000 slots of which the call's own arguments
-- take some): table.unpack, string.byte, utf8.codepoint, select, string.char, table.pack, varargs through a Luau and a C
-- function, coroutine.resume, coroutine.wrap and coroutine.yield, xpcall, and the task library's arguments, each at counts
-- around the edge.
-- A line: what was called, the count, then "ok <values it gave>" or "err <message>".
P.sync()

local Big = table.create(9000, 0)
local Text = string.rep("a", 9000)
local Counts = { 7996, 7997, 7998, 7999, 8000, 8001 }
local Tables = {}
for _, Count in Counts do
	Tables[Count] = table.create(Count, 0)
end

-- n zeros, through Luau calls alone (no C function's limit): ten more each call past what table.unpack gives
local function Values(Count)
	if Count <= 7000 then
		return table.unpack(Big, 1, Count)
	end
	return 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, Values(Count - 10)
end

local function Pass(...)
	return ...
end

local function Report(Label, Count, Ok, Result)
	if Ok then
		print(`{Label} {Count} | ok {Result}`)
	else
		print(`{Label} {Count} | err {P.err(Result)}`)
	end
end

local function Each(Label, Function)
	for _, Count in Counts do
		Report(Label, Count, pcall(Function, Count))
	end
end

-- table.unpack: one argument (the builtin's fast path), a range (three arguments), through pcall (the C function itself)
Each("unpack-one", function(Count) return select("#", table.unpack(Tables[Count])) end)
Each("unpack-range", function(Count) return select("#", table.unpack(Big, 1, Count)) end)
Each("unpack-pcall", function(Count)
	local Results = table.pack(pcall(table.unpack, Tables[Count]))
	return if Results[1] then Results.n - 1 else error(Results[2], 0)
end)
Each("unpack-pack", function(Count) return table.pack(table.unpack(Tables[Count])).n end)

-- string.byte and utf8.codepoint over a slice: three arguments, and the whole of a string of that length
Each("byte-range", function(Count) return select("#", string.byte(Text, 1, Count)) end)
Each("byte-all", function(Count) return select("#", string.rep("a", Count):byte(1, -1)) end)
Each("codepoint-range", function(Count) return select("#", utf8.codepoint(Text, 1, Count)) end)

-- a C function given that many arguments (built in Luau): select returns them, string.char reads them
Each("select-args", function(Count) return select("#", select(1, Values(Count))) end)
Each("char-args", function(Count) return #string.char(Values(Count)) end)

-- varargs through a Luau function and through C functions (pcall, coroutine.wrap)
Each("pass-luau", function(Count) return select("#", Pass(Values(Count))) end)
Each("pass-pcall", function(Count) return select("#", pcall(Pass, Values(Count))) - 1 end)
Each("pass-wrap", function(Count) return select("#", coroutine.wrap(Pass)(Values(Count))) end)

-- coroutine.resume: arguments into a new coroutine, results out of it, values it yields, values resumed into a yield
Each("resume-args", function(Count)
	local Results = table.pack(coroutine.resume(coroutine.create(function(...) return select("#", ...) end), Values(Count)))
	return if Results[1] then Results[2] else error(Results[2], 0)
end)
Each("resume-results", function(Count)
	local Results = table.pack(coroutine.resume(coroutine.create(function() return Values(Count) end)))
	return if Results[1] then Results.n - 1 else error(Results[2], 0)
end)
Each("resume-yield", function(Count)
	local Results = table.pack(coroutine.resume(coroutine.create(function() coroutine.yield(Values(Count)) end)))
	return if Results[1] then Results.n - 1 else error(Results[2], 0)
end)
Each("resume-into-yield", function(Count)
	local Thread = coroutine.create(function() return select("#", coroutine.yield()) end)
	coroutine.resume(Thread)
	local Results = table.pack(coroutine.resume(Thread, Values(Count)))
	return if Results[1] then Results[2] else error(Results[2], 0)
end)
Each("wrap-yield", function(Count)
	return select("#", coroutine.wrap(function() coroutine.yield(Values(Count)) end)())
end)

Each("xpcall-args", function(Count) return select("#", xpcall(Pass, warn, Values(Count))) - 1 end)

-- the task library's arguments for a thread: a function's new thread (which holds the function), a thread made with
-- coroutine.create, one waiting in a yield (which holds nothing), and the deferred and delayed calls
local RunService = game:GetService("RunService")
Each("spawn-args", function(Count)
	local Got = -1
	task.spawn(function(...) Got = select("#", ...) end, Values(Count))
	return Got
end)
Each("spawn-thread", function(Count)
	local Got = -1
	task.spawn(coroutine.create(function(...) Got = select("#", ...) end), Values(Count))
	return Got
end)
Each("spawn-yielded", function(Count)
	local Got = -1
	local Thread = coroutine.create(function() Got = select("#", coroutine.yield()) end)
	coroutine.resume(Thread)
	task.spawn(Thread, Values(Count))
	return Got
end)
Each("defer-args", function(Count)
	local Got = -1
	task.defer(function(...) Got = select("#", ...) end, Values(Count))
	RunService.Heartbeat:Wait()
	RunService.Heartbeat:Wait()
	return Got
end)
Each("delay-args", function(Count)
	local Got = -1
	task.delay(0, function(...) Got = select("#", ...) end, Values(Count))
	RunService.Heartbeat:Wait()
	RunService.Heartbeat:Wait()
	return Got
end)
