-- The audio graph's pins (E15): each class's GetInputPins and GetOutputPins (a new table each call), AudioChannelMixer's and
-- AudioChannelSplitter's at every Layout, GetConnectedWires's argument (a pin of no wire, no pin, nil, other values), a Wire's
-- defaults.
local Classes = {
	"AudioAnalyzer", "AudioChannelMixer", "AudioChannelSplitter", "AudioChorus", "AudioCompressor", "AudioDeviceInput",
	"AudioDeviceOutput", "AudioDistortion", "AudioEcho", "AudioEmitter", "AudioEqualizer", "AudioFader", "AudioFilter",
	"AudioFlanger", "AudioGate", "AudioLimiter", "AudioListener", "AudioPitchShifter", "AudioPlayer", "AudioRecorder",
	"AudioReverb", "AudioSpeechToText", "AudioStreamReader", "AudioStreamWriter", "AudioTextToSpeech", "AudioTremolo",
	"AudioWindSynthesizer", "VideoDisplay", "VideoPlayer",
}
local function List(T)
	if type(T) ~= "table" then
		return typeof(T) .. " " .. tostring(T)
	end
	local Parts = {}
	for Key, Value in T do
		table.insert(Parts, `{tostring(Key)}={typeof(Value)}:{tostring(Value)}`)
	end
	return "{" .. table.concat(Parts, ",") .. "}"
end
local function Call(Object, Name, ...)
	local Args = table.pack(...)
	local Results = table.pack(pcall(function()
		return Object[Name](Object, table.unpack(Args, 1, Args.n))
	end))
	if not Results[1] then
		return "error " .. P.err(Results[2])
	end
	local Parts = {}
	for Index = 2, Results.n do
		table.insert(Parts, List(Results[Index]))
	end
	return `ok({Results.n - 1}) ` .. table.concat(Parts, " ")
end
for _, Name in Classes do
	local Object = Instance.new(Name)
	print(Name, "in", Call(Object, "GetInputPins"), "out", Call(Object, "GetOutputPins"), "same", Object:GetInputPins() == Object:GetInputPins())
	print(Name, "wires", Call(Object, "GetConnectedWires", "Input"), Call(Object, "GetConnectedWires", "Output"), Call(Object, "GetConnectedWires", "Bogus"))
end
local Fader = Instance.new("AudioFader")
print("wires arg none", Call(Fader, "GetConnectedWires"))
for _, Case in { { "nil", nil }, { "number", 5 }, { "empty", "" }, { "lower", "input" }, { "table", {} }, { "instance", Fader } } do
	print("wires arg", Case[1], Call(Fader, "GetConnectedWires", Case[2]))
end
print("inputs extra", Call(Fader, "GetInputPins", 1, 2))
for _, Name in { "AudioChannelMixer", "AudioChannelSplitter" } do
	for _, Layout in Enum.AudioChannelLayout:GetEnumItems() do
		local Object = Instance.new(Name)
		Object.Layout = Layout
		print(Name, Layout.Name, "in", Call(Object, "GetInputPins"), "out", Call(Object, "GetOutputPins"))
	end
end
local Wire = Instance.new("Wire")
print("wire", Wire.Connected, Wire.SourceInstance, Wire.TargetInstance, Wire.SourceName, Wire.TargetName)
