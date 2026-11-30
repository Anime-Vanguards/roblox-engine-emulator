-- parity: loopback
-- Styles across the wire: rules, sheets, links and derives replicate as instances with their values (a rule's properties
-- and transitions too), and each side resolves styles itself (the client styles what the server styled; a styled value
-- never replicates as a property). Later server changes (a rule's value, a token, a selector, a tag, a new rule) reach
-- the client and restyle there; a client's own change to a replicated rule stays on the client.
local Storage = game:GetService("ReplicatedStorage")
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
local function Report(Step, Gui)
	local Sheet = Storage:FindFirstChild("StyleProbeSheet")
	local Rule = Sheet and Sheet:FindFirstChild("Main")
	local F = Gui and Gui:FindFirstChild("F")
	if not (Sheet and Rule and F) then
		print(Step, "missing", tostring(Sheet), tostring(Rule), tostring(F))
		return
	end
	local Names = {}
	for _, R in Sheet:GetStyleRules() do
		table.insert(Names, R.Name)
	end
	print(Step, "| rules", table.concat(Names, ","), "| Main", Rule.Selector, Rule.Priority, Show(Rule:GetProperties()), Show(Rule:GetPropertyTransitions()),
		"| token", Show(Sheet:GetAttribute("Tok")), "| derives", #Sheet:GetDerives(),
		"| F own", P.num(F.BackgroundTransparency), "styled", P.num(F:GetStyled("BackgroundTransparency")), Show(F:GetStyled("BackgroundColor3")),
		"| F modified", F:IsPropertyModified("BackgroundTransparency"))
end
local function Frames(N)
	for _ = 1, N do
		task.wait()
	end
end
--- server
local Player = P.player()
local Base = Instance.new("StyleSheet")
Base.Name = "StyleProbeBase"
local BaseRule = Instance.new("StyleRule")
BaseRule.Name = "BaseRule"
BaseRule.Selector = "Frame"
BaseRule:SetProperty("BackgroundColor3", Color3.new(0, 0, 1))
BaseRule.Parent = Base
Base.Parent = Storage
local Sheet = Instance.new("StyleSheet")
Sheet.Name = "StyleProbeSheet"
Sheet:SetAttribute("Tok", 0.25)
local Derive = Instance.new("StyleDerive")
Derive.StyleSheet = Base
Derive.Parent = Sheet
local Main = Instance.new("StyleRule")
Main.Name = "Main"
Main.Selector = "#F"
Main.Priority = 2
Main:SetProperty("BackgroundTransparency", "$Tok")
Main:SetPropertyTransition("Size", TweenInfo.new(0.5))
Main.Parent = Sheet
Sheet.Parent = Storage
local Gui = Instance.new("ScreenGui")
Gui.Name = "StyleProbeGui"
Gui.ResetOnSpawn = false
local F = Instance.new("Frame")
F.Name = "F"
F.Parent = Gui
local Link = Instance.new("StyleLink")
Link.StyleSheet = Sheet
Link.Parent = Gui
Gui.Parent = Player:WaitForChild("PlayerGui")
Frames(3)
Report("built", Gui)
P.meet("built")
P.meet("client read")
Main:SetProperty("BackgroundTransparency", 0.5)
Sheet:SetAttribute("Tok", 0.75)
local Second = Instance.new("StyleRule")
Second.Name = "Second"
Second.Selector = ".Tagged"
Second:SetProperty("BackgroundColor3", Color3.new(1, 0, 0))
Second.Parent = Sheet
F:AddTag("Tagged")
Frames(3)
Report("changed", Gui)
P.meet("changed")
P.meet("client read changes")
Main:SetProperty("BackgroundTransparency", "$Tok")
Main.Selector = "Frame"
F.BackgroundTransparency = 0.1
Frames(3)
Report("selector and a direct write", Gui)
P.meet("selector")
P.meet("client local")
Frames(3)
Report("after the client's own change", Gui)
--- client
local Gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("StyleProbeGui", 30)
P.meet("built")
Frames(5)
Report("joined", Gui)
P.meet("client read")
P.meet("changed")
Frames(5)
Report("server changes", Gui)
P.meet("client read changes")
P.meet("selector")
Frames(5)
Report("selector and a direct write", Gui)
local Main = Storage.StyleProbeSheet.Main
Main:SetProperty("BackgroundTransparency", 0.9)
Frames(5)
Report("the client's own change", Gui)
P.meet("client local")
