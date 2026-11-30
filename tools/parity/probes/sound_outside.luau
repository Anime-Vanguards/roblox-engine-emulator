-- A Sound's methods with no parent, in a parentless Folder and in the Workspace, in a client and a server: with no parent, Play,
-- Pause, Resume and Stop change Playing (its Changed fires) but fire none of Played, Paused, Resumed and Stopped; in a parentless
-- Folder, outside the DataModel as it is, they fire them, as in the Workspace. No asset loads (an empty SoundId and an id no asset
-- has), so nothing is heard either way.
local RunService = game:GetService("RunService")
local Server = RunService:IsServer()
P.sync()
local Log = {}
local function Watch(S)
	for _, Event in { "Played", "Paused", "Resumed", "Stopped" } do
		S[Event]:Connect(function()
			table.insert(Log, Event)
		end)
	end
	S.Changed:Connect(function(Name)
		if Name == "Playing" or Name == "TimePosition" then
			table.insert(Log, "Changed(" .. Name .. ")")
		end
	end)
end
-- each call, then what fired by the next frame
local function Step(Label, S, Action)
	table.clear(Log)
	Action()
	local Playing = S.Playing
	task.wait()
	task.wait()
	print(Label, "Playing=" .. tostring(Playing), "|", table.concat(Log, ","), "| TP=" .. P.num(S.TimePosition))
end
local function Calls(Name, S)
	Step(Name .. " play", S, function() S:Play() end)
	Step(Name .. " pause", S, function() S:Pause() end)
	Step(Name .. " resume", S, function() S:Resume() end)
	Step(Name .. " stop", S, function() S:Stop() end)
	Step(Name .. " written-play", S, function()
		S.TimePosition = 0.25
		S:Play()
	end)
	Step(Name .. " playing-false", S, function() S.Playing = false end)
	Step(Name .. " play-stop", S, function()
		S:Play()
		S:Stop()
	end)
end
for _, Case in { { "empty", "" }, { "none", "rbxassetid://999999999999999999" } } do
	local Name, Id = Case[1], Case[2]
	local S = Instance.new("Sound")
	Watch(S)
	S.SoundId = Id
	Calls(Name .. " unparented", S)
	local Holder = Instance.new("Folder")
	S.Parent = Holder
	Calls(Name .. " in a parentless folder", S)
	Holder.Parent = workspace
	for _ = 1, 3 do
		task.wait()
	end
	S:Stop()
	task.wait()
	Calls(Name .. " in the workspace", S)
	Holder:Destroy()
end
print("done", Server)
