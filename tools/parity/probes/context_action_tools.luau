-- ContextActionService.LocalToolEquipped and LocalToolUnequipped, and GetCurrentLocalToolIcon: a Tool in and out of the local
-- player's character (a server has none)
local CAS = game:GetService("ContextActionService")
local Player = game:GetService("Players").LocalPlayer
local Events = {}
local function E(Text)
	table.insert(Events, Text)
end
CAS.LocalToolEquipped:Connect(function(...)
	E(`equipped {select("#", ...)} {(...)} icon [{CAS:GetCurrentLocalToolIcon()}]`)
end)
CAS.LocalToolUnequipped:Connect(function(...)
	E(`unequipped {select("#", ...)} {(...)} icon [{CAS:GetCurrentLocalToolIcon()}]`)
end)
local function Take(Label)
	P.sync()
	P.sync()
	print(`{Label} | {table.concat(Events, ", ")} | icon [{CAS:GetCurrentLocalToolIcon()}]`)
	table.clear(Events)
end
local function Tool(Name, Class)
	local T = Instance.new(Class or "Tool")
	T.Name = Name
	T.RequiresHandle = false
	T.TextureId = "rbxassetid://" .. #Name
	T.AncestryChanged:Connect(function(_, Parent)
		E(`{Name}.AncestryChanged {Parent}`)
	end)
	return T
end
local function Character(Name, Humanoid)
	local M = Instance.new("Model")
	M.Name = Name
	if Humanoid then
		Instance.new("Humanoid").Parent = M
	end
	M.ChildAdded:Connect(function(C)
		E(`{Name}.ChildAdded {C}`)
	end)
	M.ChildRemoved:Connect(function(C)
		E(`{Name}.ChildRemoved {C}`)
	end)
	M.DescendantAdded:Connect(function(C)
		E(`{Name}.DescendantAdded {C}`)
	end)
	M.DescendantRemoving:Connect(function(C)
		E(`{Name}.DescendantRemoving {C}`)
	end)
	return M
end
local A = Character("A", false)
A.Parent = workspace
local T1, T2 = Tool("One"), Tool("Three")
T1.Parent = A
Take("a tool in a model that is no character")
if not Player then
	T1:Destroy()
	A:Destroy()
	Take("a server")
	return
end
Player.Character = A
Take("the model made the character")
T1.Parent = nil
Take("the tool out")
T1.Parent = A
E("(after the write)")
Take("the tool in")
T2.Parent = A
Take("a second tool")
T1.Parent = workspace
Take("the first to the Workspace")
T1.Parent = A
Take("the first back")
T2:Destroy()
Take("the second destroyed")
T1.TextureId = "rbxassetid://77"
Take("its icon changed")
T1.TextureId = ""
Take("no icon")
T1.Enabled = false
Take("disabled")
T1.Parent = nil
T1.Enabled = true
T1.TextureId = "rbxassetid://3"
Take("out")
T1.Parent = A
T1.Parent = nil
E("(in and out)")
Take("in and out at once")
local Folder = Instance.new("Folder")
Folder.Parent = A
T1.Parent = A
T1.Parent = Folder
Take("into a folder of the character")
T1.Parent = A
Take("back from the folder")
A.Parent = nil
Take("the character out of the Workspace")
A.Parent = workspace
Take("the character back")
local B = Character("B", true)
B.Parent = workspace
Player.Character = B
Take("another character")
T1.Parent = B
Take("the tool to it")
Player.Character = nil
Take("no character")
Player.Character = B
Take("the character again")
Player.Character = nil
B:Destroy()
A:Destroy()
Take("both destroyed")
local D = Character("D", false)
Player.Character = D
local T4 = Tool("Four")
T4.Parent = D
Take("a character that is not in the Workspace")
T4.Parent = nil
Take("out")
local F = Tool("Flag", "Flag")
F.Parent = D
Take("a Flag")
F.Parent = nil
Take("out")
local Hopper = Instance.new("HopperBin")
Hopper.TextureId = "rbxassetid://9"
Hopper.Parent = D
Take("a HopperBin")
Hopper.Parent = nil
T4.Parent = D
D:Destroy()
Take("the character destroyed")
Player.Character = nil
Take("none")
