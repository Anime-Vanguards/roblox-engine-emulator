-- parity: loopback
-- What the client keeps of a replicated tree when the server destroys it, and of what the client moved out of it first:
-- a client takes delivered models into a folder of its own (with no parent), from delivery folders in ReplicatedStorage
-- and in its PlayerGui. The server then destroys a moved model itself (gone); unparents and destroys a delivery folder in
-- one frame (destroyed); destroys a folder still in ReplicatedStorage (direct); unparents a folder, then destroys it
-- frames later (unparented, later). Each copy's Parent, children and PrimaryPart, then (on a line of its own) the Destroying
-- events fired there.
local Storage = game:GetService("ReplicatedStorage")
local function Rig(Name)
	local Model = Instance.new("Model")
	Model.Name = Name
	local Root = Instance.new("Part")
	Root.Name = "Root"
	Root.Parent = Model
	local Body = Instance.new("Part")
	Body.Name = "Body"
	Body.Parent = Model
	Model.PrimaryPart = Root
	return Model
end
local function Holder(Name, Parent)
	local Folder = Instance.new("Folder")
	Folder.Name = Name
	local Inner = Instance.new("Folder")
	Inner.Name = "Inner"
	Inner.Parent = Folder
	Folder.Parent = Parent
	return Folder
end
--- server
local Player = P.player()
local Shared = Instance.new("Folder")
Shared.Name = "SharedDelivery"
Rig("Kept").Parent = Shared
Rig("Gone").Parent = Shared
Holder("Stays", Shared)
Shared.Parent = Storage
local Private = Instance.new("Folder")
Private.Name = "PrivateDelivery"
Rig("KeptPrivate").Parent = Private
Private.Parent = Player:WaitForChild("PlayerGui")
local Direct = Instance.new("Folder")
Direct.Name = "Direct"
Rig("KeptDirect").Parent = Direct
Holder("StaysDirect", Direct)
Direct.Parent = Storage
local Later = Instance.new("Folder")
Later.Name = "Later"
Holder("StaysLater", Later)
Later.Parent = Storage
P.meet("ready")
P.meet("moved")
local Steps = {
	gone = function()
		Shared.Gone:Destroy()
	end,
	destroyed = function()
		Shared.Parent = nil
		Shared:Destroy()
		Private.Parent = nil
		Private:Destroy()
	end,
	direct = function()
		Direct:Destroy()
	end,
	unparented = function()
		Later.Parent = nil
	end,
	later = function()
		Later:Destroy()
	end,
}
for _, Step in { "gone", "destroyed", "direct", "unparented", "later" } do
	Steps[Step]()
	P.meet(Step)
	P.meet(Step .. " seen")
end
--- client
local Players = game:GetService("Players")
local Shared = Storage:WaitForChild("SharedDelivery")
local Private = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("PrivateDelivery")
local Direct = Storage:WaitForChild("Direct")
local Later = Storage:WaitForChild("Later")
local Kept = Shared:WaitForChild("Kept")
local Gone = Shared:WaitForChild("Gone")
local KeptPrivate = Private:WaitForChild("KeptPrivate")
local KeptDirect = Direct:WaitForChild("KeptDirect")
local Stays = Shared:WaitForChild("Stays")
local StaysDirect = Direct:WaitForChild("StaysDirect")
local StaysLater = Later:WaitForChild("StaysLater")
for _, Model in { Kept, Gone, KeptPrivate, KeptDirect } do
	Model:WaitForChild("Root")
	Model:WaitForChild("Body")
end
for _, Folder in { Stays, StaysDirect, StaysLater } do
	Folder:WaitForChild("Inner")
end
local Events = {}
for _, Each in { Shared, Private, Direct, Later, Kept, Kept.Root, Gone, Gone.Root, KeptPrivate, KeptPrivate.Body, KeptDirect, KeptDirect.Root, Stays, Stays.Inner, StaysDirect, StaysDirect.Inner, StaysLater, StaysLater.Inner } do
	local Name = if Each:IsA("Part") or Each.Name == "Inner" then Each.Parent.Name .. "." .. Each.Name else Each.Name
	Each.Destroying:Connect(function()
		table.insert(Events, Name .. " Destroying")
	end)
end
local function Rigged(Model)
	local Root = Model:FindFirstChild("Root")
	return `{Model.Name} parent {tostring(Model.Parent)} children {#Model:GetChildren()} primary {tostring(Model.PrimaryPart)} root parent {tostring(Root and Root.Parent)}`
end
local function Held(Folder)
	return `{Folder.Name} parent {tostring(Folder.Parent)} children {#Folder:GetChildren()}`
end
P.meet("ready")
-- a folder of the client's own, with no parent (as a client keeps what is delivered to it)
local Mine = Instance.new("Folder")
Mine.Name = "Mine"
for _, Model in { Kept, Gone, KeptPrivate, KeptDirect } do
	Model.Parent = Mine
end
print("moved: " .. Rigged(Kept) .. " / " .. Rigged(KeptPrivate) .. " / " .. Rigged(KeptDirect))
P.meet("moved")
local Seen = {
	gone = function()
		return Rigged(Gone) .. " / " .. Rigged(Kept)
	end,
	destroyed = function()
		return Held(Shared) .. " / " .. Held(Private) .. " / " .. Rigged(Kept) .. " / " .. Rigged(KeptPrivate) .. " / " .. Held(Stays)
	end,
	direct = function()
		return Held(Direct) .. " / " .. Rigged(KeptDirect) .. " / " .. Held(StaysDirect)
	end,
	unparented = function()
		return Held(Later) .. " / " .. Held(StaysLater)
	end,
	later = function()
		return Held(Later) .. " / " .. Held(StaysLater)
	end,
}
for _, Step in { "gone", "destroyed", "direct", "unparented", "later" } do
	P.meet(Step)
	for _ = 1, 5 do
		task.wait()
	end
	print(Step .. ": " .. Seen[Step]() .. " / Mine children " .. #Mine:GetChildren())
	print(Step .. " events: " .. table.concat(Events, ", "))
	table.clear(Events)
	P.meet(Step .. " seen")
end
