-- What a Sound's writes cost against a write that changes nothing (Volume written the value it holds), on a Sound with no asset
-- playing, paused and stopped, in a client and a server: os.clock around 200-20,000 rounds of two writes a sample, the least of
-- 15 samples less an empty loop's. Only comparisons are printed: a server spends about twice a client's on TimePosition and three
-- times on Volume (cost.rs SOUND_TIME_POSITION_WRITE, sound_write, numeric_string). A TimePosition write costs a seek whatever it
-- stores (the value it holds too, without Changed); a PlaybackSpeed write that stores nothing new (the value it holds, 100 held at
-- 20, NaN) costs a quiet write, as a TimePosition of NaN does. (A heard Sound's prices need an asset: src/world/sound_tests.rs.)
P.sync()
local S = Instance.new("Sound")
S.Parent = workspace
local Rounds = {
	empty = function(N)
		local T = os.clock()
		for _ = 1, N do
		end
		return os.clock() - T
	end,
	quiet = function(N)
		local T = os.clock()
		for _ = 1, N do
			S.Volume = 0.5
			S.Volume = 0.5
		end
		return os.clock() - T
	end,
	tp = function(N)
		local T = os.clock()
		for _ = 1, N do
			S.TimePosition = 0.1
			S.TimePosition = 0.2
		end
		return os.clock() - T
	end,
	tpHeld = function(N)
		local T = os.clock()
		for _ = 1, N do
			S.TimePosition = 0.1
			S.TimePosition = 0.1
		end
		return os.clock() - T
	end,
	tpNan = function(N)
		local T = os.clock()
		for _ = 1, N do
			S.TimePosition = 0 / 0
			S.TimePosition = 0 / 0
		end
		return os.clock() - T
	end,
	speed = function(N)
		local T = os.clock()
		for _ = 1, N do
			S.PlaybackSpeed = 1
			S.PlaybackSpeed = 1.25
		end
		return os.clock() - T
	end,
	speedHeld = function(N)
		local T = os.clock()
		for _ = 1, N do
			S.PlaybackSpeed = 1
			S.PlaybackSpeed = 1
		end
		return os.clock() - T
	end,
	speedHigh = function(N)
		local T = os.clock()
		for _ = 1, N do
			S.PlaybackSpeed = 100
			S.PlaybackSpeed = 100
		end
		return os.clock() - T
	end,
	speedNan = function(N)
		local T = os.clock()
		for _ = 1, N do
			S.PlaybackSpeed = 0 / 0
			S.PlaybackSpeed = 0 / 0
		end
		return os.clock() - T
	end,
	volume = function(N)
		local T = os.clock()
		for _ = 1, N do
			S.Volume = 0.5
			S.Volume = 0.6
		end
		return os.clock() - T
	end,
	volumeText = function(N)
		local T = os.clock()
		for _ = 1, N do
			S.Volume = "0.5"
			S.Volume = "0.6"
		end
		return os.clock() - T
	end,
	tpText = function(N)
		local T = os.clock()
		for _ = 1, N do
			S.TimePosition = "0.1"
			S.TimePosition = "0.2"
		end
		return os.clock() - T
	end,
	looped = function(N)
		local T = os.clock()
		for _ = 1, N do
			S.Looped = true
			S.Looped = false
		end
		return os.clock() - T
	end,
	rollOff = function(N)
		local T = os.clock()
		for _ = 1, N do
			S.RollOffMaxDistance = 1000
			S.RollOffMaxDistance = 2000
		end
		return os.clock() - T
	end,
	name = function(N)
		local T = os.clock()
		for _ = 1, N do
			S.Name = "a"
			S.Name = "b"
		end
		return os.clock() - T
	end,
}
-- one write's time: the least of 15 samples of about 2 ms each
local function Time(Name)
	local F = Rounds[Name]
	task.wait()
	local Per = F(100) / 100
	local N = math.clamp(math.floor(0.002 / math.max(Per, 1e-9)), 200, 20000)
	local Best = math.huge
	for _ = 1, 15 do
		task.wait()
		Best = math.min(Best, F(N) / N)
	end
	return Best / 2
end
local function Report(State)
	local Empty = Time("empty")
	local Quiet = Time("quiet") - Empty
	local Price = {}
	for _, Name in { "tp", "tpHeld", "tpNan", "speed", "speedHeld", "speedHigh", "speedNan", "volume", "volumeText", "tpText", "looped", "rollOff", "name" } do
		Price[Name] = Time(Name) - Empty
	end
	S.PlaybackSpeed = 1
	print(State, "Playing", S.Playing, "IsLoaded", S.IsLoaded)
	print(State, "TimePosition write dearer than three quiet writes", Price.tp > 3 * Quiet)
	print(State, "TimePosition written the value it holds dearer than three quiet writes", Price.tpHeld > 3 * Quiet)
	print(State, "TimePosition written NaN under 1.6 quiet writes", Price.tpNan < 1.6 * Quiet)
	print(State, "TimePosition write dearer than a PlaybackSpeed write", Price.tp > Price.speed)
	print(State, "PlaybackSpeed write dearer than 1.5 quiet writes", Price.speed > 1.5 * Quiet)
	print(State, "PlaybackSpeed write cheaper than a TimePosition write of the value it holds", Price.speed < Price.tpHeld)
	print(State, "PlaybackSpeed written the value it holds under 1.6 quiet writes", Price.speedHeld < 1.6 * Quiet)
	print(State, "PlaybackSpeed written 100 again under 1.6 quiet writes", Price.speedHigh < 1.6 * Quiet)
	print(State, "PlaybackSpeed written NaN under 1.6 quiet writes", Price.speedNan < 1.6 * Quiet)
	-- (Volume and Looped cost a client about what a write that changes nothing does and a server about five times it; the roll-off
	-- distances and Name more on either side)
	print(State, "Volume write cheaper than a RollOffMaxDistance write", Price.volume < Price.rollOff)
	print(State, "Volume write cheaper than a Name write", Price.volume < Price.name)
	print(State, "Looped write cheaper than a RollOffMaxDistance write", Price.looped < Price.rollOff)
	print(State, "Volume write dearer than three quiet writes", Price.volume > 3 * Quiet)
	print(State, "TimePosition write dearer than ten quiet writes", Price.tp > 10 * Quiet)
	-- (a numeric string's parse costs more than a number)
	print(State, "TimePosition written as a string dearer than as a number", Price.tpText > Price.tp)
	print(State, "Volume written as a string dearer than as a number", Price.volumeText > Price.volume)
	-- (writes of the values they hold change nothing a script sees)
	local Changed = {}
	local Connection = S.Changed:Connect(function(Name)
		table.insert(Changed, Name)
	end)
	S.TimePosition = 0.3
	task.wait()
	table.clear(Changed)
	S.TimePosition = S.TimePosition
	S.PlaybackSpeed = S.PlaybackSpeed
	task.wait()
	print(State, "written the values they hold, Changed", #Changed, table.concat(Changed, ","), "TimePosition", P.num(S.TimePosition))
	Connection:Disconnect()
end
S:Play()
task.wait()
Report("playing")
S:Pause()
task.wait()
Report("paused")
S:Play()
S:Stop()
task.wait()
Report("stopped")
