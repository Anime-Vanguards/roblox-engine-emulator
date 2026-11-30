-- When styles take effect and which signals say so. Styles resolve in one pass a frame: on a client before the frame's
-- PreRender, on a server after the frame's task.wait resumptions and before deferred threads and Heartbeat. A change of a
-- rule, a selector, a token, a tag, a name, the tree, a link or a state is seen at the next pass; GetStyled never resolves
-- early. The pass fires StyledPropertiesChanged on each instance it restyled (even when no value changed) and
-- GetStyledPropertyChangedSignal(p) for each styled value that changed; neither fires Changed or GetPropertyChangedSignal.
-- A direct write, or ResetPropertyToDefault, changes what GetStyled reads at once and fires only Changed and the property's
-- signal. Each line: frames since the change ("+n", counted at the frame's first event: PreRender on a client, PreAnimation
-- on a server), where it was seen, and the value GetStyled read when it changed.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local LP = Players.LocalPlayer
local Root = if LP then LP:WaitForChild("PlayerGui") else workspace
local Gui = Instance.new("ScreenGui")
Gui.Name = "G"
local F = Instance.new("Frame")
F.Name = "F"
F.Parent = Gui
local Sheet = Instance.new("StyleSheet")
Sheet.Parent = Gui
local Link = Instance.new("StyleLink")
Link.StyleSheet = Sheet
Link.Parent = Gui
local Rule = Instance.new("StyleRule")
Rule.Selector = "#F"
Rule:SetProperty("BackgroundTransparency", 0.5)
Rule.Parent = Sheet
Gui.Parent = Root
for _ = 1, 4 do
	task.wait()
end
local Log = {}
local Frame = 0
local Watching = false
local Last
local function Value()
	return P.num(F:GetStyled("BackgroundTransparency"))
end
local function Note(Where)
	if Watching then
		local Now = Value()
		if Now ~= Last then
			table.insert(Log, string.format("f%d %s %s", Frame, Where, Now))
			Last = Now
		end
	end
end
local Connections = {}
local First = if LP then "PreRender" else "PreAnimation"
table.insert(Connections, RunService[First]:Connect(function()
	Frame += 1
	Note(First)
end))
for _, Name in { "PreAnimation", "PreSimulation", "PostSimulation", "Heartbeat" } do
	if Name ~= First then
		table.insert(Connections, RunService[Name]:Connect(function() Note(Name) end))
	end
end
local function Signal(Text)
	if Watching then
		table.insert(Log, string.format("f%d %s", Frame, Text))
	end
end
table.insert(Connections, F.Changed:Connect(function(Name) Signal("Changed " .. Name) end))
table.insert(Connections, F:GetPropertyChangedSignal("BackgroundTransparency"):Connect(function() Signal("PropertyChangedSignal") end))
for _, Name in { "BackgroundTransparency", "BorderSizePixel", "Visible" } do
	table.insert(Connections, F:GetStyledPropertyChangedSignal(Name):Connect(function() Signal("StyledPropertyChangedSignal " .. Name .. " " .. Value()) end))
end
table.insert(Connections, F.StyledPropertiesChanged:Connect(function() Signal("StyledPropertiesChanged") end))
table.insert(Connections, Sheet.StyleRulesChanged:Connect(function() Signal("StyleRulesChanged") end))
local function Run(Label, Change, Frames)
	table.clear(Log)
	Last = Value()
	Watching = true
	local Start = Frame
	Change()
	Note("after the change")
	task.defer(function() Note("deferred") end)
	for _ = 1, Frames or 3 do
		task.wait()
		Note("wait")
	end
	Watching = false
	print("== " .. Label)
	for _, Line in Log do
		local N, Rest = string.match(Line, "^f(%d+) (.*)$")
		print("  +" .. (tonumber(N) - Start) .. " " .. Rest)
	end
end
-- changes made in a task.wait resumption
Run("rule value", function() Rule:SetProperty("BackgroundTransparency", 0.25) end)
Run("the same value", function() Rule:SetProperty("BackgroundTransparency", 0.25) end)
Run("another property, unstyled before", function() Rule:SetProperty("BorderSizePixel", 3) end)
Run("selector off", function() Rule.Selector = "#Nope" end)
Run("selector on", function() Rule.Selector = "#F" end)
Run("token", function()
	Sheet:SetAttribute("T", 0.75)
	Rule:SetProperty("BackgroundTransparency", "$T")
end)
Run("token value", function() Sheet:SetAttribute("T", 0.125) end)
Run("direct write", function() F.BackgroundTransparency = 0.9 end)
Run("direct write of the styled value", function() F.BackgroundTransparency = 0.125 end)
Run("reset", function() F:ResetPropertyToDefault("BackgroundTransparency") end)
Run("tag selector", function() Rule.Selector = ".On" end)
Run("tag added", function() F:AddTag("On") end)
Run("tag removed", function() CollectionService:RemoveTag(F, "On") end)
Run("name selector and rename", function()
	Rule.Selector = "#G2"
	F.Name = "G2"
end)
Run("renamed back", function() F.Name = "F" end)
Rule.Selector = "#F"
task.wait()
task.wait()
Run("unparented", function() F.Parent = nil end)
Run("parented again", function() F.Parent = Gui end)
Run("link's sheet removed", function() Link.StyleSheet = nil end)
Run("link's sheet set", function() Link.StyleSheet = Sheet end)
Run("rule unparented", function() Rule.Parent = nil end)
Run("rule parented again", function() Rule.Parent = Sheet end)
Run("NonInteractable selector, Interactable false", function()
	Rule.Selector = "#F:NonInteractable"
	F.Interactable = false
end)
Run("Interactable true", function() F.Interactable = true end)
Rule.Selector = "#F"
task.wait()
task.wait()
-- a change made at other points of a frame: where it is first seen
local function At(Event, Make)
	local Done = false
	local Connection
	Connection = RunService[Event]:Connect(function()
		Connection:Disconnect()
		table.clear(Log)
		Last = Value()
		Watching = true
		local Start = Frame
		Make()
		Note("after the change")
		task.spawn(function()
			for _ = 1, 3 do
				task.wait()
			end
			Watching = false
			print("== a change in " .. Event)
			for _, Line in Log do
				local N, Rest = string.match(Line, "^f(%d+) (.*)$")
				print("  +" .. (tonumber(N) - Start) .. " " .. Rest)
			end
			Done = true
		end)
	end)
	repeat
		task.wait()
	until Done
end
local Next = 0.3
local function Bump()
	Next += 0.01
	Rule:SetProperty("BackgroundTransparency", Next)
end
for _, Event in { "Heartbeat", "PreSimulation", "PostSimulation", "PreAnimation" } do
	At(Event, Bump)
end
if LP then
	At("PreRender", Bump)
end
-- a change made in a task.delay(0) callback and in a deferred thread of a wait resumption
do
	table.clear(Log)
	Last = Value()
	Watching = true
	local Start = Frame
	task.delay(0, function()
		Bump()
		Note("in the delay callback")
	end)
	for _ = 1, 3 do
		task.wait()
	end
	Watching = false
	print("== a change in a task.delay(0) callback")
	for _, Line in Log do
		local N, Rest = string.match(Line, "^f(%d+) (.*)$")
		print("  +" .. (tonumber(N) - Start) .. " " .. Rest)
	end
end
-- GetStyled does not resolve early
Bump()
local A = Value()
local B = Value()
task.wait()
print("reads before the pass", A == B, "| after it", Value() ~= A)
for _, C in Connections do
	C:Disconnect()
end
Gui:Destroy()
