-- The movement modes a client's PlayerScripts registers (Roblox's PlayerModule registers the ones its settings menu offers):
-- a game script may clear and register them, and what a call refuses; reading the lists and connecting the Registered events
-- are Roblox's own code's (RobloxScript).
P.sync()
local PlayerScripts = game:GetService("Players").LocalPlayer:WaitForChild("PlayerScripts")
local KINDS = {
	{ "ComputerCameraMovementMode", { "Follow", "Classic", "Follow", "Default", "CameraToggle" } },
	{ "ComputerMovementMode", { "KeyboardMouse", "ClickToMove", "KeyboardMouse" } },
	{ "TouchCameraMovementMode", { "Classic", "Orbital", "Classic" } },
	{ "TouchMovementMode", { "DynamicThumbstick", "Thumbstick", "DynamicThumbstick", "Default" } },
}
for _, Kind in KINDS do
	local Name, Modes = Kind[1], Kind[2]
	local Register = PlayerScripts["Register" .. Name]
	local Event = PlayerScripts[Name .. "Registered"]
	print(Name .. " event " .. typeof(Event) .. " connect " .. P.try(function()
		return Event:Connect(function() end)
	end))
	print(Name .. " list " .. P.try(PlayerScripts["GetRegistered" .. Name .. "s"], PlayerScripts))
	print(Name .. " clear " .. P.try(PlayerScripts["Clear" .. Name .. "s"], PlayerScripts))
	for _, Mode in Modes do
		print(Name .. " register " .. Mode .. " " .. P.try(Register, PlayerScripts, Enum[Name][Mode]))
	end
	print(Name .. " name " .. P.try(Register, PlayerScripts, Modes[1]))
	print(Name .. " number " .. P.try(Register, PlayerScripts, 1))
	print(Name .. " big number " .. P.try(Register, PlayerScripts, 99))
	print(Name .. " other enum " .. P.try(Register, PlayerScripts, Enum.KeyCode.A))
	print(Name .. " table " .. P.try(Register, PlayerScripts, {}))
	print(Name .. " nothing " .. P.try(Register, PlayerScripts))
	print(Name .. " clear with argument " .. P.try(PlayerScripts["Clear" .. Name .. "s"], PlayerScripts, 5))
end
print("made one " .. P.try(function()
	local Made = Instance.new("PlayerScripts")
	Made:RegisterTouchMovementMode(Enum.TouchMovementMode.Thumbstick)
	Made:ClearTouchMovementModes()
	return Made.Name
end))
