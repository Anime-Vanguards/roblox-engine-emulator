-- What a SoundGroup's and a Sound's Volume read after a write: held to 0..10 (a tap of a client's mix heard each at that gain:
-- a group written -1 silent, one written 20 at 10), a float32, and what Changed says. No asset: nothing is heard.
P.sync()
local SoundService = game:GetService("SoundService")
local Group = Instance.new("SoundGroup")
Group.Parent = SoundService
local Sound = Instance.new("Sound")
Sound.Parent = workspace
print("defaults", P.nums(Group.Volume, Sound.Volume))
local Changes = {}
Group.Changed:Connect(function(Name)
	if Name == "Volume" then
		table.insert(Changes, "group " .. P.num(Group.Volume))
	end
end)
Sound.Changed:Connect(function(Name)
	if Name == "Volume" then
		table.insert(Changes, "sound " .. P.num(Sound.Volume))
	end
end)
for _, Value in table.clone({ -1, 0, 0.3, 1, 2.5, 10, 10.5, 20, 1e9, -0.001, 0.1234567, -0 }) do
	local GroupOk = pcall(function()
		Group.Volume = Value
	end)
	local SoundOk = pcall(function()
		Sound.Volume = Value
	end)
	task.wait()
	print("wrote", P.num(Value), "group", GroupOk, P.num(Group.Volume), "sound", SoundOk, P.num(Sound.Volume), "|", table.concat(Changes, ","))
	table.clear(Changes)
end
local Nan = 0 / 0
local Inf = math.huge
for _, Value in { Nan, Inf, -Inf } do
	Group.Volume = 0.5
	Sound.Volume = 0.5
	task.wait()
	table.clear(Changes)
	local GroupOk = pcall(function()
		Group.Volume = Value
	end)
	local SoundOk = pcall(function()
		Sound.Volume = Value
	end)
	task.wait()
	print("wrote", P.num(Value), "group", GroupOk, P.num(Group.Volume), "sound", SoundOk, P.num(Sound.Volume), "|", table.concat(Changes, ","))
	table.clear(Changes)
end
-- the SoundGroup property takes a SoundGroup or nil
local Ok, Problem = pcall(function()
	(Sound :: any).SoundGroup = workspace
end)
print("SoundGroup = Workspace", Ok, Ok and tostring(Sound.SoundGroup) or P.err(Problem))
Sound.SoundGroup = Group
Group:Destroy()
print("after the group's Destroy", tostring(Sound.SoundGroup), tostring(Group.Parent))
