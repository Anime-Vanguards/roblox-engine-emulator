-- parity: context=edit capture=studio
-- Where Studio's edit session runs its style pass, as a plugin's code sees it (captured by a local plugin in a Studio edit session,
-- script identity 5, by hand: README.md). A ScreenGui in StarterGui holds a sheet whose rule styles F, and a StyleQuery on G
-- (ReducedMotionEnabled, the device's false) gates a rule for G. Each case acts once, at one point of a frame, and logs every event
-- of the three frames from the one it starts in. The points: a First binding (B1) and work it deferred (dB1), a Last binding (BL),
-- RenderStepped (RS), PreRender (PR) and work it deferred (dPR), a task.wait resumption (W), Heartbeat (HB) and work it deferred
-- (dHB). The acts: a style rule's SetProperty (F's styled value "f", its StyledPropertiesChanged "S"), a StyleQuery's condition
-- (IsActive "q", its Changed "Q", the rule it gates: G's styled value "g", its StyledPropertiesChanged "SG"), both at once, and a
-- rule value the pass cannot cast (its warning's MessageOut "Mw"). An event shows a value only when it differs from the last one
-- shown (F's and G's signals of one pass sorted). A line is the case's steps from B1, render steps from B1 and Heartbeat steps
-- from W, " | " between them; a step where nothing but the probe's own markers ran is left out, so the session's cadence
-- (Heartbeats a render step) does not show. Then a transition: whether an edit session steps it, and where it is 0.5 s on.
local RunService = game:GetService("RunService")
local LogService = game:GetService("LogService")
local StarterGui = game:GetService("StarterGui")
P.sync()

local Gui = Instance.new("ScreenGui")
Gui.Name = "StyleEditPoints"
local Sheet = Instance.new("StyleSheet")
Sheet.Parent = Gui
local Link = Instance.new("StyleLink")
Link.StyleSheet = Sheet
Link.Parent = Gui
local Rule = Instance.new("StyleRule")
Rule.Selector = "#F"
Rule:SetProperty("BackgroundTransparency", 0.1)
Rule.Parent = Sheet
local Gated = Instance.new("StyleRule")
Gated.Selector = "@Open"
Gated:SetProperty("BackgroundTransparency", 0.5)
Gated.Parent = Sheet
local F = Instance.new("Frame")
F.Name = "F"
F.Size = UDim2.fromOffset(100, 50)
F.Parent = Gui
local G = Instance.new("Frame")
G.Name = "G"
G.Size = UDim2.fromOffset(100, 50)
G.BackgroundTransparency = 0
G.Parent = Gui
local Q = Instance.new("StyleQuery")
Q.Name = "Open"
Q:SetCondition("ReducedMotionEnabled", true)
Q.Parent = G
Gui.Parent = StarterGui
-- (render steps: an edit session may run several Heartbeats between two)
local function Settle()
	for _ = 1, 4 do
		RunService.RenderStepped:Wait()
	end
	RunService.Heartbeat:Wait()
end
Settle()
print("styled at the start", string.format("f%.1f", F:GetStyled("BackgroundTransparency")), if Q.IsActive then "q+" else "q-",
	string.format("g%.1f", G:GetStyled("BackgroundTransparency")))

local Log = {}
local Watching = false
local Last = {}
local function Mark(Tag)
	if not Watching then
		return
	end
	local Now = {
		string.format("f%.1f", F:GetStyled("BackgroundTransparency")),
		if Q.IsActive then "q+" else "q-",
		string.format("g%.1f", G:GetStyled("BackgroundTransparency")),
	}
	local Text = Tag
	for Index, Value in Now do
		if Value ~= Last[Index] then
			Text ..= " " .. Value
			Last[Index] = Value
		end
	end
	table.insert(Log, Text)
end

local Pending = nil
local Act = nil
local function At(Point)
	if Pending == Point then
		Pending = nil
		Mark("act")
		Act(Point)
	end
end
local function Deferred(Tag)
	Mark("d" .. Tag)
	At("d" .. Tag)
end
local function Phase(Tag, Defers)
	return function()
		Mark(Tag)
		At(Tag)
		if Defers and Watching then
			task.defer(Deferred, Tag)
		end
	end
end

local Connections = {}
local Arm = nil
local Count = 0
local Done = false
RunService:BindToRenderStep("StyleEditFirst", Enum.RenderPriority.First.Value, function()
	if Arm then
		Pending, Arm = Arm, nil
		Watching = true
		Count = 0
	end
	if Watching then
		Count += 1
		if Count > 3 then
			Watching = false
			Pending = nil
			Done = true
			return
		end
	end
	Phase("B1", true)()
end)
RunService:BindToRenderStep("StyleEditLast", Enum.RenderPriority.Last.Value, Phase("BL", true))
table.insert(Connections, RunService.RenderStepped:Connect(Phase("RS", true)))
table.insert(Connections, RunService.PreRender:Connect(Phase("PR", true)))
table.insert(Connections, RunService.Heartbeat:Connect(Phase("HB", true)))
table.insert(Connections, F.StyledPropertiesChanged:Connect(function()
	Mark("S")
end))
table.insert(Connections, G.StyledPropertiesChanged:Connect(function()
	Mark("SG")
end))
table.insert(Connections, Q:GetPropertyChangedSignal("IsActive"):Connect(function()
	Mark("Q")
end))
table.insert(Connections, LogService.MessageOut:Connect(function(Message)
	if string.find(Message, "StyleRule", 1, true) then
		Mark("Mw")
	end
end))
local Stop = false
task.spawn(function()
	while not Stop do
		task.wait()
		Mark("W")
		At("W")
	end
end)

local Acts = {
	rule = function()
		Rule:SetProperty("BackgroundTransparency", 0.6)
	end,
	query = function()
		Q:SetCondition("ReducedMotionEnabled", false)
	end,
	both = function()
		Rule:SetProperty("BackgroundTransparency", 0.6)
		Q:SetCondition("ReducedMotionEnabled", false)
	end,
	warn = function()
		Rule:SetProperty("BackgroundColor3", "red")
	end,
}
local function Reset()
	Rule:SetProperty("BackgroundTransparency", 0.1)
	Rule:SetProperty("BackgroundColor3", nil)
	Q:SetCondition("ReducedMotionEnabled", true)
	Settle()
end

-- the case's steps, those where only the markers ran left out
local Plain = {}
for _, Tag in { "B1", "BL", "dB1", "dBL", "RS", "PR", "dRS", "dPR", "W", "HB", "dHB" } do
	Plain[Tag] = true
end
local function Steps(Entries)
	local All = {}
	for _, Entry in Entries do
		local Tag = string.match(Entry, "^%S+")
		if Tag == "B1" or Tag == "W" or #All == 0 then
			table.insert(All, {})
		end
		table.insert(All[#All], Entry)
	end
	-- (F's and G's StyledPropertiesChanged of one pass came in either order in Studio's rounds: a run of them is sorted)
	for _, Step in All do
		local Start = nil
		for Index = 1, #Step + 1 do
			local Signal = Step[Index] == "S" or Step[Index] == "SG"
			if Signal and not Start then
				Start = Index
			elseif not Signal and Start then
				local Run = table.move(Step, Start, Index - 1, 1, {})
				table.sort(Run)
				table.move(Run, 1, #Run, Start, Step)
				Start = nil
			end
		end
	end
	local Kept = {}
	for Index, Step in All do
		local Busy = Index == 1
		for _, Entry in Step do
			if not Plain[Entry] then
				Busy = true
			end
		end
		if Busy then
			table.insert(Kept, table.concat(Step, ","))
		end
	end
	return table.concat(Kept, " | ")
end

local Points = { "B1", "dB1", "BL", "RS", "PR", "dPR", "W", "HB", "dHB" }
for _, Kind in { "rule", "query", "both", "warn" } do
	for _, Point in Points do
		Reset()
		table.clear(Log)
		table.clear(Last)
		Act = Acts[Kind]
		Done = false
		Arm = Point
		repeat
			RunService.Heartbeat:Wait()
		until Done
		print(Kind .. " " .. Point .. " " .. Steps(Log))
	end
end
Stop = true
RunService:UnbindFromRenderStep("StyleEditFirst")
RunService:UnbindFromRenderStep("StyleEditLast")
for _, Connection in Connections do
	Connection:Disconnect()
end

-- a transition in an edit session: whether its value moves between the start and the end, and whether it has ended 0.5 s on
Rule:SetProperty("Rotation", 0)
Settle()
Rule:SetPropertyTransition("Rotation", TweenInfo.new(0.25, Enum.EasingStyle.Linear))
Rule:SetProperty("Rotation", 100)
local Between, Start = 0, os.clock()
local Seen = {}
repeat
	RunService.Heartbeat:Wait()
	local Value = F:GetStyled("Rotation")
	if Value > 0 and Value < 100 then
		Between += 1
	end
	table.insert(Seen, Value)
until os.clock() - Start > 0.5
print("transition: values between start and end", if Between > 2 then "several" else tostring(Between), "| at 0.5 s",
	string.format("%.3f", F:GetStyled("Rotation")))
Gui:Destroy()
