-- parity: r-interface-time=40
-- Transition timing past style_motion: a zero time with a delay, a negative delay (with and without time, reversed part way),
-- a change while the delay runs (to another value, back to the start), every easing style and direction against TweenService's
-- GetValue, and the signals of a pseudo-instance's transition. Printed: where each case ends, and on a client every frame's
-- GetStyled from the frame after the change (a server's frames are not 1/60 s apart). A client's frames are 1/60 s apart to
-- within a few microseconds, which moves a value of 0 to 100 by up to 0.003 (and Circular InOut's at its middle by 0.3): values
-- print to one decimal, an easing is checked against GetValue to 0.6, and a transition's last step (the 13th or 14th frame) is
-- left out of the signal counts.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local LP = Players.LocalPlayer
local Root = if LP then LP:WaitForChild("PlayerGui") else workspace
local Gui = Instance.new("ScreenGui")
Gui.Name = "G"
local Sheet = Instance.new("StyleSheet")
Sheet.Parent = Gui
local Link = Instance.new("StyleLink")
Link.StyleSheet = Sheet
Link.Parent = Gui
local Sentinel = Instance.new("Frame")
Sentinel.Name = "Sentinel"
Sentinel.Parent = Gui
local SentinelSheet = Instance.new("StyleSheet")
SentinelSheet.Parent = Sentinel
local SentinelLink = Instance.new("StyleLink")
SentinelLink.StyleSheet = SentinelSheet
SentinelLink.Parent = Sentinel
local SentinelRule = Instance.new("StyleRule")
SentinelRule.Selector = "#Sentinel"
SentinelRule.Parent = SentinelSheet
local Tick = 0
local function Settle()
	Tick += 1
	SentinelRule:SetProperty("LayoutOrder", Tick)
	local Frames = 0
	repeat
		task.wait()
		Frames += 1
	until Sentinel:GetStyled("LayoutOrder") == Tick or Frames > 30
end
local F = Instance.new("Frame")
F.Name = "F"
F.Parent = Gui
Gui.Parent = Root
local T = Instance.new("StyleRule")
T.Selector = "#F"
T:SetProperty("Rotation", 0)
T.Parent = Sheet
Settle()
local function Rotation()
	return F:GetStyled("Rotation")
end
local function Text(Value)
	return if type(Value) == "number" then string.format("%.1f", Value) else tostring(Value)
end
-- Change(), then Count frames of Read(): where it ends, and on a client every frame's value
local function Samples(Label, Change, Count, Read)
	Read = Read or Rotation
	Change()
	local Values = {}
	for Index = 1, Count do
		task.wait()
		Values[Index] = Text(Read())
	end
	print(Label, "ends", Values[#Values])
	if LP then
		print("  " .. Label, table.concat(Values, " "))
	end
end
local function Frames(N)
	for _ = 1, N do
		task.wait()
	end
end
-- puts Rotation at Value at once (no transition), settled
local function Reset(Value)
	T:SetPropertyTransition("Rotation", nil)
	T:SetProperty("Rotation", Value)
	Settle()
	Frames(2)
end
local Linear = Enum.EasingStyle.Linear
local Out = Enum.EasingDirection.Out
-- a zero time with a delay
Reset(0)
T:SetPropertyTransition("Rotation", TweenInfo.new(0, Linear, Out, 0, false, 0.1))
Samples("time 0 delay 0.1", function() T:SetProperty("Rotation", 100) end, 12)
-- negative delays
Reset(0)
T:SetPropertyTransition("Rotation", TweenInfo.new(0.2, Linear, Out, 0, false, -0.1))
Samples("time 0.2 delay -0.1", function() T:SetProperty("Rotation", 100) end, 16)
Reset(0)
T:SetPropertyTransition("Rotation", TweenInfo.new(0, Linear, Out, 0, false, -0.1))
Samples("time 0 delay -0.1", function() T:SetProperty("Rotation", 100) end, 4)
Reset(0)
T:SetPropertyTransition("Rotation", TweenInfo.new(0.2, Linear, Out, 0, false, -0.3))
Samples("time 0.2 delay -0.3", function() T:SetProperty("Rotation", 100) end, 16)
Reset(0)
T:SetPropertyTransition("Rotation", TweenInfo.new(0.2, Linear, Out, 0, false, -0.1))
Samples("time 0.2 delay -0.1 reversed after 3 frames", function()
	T:SetProperty("Rotation", 100)
	Frames(3)
	T:SetProperty("Rotation", 0)
end, 16)
-- a change while the delay runs
Reset(0)
T:SetPropertyTransition("Rotation", TweenInfo.new(0.2, Linear, Out, 0, false, 0.1))
Samples("delay 0.1 retargeted to 50 after 3 frames", function()
	T:SetProperty("Rotation", 100)
	Frames(3)
	T:SetProperty("Rotation", 50)
end, 22)
Reset(0)
T:SetPropertyTransition("Rotation", TweenInfo.new(0.2, Linear, Out, 0, false, 0.1))
Samples("delay 0.1 back to the start after 3 frames", function()
	T:SetProperty("Rotation", 100)
	Frames(3)
	T:SetProperty("Rotation", 0)
end, 22)
Reset(0)
T:SetPropertyTransition("Rotation", TweenInfo.new(0.2, Linear, Out, 0, false, 0.1))
Samples("delay 0.1 back to the start after 9 frames", function()
	T:SetProperty("Rotation", 100)
	Frames(9)
	T:SetProperty("Rotation", 0)
end, 22)
-- every easing style and direction, 0 to 100 over 0.2 s, against TweenService:GetValue at each sixtieth
for _, Style in Enum.EasingStyle:GetEnumItems() do
	for _, Direction in Enum.EasingDirection:GetEnumItems() do
		local Label = Style.Name .. " " .. Direction.Name
		local Made, Info = pcall(TweenInfo.new, 0.2, Style, Direction)
		if not Made then
			print(Label, "TweenInfo.new", P.err(Info))
			continue
		end
		Reset(0)
		T:SetPropertyTransition("Rotation", Info)
		T:SetProperty("Rotation", 100)
		local Off = {}
		for Index = 1, 13 do
			task.wait()
			-- (the frame after the change reads the start: its k-th frame is (k - 1) sixtieths in)
			local Want = 100 * TweenService:GetValue((Index - 1) / 12, Style, Direction)
			local Got = Rotation()
			if math.abs(Got - Want) > 0.6 then
				table.insert(Off, string.format("frame %d %.1f for %.1f", Index, Got, Want))
			end
		end
		Frames(2)
		print(Label, "ends", Text(Rotation()))
		if LP then
			print("  " .. Label, if #Off == 0 then "follows GetValue each frame" else table.concat(Off, ", "))
		end
	end
end
-- a pseudo-instance's transition: its parent's StyledPropertiesChanged and its signals, each frame
local Corner = Instance.new("StyleRule")
Corner.Selector = "#F::UICorner"
Corner:SetProperty("CornerRadius", UDim.new(0, 0))
Corner:SetPropertyTransition("CornerRadius", TweenInfo.new(0.2, Linear))
Corner.Parent = Sheet
Settle()
Frames(14)
-- StyledPropertiesChanged on F each frame: one a frame while it runs (frames 1 to 12; the last step is the 13th or the 14th) and
-- none from the 15th
local function Signals(Label, Change, Read)
	local Count = 0
	local Connection = F.StyledPropertiesChanged:Connect(function()
		Count += 1
	end)
	local Rotations = 0
	local RotationSignal = F:GetStyledPropertyChangedSignal("Rotation"):Connect(function()
		Rotations += 1
	end)
	Change()
	local Per, Values = {}, {}
	for Index = 1, 20 do
		local Before = Count
		task.wait()
		Per[Index] = Count - Before
		Values[Index] = Text(Read())
	end
	Connection:Disconnect()
	RotationSignal:Disconnect()
	print(Label, "ends", Values[20])
	if LP then
		local Running, After = {}, {}
		for Index = 1, 12 do
			table.insert(Running, Per[Index])
		end
		for Index = 15, 20 do
			table.insert(After, Per[Index])
		end
		print("  " .. Label, table.concat(Values, " ", 1, 14))
		print("  " .. Label, "StyledPropertiesChanged frames 1-12", table.concat(Running, " "), "| frames 15-20", table.concat(After, " "),
			"| Rotation's signal", if Rotations > 2 then "each frame" else tostring(Rotations))
	end
end
Signals("a pseudo-instance's CornerRadius", function() Corner:SetProperty("CornerRadius", UDim.new(0, 12)) end, function()
	local Ok, Value = pcall(function() return F:GetStyled("CornerRadius", "::UICorner") end)
	return if Ok then Value.Offset else "error"
end)
-- the instance's own transition, as a control
Reset(0)
T:SetPropertyTransition("Rotation", TweenInfo.new(0.2, Linear))
Signals("F's own Rotation", function() T:SetProperty("Rotation", 100) end, Rotation)
Gui:Destroy()
