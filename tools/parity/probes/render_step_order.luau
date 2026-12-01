-- parity: rendered
-- Where a playing client's frame steps its tweens, runs its style pass and hands LogService.MessageOut its lines, against the
-- render step's bindings, RenderStepped and PreRender and the deferred work around them. Each case acts once, at one point of
-- a frame, and logs every event of the four render steps from the one it starts in (a rendered client: one render step a
-- simulation step). The points: a First binding (B1) and work it deferred (dB1), a Last binding (BL), RenderStepped (RS),
-- PreRender (PR) and work it deferred (dPR), a running tween's Changed handler (h), PreAnimation (PA), Stepped (SS),
-- PostSimulation (PS), a task.wait resumption (W), Heartbeat (HB) and work it deferred (dHB), and a MessageOut handler (M, for
-- a line Heartbeat printed). The acts: a print (where MessageOut's handler gets it: "M.<point>"), a 0.05 s Linear tween of a
-- NumberValue (its value "v", its Changed "C", Completed "done"), a style rule's SetProperty (F's styled value "f", its
-- StyledPropertiesChanged "S"), a StyleQuery's condition (IsActive "q", its Changed "Q", and the rule it gates: G's styled
-- value "g", its StyledPropertiesChanged "SG"), all three at once, a task.defer chain ("x1", then "x2"), and a rule value the
-- pass cannot cast (its warning's MessageOut "Mw"). An event shows a value only when it differs from the last one shown. A line
-- is the case's steps, render steps from B1 and simulation steps from PA, " | " between them; a step where nothing but the probe's
-- own markers ran is left out, so a rendered client's cadence (at times two render steps in a row, or two simulation steps) does
-- not show.
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local RealPrint = getfenv(1).print
P.sync()
local Root = Players.LocalPlayer:WaitForChild("PlayerGui")

local Gui = Instance.new("ScreenGui")
Gui.Name = "SchedOrder"
Gui.ResetOnSpawn = false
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
Q:SetCondition("MinSize", Vector2.new(150, 0))
Q.Parent = G
Gui.Parent = Root

local V = Instance.new("NumberValue")
V.Parent = Gui
-- a tween that runs through the whole probe: its Changed handler is a point, and shows where the tween step's events run
local H = Instance.new("NumberValue")
H.Parent = Gui
local HTween = TweenService:Create(H, TweenInfo.new(600, Enum.EasingStyle.Linear), { Value = 1 })
HTween:Play()

local Log = {}
local Watching = false
local Last = {}
local function Mark(Tag)
	if not Watching then
		return
	end
	local Now = {
		string.format("v%.3f", V.Value),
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
RunService:BindToRenderStep("SchedOrderFirst", Enum.RenderPriority.First.Value, function()
	if Arm then
		Pending, Arm = Arm, nil
		Watching = true
		Count = 0
	end
	if Watching then
		Count += 1
		if Count > 4 then
			Watching = false
			Pending = nil
			Done = true
			return
		end
	end
	Phase("B1", true)()
end)
RunService:BindToRenderStep("SchedOrderLast", Enum.RenderPriority.Last.Value, Phase("BL", true))
table.insert(Connections, RunService.RenderStepped:Connect(Phase("RS", true)))
table.insert(Connections, RunService.PreRender:Connect(Phase("PR", true)))
table.insert(Connections, RunService.PreAnimation:Connect(Phase("PA", false)))
table.insert(Connections, RunService.Stepped:Connect(Phase("SS", false)))
table.insert(Connections, RunService.PostSimulation:Connect(Phase("PS", false)))
local Triggered = false
table.insert(Connections, RunService.Heartbeat:Connect(function()
	Phase("HB", true)()
	if Pending == "M" and not Triggered then
		Triggered = true
		RealPrint("ESO trigger")
	end
end))
table.insert(Connections, H.Changed:Connect(Phase("h", false)))
table.insert(Connections, V.Changed:Connect(function()
	Mark("C")
end))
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
	if Message == "ESO trigger" then
		Mark("M")
		At("M")
	elseif string.sub(Message, 1, 4) == "ESO " then
		Mark("M." .. string.sub(Message, 5))
	elseif string.find(Message, "StyleRule", 1, true) then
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
	log = function(Point)
		RealPrint("ESO " .. Point)
	end,
	tween = function()
		local Tween = TweenService:Create(V, TweenInfo.new(0.05, Enum.EasingStyle.Linear), { Value = 1 })
		Tween.Completed:Connect(function()
			Mark("done")
		end)
		Tween:Play()
	end,
	rule = function()
		Rule:SetProperty("BackgroundTransparency", 0.6)
	end,
	query = function()
		Q:SetCondition("MinSize", Vector2.zero)
	end,
	all = function()
		TweenService:Create(V, TweenInfo.new(0.05, Enum.EasingStyle.Linear), { Value = 1 }):Play()
		Rule:SetProperty("BackgroundTransparency", 0.6)
		Q:SetCondition("MinSize", Vector2.zero)
	end,
	chain = function()
		task.defer(function()
			Mark("x1")
			task.defer(Mark, "x2")
		end)
	end,
	warn = function()
		Rule:SetProperty("BackgroundColor3", "red")
	end,
}
local function Reset()
	V.Value = 0
	Rule:SetProperty("BackgroundTransparency", 0.1)
	Rule:SetProperty("BackgroundColor3", nil)
	Q:SetCondition("MinSize", Vector2.new(150, 0))
	for _ = 1, 4 do
		RunService.Heartbeat:Wait()
	end
end

-- the case's steps, those where only the markers ran left out
local Plain = {}
for _, Tag in { "B1", "BL", "dB1", "dBL", "RS", "PR", "dRS", "dPR", "h", "PA", "SS", "PS", "W", "HB", "dHB" } do
	Plain[Tag] = true
end
local function Steps(Entries)
	local All = {}
	for _, Entry in Entries do
		local Tag = string.match(Entry, "^%S+")
		if Tag == "B1" or Tag == "PA" or #All == 0 then
			table.insert(All, {})
		end
		table.insert(All[#All], Entry)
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

local Points = { "B1", "dB1", "BL", "RS", "PR", "dPR", "h", "PA", "SS", "PS", "W", "HB", "dHB", "M" }
for _, Kind in { "log", "tween", "rule", "query", "all", "chain", "warn" } do
	for _, Point in Points do
		Reset()
		table.clear(Log)
		table.clear(Last)
		Act = Acts[Kind]
		Triggered = false
		Done = false
		Arm = Point
		repeat
			RunService.Heartbeat:Wait()
		until Done
		print(Kind .. " " .. Point .. " " .. Steps(Log))
	end
end
Stop = true
HTween:Cancel()
RunService:UnbindFromRenderStep("SchedOrderFirst")
RunService:UnbindFromRenderStep("SchedOrderLast")
for _, Connection in Connections do
	Connection:Disconnect()
end
Gui:Destroy()
