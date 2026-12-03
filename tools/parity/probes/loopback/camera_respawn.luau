-- parity: loopback place=studio
-- A client's camera at a respawn of its own character, after its script left the camera in each CameraType with its subject
-- the old Humanoid, a part or nothing: what CameraType and CameraSubject read once the new character is there.
local Players = game:GetService("Players")
local CASES = {
	{ "Custom", "part" }, { "Custom", "none" }, { "Fixed", "humanoid" }, { "Fixed", "part" }, { "Attach", "humanoid" },
	{ "Watch", "part" }, { "Track", "humanoid" }, { "Follow", "humanoid" }, { "Orbital", "humanoid" }, { "Scriptable", "humanoid" },
}
--- server
Players.CharacterAutoLoads = false
local Me = P.player()
Me.CanLoadCharacterAppearance = false
local Spawn = Instance.new("SpawnLocation")
Spawn.Anchored = true
Spawn.Size = Vector3.new(4, 1, 4)
Spawn.CFrame = CFrame.new(0, 0.5, 0)
Spawn.Duration = 0
Spawn.Parent = workspace
P.meet("ready")
Me:LoadCharacter()
P.meet("loaded")
for Index in CASES do
	P.meet("set " .. Index)
	Me:LoadCharacter()
	P.meet("spawned " .. Index)
end
P.meet("end")
--- client
local Me = P.player()
local Camera = workspace.CurrentCamera
local Pointer = Instance.new("Part")
Pointer.Name = "Pointer"
Pointer.Anchored = true
Pointer.Parent = workspace
local function Name(X)
	if X == nil then
		return "nil"
	elseif X:IsA("Humanoid") then
		return if X.Parent == Me.Character then "the new Humanoid" else "an old Humanoid"
	end
	return X.Name
end
P.meet("ready")
P.meet("loaded")
task.wait(0.2)
print("loaded: " .. Camera.CameraType.Name .. " " .. Name(Camera.CameraSubject))
for Index, Case in CASES do
	local Old = Me.Character
	Camera.CameraType = Enum.CameraType[Case[1]]
	Camera.CameraSubject = if Case[2] == "part" then Pointer elseif Case[2] == "humanoid" then Old:FindFirstChildOfClass("Humanoid") else nil
	task.wait()
	P.meet("set " .. Index)
	P.meet("spawned " .. Index)
	while Me.Character == Old do
		task.wait()
	end
	task.wait(0.2)
	print(Case[1] .. " with " .. Case[2] .. ": " .. Camera.CameraType.Name .. " " .. Name(Camera.CameraSubject))
end
P.meet("end")
