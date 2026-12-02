-- The style API's edges: a StyleDerive in a Folder of its sheet; the default transition `*` in GetPropertyTransitions,
-- SetPropertyTransition and SetPropertyTransitions; the values a rule and a query keep or drop, with their warnings (a Content
-- with no URI too); StyleRulesChanged's count for SetStyleRules.
local Players = game:GetService("Players")
local LogService = game:GetService("LogService")
local LP = Players.LocalPlayer
local Root = if LP then LP:WaitForChild("PlayerGui") else workspace
local Warnings = {}
LogService.MessageOut:Connect(function(Text, Kind)
	if Kind == Enum.MessageType.MessageWarning then
		table.insert(Warnings, Text)
	end
end)
local function Frames(N)
	for _ = 1, N do
		task.wait()
	end
end
local function Said()
	Frames(2)
	local Text = table.concat(Warnings, " | ")
	table.clear(Warnings)
	return "warned [" .. Text .. "]"
end
local function Keys(T)
	local Out = {}
	for K in T do
		table.insert(Out, tostring(K))
	end
	table.sort(Out)
	return table.concat(Out, ",")
end
local function Info(T)
	if typeof(T) ~= "TweenInfo" then
		return tostring(T)
	end
	return string.format("TweenInfo(%s)", P.num(T.Time))
end
local Gui = Instance.new("ScreenGui")
Gui.Name = "G"
local A = Instance.new("Frame")
A.Name = "A"
A.Parent = Gui
local Sheet = Instance.new("StyleSheet")
Sheet.Name = "Main"
Sheet.Parent = Gui
local Base = Instance.new("StyleSheet")
Base.Name = "Base"
Base.Parent = Gui
local BaseRule = Instance.new("StyleRule")
BaseRule.Selector = "#A"
BaseRule:SetProperty("BackgroundTransparency", 0.25)
BaseRule.Parent = Base
local Link = Instance.new("StyleLink")
Link.StyleSheet = Sheet
Link.Parent = Gui
local Sentinel = Instance.new("Frame")
Sentinel.Name = "Sentinel"
Sentinel.Parent = Gui
local SentinelRule = Instance.new("StyleRule")
SentinelRule.Selector = "#Sentinel"
SentinelRule.Parent = Sheet
local Tick = 0
local function Settle()
	Tick += 1
	SentinelRule:SetProperty("LayoutOrder", Tick)
	local Count = 0
	repeat
		task.wait()
		Count += 1
	until Sentinel:GetStyled("LayoutOrder") == Tick or Count > 30
	Frames(2)
end
Gui.Parent = Root
Settle()
-- a StyleDerive in a Folder of its sheet
local function Derived(Label)
	Settle()
	print(Label, "| A", P.num(A:GetStyled("BackgroundTransparency")), "| GetDerives", #Sheet:GetDerives())
end
Derived("no derive")
local Folder = Instance.new("Folder")
Folder.Parent = Sheet
local Derive = Instance.new("StyleDerive")
Derive.StyleSheet = Base
Derive.Parent = Folder
Derived("a derive in a Folder")
local Deeper = Instance.new("Folder")
Deeper.Parent = Folder
Derive.Parent = Deeper
Derived("a derive two Folders down")
Derive.Parent = Sheet
Derived("the derive in the sheet")
Derive.Parent = Folder
Derived("the derive back in the Folder")
Folder.Parent = nil
Derive.Parent = Sheet
Folder.Parent = Sheet
Derived("the derive in the sheet beside the Folder")
Derive.Parent = nil
Derived("no derive again")
-- the default transition
local R = Instance.new("StyleRule")
R:SetDefaultPropertyTransition(TweenInfo.new(0.3))
R:SetPropertyTransition("BackgroundTransparency", TweenInfo.new(0.2))
print("transitions with a default", Keys(R:GetPropertyTransitions()), "| default", Info(R:GetDefaultPropertyTransition()), "| *", Info(R:GetPropertyTransitions()["*"]))
R:SetPropertyTransitions({ Size = TweenInfo.new(0.1) })
print("SetPropertyTransitions without *", Keys(R:GetPropertyTransitions()), "| default", Info(R:GetDefaultPropertyTransition()))
R:SetPropertyTransitions({ ["*"] = TweenInfo.new(0.4), Rotation = TweenInfo.new(0.5) })
print("SetPropertyTransitions with *", Keys(R:GetPropertyTransitions()), "| default", Info(R:GetDefaultPropertyTransition()))
R:SetPropertyTransition("*", TweenInfo.new(0.6))
print("SetPropertyTransition *", Keys(R:GetPropertyTransitions()), "| default", Info(R:GetDefaultPropertyTransition()), "| *", Info(R:GetPropertyTransitions()["*"]))
R:SetPropertyTransition("*", nil)
print("SetPropertyTransition * nil", Keys(R:GetPropertyTransitions()), "| default", Info(R:GetDefaultPropertyTransition()))
R:SetDefaultPropertyTransition(TweenInfo.new(0.7))
R:SetPropertyTransitions({})
print("SetPropertyTransitions {}", Keys(R:GetPropertyTransitions()), "| default", Info(R:GetDefaultPropertyTransition()))
-- the values a rule keeps
Said()
for _, Case in {
	{ "function", function() end },
	{ "thread", coroutine.create(function() end) },
	{ "userdata", newproxy() },
	{ "Enum", Enum.Material },
	{ "Enums", Enum },
	{ "RBXScriptSignal", game.Changed },
	{ "DateTime", DateTime.fromUnixTimestamp(0) },
	{ "Instance", Instance.new("Folder") },
	{ "table", { 1 } },
	{ "dict", { a = 1 } },
	{ "empty", {} },
	{ "CFrame", CFrame.new(1, 2, 3) },
	{ "BrickColor", BrickColor.new("Bright red") },
	{ "Font", Font.new("rbxasset://fonts/families/Arial.json") },
	{ "Rect", Rect.new(1, 2, 3, 4) },
	{ "NumberRange", NumberRange.new(1, 2) },
	{ "Ray", Ray.new(Vector3.zero, Vector3.one) },
	{ "Vector2int16", Vector2int16.new(1, 2) },
	{ "Vector3int16", Vector3int16.new(1, 2, 3) },
	{ "Region3", Region3.new(Vector3.zero, Vector3.one) },
	{ "PhysicalProperties", PhysicalProperties.new(1, 1, 1) },
	{ "buffer", buffer.create(4) },
	{ "TweenInfo", TweenInfo.new(1) },
	{ "Faces", Faces.new(Enum.NormalId.Top) },
	{ "Axes", Axes.new(Enum.Axis.X) },
} do
	local One = Instance.new("StyleRule")
	One:SetProperty("X", 1)
	local Ok, Error = pcall(function() One:SetProperty("X", Case[2]) end)
	local Kept = typeof(One:GetProperty("X"))
	local Line = Said()
	local Many = Instance.new("StyleRule")
	local Ok2, Error2 = pcall(function() Many:SetProperties({ Y = Case[2], Z = 2 }) end)
	print("value", Case[1], "| SetProperty", Ok, if Ok then "" else P.err(Error), "keeps", Kept, Line, "| SetProperties", Ok2, if Ok2 then "" else P.err(Error2), "keys", Keys(Many:GetProperties()), "Y", typeof(Many:GetProperty("Y")), Said())
end
-- a Content
local C = Instance.new("StyleRule")
C:SetProperty("Image", Content.fromUri("rbxassetid://5"))
print("Content", typeof(C:GetProperty("Image")), tostring(C:GetProperty("Image")), "| in GetProperties", typeof(C:GetProperties().Image), Said())
C:SetProperty("Image", Content.none)
print("Content.none", typeof(C:GetProperty("Image")), tostring(C:GetProperty("Image")), Said())
C:SetProperties({ Image = Content.none, Other = 1 })
print("Content.none in SetProperties", Keys(C:GetProperties()), Said())
-- the values a condition keeps
local Q = Instance.new("StyleQuery")
for _, Case in {
	{ "Instance", Instance.new("Folder") },
	{ "table", { 1, 2 } },
	{ "function", function() end },
	{ "thread", coroutine.create(function() end) },
	{ "Enum", Enum.Material },
	{ "DateTime", DateTime.fromUnixTimestamp(0) },
	{ "Ray", Ray.new(Vector3.zero, Vector3.one) },
} do
	Q:SetCondition("MinSize", Vector2.new(1, 2))
	local Ok, Error = pcall(function() Q:SetCondition("MinSize", Case[2]) end)
	print("condition", Case[1], Ok, if Ok then "" else P.err(Error), "| MinSize", typeof(Q:GetCondition("MinSize")), Said())
end
local QOk, QError = pcall(function() Q:SetConditions({ MinSize = Instance.new("Folder"), MaxSize = Vector2.new(5, 5) }) end)
print("conditions with an Instance", QOk, if QOk then "" else P.err(QError), "| keys", Keys(Q:GetConditions()), Said())
-- StyleRulesChanged for InsertStyleRule and SetStyleRules
do
	local S = Instance.new("StyleSheet")
	S.Parent = Gui
	local Other = Instance.new("StyleSheet")
	Other.Parent = Gui
	local Changed, OtherChanged = 0, 0
	S.StyleRulesChanged:Connect(function() Changed += 1 end)
	Other.StyleRulesChanged:Connect(function() OtherChanged += 1 end)
	local function New(Name, Parent)
		local Rule = Instance.new("StyleRule")
		Rule.Name = Name
		Rule.Parent = Parent
		return Rule
	end
	local function Listed(Of)
		local Out = {}
		for _, Rule in Of:GetStyleRules() do
			table.insert(Out, Rule.Name .. "=" .. Rule.Priority)
		end
		return table.concat(Out, ",")
	end
	local function Case(Label, Change)
		Frames(2)
		Changed, OtherChanged = 0, 0
		local Before = Listed(S)
		Change()
		Frames(3)
		print("rules", Label, "| from", Before, "| fired", Changed, "other", OtherChanged, "| list", Listed(S), "| other", Listed(Other), Said())
	end
	local Stray = New("Stray", nil)
	local R1, R2, R3 = New("R1", nil), New("R2", nil), New("R3", nil)
	local O1 = New("O1", Other)
	Case("set two new rules", function() S:SetStyleRules({ R1, R2 }) end)
	Case("set the same two", function() S:SetStyleRules({ R1, R2 }) end)
	Case("set them swapped (stray children, new Priorities)", function() S:SetStyleRules({ R2, R1 }) end)
	Case("set two new again", function() S:SetStyleRules({ R3, Stray }) end)
	Case("set a rule of another sheet", function() S:SetStyleRules({ O1 }) end)
	Case("set none", function() S:SetStyleRules({}) end)
	Case("set three, then one of them, in one frame", function()
		S:SetStyleRules({ R1, R2, R3 })
		S:SetStyleRules({ R2 })
	end)
	Case("set an unlisted child, its Priority as it is", function() S:SetStyleRules({ R2 }) end)
	Case("insert a stray child with another Priority, then set a new rule", function()
		S:InsertStyleRule(R1, 4)
		S:SetStyleRules({ R3 })
	end)
	Case("a listed rule's Priority", function()
		local First = S:GetStyleRules()[1]
		if First then
			First.Priority = 9
		end
	end)
	Case("a listed rule's Priority written the same", function()
		local First = S:GetStyleRules()[1]
		if First then
			First.Priority = First.Priority
		end
	end)
	local R4 = New("R4", nil)
	Case("insert a new rule", function() S:InsertStyleRule(R4, 2) end)
	Case("insert it again, the same Priority", function() S:InsertStyleRule(R4, 2) end)
	Case("insert it again, another Priority", function() S:InsertStyleRule(R4, 3) end)
	Case("insert a stray child, its Priority as it is", function() S:InsertStyleRule(R2, R2.Priority) end)
	S:Destroy()
	Other:Destroy()
end
Gui:Destroy()
