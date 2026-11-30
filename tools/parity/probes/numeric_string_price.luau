-- What a numeric string written to a number property costs over the number, in a client and a server (cost.rs numeric_string):
-- os.clock around 200-20,000 rounds of two writes a sample, the least of 15 samples less an empty loop's, against a write that
-- changes nothing (a part's Transparency written what it holds). Only comparisons are printed: the extra is 0.02-0.08 us by member.
P.sync()
local Holder = Instance.new("Folder")
Holder.Parent = workspace
local function Part()
	local X = Instance.new("Part")
	X.Anchored = true
	X.Parent = Holder
	return X
end
local Q = Part()
Q.Transparency = 0.1
local A, B, C, D = Part(), Part(), Instance.new("Frame"), Instance.new("TextLabel")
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
			Q.Transparency = 0.1
			Q.Transparency = 0.1
		end
		return os.clock() - T
	end,
	transparency = function(N)
		local T = os.clock()
		for _ = 1, N do
			A.Transparency = 0.1
			A.Transparency = 0.2
		end
		return os.clock() - T
	end,
	transparencyText = function(N)
		local T = os.clock()
		for _ = 1, N do
			A.Transparency = "0.1"
			A.Transparency = "0.2"
		end
		return os.clock() - T
	end,
	reflectance = function(N)
		local T = os.clock()
		for _ = 1, N do
			B.Reflectance = 0.1
			B.Reflectance = 0.2
		end
		return os.clock() - T
	end,
	reflectanceText = function(N)
		local T = os.clock()
		for _ = 1, N do
			B.Reflectance = "0.1"
			B.Reflectance = "0.2"
		end
		return os.clock() - T
	end,
	background = function(N)
		local T = os.clock()
		for _ = 1, N do
			C.BackgroundTransparency = 0.1
			C.BackgroundTransparency = 0.2
		end
		return os.clock() - T
	end,
	backgroundText = function(N)
		local T = os.clock()
		for _ = 1, N do
			C.BackgroundTransparency = "0.1"
			C.BackgroundTransparency = "0.2"
		end
		return os.clock() - T
	end,
	text = function(N)
		local T = os.clock()
		for _ = 1, N do
			D.TextTransparency = 0.1
			D.TextTransparency = 0.2
		end
		return os.clock() - T
	end,
	textText = function(N)
		local T = os.clock()
		for _ = 1, N do
			D.TextTransparency = "0.1"
			D.TextTransparency = "0.2"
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
local Empty = Time("empty")
local Quiet = Time("quiet") - Empty
local Price = {}
for _, Name in { "transparency", "transparencyText", "reflectance", "reflectanceText", "background", "backgroundText", "text", "textText" } do
	Price[Name] = Time(Name) - Empty
end
for _, Pair in { { "Part Transparency", "transparency" }, { "Part Reflectance", "reflectance" }, { "Frame BackgroundTransparency", "background" }, { "TextLabel TextTransparency", "text" } } do
	local Number, Text = Price[Pair[2]], Price[Pair[2] .. "Text"]
	print(Pair[1], "written as a string dearer than as a number by half a quiet write", Text - Number > 0.5 * Quiet)
end
