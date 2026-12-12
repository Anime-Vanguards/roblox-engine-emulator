-- parity: loopback joints=off web=off physics=on
-- A neck lost on a rig one side moves and the other watches: which side kills the Humanoid, whether its joints break on each, and
-- whether the server then looks after the corpse's head. NPCs the server and the client move, and the player's own character with
-- default settings (joined by Motor6Ds); the neck destroyed by either side, with the rig taken back by the server in the same frame, with Health set to 0
-- a few steps later, and a death with RequiresNeck off. The joints are those that still hold two parts of the model.
local Players = game:GetService("Players")
local V = Vector3.new
local Server = P.side == "server"
local Me = P.player()
local function Wait(Count)
	for _ = 1, Count do
		task.wait()
	end
end
local function Joints(Model)
	local Count = 0
	for _, Object in Model:GetDescendants() do
		if Object:IsA("JointInstance") and Object.Part0 and Object.Part1 or Object:IsA("AnimationConstraint") and Object.Attachment0 and Object.Attachment1 then
			Count += 1
		end
	end
	return Count
end
local function Neck(Model)
	for _, Object in Model:GetDescendants() do
		if Object.Name == "Neck" and (Object:IsA("JointInstance") or Object:IsA("AnimationConstraint")) then
			return Object
		end
	end
	return nil
end
local function NeckGone(Model)
	Neck(Model):Destroy()
end
local function Kill(Model)
	Model:FindFirstChildOfClass("Humanoid").Health = 0
end
-- name, the server's part, the client's part
local Cases = {
	{ "health 0", Kill },
	{ "server neck gone", NeckGone },
	{ "client neck gone", nil, NeckGone },
	{ "server neck gone, taken back", function(M)
		NeckGone(M)
		M.HumanoidRootPart:SetNetworkOwner(nil)
	end },
	{ "server neck gone, health 0 after", function(M)
		NeckGone(M)
		Wait(4)
		Kill(M)
	end },
	{ "client neck gone, health 0 after", function(M)
		Wait(20)
		Kill(M)
	end, NeckGone },
	{ "neck not needed, health 0", function(M)
		M:FindFirstChildOfClass("Humanoid").RequiresNeck = false
		Wait(20)
		Kill(M)
	end },
	{ "neck not needed and gone, health 0", function(M)
		M:FindFirstChildOfClass("Humanoid").RequiresNeck = false
		Wait(20)
		NeckGone(M)
		Wait(4)
		Kill(M)
	end },
}
local function Run(Kind, Index, Case, Model)
	local Tag = `{Kind}{Index}`
	local H = Model:FindFirstChildOfClass("Humanoid")
	local Died = 0
	local Conn = H.Died:Connect(function()
		Died += 1
	end)
	local Before = Joints(Model)
	P.meet(Tag .. "ready")
	local Act = if Server then Case[2] else Case[3]
	if Act then
		Act(Model)
	end
	Wait(90)
	local After = Joints(Model)
	local State, Health = H:GetState().Name, H.Health
	P.meet(Tag .. "dead")
	if Server then
		Model.Head.CanCollide = false
	end
	Wait(40)
	-- (the death and what it did to the body apart: each is a rule of its own)
	print(`{Kind}, {Case[1]}: {State} health {Health} died {Died}`)
	print(`{Kind}, {Case[1]}, body: joints {if After == Before then "all" elseif After == 0 then "none" elseif After == Before - 1 then "all but one" else After}, head {Model.Head.CanCollide}`)
	Conn:Disconnect()
	P.meet(Tag .. "read")
end
--- server
Players.RespawnTime = 1000
local Floor = Instance.new("Part")
Floor.Name, Floor.Anchored, Floor.Size, Floor.Position = "Ground", true, V(400, 1, 400), V(0, -0.5, 0)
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
		local M, Root = Npc(`{Kind} {Index}`, V(Index * 12 - 50, 3, if Kind == "server npc" then 30 else -30))
		Root:SetNetworkOwner(if Kind == "server npc" then nil else Me)
		P.meet(`{Kind}{Index}made`)
		Wait(40)
		Run(Kind, Index, Case, M)
		M:Destroy()
	end
end
for Index, Case in Cases do
	Me:LoadCharacter()
	P.meet(`player{Index}made`)
	Wait(80)
	Run("player", Index, Case, Me.Character)
end
--- client
for _, Kind in { "server npc", "client npc" } do
	for Index, Case in Cases do
		P.meet(`{Kind}{Index}made`)
		local M = workspace:WaitForChild(`{Kind} {Index}`, 20)
		Wait(40)
		Run(Kind, Index, Case, M)
	end
end
for Index, Case in Cases do
	P.meet(`player{Index}made`)
	Wait(80)
	Run("player", Index, Case, Me.Character)
end
