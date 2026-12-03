-- Sound.Pitch, PlaybackSpeed's deprecated name (Roblox's RbxCharacterSounds writes it): what each reads after a write of the
-- other, the events either write fires, the values each keeps, a clone, and what a write refuses.
P.sync()
local S = Instance.new("Sound")
local Events = {}
S.Changed:Connect(function(Name)
	table.insert(Events, Name)
end)
local Signals = {}
S:GetPropertyChangedSignal("Pitch"):Connect(function()
	table.insert(Signals, "Pitch")
end)
S:GetPropertyChangedSignal("PlaybackSpeed"):Connect(function()
	table.insert(Signals, "PlaybackSpeed")
end)
local function Read(Label)
	task.wait()
	print(Label .. ": Pitch " .. P.num(S.Pitch) .. " PlaybackSpeed " .. P.num(S.PlaybackSpeed) .. " Changed " .. table.concat(Events, ",") .. " signals " .. table.concat(Signals, ","))
	table.clear(Events)
	table.clear(Signals)
end
Read("new")
S.Pitch = 1.85
Read("Pitch 1.85")
S.PlaybackSpeed = 0.5
Read("PlaybackSpeed 0.5")
S.Pitch = 0.5
Read("Pitch 0.5 again")
S.Pitch = 1.6
S.PlaybackSpeed = 1.6
Read("Pitch then PlaybackSpeed 1.6")
for _, Value in { -1, 0, 0.001, 25, 1000, 1 / 3 } do
	S.Pitch = Value
	Read("Pitch " .. P.num(Value))
end
S.PlaybackSpeed = 1e9
Read("PlaybackSpeed 1e9")
print("clone " .. P.num(S:Clone().Pitch) .. " " .. P.num(S:Clone().PlaybackSpeed))
print("string " .. P.try(function()
	S.Pitch = "2"
	return S.Pitch
end))
print("text " .. P.try(function()
	S.Pitch = "x"
end))
print("nil " .. P.try(function()
	S.Pitch = nil
end))
