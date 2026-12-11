-- SoundService's acoustic simulation switches, read as a game's script finds them in a place that never set them: rbx-dom's
-- database 741 gives them a default its database 700 did not have.
local SoundService = game:GetService("SoundService")
for _, Name in { "DiffractionEnabled", "OcclusionEnabled", "ReverbEnabled", "AcousticSimulationEnabled" } do
	local Ok, Value = pcall(function()
		return SoundService[Name]
	end)
	print(Name, Ok and (typeof(Value) .. " " .. tostring(Value)) or ("error " .. P.err(Value)))
end
