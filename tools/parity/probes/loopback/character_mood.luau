-- parity: loopback clients=2 place=studio core-scripts
-- Whose character a client plays the mood track on (src/world/character_mood.rs), when, with what values, and who sees it: each
-- client's view of both players' characters and of a character no player has, and the server's; then a new character and none.
-- Only tracks of the mood's asset are printed (Animate's own come and go at random). Each session's clients run their core scripts.
local Players = game:GetService("Players")
local MOOD = "14366558676"
local function IsMood(T)
	return T.Animation ~= nil and string.find(T.Animation.AnimationId, MOOD, 1, true) ~= nil
end
local function View(C)
	local H = C and C:FindFirstChildOfClass("Humanoid")
	local A = H and H:FindFirstChildOfClass("Animator")
	if not A then
		return "0"
	end
	local Out = {}
	for _, T in A:GetPlayingAnimationTracks() do
		if IsMood(T) then
			table.insert(Out, string.format("%s priority %s looped %s speed %.3f target %.3f weight %.3f length %.3f in %s", T.Name, T.Priority.Name, tostring(T.Looped), T.Speed, T.WeightTarget, T.WeightCurrent, T.Length, if T.Animation.Parent then T.Animation.Parent.Name else "nil"))
		end
	end
	return #Out .. (if #Out > 0 then ": " .. table.concat(Out, "; ") else "")
end
-- A real client's core scripts start a while after it joined: each side waits for the first mood of a first character
local function Warm(C)
	local Deadline = os.clock() + 20
	while View(C()) == "0" and os.clock() < Deadline do
		task.wait()
	end
end
--- server
Players.CharacterAutoLoads = false
local All = P.players()
for _, Player in All do
	Player.CanLoadCharacterAppearance = false
end
for I = 1, P.clients do
	All[I]:LoadCharacter()
end
P.meet("warm")
P.meet("ready")
for I = 1, P.clients do
	All[I]:LoadCharacter()
end
All[1].Character.Archivable = true
local Npc = All[1].Character:Clone()
Npc.Name = "Npc"
Npc:PivotTo(CFrame.new(40, 20, 0))
Npc.Parent = workspace
P.meet("seen")
for I = 1, P.clients do
	print("player " .. I .. " " .. View(All[I].Character))
end
print("npc " .. View(Npc))
P.meet("loaded")
All[1]:LoadCharacter()
P.meet("second")
All[1].Character = nil
P.meet("unset")
P.meet("end")
--- client
local Me = P.player()
local Added = 0
local Log = {}
local Seen = {}
local Characters = 0
Warm(function()
	return Me.Character
end)
P.meet("warm")
Me.CharacterAdded:Connect(function(C)
	Characters += 1
	local Number = Characters
	Added = os.clock()
	table.insert(Log, "character " .. Number .. " added, mood tracks " .. View(C))
	local A = C:WaitForChild("Humanoid"):WaitForChild("Animator")
	A.AnimationPlayed:Connect(function(T)
		if not IsMood(T) then
			return
		end
		local After = os.clock() - Added
		table.insert(Log, string.format("%d played %s, playing %s, weight %.3f, 0.1 s after the character: %s", Number, T.Name, tostring(T.IsPlaying), T.WeightCurrent, tostring(After > 0.08 and After < 0.25)))
		if not Seen[T] then
			Seen[T] = true
			T.Stopped:Connect(function()
				table.insert(Log, Number .. " stopped")
			end)
			T.Destroying:Connect(function()
				table.insert(Log, Number .. " destroyed")
			end)
		end
	end)
end)
local function Print(Stage)
	for _, Line in Log do
		print(Stage .. ": " .. Line)
	end
	table.clear(Log)
end
local First = Me.Character
P.meet("ready")
local All = P.players()
local Deadline = os.clock() + 10
local function Ready()
	for I = 1, P.clients do
		if not (All[I] and All[I].Character and All[I].Character:FindFirstChild("Humanoid")) then
			return false
		end
	end
	return Me.Character ~= First and workspace:FindFirstChild("Npc") ~= nil
end
while not Ready() and os.clock() < Deadline do
	task.wait()
end
task.wait(1)
Print("first")
for I = 1, P.clients do
	print("player " .. I .. " " .. View(All[I].Character))
end
print("npc " .. View(workspace:FindFirstChild("Npc")))
P.meet("seen")
P.meet("loaded")
task.wait(1)
Print("second")
P.meet("second")
task.wait(0.6)
Print("unset")
P.meet("unset")
P.meet("end")
