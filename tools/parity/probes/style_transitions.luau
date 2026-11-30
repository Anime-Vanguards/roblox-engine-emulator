-- Transitions: SetPropertyTransition(property, TweenInfo | number) (a number is a TweenInfo of that time, Quad Out; nil or
-- another type removes it), SetPropertyTransitions (a table, replacing), SetDefaultPropertyTransition (for every
-- property; nil removes it), GetPropertyTransitions / GetDefaultPropertyTransition. When a transition's property changes
-- its styled value, GetStyled moves to the new value over the TweenInfo's time with its easing, from the pass that took
-- the change. Printed: the API's answers, and on a client the value GetStyled reads each frame (a server's frames are not
-- 1/60 s apart: it prints only where the values start and end).
local Players = game:GetService("Players")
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
local function Show(V)
	local T = typeof(V)
	if T == "number" then return P.num(V) end
	if T == "table" then
		local Keys = {}
		for K, X in V do table.insert(Keys, tostring(K) .. "=" .. Show(X)) end
		table.sort(Keys)
		return "{" .. table.concat(Keys, ",") .. "}"
	end
	return T .. ":" .. tostring(V)
end
local T = Instance.new("StyleRule")
T.Selector = "#F"
T:SetProperty("BackgroundTransparency", 0.5)
T.Parent = Sheet
Settle()
for _, Case in { { "TweenInfo", TweenInfo.new(0.2) }, { "number", 0.4 }, { "table", { Time = 0.3 } }, { "string", "x" }, { "nil", nil },
	{ "negative", -1 }, { "zero", 0 }, { "TweenInfo again", TweenInfo.new(0.2) } } do
	print("set", Case[1], P.try(function() T:SetPropertyTransition("BackgroundTransparency", Case[2]) end), "| get", P.try(function() return Show(T:GetPropertyTransitions()) end))
end
print("errors", P.try(function() T:SetPropertyTransition(nil :: any, TweenInfo.new(1)) end), P.try(function() T:SetPropertyTransitions(5 :: any) end),
	P.try(function() T:SetPropertyTransition("Nope", TweenInfo.new(1)) end), P.try(function() return Show(T:GetPropertyTransitions()) end))
print("default", P.try(function() return Show(T:GetDefaultPropertyTransition()) end), P.try(function() T:SetDefaultPropertyTransition(TweenInfo.new(0.3)) end),
	P.try(function() return Show(T:GetDefaultPropertyTransition()) end), P.try(function() T:SetDefaultPropertyTransition(1 :: any) end),
	P.try(function() return Show(T:GetDefaultPropertyTransition()) end), P.try(function() T:SetDefaultPropertyTransition(nil) end),
	P.try(function() return Show(T:GetDefaultPropertyTransition()) end))
print("table", P.try(function() T:SetPropertyTransitions({ BackgroundTransparency = TweenInfo.new(0.2, Enum.EasingStyle.Linear), Size = 0.1 }) end),
	P.try(function() return Show(T:GetPropertyTransitions()) end))
print("table replaces", P.try(function() T:SetPropertyTransitions({ BackgroundTransparency = TweenInfo.new(0.2, Enum.EasingStyle.Linear) }) end),
	P.try(function() return Show(T:GetPropertyTransitions()) end))
-- Samples the styled value each frame for Count frames after Change and prints where it starts and ends and whether every
-- sample lies on the transition's curve: from the last frame before the value first moved, time() since then over the
-- TweenInfo's time through TweenService:GetValue, with a frame's slack (a headless client's pass can slip a frame, and a
-- server's frames are not 1/60 s apart). The exact values of quiet runs are in the spec (one 1/60 s step a frame).
local TweenService = game:GetService("TweenService")
local function Samples(Label, Change, Count, Curve)
	Change()
	local Values, Times = {}, {}
	for Index = 1, Count do
		task.wait()
		Values[Index], Times[Index] = F:GetStyled("BackgroundTransparency"), time()
	end
	local From, To = Values[1], Values[Count]
	local Moved
	for Index = 2, Count do
		if Values[Index] ~= From then
			Moved = Index
			break
		end
	end
	local OnCurve = true
	if Moved and Curve then
		local Start = Times[Moved - 1]
		for Index = Moved, Count do
			local Alpha = math.clamp((Times[Index] - Start) / Curve.Time, 0, 1)
			local Expected = From + (To - From) * TweenService:GetValue(Alpha, Curve.EasingStyle, Curve.EasingDirection)
			if math.abs(Values[Index] - Expected) > math.abs(To - From) * 0.12 + 1e-6 then
				OnCurve = false
			end
		end
	end
	if Curve == false then
		-- (a start in the middle of a transition depends on the frame)
		print(Label, "to", string.format("%.2f", To))
	else
		print(Label, "from", string.format("%.2f", From), "to", string.format("%.2f", To), "moved", Moved ~= nil, "on the curve", OnCurve)
	end
end
Samples("linear 0.2 s, 0.5 to 1", function() T:SetProperty("BackgroundTransparency", 1) end, 20, TweenInfo.new(0.2, Enum.EasingStyle.Linear))
Samples("linear 0.2 s, 1 to 0", function() T:SetProperty("BackgroundTransparency", 0) end, 20, TweenInfo.new(0.2, Enum.EasingStyle.Linear))
T:SetPropertyTransition("BackgroundTransparency", TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
Samples("quad out 0.2 s, 0 to 1", function() T:SetProperty("BackgroundTransparency", 1) end, 20, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
Samples("quad out 0.2 s against a linear curve", function() T:SetProperty("BackgroundTransparency", 0) end, 20, TweenInfo.new(0.2, Enum.EasingStyle.Linear))
T:SetPropertyTransition("BackgroundTransparency", TweenInfo.new(0.2, Enum.EasingStyle.Linear))
Samples("reversed half way", function()
	T:SetProperty("BackgroundTransparency", 0)
	task.wait()
	task.wait()
	task.wait()
	task.wait()
	task.wait()
	task.wait()
	T:SetProperty("BackgroundTransparency", 1)
end, 20, false)
-- a transition on the rule that loses: the value of the rule that wins, its transition or the loser's
local Over = Instance.new("StyleRule")
Over.Selector = "#F"
Over:SetProperty("BackgroundTransparency", 0.25)
Samples("a later rule without a transition takes over", function() Over.Parent = Sheet end, 20, TweenInfo.new(0.2, Enum.EasingStyle.Linear))
Samples("it goes, the first rule's 1 comes back", function() Over:Destroy() end, 20, TweenInfo.new(0.2, Enum.EasingStyle.Linear))
-- a selector change: the instance leaves the rule
Samples("unmatched by the selector", function() T.Selector = "#Nope" end, 20)
T.Selector = "#F"
Settle()
-- a direct write during a transition
T:SetProperty("BackgroundTransparency", 0)
task.wait()
task.wait()
F.BackgroundTransparency = 0.7
print("a direct write during it", P.num(F:GetStyled("BackgroundTransparency")))
F:ResetPropertyToDefault("BackgroundTransparency")
Settle()
-- signals during a transition
local Fired, Styled = 0, 0
local C1 = F:GetStyledPropertyChangedSignal("BackgroundTransparency"):Connect(function() Fired += 1 end)
local C2 = F.StyledPropertiesChanged:Connect(function() Styled += 1 end)
T:SetProperty("BackgroundTransparency", 1)
for _ = 1, 20 do
	task.wait()
end
print("signals over a 0.2 s transition", if Fired > 2 then "per frame" else tostring(Fired), if Styled > 2 then "per frame" else tostring(Styled))
C1:Disconnect()
C2:Disconnect()
Gui:Destroy()
