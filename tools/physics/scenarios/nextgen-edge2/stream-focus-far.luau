-- physics: frames=180 context=loopback tags=startup,streaming,replication
-- Observe client arrival of a distant support with replication focus 4,096 studs away.
--- server
workspace.Gravity = 0
local player = assert(game:GetService("Players"):GetPlayers()[1], "connected player required")

local originalFocus = player.ReplicationFocus

local marker = PH.part({
	Name = "FocusMarker",
	Size = Vector3.new(2, 2, 2),
	Position = Vector3.new(0, 25, 0),
	Anchored = true,
	CanCollide = false,
})

local support = PH.part({
	Name = "FocusSupportFar",
	Size = Vector3.new(14, 2, 14),
	Position = Vector3.new(4096, 20, 0),
	Anchored = true,
})

-- Keep the two clock probes in a streamed region throughout the 180-frame sample.
local clockFocus = PH.part({
	Name = "ClockFocusFar",
	Position = Vector3.new(0, 1500, 16448),
	Anchored = true,
	CanCollide = false,
})
player:AddReplicationFocus(clockFocus)
player.ReplicationFocus = marker
PH.note("streaming", workspace.StreamingEnabled)
PH.note("focus-applied", player.ReplicationFocus == marker)
PH.trace(support)

PH.run()
player.ReplicationFocus = originalFocus
player:RemoveReplicationFocus(clockFocus)

--- client
workspace.Gravity = 0
local clockFocus = workspace:WaitForChild("ClockFocusFar", 3)
PH.note("clock-region-present", clockFocus ~= nil)
PH.note("streaming", workspace.StreamingEnabled)

local seen = false
for frame = 1, 180 do
	PH.at(frame, function()
		local present = workspace:FindFirstChild("FocusSupportFar") ~= nil
		if present and not seen then PH.note("arrival", frame) end
		seen = seen or present
		if frame % 30 == 0 then PH.note("support-present", present) end
	end)
end

local clock = PH.part({ Name = "LocalMarker", Anchored = true, CanCollide = false, Position = Vector3.new(0, 100, 0) })
PH.trace(clock)

PH.run()
PH.note("ever-present", seen)
