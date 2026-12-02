-- The audio mixer's clock (E15): SoundService:GetMixerTime (seconds less 2^32, in 1,024-sample blocks at 48 kHz, moving on between
-- and within frames), and AudioPlayer's scheduled Play(t) / Stop(t) with their action ids (one count a session, from 0) and Cancel; a
-- server raises for a time. A client's mixer runs in real time: the lines print ranges.
P.sync()
local Count = P.frames()
local SoundService = game:GetService("SoundService")
local Offset = 4294967296
local Mixer = SoundService:GetMixerTime()
print("type", typeof(Mixer), "seconds in 0..1e6", Mixer + Offset > 0 and Mixer + Offset < 1e6)
local function Block(Value)
	local Samples = (Value + Offset) * 48000
	return math.abs(Samples / 1024 - math.round(Samples / 1024)) < 1e-3, math.abs(Samples / 128 - math.round(Samples / 128)) < 1e-3
end
local Moves, Steps = 0, {}
local Last = Mixer
for _ = 1, 20 do
	task.wait()
	local Now = SoundService:GetMixerTime()
	if Now > Last then
		Moves += 1
		table.insert(Steps, math.round((Now - Last) * 48000 / 1024 * 1000) / 1000)
	end
	Last = Now
end
local Whole = true
for _, Step in Steps do
	Whole = Whole and Step == math.floor(Step)
end
print("moved in 15..20 of 20 frames", Moves >= 15, "by whole blocks", Whole)
local Before = SoundService:GetMixerTime()
local C0 = os.clock()
while os.clock() - C0 < 0.05 do
end
print("moves within a frame", SoundService:GetMixerTime() > Before)
-- scheduled plays and stops
local A = Instance.new("AudioPlayer")
A.Asset = "rbxasset://sounds/action_falling.ogg"
A.Parent = workspace
while not A.IsReady do
	task.wait()
end
A.Changed:Connect(function(Property)
	if Property == "IsPlaying" then
		print(`  Changed IsPlaying {A.IsPlaying}`)
	end
end)
local Ok, Play = pcall(A.Play, A, SoundService:GetMixerTime() + 0.3)
print("play ahead", Ok, if Ok then Play else P.err(Play), A.IsPlaying)
if not Ok then
	print("stop ahead", P.try(A.Stop, A, SoundService:GetMixerTime() + 0.3))
	print("play now", P.try(A.Play, A), A.IsPlaying)
	print("cancel", A:Cancel(0), A:Cancel(-1))
	task.wait()
	A:Stop()
	task.wait()
	A:Destroy()
	return
end
print("id type", typeof(Play), "cancel it", A:Cancel(Play), A:Cancel(Play))
for _ = 1, 3 do
	task.wait()
end
print("played from the call", A.IsPlaying, A.TimePosition > 0.03)
local Stop = A:Stop(SoundService:GetMixerTime() + 0.3)
print("stop ahead", Stop == Play + 1, A.IsPlaying)
local Start = Count()
while A.IsPlaying and Count() - Start < 60 do
	task.wait()
end
print("stopped in 14..24 frames", Count() - Start >= 14 and Count() - Start <= 24, "cancel after", A:Cancel(Stop))
local Kept = A.TimePosition
print("position kept", Kept > 0.3, A.TimePosition == Kept)
local Third = A:Stop(SoundService:GetMixerTime() + 10)
print("stop far ahead", Third == Stop + 1, "cancelled", A:Cancel(Third), A:Cancel(Third))
print("play past", P.try(A.Play, A, SoundService:GetMixerTime() - 1), A.IsPlaying)
print("stop past", P.try(A.Stop, A, SoundService:GetMixerTime() - 1), A.IsPlaying)
local B = Instance.new("AudioPlayer")
local Fourth = B:Stop(SoundService:GetMixerTime() + 5)
print("another player counts on", Fourth == Third + 1, B:Cancel(Fourth))
B:Destroy()
task.wait()
A:Destroy()
