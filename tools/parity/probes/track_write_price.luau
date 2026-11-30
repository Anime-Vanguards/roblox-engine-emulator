-- What an AnimationTrack's TimePosition and Priority writes and a FloatCurve's Name cost against a write that changes nothing (a
-- Sound's Volume written what it holds), in a client and a server: os.clock around 200-20,000 rounds of two writes a sample, the
-- least of 15 samples less an empty loop's. Only comparisons are printed (cost.rs measured_write). The track plays Roblox's R15
-- idle by URL, which a capture's offline client never gets and a parity run serves from tools/parity/animations: a track's writes
-- cost the same either way here. A TimePosition write costs what a Priority write does, and one of the time it holds a quiet write.
P.sync()
local Model = Instance.new("Model")
local Root = Instance.new("Part")
Root.Name = "HumanoidRootPart"
Root.Anchored = true
Root.CFrame = CFrame.new(0, 500, 0)
Root.Parent = Model
local Torso = Instance.new("Part")
Torso.Name = "LowerTorso"
Torso.Parent = Model
local Joint = Instance.new("Motor6D")
Joint.Name = "Root"
Joint.Part0, Joint.Part1 = Root, Torso
Joint.Parent = Torso
local Humanoid = Instance.new("Humanoid")
Humanoid.Parent = Model
local Animator = Instance.new("Animator")
Animator.Parent = Humanoid
Model.Parent = workspace
local Animation = Instance.new("Animation")
Animation.AnimationId = "http://www.roblox.com/asset/?id=507766666"
local Track = Animator:LoadAnimation(Animation)
local Holder = Instance.new("Folder")
Holder.Parent = workspace
local Curve = Instance.new("FloatCurve")
Curve.Parent = Holder
local Folder = Instance.new("Folder")
Folder.Parent = Holder
local Sound = Instance.new("Sound")
Sound.Parent = Holder
local Action, Idle = Enum.AnimationPriority.Action, Enum.AnimationPriority.Idle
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
			Sound.Volume = 0.5
			Sound.Volume = 0.5
		end
		return os.clock() - T
	end,
	tp = function(N)
		local T = os.clock()
		for _ = 1, N do
			Track.TimePosition = 0.5
			Track.TimePosition = 1
		end
		return os.clock() - T
	end,
	tpHeld = function(N)
		local T = os.clock()
		for _ = 1, N do
			Track.TimePosition = 0.5
			Track.TimePosition = 0.5
		end
		return os.clock() - T
	end,
	priority = function(N)
		local T = os.clock()
		for _ = 1, N do
			Track.Priority = Action
			Track.Priority = Idle
		end
		return os.clock() - T
	end,
	curveName = function(N)
		local T = os.clock()
		for _ = 1, N do
			Curve.Name = "a"
			Curve.Name = "b"
		end
		return os.clock() - T
	end,
	folderName = function(N)
		local T = os.clock()
		for _ = 1, N do
			Folder.Name = "a"
			Folder.Name = "b"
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
	for _, Name in { "tp", "tpHeld", "priority", "curveName", "folderName" } do
		Price[Name] = Time(Name) - Empty
	end
	print(State, "track TimePosition write within a quarter of a Priority write", math.abs(Price.tp - Price.priority) < 0.25 * Price.priority)
	print(State, "track TimePosition write dearer than eight quiet writes", Price.tp > 8 * Quiet)
	print(State, "track TimePosition written the time it holds under 1.6 quiet writes", Price.tpHeld < 1.6 * Quiet)
	print(State, "FloatCurve Name write under 1.8 Folder Name writes", Price.curveName < 1.8 * Price.folderName)
	print(State, "FloatCurve Name write dearer than three quiet writes", Price.curveName > 3 * Quiet)
	print(State, "FloatCurve Name write dearer than seven quiet writes", Price.curveName > 7 * Quiet)
	-- (NaN changes nothing: the time held reads on)
	Track.TimePosition = 0.5
	Track.TimePosition = 0 / 0
	print(State, "track TimePosition written NaN after 0.5 reads", P.num(Track.TimePosition))
end
Track.Looped = true
Track:Play(0)
task.wait()
Report("playing")
Track:Stop(0)
task.wait()
Report("stopped")
