-- parity: loopback web=off physics=on
-- A dead Humanoid's head between a server and its client: which side gives it CanCollide back, and what the other one sees. NPC
-- corpses the server and the client own, then the player's own character with default settings: a head that stopped colliding
-- before the death or after it, written by either side, and a head put in its place by either side. Each side prints, for every
-- head it saw, how it ended and how often its signal fired (a later head's signals are left out: it can reach the other side
-- before or after the write that follows it); the server also prints who simulates the root and the head after a death.
local Players = game:GetService("Players")
local V = Vector3.new
local Server = P.side == "server"
local Log, Heads, Conns = {}, {}, {}
local function Note(When)
	for Index, Head in Heads do
		table.insert(Log, `{When} head{Index} {Head.Part.CanCollide}{if Index == 1 then ` fired {Head.Fired}` else ""}`)
	end
end
local function Follow(Part)
	for _, Head in Heads do
		if Head.Part == Part then
			return
		end
	end
	local Head = { Part = Part, Fired = 0 }
	table.insert(Heads, Head)
	table.insert(Conns, Part:GetPropertyChangedSignal("CanCollide"):Connect(function()
		Head.Fired += 1
	end))
end
local function Start(Model)
	table.clear(Log)
	table.clear(Heads)
	Follow(Model:WaitForChild("Head", 10))
	table.insert(Conns, Model.ChildAdded:Connect(function(Child)
		if Child:IsA("BasePart") and Child.Name == "Head" then
			Follow(Child)
		end
	end))
end
local function Stop(Name, Model)
	for _, Conn in Conns do
		Conn:Disconnect()
	end
	table.clear(Conns)
	local H = Model:FindFirstChildOfClass("Humanoid")
	print(`{Name}: {table.concat(Log, ", ")}; {if H then H:GetState().Name else "no humanoid"}`)
end
local function Wait(Count)
	for _ = 1, Count do
		task.wait()
	end
end
local function Swap(Model)
	local Old = Model:FindFirstChild("Head")
	local New = Instance.new("Part")
	New.Size, New.CanCollide, New.Anchored, New.CFrame = V(2, 1, 1), false, true, Old.CFrame + V(0, 8, 0)
	Old.Name = "Original"
	New.Name = "Head"
	New.Parent = Model
end
local function Off(Model)
	Model.Head.CanCollide = false
end
local function Nothing() end
-- name, who acts, before the death, after it
local Cases = {
	{ "server false before", true, Off, Nothing },
	{ "client false before", false, Off, Nothing },
	{ "server false after", true, Nothing, Off },
	{ "client false after", false, Nothing, Off },
	{ "server new head", true, Nothing, Swap },
	{ "client new head", false, Nothing, Swap },
}
local function Run(Kind, Index, Case, Model)
	local Name = `{Kind}, {Case[1]}`
	local Tag = `{Kind}{Index}`
	Start(Model)
	P.meet(Tag .. "watching")
	if Case[2] == Server then
		Case[3](Model)
	end
	Wait(10)
	P.meet(Tag .. "before")
	if Server then
		Model:FindFirstChildOfClass("Humanoid").Health = 0
	end
	Wait(30)
	Note("dead")
	P.meet(Tag .. "dead")
	if Server and Index == 1 then
		local function Owner(Part)
			local Found = Part and not Part:IsGrounded() and Part:GetNetworkOwner()
			return if Found then "client" else "server"
		end
		print(`{Kind}, dead: root {Owner(Model.HumanoidRootPart)}, head {Owner(Model.Head)}`)
	end
	if Case[2] == Server then
		Case[4](Model)
	end
	Wait(40)
	P.meet(Tag .. "after")
	Note("end")
	Stop(Name, Model)
	P.meet(Tag .. "read")
end
local Me = P.player()
--- server
Players.RespawnTime = 1000
local Floor = Instance.new("Part")
Floor.Name, Floor.Anchored, Floor.Size, Floor.Position = "Ground", true, V(200, 1, 200), V(0, -0.5, 0)
Floor.Parent = workspace
local function Npc(Name, At)
	local M = Instance.new("Model")
	M.Name = Name
	local function Limb(Label, Size, Offset, Parent, Joint, Collides)
		local Part = Instance.new("Part")
		Part.Name, Part.Size, Part.CFrame, Part.CanCollide = Label, Size, CFrame.new(At + Offset), Collides == true
		Part.Parent = M
		if Parent then
			local J = Instance.new("Motor6D")
			J.Name, J.Part0, J.Part1, J.C0 = Joint, Parent, Part, Parent.CFrame:ToObjectSpace(Part.CFrame)
			J.Parent = Parent
		end
		return Part
	end
	local Root = Limb("HumanoidRootPart", V(2, 2, 1), Vector3.zero)
	local Torso = Limb("Torso", V(2, 2, 1), Vector3.zero, Root, "RootJoint", true)
	Limb("Head", V(2, 1, 1), V(0, 1.5, 0), Torso, "Neck", true)
	for Side, Sign in { Left = -1, Right = 1 } do
		Limb(Side .. " Arm", V(1, 2, 1), V(Sign * 1.5, 0, 0), Torso, Side .. " Shoulder")
		Limb(Side .. " Leg", V(1, 2, 1), V(Sign * 0.5, -2, 0), Torso, Side .. " Hip")
	end
	Instance.new("Humanoid").Parent = M
	M.PrimaryPart = Root
	M.Parent = workspace
	return M, Root
end
while not Me.Character or not Me.Character:FindFirstChild("HumanoidRootPart") do
	task.wait()
end
for _, Kind in { "server npc", "client npc" } do
	for Index, Case in Cases do
		local M, Root = Npc(`{Kind} {Index}`, V(Index * 12, 3, if Kind == "server npc" then 30 else -30))
		Root:SetNetworkOwner(if Kind == "server npc" then nil else Me)
		P.meet(`{Kind}{Index}made`)
		Wait(20)
		Run(Kind, Index, Case, M)
		M:Destroy()
	end
end
for Index, Case in Cases do
	Me:LoadCharacter()
	P.meet(`player{Index}made`)
	Wait(60)
	Run("player", Index, Case, Me.Character)
end
--- client
for _, Kind in { "server npc", "client npc" } do
	for Index, Case in Cases do
		P.meet(`{Kind}{Index}made`)
		local M = workspace:WaitForChild(`{Kind} {Index}`, 20)
		Wait(20)
		Run(Kind, Index, Case, M)
	end
end
for Index, Case in Cases do
	P.meet(`player{Index}made`)
	Wait(60)
	Run("player", Index, Case, Me.Character)
end
