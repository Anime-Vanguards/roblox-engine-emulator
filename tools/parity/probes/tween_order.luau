-- The order TweenService steps its tweens in, and so the order of a step's Changed and Completed events: a list stepped from
-- its end, Play() putting a tween last (out of its place first, the list's last taking that place), a step taking a tween out
-- where it reaches it cancelled or completes it (the list's last taking its place), a paused one kept in its place, a tween that
-- loses its last property to another's Play() taken out at that Play() and cancelled at the next step's start. Each tween's
-- value logs its name when it changes ("+" Completed, "x" Cancelled); a sentinel tween played first steps last, so its Changed
-- counts the steps and its Wait() waits for them, whatever the frames' cadence. Then CFrame tweens against CFrame:Lerp.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Folder = Instance.new("Folder")
Folder.Name = "TweenOrder"
Folder.Parent = workspace
local Steps = 0
local Sentinel = Instance.new("NumberValue")
Sentinel.Parent = Folder
Sentinel.Changed:Connect(function()
	Steps += 1
end)
-- (direction In: Out eases 1 - (1 - t) in float32, which moves a long tween only every few steps)
local Clock = TweenService:Create(Sentinel, TweenInfo.new(1e4, Enum.EasingStyle.Linear, Enum.EasingDirection.In), { Value = 1e9 })
Clock:Play()
local function Frames(N)
	for _ = 1, N do
		Sentinel.Changed:Wait()
	end
end
local Log = {}
local Tweens = {}
local Values = {}
local function Note(Text)
	table.insert(Log, { Steps, Text })
end
local function Make(Name, Time, Info)
	local Value = Values[Name]
	if not Value then
		Value = Instance.new("NumberValue")
		Value.Name = Name
		Value.Parent = Folder
		Value.Changed:Connect(function()
			Note(Name)
		end)
		Values[Name] = Value
	end
	local Tween = TweenService:Create(Value, Info or TweenInfo.new(Time, Enum.EasingStyle.Linear), { Value = Value.Value + 1000 })
	Tween.Completed:Connect(function(State)
		Note(if State == Enum.PlaybackState.Cancelled then "x" .. Name else "+" .. Name)
	end)
	table.insert(Tweens, Tween)
	return Tween
end
-- The log since the last call as runs: a run ends at a step's end or where a name repeats; identical runs in a row fold
local function Take()
	local Runs = {}
	local Current, Seen, CurrentStep = {}, {}, nil
	local function Close()
		if #Current > 0 then
			local Text = table.concat(Current)
			if Runs[#Runs] ~= Text then
				table.insert(Runs, Text)
			end
		end
		Current, Seen = {}, {}
	end
	for _, Entry in Log do
		if Entry[1] ~= CurrentStep or Seen[Entry[2]] then
			Close()
			CurrentStep = Entry[1]
		end
		Seen[Entry[2]] = true
		table.insert(Current, Entry[2])
	end
	Close()
	table.clear(Log)
	return table.concat(Runs, " ")
end
local function Reset()
	for _, Tween in Tweens do
		Tween:Cancel()
	end
	table.clear(Tweens)
	Frames(2)
	for _, Value in Values do
		Value:Destroy()
	end
	table.clear(Values)
	Frames(1)
	table.clear(Log)
end
local function Case(Name, Body)
	Reset()
	local Ok, Error = pcall(Body)
	Frames(3)
	print(Name .. " " .. Take() .. (if Ok then "" else " ERROR " .. P.err(Error)))
end
local function Six(Time)
	local T = {}
	for _, Name in { "a", "b", "c", "d", "e", "f" } do
		T[Name] = Make(Name, if type(Time) == "function" then Time(Name) else Time)
	end
	return T
end
local function PlaySix(Time)
	local T = Six(Time)
	for _, Name in { "a", "b", "c", "d", "e", "f" } do
		T[Name]:Play()
	end
	return T
end
-- progress per step of Of's tween against Ref's over N steps (2.0 = stepped twice a step)
local Speeds = {}
local function Speed(Label, Of, Ref, N)
	local A0, B0 = Values[Of].Value, Values[Ref].Value
	Frames(N)
	local A, B = Values[Of].Value - A0, Values[Ref].Value - B0
	Speeds[Label] = if B == 0 then "ref0" else string.format("%.1f", A / B)
end
Frames(2)

Case("play-order", function()
	local T = Six(10)
	for _, Name in { "c", "a", "f", "b", "e", "d" } do
		T[Name]:Play()
	end
end)
Case("two-steps", function()
	local T = Six(10)
	T.a:Play()
	T.b:Play()
	T.c:Play()
	Frames(2)
	T.d:Play()
	T.e:Play()
	T.f:Play()
end)
Case("cancel-b", function()
	local T = PlaySix(10)
	Frames(2)
	T.b:Cancel()
end)
Case("cancel-b-d", function()
	local T = PlaySix(10)
	Frames(2)
	T.b:Cancel()
	T.d:Cancel()
end)
Case("cancel-last-first", function()
	local T = PlaySix(10)
	Frames(2)
	T.f:Cancel()
	T.a:Cancel()
end)
Case("cancel-then-play", function()
	local T = PlaySix(10)
	Frames(2)
	T.b:Cancel()
	Frames(2)
	T.b:Play()
end)
Case("cancel-play-same", function()
	local T = PlaySix(10)
	Frames(2)
	T.c:Cancel()
	T.c:Play()
	Make("r", 10):Play()
	Speed("cancel-play-same", "c", "r", 4)
end)
Case("pause-c", function()
	local T = PlaySix(10)
	Frames(2)
	T.c:Pause()
	Frames(2)
	T.c:Play()
end)
Case("pause-play-same", function()
	local T = PlaySix(10)
	Frames(2)
	T.c:Pause()
	T.c:Play()
	Speed("pause-play-same", "c", "a", 4)
end)
Case("complete-b-e", function()
	PlaySix(function(Name)
		return if Name == "b" or Name == "e" then 0.05 else 10
	end)
	Frames(6)
end)
Case("zero-all", function()
	PlaySix(0)
end)
Case("zero-mixed", function()
	PlaySix(function(Name)
		return if Name == "b" or Name == "d" then 0 else 10
	end)
end)
Case("complete-and-cancel", function()
	local T = Six(function(Name)
		return if Name == "e" then 0 else 10
	end)
	for _, Name in { "a", "b", "c", "d", "f" } do
		T[Name]:Play()
	end
	Frames(2)
	T.e:Play()
	T.b:Cancel()
end)
Case("completed-handler-cancels", function()
	local T = PlaySix(function(Name)
		return if Name == "b" then 0.05 else 10
	end)
	T.b.Completed:Connect(function()
		T.d:Cancel()
		T.a:Pause()
	end)
	Frames(6)
end)
Case("completed-plays", function()
	local T = {}
	for _, Name in { "a", "b", "c", "d", "e" } do
		T[Name] = Make(Name, if Name == "b" then 0.05 else 10)
		T[Name]:Play()
	end
	local F = Make("f", 10)
	T.b.Completed:Connect(function()
		F:Play()
	end)
	Frames(6)
end)
Case("delay-b", function()
	for _, Name in { "a", "b", "c", "d", "e", "f" } do
		Make(Name, 10, if Name == "b" then TweenInfo.new(10, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.05) else nil):Play()
	end
	Frames(6)
end)
Case("cancel-delayed", function()
	for _, Name in { "a", "b", "c", "d", "e", "f" } do
		Make(Name, 10, if Name == "b" then TweenInfo.new(10, Enum.EasingStyle.Linear, Enum.EasingDirection.In, 0, false, 0.5) else nil):Play()
	end
	Frames(2)
	Tweens[2]:Cancel()
end)
Case("override-c", function()
	PlaySix(10)
	Frames(2)
	Make("c", 10):Play()
end)
Case("override-after-new", function()
	PlaySix(10)
	Frames(2)
	Make("g", 10):Play()
	Make("c", 10):Play()
end)
Case("override-two", function()
	PlaySix(10)
	Frames(2)
	Make("e", 10):Play()
	Make("b", 10):Play()
end)
Case("override-paused", function()
	local T = PlaySix(10)
	Frames(2)
	T.c:Pause()
	Frames(2)
	Make("c", 10):Play()
end)
Case("override-cancelled-same", function()
	local T = PlaySix(10)
	Frames(2)
	T.c:Cancel()
	Make("c", 10):Play()
end)
Case("override-then-cancel-old", function()
	local T = PlaySix(10)
	Frames(2)
	Make("c", 10):Play()
	T.c:Cancel()
end)
Case("pause-override-resume-same", function()
	local T = PlaySix(10)
	Frames(2)
	T.c:Pause()
	local C2 = Make("c", 10)
	C2:Play()
	T.c:Play()
	Frames(2)
	Note("s" .. string.sub(T.c.PlaybackState.Name, 1, 2) .. string.sub(C2.PlaybackState.Name, 1, 2))
end)
Case("replay-old-owner", function()
	local T = PlaySix(10)
	Frames(2)
	Make("c", 10):Play()
	T.c:Play()
	Frames(2)
	T.c:Play()
end)
Case("override-completed-owner", function()
	PlaySix(function(Name)
		return if Name == "c" then 0 else 10
	end)
	Frames(3)
	Make("c", 10):Play()
end)
Case("override-partial", function()
	local T = Six(10)
	local Part = Instance.new("Part")
	Part.Anchored = true
	Part.Parent = Folder
	Part:GetPropertyChangedSignal("Transparency"):Connect(function()
		Note("c")
	end)
	local C = TweenService:Create(Part, TweenInfo.new(10, Enum.EasingStyle.Linear), { Transparency = 1, Reflectance = 1 })
	C.Completed:Connect(function(State)
		Note(if State == Enum.PlaybackState.Cancelled then "xc" else "+c")
	end)
	table.insert(Tweens, C)
	T.a:Play()
	T.b:Play()
	C:Play()
	T.d:Play()
	T.e:Play()
	T.f:Play()
	Frames(2)
	local Q = TweenService:Create(Part, TweenInfo.new(10, Enum.EasingStyle.Linear), { Reflectance = 0 })
	table.insert(Tweens, Q)
	Part:GetPropertyChangedSignal("Reflectance"):Connect(function()
		Note("q")
	end)
	Q:Play()
	Frames(2)
	local Z = TweenService:Create(Part, TweenInfo.new(10, Enum.EasingStyle.Linear), { Transparency = 0 })
	table.insert(Tweens, Z)
	Z:Play()
end)
Case("many", function()
	local T = {}
	local Names = {}
	for Index = 1, 20 do
		local Name = string.char(64 + Index)
		table.insert(Names, Name)
		T[Name] = Make(Name, if Index % 3 == 0 then 0.05 else 10)
	end
	for Index = 20, 1, -1 do
		T[Names[Index]]:Play()
	end
	Frames(6)
	T.D:Cancel()
	T.K:Pause()
	Frames(2)
	for _, Name in { "C", "F", "I" } do
		T[Name]:Play()
	end
	T.K:Play()
	Frames(4)
end)
Reset()
local Keys = {}
for Key, Value in Speeds do
	table.insert(Keys, Key .. "=" .. Value)
end
table.sort(Keys)
print("speeds " .. table.concat(Keys, " "))

-- CFrame tweens against CFrame:Lerp at the eased alpha a NumberValue twin (0 to 1, the same TweenInfo, played with it) reads
local Pairs = {
	{ "rot", CFrame.new(), CFrame.new(1, 2, 3) * CFrame.Angles(0.3, 1.2, -0.7) },
	{ "half", CFrame.new(), CFrame.Angles(0, math.pi, 0) },
	{ "move", CFrame.new(5, 0, 0) * CFrame.Angles(0.1, 0.2, 0.3), CFrame.new(-3, 7, 1) * CFrame.Angles(2.9, -1.0, 0.4) },
	{ "tiny", CFrame.new(0, 1, 0), CFrame.new(0, 1, 0) * CFrame.Angles(0, 1e-4, 0) },
	{ "near-half", CFrame.Angles(0.2, 0, 0), CFrame.Angles(0.2, 0, 0) * CFrame.Angles(0, math.pi - 1e-3, 0) },
	{ "far", CFrame.new(1000, -2000, 3000) * CFrame.Angles(-1, 2, 3), CFrame.new(-4000, 5, 6) * CFrame.Angles(3, -2, 1) },
}
for _, Style in { Enum.EasingStyle.Linear, Enum.EasingStyle.Quad, Enum.EasingStyle.Back } do
	local Info = TweenInfo.new(0.2, Style, Enum.EasingDirection.InOut)
	local Rows = {}
	local Twins = {}
	for _, Case in Pairs do
		local Value = Instance.new("CFrameValue")
		Value.Value = Case[2]
		Value.Parent = Folder
		local Twin = Instance.new("NumberValue")
		Twin.Parent = Folder
		table.insert(Twins, { Case[1], Case[2], Case[3], Value, Twin, TweenService:Create(Value, Info, { Value = Case[3] }), TweenService:Create(Twin, Info, { Value = 1 }), 0, 0, 0 })
	end
	for _, Row in Twins do
		Row[6]:Play()
		Row[7]:Play()
	end
	local Connection = Sentinel.Changed:Connect(function()
		for _, Row in Twins do
			local T = Row[5].Value
			if T > 0 and T < 1 then
				local Want = { Row[2]:Lerp(Row[3], T):GetComponents() }
				local Got = { Row[4].Value:GetComponents() }
				local Worst = 0
				for Index = 1, 12 do
					Worst = math.max(Worst, math.abs(Want[Index] - Got[Index]))
				end
				if Worst == 0 then
					Row[8] += 1
				else
					Row[9] += 1
					Row[10] = math.max(Row[10], Worst)
				end
			end
		end
	end)
	Frames(16)
	Connection:Disconnect()
	for _, Row in Twins do
		local Ends = Row[4].Value == Row[2]:Lerp(Row[3], 1)
		table.insert(Rows, Row[1] .. "=" .. (if Row[9] == 0 and Row[8] > 0 then "lerp" elseif Row[8] == 0 and Row[9] == 0 then "none" else "off:" .. string.format("%.1e", Row[10])) .. (if Ends then "" else "/end-off"))
	end
	print("cframe " .. Style.Name .. " " .. table.concat(Rows, " "))
end
Clock:Cancel()
Folder:Destroy()
