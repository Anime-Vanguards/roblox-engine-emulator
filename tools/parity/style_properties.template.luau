-- Which properties of which classes a rule styles: for every property a game script may write (data/reflection.json),
-- one instance and one rule setting a value that differs from the default (tools/gen_properties.mjs writes this file);
-- GetStyled read for each. "styled" lists those whose GetStyled is the rule's value, "not" those whose GetStyled is the
-- own value, a value in brackets one that took the rule's value through a clamp. The engine's own list
-- (ReflectionService:GetStyledPropertyNames, RobloxScript) is in reference/engine_lists.txt.
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local Root = if LP then LP:WaitForChild("PlayerGui") else workspace
local Gui = Instance.new("ScreenGui")
Gui.Name = "G"
local Holder = Instance.new("Frame")
Holder.Name = "Holder"
Holder.Parent = Gui
local Sheet = Instance.new("StyleSheet")
Sheet.Parent = Gui
local Link = Instance.new("StyleLink")
Link.StyleSheet = Sheet
Link.Parent = Gui
local Sentinel = Instance.new("Frame")
Sentinel.Name = "Sentinel"
Sentinel.Parent = Gui
local SRule = Instance.new("StyleRule")
SRule.Selector = "#Sentinel"
SRule.Parent = Sheet
local Rows = {
--ROWS--
}
local Made = {}
local Count = 0
for _, Row in Rows do
	for _, Pair in Row[2] do
		local Ok, I = pcall(Instance.new, Row[1])
		if not Ok then
			print(Row[1], "new failed", I)
			break
		end
		Count += 1
		I.Name = "P" .. Count
		I.Parent = Holder
		local Rule = Instance.new("StyleRule")
		Rule.Selector = "#" .. I.Name
		Rule:SetProperty(Pair[1], Pair[2])
		Rule.Parent = Sheet
		table.insert(Made, { I, Row[1], Pair })
	end
end
local Warnings = {}
game:GetService("LogService").MessageOut:Connect(function(Text)
	if string.find(Text, "Style", 1, true) then
		table.insert(Warnings, Text)
	end
end)
Gui.Parent = Root
local Tick = 1
SRule:SetProperty("LayoutOrder", Tick)
local N = 0
repeat
	task.wait()
	N += 1
until Sentinel:GetStyled("LayoutOrder") == Tick or N > 30
task.wait()
local function Same(A, B)
	if typeof(A) ~= typeof(B) then
		return false
	end
	if typeof(A) == "number" then
		return math.abs(A - B) < 1e-6
	end
	return A == B or tostring(A) == tostring(B)
end
local function Show(V)
	if typeof(V) == "number" then return P.num(V) end
	return tostring(V)
end
local Styled, Not, Order = {}, {}, {}
for _, Entry in Made do
	local I, Class, Prop = Entry[1], Entry[2], Entry[3]
	if not Styled[Class] then
		Styled[Class], Not[Class] = {}, {}
		table.insert(Order, Class)
	end
	local Ok, V = pcall(function() return I:GetStyled(Prop[1]) end)
	local Own = I[Prop[1]]
	if not Ok then
		table.insert(Not[Class], Prop[1] .. "!" .. P.err(V))
	elseif Same(V, Prop[2]) then
		table.insert(Styled[Class], Prop[1])
	elseif Same(V, Own) then
		table.insert(Not[Class], Prop[1])
	else
		table.insert(Not[Class], Prop[1] .. "(" .. Show(V) .. ")")
	end
end
for _, Class in Order do
	print(Class, "styled=" .. table.concat(Styled[Class], ","))
	print(Class, "not=" .. table.concat(Not[Class], ","))
end
table.sort(Warnings)
for _, W in Warnings do
	print("warn", W)
end
Gui:Destroy()
