-- parity: loopback
-- A server's Sound as its client sees it (no asset: an empty SoundId): the server's Play, Pause, Resume, Stop, Playing and
-- TimePosition writes, and what the client's copy fires and reads after each (its events by name, Changed of Playing and
-- TimePosition, and Playing / IsPlaying / IsPaused / TimePosition).
local Steps = { "play", "pause", "resume", "write-tp", "play-again", "stop", "playing-true", "playing-false", "stop-paused" }
--- server
P.player()
local S = Instance.new("Sound")
S.Name = "ReplicatedSound"
S.Parent = workspace
local Actions = {
	play = function() S:Play() end,
	pause = function() S:Pause() end,
	resume = function() S:Resume() end,
	["write-tp"] = function() S.TimePosition = 0.25 end,
	["play-again"] = function() S:Play() end,
	stop = function() S:Stop() end,
	["playing-true"] = function() S.Playing = true end,
	["playing-false"] = function() S.Playing = false end,
	["stop-paused"] = function() S:Stop() end,
}
P.meet("ready")
for _, Step in Steps do
	P.meet(Step)
	Actions[Step]()
	P.meet(Step .. " seen")
end
--- client
local S = workspace:WaitForChild("ReplicatedSound")
local Events = {}
for _, Event in { "Played", "Paused", "Resumed", "Stopped", "Ended", "Loaded", "DidLoop" } do
	S[Event]:Connect(function()
		table.insert(Events, Event)
	end)
end
S.Changed:Connect(function(Name)
	if Name == "Playing" or Name == "TimePosition" then
		table.insert(Events, "Changed(" .. Name .. ")")
	end
end)
P.meet("ready")
for _, Step in Steps do
	P.meet(Step)
	-- (what the server's frame sent arrives by the next frames)
	for _ = 1, 4 do
		task.wait()
	end
	P.meet(Step .. " seen")
	print(Step, table.concat(Events, ","), "|", "Playing=" .. tostring(S.Playing), "IsPlaying=" .. tostring(S.IsPlaying), "IsPaused=" .. tostring(S.IsPaused), "TP=" .. P.num(S.TimePosition))
	table.clear(Events)
end
