-- Two handlers that fight over one property (one turns it off whenever it is on, the other on whenever it is off), and the
-- deferred runs of a property's signals that a frame's writes give: how many runs each fight takes, frame by frame, what each
-- run reads, and what is logged. Every case stops writing after 2,000 runs, so a fight that would not end on its own ends.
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
local LIMIT = 2000
local function Case(Label, Build)
	P.sync()
	table.clear(Seen)
	local Runs, Order, PerFrame = 0, {}, {}
	local Start = Frame
	-- a run of handler `Name` that read `Value`: true while the case may still write
	local function Ran(Name, Value)
		Runs += 1
		local At = Frame - Start
		PerFrame[At] = (PerFrame[At] or 0) + 1
		if #Order < 24 then
			table.insert(Order, Name .. ":" .. tostring(Value))
		end
		return Runs < LIMIT
	end
	local Ok, Problem = pcall(Build, Ran)
	for _ = 1, 4 do
		task.wait()
	end
	local Frames = {}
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
	print(Label .. " order: " .. table.concat(Order, " "))
	print(Label .. " logged: [" .. table.concat(Logged, " | ") .. "]")
end

-- Two handlers of one GetPropertyChangedSignal, the hider first
Case("property-signal", function(Ran)
	local Gui = Instance.new("ScreenGui")
	Gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if Ran("hide", Gui.Enabled) and Gui.Enabled then
			Gui.Enabled = false
		end
	end)
	Gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if Ran("show", Gui.Enabled) and not Gui.Enabled then
			Gui.Enabled = true
		end
	end)
	Gui.Enabled = false
end)

-- The shower first
Case("property-signal-shower-first", function(Ran)
	local Gui = Instance.new("ScreenGui")
	Gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if Ran("show", Gui.Enabled) and not Gui.Enabled then
			Gui.Enabled = true
		end
	end)
	Gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if Ran("hide", Gui.Enabled) and Gui.Enabled then
			Gui.Enabled = false
		end
	end)
	Gui.Enabled = false
end)

-- Both on Changed
Case("changed", function(Ran)
	local Gui = Instance.new("ScreenGui")
	Gui.Changed:Connect(function(Name)
		if Name == "Enabled" and Ran("hide", Gui.Enabled) and Gui.Enabled then
			Gui.Enabled = false
		end
	end)
	Gui.Changed:Connect(function(Name)
		if Name == "Enabled" and Ran("show", Gui.Enabled) and not Gui.Enabled then
			Gui.Enabled = true
		end
	end)
	Gui.Enabled = false
end)

-- One on each signal
Case("changed-and-property", function(Ran)
	local Gui = Instance.new("ScreenGui")
	Gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if Ran("hide", Gui.Enabled) and Gui.Enabled then
			Gui.Enabled = false
		end
	end)
	Gui.Changed:Connect(function(Name)
		if Name == "Enabled" and Ran("show", Gui.Enabled) and not Gui.Enabled then
			Gui.Enabled = true
		end
	end)
	Gui.Enabled = false
end)

-- A value object's Changed (its value passed)
Case("value-changed", function(Ran)
	local Value = Instance.new("BoolValue")
	Value.Changed:Connect(function(New)
		if Ran("hide", New) and Value.Value then
			Value.Value = false
		end
	end)
	Value.Changed:Connect(function(New)
		if Ran("show", New) and not Value.Value then
			Value.Value = true
		end
	end)
	Value.Value = true
end)

-- One handler that turns the property over at each run: a chain
Case("flip-chain", function(Ran)
	local Gui = Instance.new("ScreenGui")
	Gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		if Ran("flip", Gui.Enabled) then
			Gui.Enabled = not Gui.Enabled
		end
	end)
	Gui.Enabled = false
end)

-- Three writes in a row before the handlers run, the last one back to the first value
Case("three-writes", function(Ran)
	local Gui = Instance.new("ScreenGui")
	Gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		Ran("seen", Gui.Enabled)
	end)
	Gui.Enabled = false
	Gui.Enabled = true
	Gui.Enabled = false
end)

-- A write and its revert
Case("write-revert", function(Ran)
	local Gui = Instance.new("ScreenGui")
	Gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		Ran("seen", Gui.Enabled)
	end)
	Gui.Enabled = false
	Gui.Enabled = true
end)

-- A handler that writes twice while another handler's run of the same change is still queued
Case("write-while-queued", function(Ran)
	local Gui = Instance.new("ScreenGui")
	local First = true
	Gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		Ran("writer", Gui.Enabled)
		if First then
			First = false
			Gui.Enabled = true
			Gui.Enabled = false
		end
	end)
	Gui:GetPropertyChangedSignal("Enabled"):Connect(function()
		Ran("reader", Gui.Enabled)
	end)
	Gui.Enabled = false
end)

-- Two value objects whose handlers write each other's: does a change queued for one handler come through again while it waits?
Case("cross-values", function(Ran)
	local A, B = Instance.new("IntValue"), Instance.new("IntValue")
	A.Changed:Connect(function(New)
		if Ran("a", New) then
			B.Value += 1
		end
	end)
	B.Changed:Connect(function(New)
		if Ran("b", New) then
			A.Value += 1
			A.Value += 1
		end
	end)
	A.Value = 1
end)
