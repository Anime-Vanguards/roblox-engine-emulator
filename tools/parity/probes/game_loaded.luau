-- DataModel:IsLoaded and Loaded where a game's code runs: a client's code after its load reads true, its Loaded fired before
-- (it fires no more); a server's game is never loaded: false at its scripts, resumptions and frames, its Loaded never fires.
-- (A client's ReplicatedFirst scripts start before the load, its other scripts' starts and then Loaded come with it: a session's
-- boot, which a probe's code does not see: services/starting.rs "Loaded", loopback_tests.rs.)
local RunService = game:GetService("RunService")
local Fired = 0
local Connection = game.Loaded:Connect(function()
	Fired += 1
end)
print("start", game:IsLoaded())
task.defer(function()
	print("deferred", game:IsLoaded(), Fired)
end)
task.wait()
print("resumed", game:IsLoaded(), Fired)
for _ = 1, 10 do
	RunService.Heartbeat:Wait()
end
print("ten frames", game:IsLoaded(), Fired)
Connection:Disconnect()
print("values", select("#", game:IsLoaded()), typeof(game.Loaded), game:IsLoaded(1, "x"))
