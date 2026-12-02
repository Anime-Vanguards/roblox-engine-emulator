-- The audio graph's attenuation (E15): AudioEmitter's and AudioListener's curves (defaults, what Set keeps and refuses, no
-- Changed), then GetAudibilityFor as emitters and listeners move (read at each frame's audio step), every distance law and
-- bounds, the curves' interpolation and precision, angles, interaction groups, where an emitter is, GetInteracting*.
P.sync()
local function Show(T)
	if type(T) ~= "table" then
		return typeof(T) .. " " .. tostring(T)
	end
	local Keys = {}
	for Key in T do
		table.insert(Keys, Key)
	end
	table.sort(Keys, function(X, Y)
		if type(X) == type(Y) and (type(X) == "number" or type(X) == "string") then
			return X < Y
		end
		return type(X) < type(Y)
	end)
	local Parts = {}
	for _, Key in Keys do
		local Value = T[Key]
		table.insert(Parts, `{if type(Key) == "number" then P.num(Key) else typeof(Key) .. ":" .. tostring(Key)}={if type(Value) == "number" then P.num(Value) else typeof(Value) .. ":" .. tostring(Value)}`)
	end
	return `#{#Keys} {table.concat(Parts, ",")}`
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
		table.insert(Parts, if type(Results[Index]) == "number" then P.num(Results[Index]) else Show(Results[Index]))
	end
	return `ok({Results.n - 1}) ` .. table.concat(Parts, " ")
end
for _, Class in { "AudioEmitter", "AudioListener" } do
	local Object = Instance.new(Class)
	Object.Changed:Connect(function(Property)
		print(`  {Class}.Changed {Property}`)
	end)
	print(Class, "distance default", Call(Object, "GetDistanceAttenuation"))
	print(Class, "angle default", Call(Object, "GetAngleAttenuation"))
	local Cases = {
		{ "simple", { [0] = 1, [10] = 0.5, [20] = 0 } },
		{ "one", { [5] = 0.25 } },
		{ "empty", {} },
		{ "fractional", { [0.5] = 0.75, [1.25] = 0.125 } },
		{ "array", { 1, 0.5, 0 } },
		{ "value>1", { [0] = 2 } },
		{ "value<0", { [0] = -0.5 } },
		{ "key<0", { [-1] = 1 } },
		{ "key huge", { [1e9] = 1 } },
		{ "key inf", { [math.huge] = 1 } },
		{ "key nan", { [0] = 0 / 0 } },
		{ "string key", { a = 1 } },
		{ "numeric string key", { ["5"] = 1 } },
		{ "string value", { [0] = "1" } },
		{ "bool value", { [0] = true } },
		{ "key 180", { [180] = 0.5 } },
		{ "key 181", { [181] = 0.5 } },
		{ "key 360", { [360] = 0.5 } },
		{ "many", (function()
			local T = {}
			for I = 0, 600 do
				T[I] = 1 - I / 600
			end
			return T
		end)() },
	}
	for _, Case in Cases do
		print(Class, "set distance", Case[1], Call(Object, "SetDistanceAttenuation", Case[2]))
		print(Class, "  get", Call(Object, "GetDistanceAttenuation"))
		print(Class, "set angle", Case[1], Call(Object, "SetAngleAttenuation", Case[2]))
		print(Class, "  get", Call(Object, "GetAngleAttenuation"))
	end
	print(Class, "set nil", Call(Object, "SetDistanceAttenuation", nil), Call(Object, "SetAngleAttenuation", nil))
	print(Class, "set number", Call(Object, "SetDistanceAttenuation", 5))
	print(Class, "set none", Call(Object, "SetDistanceAttenuation"))
	print(Class, "get twice same", Object:GetDistanceAttenuation() == Object:GetDistanceAttenuation())
	local Got = Object:GetDistanceAttenuation()
	Got[99] = 0.1
	print(Class, "get is a copy", Call(Object, "GetDistanceAttenuation"))
	if Class == "AudioEmitter" then
		print(Class, "bounds/mode", Object.DistanceAttenuationBounds, Object.DistanceAttenuationMode)
	end
	print(Class, "world cframe parentless", Call(Object, "GetWorldCFrame"))
	task.wait()
	print(Class, "after wait")
end
P.sync()
local Count = P.frames()
local function N(X)
	return P.num(X)
end
local Folder = Instance.new("Folder")
Folder.Parent = workspace
local function Holder(Name, Position)
	local Part = Instance.new("Part")
	Part.Anchored = true
	Part.Name = Name
	Part.CFrame = CFrame.new(Position)
	Part.Parent = Folder
	return Part
end
local EP = Holder("EP", Vector3.new(0, 100, 0))
local LP = Holder("LP", Vector3.new(10, 100, 0))
local E = Instance.new("AudioEmitter")
E.Parent = EP
local Li = Instance.new("AudioListener")
Li.Parent = LP
local function Aud(Tag)
	print(`[{Count()}] {Tag}`, N(E:GetAudibilityFor(Li)), N(Li:GetAudibilityFor(E)))
end
Aud("start 10")
LP.CFrame = CFrame.new(20, 100, 0)
Aud("moved to 20, same frame")
task.wait()
Aud("next frame")
task.wait()
Aud("two frames")
-- a write in a Heartbeat handler, read in the next Heartbeat
local RunService = game:GetService("RunService")
local Phase = {}
local Conn1 = RunService.Stepped:Connect(function()
	table.insert(Phase, `stepped {N(E:GetAudibilityFor(Li))}`)
end)
local Conn2 = RunService.Heartbeat:Connect(function()
	table.insert(Phase, `heartbeat {N(E:GetAudibilityFor(Li))}`)
end)
local Conn3 = RunService.RenderStepped and pcall(function()
	return RunService.RenderStepped:Connect(function()
		table.insert(Phase, `render {N(E:GetAudibilityFor(Li))}`)
	end)
end)
LP.CFrame = CFrame.new(40, 100, 0)
table.insert(Phase, `write 40 {N(E:GetAudibilityFor(Li))}`)
task.wait()
task.wait()
Conn1:Disconnect()
Conn2:Disconnect()
print("phases", table.concat(Phase, " | "))
-- moving the emitter's part / the parts' parents
EP.CFrame = CFrame.new(0, 100, 30)
task.wait()
Aud("emitter part moved")
EP.Position = Vector3.new(0, 100, 0)
task.wait()
Aud("emitter part back by Position")
-- the listener's own curve
LP.CFrame = CFrame.new(10, 100, 0)
task.wait()
Aud("back at 10")
Li:SetDistanceAttenuation({ [0] = 1, [20] = 0 })
Aud("listener curve 1..0 over 20")
E:SetDistanceAttenuation({ [0] = 1, [40] = 0 })
Aud("both curves")
Li:SetDistanceAttenuation({})
Aud("emitter curve only")
E:SetDistanceAttenuation({})
E.DistanceAttenuationMode = Enum.DistanceAttenuationMode.Linear
Li:SetDistanceAttenuation({ [0] = 1, [20] = 0 })
Aud("emitter linear, listener curve")
E.DistanceAttenuationMode = Enum.DistanceAttenuationMode.Custom
Li:SetDistanceAttenuation({})
-- curve points: between keys, past the last, before the first
for _, Curve in {
	{ [0] = 1, [20] = 0 },
	{ [5] = 1, [20] = 0 },
	{ [12] = 1, [20] = 0.5 },
	{ [0] = 0.5, [5] = 0.25 },
	{ [10] = 0.3 },
	{ [9.99] = 0.3, [10.01] = 0.9 },
} do
	E:SetDistanceAttenuation(Curve)
	local Keys = {}
	for Key, Value in Curve do
		table.insert(Keys, `{Key}:{Value}`)
	end
	Aud(`emitter curve {table.concat(Keys, ",")}`)
end
E:SetDistanceAttenuation({})
-- angles in between
E:SetAngleAttenuation({ [0] = 1, [180] = 0 })
Aud("angle 1..0 over 180, listener at 90 deg")
E:SetAngleAttenuation({ [90] = 0.3 })
Aud("angle one point")
E:SetAngleAttenuation({})
Li:SetAngleAttenuation({ [0] = 1, [180] = 0 })
Aud("listener angle 1..0, emitter at 90")
Li:SetAngleAttenuation({})
-- the inverse law near and past the bounds
for _, D in { 0, 2, 4, 6, 9999, 10000, 10001 } do
	LP.CFrame = CFrame.new(D, 100, 0)
	task.wait()
	Aud(`inverse d={D}`)
end
E.DistanceAttenuationMode = Enum.DistanceAttenuationMode.InverseTapered
for _, D in { 2, 4, 100, 5000, 9000, 9999, 10001 } do
	LP.CFrame = CFrame.new(D, 100, 0)
	task.wait()
	Aud(`inversetapered d={D}`)
end
E.DistanceAttenuationMode = Enum.DistanceAttenuationMode.Custom
E.DistanceAttenuationBounds = NumberRange.new(0, 0)
LP.CFrame = CFrame.new(10, 100, 0)
task.wait()
Aud("bounds 0..0 custom")
for _, Mode in { "Inverse", "Linear" } do
	E.DistanceAttenuationMode = Enum.DistanceAttenuationMode[Mode]
	Aud(`bounds 0..0 {Mode}`)
end
E.DistanceAttenuationMode = Enum.DistanceAttenuationMode.Custom
E.DistanceAttenuationBounds = NumberRange.new(4, 10000)
-- storage: float32 or double, keys landing on one point, the limit
local function Show(T)
	local Keys = {}
	for Key in T do
		table.insert(Keys, Key)
	end
	table.sort(Keys)
	local Parts = {}
	for _, Key in Keys do
		table.insert(Parts, `{N(Key)}={N(T[Key])}`)
	end
	return table.concat(Parts, ",")
end
E:SetDistanceAttenuation({ [0.1] = 0.1, [1 / 3] = 2 / 3 })
print("precision", Show(E:GetDistanceAttenuation()))
E:SetAngleAttenuation({ [0.1] = 0.1, [1 / 3] = 2 / 3 })
print("precision angle", Show(E:GetAngleAttenuation()))
E:SetDistanceAttenuation({ [-1] = 0.2, [-2] = 0.7 })
print("two negatives", Show(E:GetDistanceAttenuation()))
E:SetAngleAttenuation({ [200] = 0.2, [190] = 0.7, [181] = 0.4 })
print("three past 180", Show(E:GetAngleAttenuation()))
for _, Size in { 100, 255, 256, 257, 300, 400, 401, 500, 512, 513 } do
	local T = {}
	for I = 1, Size do
		T[I] = 0.5
	end
	local Okay, Problem = pcall(E.SetDistanceAttenuation, E, T)
	local Okay2 = pcall(E.SetAngleAttenuation, E, T)
	print("size", Size, Okay, Okay2, if Okay then "" else P.err(Problem))
end
-- a curve with a hole: the array part and the hash part
E:SetDistanceAttenuation({ 1, 2, nil, 4, [10.5] = 0.3 })
print("holes", Show(E:GetDistanceAttenuation()))
-- groups
E:SetDistanceAttenuation({})
E:SetAngleAttenuation({})
LP.CFrame = CFrame.new(10, 100, 0)
task.wait()
for _, Groups in { { "a", "a" }, { "a", "b" }, { "a", "" }, { "", "a" }, { "a,b", "b" }, { "A", "a" }, { " a", "a" } } do
	E.AudioInteractionGroup = Groups[1]
	Li.AudioInteractionGroup = Groups[2]
	print(`group '{Groups[1]}' '{Groups[2]}'`, N(E:GetAudibilityFor(Li)), #E:GetInteractingListeners(), #Li:GetInteractingEmitters())
end
E.AudioInteractionGroup = ""
Li.AudioInteractionGroup = ""
-- the emitter out of the DataModel, in a parentless part
local Loose = Instance.new("Part")
Loose.CFrame = CFrame.new(5, 100, 0)
E.Parent = Loose
print("emitter in a parentless part", N(E:GetAudibilityFor(Li)), #Li:GetInteractingEmitters())
E.Parent = EP
print("emitter back", N(E:GetAudibilityFor(Li)), #Li:GetInteractingEmitters())
-- PositionType Instance
local Spot = Holder("Spot", Vector3.new(0, 100, 30))
E.PositionType = Enum.EmitterPositionType.Instance
E.PositionInstance = Spot
task.wait()
print("instance spot next frame", N(E:GetAudibilityFor(Li)))
E.PositionInstance = nil
task.wait()
print("instance nil next frame", N(E:GetAudibilityFor(Li)))
E.PositionType = Enum.EmitterPositionType.Parent
task.wait()
print("parent type next frame", N(E:GetAudibilityFor(Li)))
-- emitters wired or not: audibility needs no wire
local Pl = Instance.new("AudioPlayer")
Pl.Parent = EP
local Wire = Instance.new("Wire")
Wire.SourceInstance = Pl
Wire.TargetInstance = E
Wire.Parent = EP
task.wait()
print("wired emitter", N(E:GetAudibilityFor(Li)), Wire.Connected)
-- listener out of the DataModel
Li.Parent = nil
print("listener out", N(E:GetAudibilityFor(Li)), #E:GetInteractingListeners())
Li.Parent = LP
print("listener back", N(E:GetAudibilityFor(Li)), #E:GetInteractingListeners())
Folder:Destroy()
