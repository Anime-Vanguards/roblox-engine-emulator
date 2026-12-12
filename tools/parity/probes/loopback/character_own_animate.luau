-- parity: loopback place=studio
-- What a server puts into a place's own Animate (StarterCharacterScripts'): an R15 character's gets the default mood, with its
-- Animation, in place of any mood it holds, and ScaleDampeningPercent.
local Players = game:GetService("Players")
--- server
Players.CharacterAutoLoads = false
local Me = P.player()
Me.CanLoadCharacterAppearance = false
local Own = Instance.new("LocalScript")
Own.Name = "Animate"
Own.Disabled = true
Own.Parent = game:GetService("StarterPlayer"):FindFirstChildOfClass("StarterCharacterScripts")
local function Show(What)
	Me:LoadCharacter()
	local Out = {}
	for _, X in Me.Character.Animate:GetDescendants() do
		table.insert(Out, X.Parent.Name .. "." .. X.Name .. " " .. X.ClassName .. (if X:IsA("Animation") then " " .. X.AnimationId else ""))
	end
	print(What .. ": " .. table.concat(Out, "; "))
end
Show("empty")
local Mood = Instance.new("StringValue")
Mood.Name = "mood"
Mood.Parent = Own
Show("an empty mood")
local Animation = Instance.new("Animation")
Animation.Name = "Own"
Animation.AnimationId = "rbxassetid://507766666"
Animation.Parent = Mood
Show("a mood")
Mood.Name = "other"
Show("another value")
P.meet("end")
--- client
P.meet("end")
