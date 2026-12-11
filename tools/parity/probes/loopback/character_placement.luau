-- parity: loopback place=studio
-- Where a load puts its character, and the SpawnerService a server's first load makes (src/lua/server.luau Place, src/services/
-- players.rs make_spawner). A server Script makes no character itself (CharacterAutoLoads off): a script's Character write, then
-- loads of StarterCharacters of the probe's own (one part; a quarter-turned part; a tilted part; loose parts 5 studs tall) and of the
-- default R15 rig, on SpawnLocations sized either side of where a random point gives way to the centre ((X - 2)(Z - 2) against twice
-- the copy's width times its height), with how far from the centre a random point goes and how high each lands. Heights a server
-- lands to the bit as r-engine does are printed whole; a lift onto the spawn carries float steps r-engine does not follow (rounded here).
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
--- server
Players.CharacterAutoLoads = false
local Order = {}
game.ChildAdded:Connect(function(C)
	if C.ClassName == "SpawnerService" then
		table.insert(Order, "game.ChildAdded SpawnerService")
	end
end)
local function Spawner()
	local Found = game:FindService("SpawnerService")
	if Found == nil then
		return "nil"
	end
	local Children = game:GetChildren()
	return Found.ClassName .. " " .. Found.Name .. ", archivable " .. tostring(Found.Archivable) .. ", in the DataModel " .. tostring(Found.Parent == game) .. ", its last child " .. tostring(Children[#Children] == Found) .. ", children " .. #Found:GetChildren()
end
print("start: " .. Spawner())
local Me = P.player()
Me.CanLoadCharacterAppearance = false
Me.CharacterAdded:Connect(function()
	table.insert(Order, "CharacterAdded")
end)
Me:GetPropertyChangedSignal("Character"):Connect(function()
	table.insert(Order, "Character changed")
end)
workspace.ChildAdded:Connect(function(C)
	if C:IsA("Model") then
		table.insert(Order, "Workspace.ChildAdded " .. C.Name)
	end
end)
task.wait(0.2)
local function V(X, Y, Z)
	return Vector3.new(X, Y, Z)
end
-- a StarterCharacter: { {name, size, offset from the root's centre}, ... } of loose parts, the first the root, all turned by Turn
local function Rig(Spec, Turn)
	local M = Instance.new("Model")
	M.Name = "StarterCharacter"
	local Root
	for Index, Item in Spec do
		local Q = Instance.new("Part")
		Q.Name = if Index == 1 then "HumanoidRootPart" else Item[1]
		Q.Size = Item[2]
		Q.CFrame = CFrame.new(V(0, 3, 0) + Item[3]) * (Turn or CFrame.identity)
		Q.Parent = M
		if Index == 1 then
			Root = Q
		end
	end
	Instance.new("Humanoid").Parent = M
	M.PrimaryPart = Root
	return M
end
-- the SpawnerService: none for a script's Character write, made by the first load
local Written = Rig({ { "R", V(2, 2, 1), V(0, 0, 0) } })
Written.Name = "Written"
Written.Parent = workspace
table.clear(Order)
Me.Character = Written
task.wait()
print("a script's Character: " .. Spawner())
Me.Character = nil
Written:Destroy()
task.wait()
table.clear(Order)
local Template = Rig({ { "R", V(2, 2, 1), V(0, 0, 0) } })
Template.Parent = StarterPlayer
Me:LoadCharacter()
print("the first load, at its return: " .. Spawner())
task.wait()
print("the first load's events: " .. table.concat(Order, ", "))
local Service = game:FindService("SpawnerService")
print("GetService the same: " .. tostring(game:GetService("SpawnerService") == Service))
print("rename", P.try(function()
	Service.Name = "Renamed"
end), Service.Name)
local function Text(Result)
	return (string.gsub(Result, game.Name, "<game>"))
end
print("parent nil", Text(P.try(function()
	Service.Parent = nil
end)))
print("destroy", Text(P.try(function()
	Service:Destroy()
end)), tostring(Service.Parent == game))
Service.Name = "SpawnerService"
Me.Character:Destroy()
task.wait()
print("its character destroyed: " .. Spawner())
Template:Destroy()

-- a random point or the centre: six loads a spawn, how many on its centre
local S = Instance.new("SpawnLocation")
S.Anchored = true
S.Duration = 0
S.Position = V(50, 10, 50)
S.Parent = workspace
local Rigs = {
	{ "one part 2 x 2 x 1", { { "R", V(2, 2, 1), V(0, 0, 0) } }, nil, { V(4, 1, 4), V(6, 1, 4), V(4, 1, 6), V(9, 1, 3), V(10, 1, 3), V(5.9, 1, 4), V(24, 1, 2) } },
	{ "one part 1 x 1 x 4", { { "R", V(1, 1, 4), V(0, 0, 0) } }, nil, { V(4, 1, 3), V(3.9, 1, 3) } },
	{ "one part 4 x 1 x 1 turned a quarter", { { "R", V(4, 1, 1), V(0, 0, 0) } }, CFrame.Angles(0, math.pi / 2, 0), { V(4, 1, 3), V(9, 1, 3), V(10, 1, 3) } },
	{ "one part 1 x 1 x 1", { { "R", V(1, 1, 1), V(0, 0, 0) } }, nil, { V(0.5, 1, 0.5), V(3, 1, 3), V(4, 1, 3) } },
	{ "loose parts 5 studs tall", { { "R", V(2, 2, 1), V(0, 0, 0) }, { "Head", V(2, 1, 1), V(0, 1.5, 0) }, { "Arm", V(1, 2, 1), V(1.5, 0, 0) }, { "Leg", V(1, 2, 1), V(0.5, -2, 0) } }, nil, { V(16, 1, 4), V(17, 1, 4), V(9, 1, 4), V(7, 1, 7), V(8, 1, 8) } },
	{ "the default R15", nil, nil, { V(8, 1, 8), V(8.44, 1, 8.44), V(9, 1, 8), V(8.5, 1, 8.5), V(4, 1, 40) } },
}
for _, Turned in { false, true } do
	S.Orientation = if Turned then V(0, 90, 0) else V(0, 0, 0)
	for _, Entry in Rigs do
		local Made = if Entry[2] then Rig(Entry[2], Entry[3]) else nil
		if Made then
			Made.Parent = StarterPlayer
		end
		local Rows = {}
		for _, Size in Entry[4] do
			S.Size = Size
			local Centred = 0
			for _ = 1, 6 do
				Me:LoadCharacter()
				local Root = Me.Character.HumanoidRootPart.Position
				if math.abs(Root.X - 50) < 1e-4 and math.abs(Root.Z - 50) < 1e-4 then
					Centred += 1
				end
				task.wait()
			end
			table.insert(Rows, string.format("%g x %g %d", Size.X, Size.Z, Centred))
		end
		print((if Turned then "turned spawn, " else "") .. Entry[1] .. ", centred of 6: " .. table.concat(Rows, ", "))
		if Made then
			Made:Destroy()
		end
	end
end
S.Orientation = V(0, 0, 0)
-- a random point's reach: a stud in from each edge of the top (thirty loads on a 12 x 4 spawn)
Template = Rig({ { "R", V(2, 2, 1), V(0, 0, 0) } })
Template.Parent = StarterPlayer
S.Size = V(12, 1, 4)
local Inside, BeyondX, BeyondZ = true, false, false
for _ = 1, 30 do
	Me:LoadCharacter()
	local Root = Me.Character.HumanoidRootPart.Position
	Inside = Inside and math.abs(Root.X - 50) <= 5 + 1e-4 and math.abs(Root.Z - 50) <= 1 + 1e-4
	BeyondX = BeyondX or math.abs(Root.X - 50) > 3
	BeyondZ = BeyondZ or math.abs(Root.Z - 50) > 0.5
	task.wait()
end
print("12 x 4, a random point a stud in from its edges: within 5 and 1 " .. tostring(Inside) .. ", beyond 3 and 0.5 " .. tostring(BeyondX) .. " " .. tostring(BeyondZ))
-- the heights: a random point (the lowest part 0.01 above the top, to the bit), the centre of a spawn too small (lifted onto it:
-- rounded)
for _, Y in { 10, 0, 100, 500 } do
	S.Size = V(12, 1, 12)
	S.Position = V(50, Y, 50)
	Me:LoadCharacter()
	local Random = Me.Character.HumanoidRootPart.Position.Y
	S.Size = V(3, 1, 3)
	Me:LoadCharacter()
	print(string.format("one part on a spawn at %g: a random point %s, the centre %.4f", Y, P.num(Random), Me.Character.HumanoidRootPart.Position.Y))
	task.wait()
end
Template:Destroy()
-- a turned or tilted StarterCharacter: turned to the spawn's heading, as high as its box made before the turn
for _, Case in { { "a quarter turn", V(4, 1, 1), CFrame.Angles(0, math.pi / 2, 0) }, { "a tilt", V(2, 2, 1), CFrame.Angles(math.rad(20), 0, 0) } } do
	local Made = Rig({ { "R", Case[2], V(0, 0, 0) } }, Case[3])
	Made.Parent = StarterPlayer
	for _, Where in { "no spawn", "a spawn", "a turned spawn" } do
		S.Parent = if Where == "no spawn" then nil else workspace
		S.Orientation = if Where == "a turned spawn" then V(0, 90, 0) else V(0, 0, 0)
		S.Size = V(30, 1, 30)
		S.Position = V(50, 10, 50)
		Me:LoadCharacter()
		local Root = Me.Character.HumanoidRootPart
		local Turn = {}
		for _, Component in { select(4, Root.CFrame:GetComponents()) } do
			table.insert(Turn, P.num(math.floor(Component * 10000 + 0.5) / 10000))
		end
		print("a StarterCharacter with " .. Case[1] .. ", " .. Where .. ": turned " .. table.concat(Turn, " ") .. ", at " .. P.num(Root.Position.Y))
		task.wait()
	end
	Made:Destroy()
end
-- the default R15 rig: its root's height
S.Orientation = V(0, 0, 0)
for _, Case in { { "no spawn" }, { "a 12 x 12 spawn at 10", V(12, 1, 12), 10 }, { "the centre of a 6 x 6 spawn at 10", V(6, 1, 6), 10 }, { "the centre of a 6 x 6 spawn at 0", V(6, 1, 6), 0 }, { "the centre of a 6 x 6 spawn at 50", V(6, 1, 6), 50 } } do
	S.Parent = if Case[2] then workspace else nil
	if Case[2] then
		S.Size = Case[2]
		S.Position = V(50, Case[3], 50)
	end
	Me:LoadCharacter()
	print("the default R15, " .. Case[1] .. ": root at " .. P.num(Me.Character.HumanoidRootPart.Position.Y))
	task.wait()
end
S:Destroy()
P.meet("end")
--- client
P.meet("end")
-- (a client makes a SpawnerService of its own when its character spawns on a SpawnLocation)
print("SpawnerService: " .. tostring(game:FindService("SpawnerService")))
