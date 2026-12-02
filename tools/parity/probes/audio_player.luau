-- The audio graph's AudioPlayer (E15) on Studio's own sound files: loading (IsReady, TimeLength), Play and Stop (nil answers,
-- IsPlaying, TimePosition kept), the playhead against the game clock, Ended and Looped, regions, writes while playing, PlaybackSpeed
-- and Volume limits, the three asset names, AutoLoad, AutoPlay, a parentless player, a Sound holding the asset, and the Changed
-- events each fires (in order: a client's audio runs in real time, an asset's decode taking one to three frames and a loop ending where
-- its mixer block falls, so the lines print no frame numbers and ranges for timings).
P.sync()
local Count = P.frames()
local Short, Long = "rbxasset://sounds/action_jump.mp3", "rbxasset://sounds/action_falling.ogg"
local function N(Value)
	return P.num(Value)
end
local function Watch(Object, Label, Quiet)
	for _, Name in { "Ended", "Looped" } do
		Object[Name]:Connect(function(...)
			print(`  {Label}.{Name} n={select("#", ...)}`)
		end)
	end
	if not Quiet then
		Object.Changed:Connect(function(Property)
			print(`  {Label}.Changed {Property}`)
		end)
	end
	return Object
end
local function Wait(Frames)
	for _ = 1, Frames do
		task.wait()
	end
end
local function Until(Check, Most)
	local Start = Count()
	while not Check() and Count() - Start < Most do
		task.wait()
	end
	return Count() - Start
end
local function State(Tag, A)
	print(`{Tag}: ready {A.IsReady} playing {A.IsPlaying} len {N(A.TimeLength)}`)
end
-- no asset
local A = Watch(Instance.new("AudioPlayer"), "A")
print("defaults", A.IsReady, A.IsPlaying, N(A.TimePosition), N(A.TimeLength), A.PlaybackRegion, A.LoopRegion, A.AutoLoad, A.AutoPlay, N(A.Volume), N(A.PlaybackSpeed))
print("play", P.try(A.Play, A), A.IsPlaying, N(A.TimePosition))
task.wait()
print("stop", P.try(A.Stop, A), A.IsPlaying)
print("cancel", A:Cancel(0), A:Cancel(1))
task.wait()
-- the short asset, parentless then parented
A.Asset = Short
State("asset parentless", A)
Wait(2)
State("parentless later", A)
A.Parent = workspace
State("parented", A)
print("loaded in frames 1..3", Until(function()
	return A.IsReady
end, 10) <= 3)
State("loaded", A)
local Start = Count()
print("play", P.try(A.Play, A), A.IsPlaying, N(A.TimePosition))
Wait(5)
local Read = A.TimePosition
print("advanced 5 frames in 0.06..0.11", Read > 0.06 and Read < 0.11)
local Frames = Until(function()
	return not A.IsPlaying
end, 60)
print("ended within 14..26 frames of the play", Count() - Start >= 14 and Count() - Start <= 26)
State("after end", A)
print("position after end", N(A.TimePosition))
-- Stop keeps the position, Play goes on from it
A:Play()
Wait(6)
A:Stop()
local Held = A.TimePosition
Wait(3)
print("stop keeps", Held > 0, A.TimePosition == Held, A.IsPlaying)
A:Play()
print("play goes on", A.TimePosition == Held)
Wait(2)
print("advanced from it", A.TimePosition > Held)
print("play while playing", P.try(A.Play, A), A.IsPlaying)
A:Stop()
Wait(1)
-- a write past the end while playing ends it at the next frame
A.TimePosition = 0
A:Play()
Wait(1)
local Write = Count()
A.TimePosition = 20
print("past the end", N(A.TimePosition), A.IsPlaying)
Until(function()
	return not A.IsPlaying
end, 10)
print("ended frames after the write", Count() - Write, N(A.TimePosition))
A.TimePosition = -1
print("negative at rest", N(A.TimePosition))
A.TimePosition = 0
Wait(1)
-- the long asset: writes while playing, speed, regions, loops
A.Asset = Long
print("long loaded in frames 1..4", Until(function()
	return A.IsReady
end, 10) <= 4)
State("long", A)
A.TimePosition = 1
A:Play()
Wait(1)
A.TimePosition = 5
print("write while playing reads", N(A.TimePosition))
Wait(1)
print("on from the write", A.TimePosition > 5 and A.TimePosition < 5.1)
A:Stop()
A.TimePosition = 0
A.PlaybackSpeed = 2
A:Play()
local T0 = time()
Wait(30)
print("speed 2 ratio", math.floor(A.TimePosition / (time() - T0) * 10 + 0.5) / 10)
A:Stop()
A.PlaybackSpeed = 1
A.TimePosition = 0
A.PlaybackRegion = NumberRange.new(2, 3)
A:Play()
print("region play reads", N(A.TimePosition))
Wait(1)
print("region next in 2..2.05", A.TimePosition >= 2 and A.TimePosition < 2.05)
Start = Count()
Until(function()
	return not A.IsPlaying
end, 90)
print("region ended in 55..66 frames", Count() - Start >= 55 and Count() - Start <= 66, N(A.TimePosition))
A.PlaybackRegion = NumberRange.new(0, 60000)
A.LoopRegion = NumberRange.new(1, 1.5)
A.Looping = true
A.TimePosition = 1.4
A:Play()
Wait(30)
print("looped into its region", A.IsPlaying, A.TimePosition >= 1 and A.TimePosition < 1.5)
A:Stop()
A.Looping = false
A.LoopRegion = NumberRange.new(0, 60000)
Wait(1)
-- limits
for _, Value in { -1, 0, 0.5, 4, 10, 20, 100, math.huge, 0 / 0 } do
	A.PlaybackSpeed = 1
	A.Volume = 1
	A.PlaybackSpeed = Value
	A.Volume = Value
	print("limits", N(Value), N(A.PlaybackSpeed), N(A.Volume))
end
A.PlaybackSpeed = 1
A.Volume = 1
local Before = A.TimePosition
A.TimePosition = 0 / 0
print("time position nan keeps", A.TimePosition == Before)
Wait(1)
A:Destroy()
Wait(1)
-- the asset's three names (a player of its own: whether a client loads an asset it had a moment before at once varies)
local Named = Instance.new("AudioPlayer")
Named.AssetId = Long
print("names", Named.Asset, Named.AssetId, Named.AudioContent.Uri)
Named.AudioContent = Content.fromUri(Short)
print("names", Named.Asset, Named.AssetId, Named.AudioContent.Uri)
Named.Asset = ""
print("names", Named.Asset == "", Named.AssetId == "", Named.AudioContent.SourceType)
State("empty asset", Named)
Named:Destroy()
-- a new asset while playing
local B = Watch(Instance.new("AudioPlayer"), "B")
B.Asset = Long
B.Parent = workspace
Until(function()
	return B.IsReady
end, 10)
B.TimePosition = 0.5
B:Play()
Wait(1)
B.Asset = Short
State("asset changed while playing", B)
Wait(6)
State("asset changed later", B)
B:Destroy()
Wait(1)
-- AutoLoad off: it loads when played
local C = Watch(Instance.new("AudioPlayer"), "C", true)
C.AutoLoad = false
C.Asset = Short
C.Parent = workspace
Wait(3)
State("autoload off", C)
C:Play()
State("autoload off play", C)
Wait(4)
State("autoload off later", C)
C:Destroy()
-- played out of the DataModel: still until it comes in
local D = Watch(Instance.new("AudioPlayer"), "D", true)
D.Asset = Short
D:Play()
Wait(10)
State("parentless played", D)
print("parentless position", N(D.TimePosition))
D.Parent = workspace
Until(function()
	return D.IsReady
end, 10)
Wait(2)
print("in and moving", D.IsPlaying, D.TimePosition > 0)
D.Parent = nil
State("played then out", D)
D:Destroy()
Wait(1)
-- AutoPlay
local E = Watch(Instance.new("AudioPlayer"), "E", true)
E.AutoPlay = true
E.Asset = Short
State("autoplay out", E)
E.Parent = workspace
State("autoplay in", E)
E:Destroy()
-- a Sound holding the asset loaded
local S = Instance.new("Sound")
S.SoundId = Long
S.Parent = workspace
Until(function()
	return S.IsLoaded
end, 10)
local F = Instance.new("AudioPlayer")
F.Asset = Long
F.Parent = workspace
State("with a Sound holding it", F)
S:Destroy()
F:Destroy()
