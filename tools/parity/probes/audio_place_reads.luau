-- When an AudioEmitter's and an AudioListener's place is read again between two audio steps. Both parts move, then one write
-- follows, and GetAudibilityFor tells which places it uses: the old ones (neither), one of the new ones, or both.
P.sync()
local Count = P.frames()
local Folder = Instance.new("Folder")
Folder.Parent = workspace
local function Holder(Name, X, Parent)
	local Part = Instance.new("Part")
	Part.Anchored = true
	Part.Name = Name
	Part.CFrame = CFrame.new(X, 100, 0)
	Part.Parent = Parent
	return Part
end
local EM, LM = Instance.new("Model"), Instance.new("Model")
EM.Parent, LM.Parent = Folder, Folder
local EP, LP = Holder("EP", 0, EM), Holder("LP", 20, LM)
local E, Li = Instance.new("AudioEmitter"), Instance.new("AudioListener")
E.Parent, Li.Parent = EP, LP
local Pl, Wire = Instance.new("AudioPlayer"), Instance.new("Wire")
Pl.Parent = EP
Wire.SourceInstance, Wire.TargetInstance, Wire.Parent = Pl, E, EP
local Out, Wire2 = Instance.new("AudioDeviceOutput"), Instance.new("Wire")
Out.Parent = Folder
Wire2.SourceInstance, Wire2.TargetInstance, Wire2.Parent = Li, Out, Folder
local Names = { [20] = "neither", [40] = "emitter", [60] = "listener", [80] = "both" }
local function Read()
	local Heard = E:GetAudibilityFor(Li)
	if Heard == 0 then
		return "silent"
	end
	return Names[math.round(4 / Heard)] or P.num(Heard)
end
local function Back(Object)
	return function()
		local Parent = Object.Parent
		Object.Parent = nil
		Object.Parent = Parent
	end
end
local Cases = {
	{ "nothing", function() end },
	{ "listener Name", function() Li.Name = "Ear" end },
	{ "listener Name same", function() Li.Name = "Ear" end },
	{ "listener Archivable", function() Li.Archivable = not Li.Archivable end },
	{ "listener AudioInteractionGroup", function() Li.AudioInteractionGroup = "a" Li.AudioInteractionGroup = "" end },
	{ "listener attribute", function() Li:SetAttribute("A", Count()) end },
	{ "listener tag", function() Li:AddTag("T") end },
	{ "listener SetDistanceAttenuation", function() Li:SetDistanceAttenuation({}) end },
	{ "listener SetAngleAttenuation", function() Li:SetAngleAttenuation({}) end },
	{ "listener child", function() Instance.new("Folder").Parent = Li end },
	{ "listener Parent away and back", function() Li.Parent = Folder Li.Parent = LP end },
	{ "listener Parent nil and back", Back(Li) },
	{ "emitter Name", function() E.Name = "Mouth" end },
	{ "emitter Archivable", function() E.Archivable = not E.Archivable end },
	{ "emitter AudioInteractionGroup", function() E.AudioInteractionGroup = "a" E.AudioInteractionGroup = "" end },
	{ "emitter attribute", function() E:SetAttribute("A", Count()) end },
	{ "emitter DistanceAttenuationMode", function()
		E.DistanceAttenuationMode = Enum.DistanceAttenuationMode.Linear
		E.DistanceAttenuationMode = Enum.DistanceAttenuationMode.Custom
	end },
	{ "emitter DistanceAttenuationBounds", function()
		E.DistanceAttenuationBounds = NumberRange.new(5, 100)
		E.DistanceAttenuationBounds = NumberRange.new(4, 10000)
	end },
	{ "emitter SetDistanceAttenuation", function() E:SetDistanceAttenuation({}) end },
	{ "emitter Parent away and back", function() E.Parent = Folder E.Parent = EP end },
	{ "emitter Parent nil and back", Back(E) },
	{ "listener part nil and back", Back(LP) },
	{ "listener model nil and back", Back(LM) },
	{ "listener model away and back", function() LM.Parent = workspace LM.Parent = Folder end },
	{ "emitter part nil and back", Back(EP) },
	{ "emitter model away and back", function() EM.Parent = workspace EM.Parent = Folder end },
	{ "folder nil and back", Back(Folder) },
	{ "part CFrame alone", function() LP.CFrame = LP.CFrame * CFrame.Angles(0, 1, 0) end },
	{ "part Anchored", function() LP.Anchored = false LP.Anchored = true end },
	{ "wire Name", function() Wire.Name = "Cable" Wire2.Name = "Cable" end },
	{ "wire TargetName", function() Wire2.TargetName = "None" Wire2.TargetName = "Input" end },
	{ "wire Parent nil and back", function() Back(Wire)() Back(Wire2)() end },
	{ "player Volume", function() Pl.Volume = 0.5 end },
	{ "player Parent nil and back", Back(Pl) },
	{ "GetInteractingListeners", function() E:GetInteractingListeners() Li:GetInteractingEmitters() end },
	{ "GetConnectedWires", function() E:GetConnectedWires("Input") Li:GetConnectedWires("Output") end },
}
for _, Case in Cases do
	EP.CFrame, LP.CFrame = CFrame.new(0, 100, 0), CFrame.new(20, 100, 0)
	task.wait()
	task.wait()
	local Before = Read()
	EP.CFrame, LP.CFrame = CFrame.new(-20, 100, 0), CFrame.new(60, 100, 0)
	Case[2]()
	local After = Read()
	task.wait()
	print(Case[1], Before, After, "next", Read())
end
Folder:Destroy()
