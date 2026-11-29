-- A Sound's transport where no asset loads, in a client and a server: an empty SoundId and an id no asset has. Its methods'
-- events and when they fire nothing, Playing and TimePosition writes, what IsPlaying / IsPaused / IsLoaded / TimeLength read,
-- where Play starts, PlaybackSpeed's limits and SoundService:PlayLocalSound. (A loaded Sound's length, playhead, end and loops
-- need an asset: src/world/sound_tests.rs keeps those rules, measured on own tones.)
local RunService = game:GetService("RunService")
local Server = RunService:IsServer()
P.sync()
local Log = {}
local function Watch(S)
	for _, Event in { "Played", "Paused", "Resumed", "Stopped", "Ended", "Loaded", "DidLoop" } do
		S[Event]:Connect(function(Id, Count)
			table.insert(Log, Event .. "(" .. (if Id == S.SoundId then "id" else '"' .. P.text(tostring(Id)) .. '"') .. (if Count then "," .. P.num(Count) else "") .. ")")
		end)
	end
	S.Changed:Connect(function(Name)
		if Name == "Playing" or Name == "TimePosition" or Name == "IsLoaded" or Name == "TimeLength" or Name == "PlaybackSpeed" then
			table.insert(Log, "Changed(" .. Name .. ")")
		end
	end)
end
local function State(S)
	return "TP=" .. P.num(S.TimePosition) .. " Playing=" .. tostring(S.Playing) .. " IsPlaying=" .. tostring(S.IsPlaying) .. " isPlaying="
		.. tostring(S.isPlaying) .. " IsPaused=" .. tostring(S.IsPaused) .. " IsLoaded=" .. tostring(S.IsLoaded) .. " TimeLength="
		.. P.num(S.TimeLength)
end
-- each step's own actions, then what fired by the next frame
local function Step(Label, S, Action)
	table.clear(Log)
	Action()
	local Now = State(S)
	task.wait()
	task.wait()
	print(Label, Now, "|", table.concat(Log, ","), "| then", State(S))
end
for _, Case in { { "empty", "" }, { "none", "rbxassetid://999999999999999999" } } do
	local Name, Id = Case[1], Case[2]
	local S = Instance.new("Sound")
	Watch(S)
	S.SoundId = Id
	S.Parent = workspace
	for _ = 1, 5 do
		task.wait()
	end
	print(Name, "at rest", State(S))
	Step(Name .. " pause-at-rest", S, function() S:Pause() end)
	Step(Name .. " stop-at-rest", S, function() S:Stop() end)
	Step(Name .. " resume-at-rest", S, function() S:Resume() end)
	Step(Name .. " resume-playing", S, function() S:Resume() end)
	Step(Name .. " play-playing", S, function() S:Play() end)
	Step(Name .. " write-tp", S, function() S.TimePosition = 0.25 end)
	Step(Name .. " pause", S, function() S:Pause() end)
	Step(Name .. " pause-paused", S, function() S:Pause() end)
	Step(Name .. " stop-paused", S, function() S:Stop() end)
	Step(Name .. " play-from-written", S, function() S:Play() end)
	Step(Name .. " stop", S, function() S:Stop() end)
	Step(Name .. " play-after-stop", S, function() S:Play() end)
	Step(Name .. " playing-false", S, function() S.Playing = false end)
	Step(Name .. " playing-true", S, function() S.Playing = true end)
	Step(Name .. " play-pause-resume", S, function()
		S:Play()
		S:Pause()
		S:Resume()
	end)
	Step(Name .. " stop-play-stop", S, function()
		S:Stop()
		S:Play()
		S:Stop()
	end)
	for _, Value in { 5, -1, 1.9999, 0 / 0, 0 } do
		S.TimePosition = Value
		print(Name, "tp write", if Value ~= Value then "nan" else P.num(Value), "reads", P.num(S.TimePosition))
	end
	for _, Value in { 2, -1, 0.001, 100, 0 / 0, 1 } do
		S.PlaybackSpeed = Value
		print(Name, "speed write", if Value ~= Value then "nan" else P.num(Value), "reads", P.num(S.PlaybackSpeed))
	end
	local Ok, Problem = pcall(function()
		game:GetService("SoundService"):PlayLocalSound(S)
	end)
	print(Name, "PlayLocalSound", Ok, if Ok then "" else P.err(Problem), State(S))
	S:Destroy()
end
print("done", Server)
