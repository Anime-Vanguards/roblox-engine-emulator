-- The argument checks of methods r-engine emulates, as a client makes them before the method does anything: each called with nothing,
-- then parameter by parameter with nil and with a value its type refuses, the parameters before it given what no cast takes and
-- those after it what one does (so a call a client takes shows the earlier parameter's error, and nothing runs), then ordinary
-- valid calls. A server's cells that would pass its player are skipped (r-engine's server run has none).
local Players = game:GetService("Players")
local Server = game:GetService("RunService"):IsServer()
local Player = Players.LocalPlayer or Players:GetPlayers()[1]
local function Nothing() end
local Made = {}
local function Keep(Value)
	if typeof(Value) == "Instance" then
		table.insert(Made, Value)
	end
	return Value
end
local function Special(Name)
	if Name == "AnimationTrack" then
		local Controller = Keep(Instance.new("AnimationController"))
		Controller.Parent = workspace
		local Animator = Instance.new("Animator")
		Animator.Parent = Controller
		local Animation = Instance.new("Animation")
		Animation.AnimationId = "http://www.roblox.com/asset/?id=507766666"
		return Animator:LoadAnimation(Animation)
	elseif Name == "EditableMesh" then
		return game:GetService("AssetService"):CreateEditableMesh()
	elseif Name == "EditableImage" then
		return game:GetService("AssetService"):CreateEditableImage()
	elseif Name == "DataModel" then
		return game
	end
	return nil
end
local function Of(Class)
	if Class == "Player" then
		return Player
	elseif Class == "BasePart" then
		return Keep(Instance.new("Part"))
	elseif Class == "GuiObject" then
		return Keep(Instance.new("Frame"))
	end
	local Ok, Value = pcall(Instance.new, Class)
	return if Ok then Keep(Value) else nil
end
local function Reach(Name)
	local Value = Special(Name)
	if Value then
		return Value
	end
	local Ok
	Ok, Value = pcall(Instance.new, Name)
	if Ok and Value then
		return Keep(Value)
	end
	Ok, Value = pcall(game.GetService, game, Name)
	return if Ok then Value else nil
end
local function Run(Method, Object, Arguments, Count)
	local Result = nil
	local Thread = task.spawn(function()
		local Results = table.pack(pcall(Method, Object, table.unpack(Arguments, 1, Count)))
		if Results[1] then
			local Parts = {}
			for Index = 2, Results.n do
				table.insert(Parts, typeof(Results[Index]))
			end
			Result = "ok(" .. table.concat(Parts, ",") .. ")"
		else
			Result = tostring(Results[2])
		end
	end)
	if Result == nil then
		Result = "yield"
		pcall(task.cancel, Thread)
	end
	return (string.gsub(Result, "\n", "\\n"))
end
local function Class(Owner, Name, Body)
	local Object = Reach(Name)
	if not Object then
		print("unreached " .. Owner)
		return
	end
	Body(function(Method, Params)
		local Function = Object[Method]
		local Out = { Owner .. "." .. Method, "c0: " .. Run(Function, Object, {}, 0) }
		local Count = #Params
		for Index = Count, 1, -1 do
			-- (the parameters before it given what no cast takes, those after it what one takes)
			local Arguments, Skip = {}, false
			for At = 1, Count do
				if At < Index then
					Arguments[At] = Params[At][3]()
				elseif At > Index then
					Arguments[At] = Params[At][2]()
					Skip = Skip or (Server and Params[At][1] == "Player")
				end
			end
			table.insert(Out, `n{Index}: ` .. (if Skip then "skip" else Run(Function, Object, Arguments, Count)))
			Arguments[Index] = Params[Index][3]()
			if Arguments[Index] ~= nil then
				table.insert(Out, `b{Index}: ` .. (if Skip then "skip" else Run(Function, Object, Arguments, Count)))
			end
		end
		print(table.concat(Out, " | "))
	end)
end
Class("AnimationController", "AnimationController", function(Test)
	Test("LoadAnimation", {{"Instance", function() return Of("Animation") end, function() return 5 end}})
end)
Class("AnimationTrack", "AnimationTrack", function(Test)
	Test("AdjustSpeed", {{"float", function() return 1 end, function() return {} end}})
	Test("AdjustWeight", {{"float", function() return 1 end, function() return {} end}, {"float", function() return 1 end, function() return {} end}})
	Test("GetTargetInstance", {{"string", function() return "x" end, function() return nil end}})
	Test("Play", {{"float", function() return 1 end, function() return {} end}, {"float", function() return 1 end, function() return {} end}, {"float", function() return 1 end, function() return {} end}})
	Test("SetTargetInstance", {{"string", function() return "x" end, function() return nil end}, {"Instance", function() return workspace end, function() return 5 end}})
	Test("Stop", {{"float", function() return 1 end, function() return {} end}})
end)
Class("Animator", "Animator", function(Test)
	Test("LoadAnimation", {{"Instance", function() return Of("Animation") end, function() return 5 end}})
end)
Class("AssetService", "AssetService", function(Test)
	Test("CreateEditableImage", {{"ValueTable", function() return {} end, function() return 5 end}})
	Test("CreateEditableMesh", {{"ValueTable", function() return {} end, function() return 5 end}})
	Test("CreateDataModelContentAsync", {{"Content", function() return Content.fromUri("rbxassetid://1") end, function() return 5 end}, {"ValueTable", function() return {} end, function() return 5 end}})
	Test("CreateEditableImageAsync", {{"Content", function() return Content.fromUri("rbxassetid://1") end, function() return 5 end}, {"ValueTable", function() return {} end, function() return 5 end}})
	Test("CreateMeshPartAsync", {{"Content", function() return Content.fromUri("rbxassetid://1") end, function() return 5 end}, {"ValueTable", function() return {} end, function() return 5 end}})
	Test("CreateSurfaceAppearanceAsync", {{"ValueTable", function() return {} end, function() return 5 end}})
end)
Class("AudioPlayer", "AudioPlayer", function(Test)
	Test("Cancel", {{"int64", function() return 1 end, function() return {} end}})
	Test("Play", {{"double", function() return 1 end, function() return {} end}})
	Test("Stop", {{"double", function() return 1 end, function() return {} end}})
end)
Class("BasePart", "Part", function(Test)
	Test("ApplyAngularImpulse", {{"Vector3", function() return Vector3.one end, function() return 5 end}})
	Test("ApplyImpulse", {{"Vector3", function() return Vector3.one end, function() return 5 end}})
	Test("ApplyImpulseAtPosition", {{"Vector3", function() return Vector3.one end, function() return 5 end}, {"Vector3", function() return Vector3.one end, function() return 5 end}})
	Test("CanCollideWith", {{"Instance", function() return Of("BasePart") end, function() return 5 end}})
	Test("Resize", {{"Enum", function() return Enum.NormalId:GetEnumItems()[1] end, function() return "no such item" end}, {"int", function() return 1 end, function() return {} end}})
	Test("resize", {{"Enum", function() return Enum.NormalId:GetEnumItems()[1] end, function() return "no such item" end}, {"int", function() return 1 end, function() return {} end}})
end)
Class("CollectionService", "CollectionService", function(Test)
	Test("AddTag", {{"Instance", function() return workspace end, function() return 5 end}, {"string", function() return "x" end, function() return nil end}})
	Test("GetCollections", {{"Instance", function() return workspace end, function() return 5 end}})
	Test("HasTag", {{"Instance", function() return workspace end, function() return 5 end}, {"string", function() return "x" end, function() return nil end}})
	Test("RemoveTag", {{"Instance", function() return workspace end, function() return 5 end}, {"string", function() return "x" end, function() return nil end}})
end)
Class("ContentProvider", "ContentProvider", function(Test)
	Test("PreloadAsync", {{"ValueArray", function() return {} end, function() return 5 end}, {"WeakFunctionRef", function() return Nothing end, function() return 5 end}})
end)
Class("DataModel", "DataModel", function(Test)
	Test("BindToClose", {{"WeakFunctionRef", function() return Nothing end, function() return 5 end}})
end)
Class("Debris", "Debris", function(Test)
	Test("AddItem", {{"Instance", function() return workspace end, function() return 5 end}, {"double", function() return 1 end, function() return {} end}})
	Test("addItem", {{"Instance", function() return workspace end, function() return 5 end}, {"double", function() return 1 end, function() return {} end}})
end)
Class("EditableImage", "EditableImage", function(Test)
	Test("DrawCircle", {{"Vector2", function() return Vector2.one end, function() return 5 end}, {"int", function() return 1 end, function() return {} end}, {"Color3", function() return Color3.new() end, function() return {} end}, {"float", function() return 1 end, function() return {} end}, {"Enum", function() return Enum.ImageCombineType:GetEnumItems()[1] end, function() return "no such item" end}, {"Enum", function() return Enum.AntiAliasing:GetEnumItems()[1] end, function() return "no such item" end}, {"Enum", function() return Enum.ImageAlphaType:GetEnumItems()[1] end, function() return "no such item" end}})
	Test("DrawImage", {{"Vector2", function() return Vector2.one end, function() return 5 end}, {"Object", function() return Of("EditableImage") end, function() return 5 end}, {"Enum", function() return Enum.ImageCombineType:GetEnumItems()[1] end, function() return "no such item" end}, {"Enum", function() return Enum.ImageAlphaType:GetEnumItems()[1] end, function() return "no such item" end}})
	Test("DrawImageProjected", {{"Object", function() return workspace end, function() return 5 end}, {"ValueTable", function() return {} end, function() return 5 end}, {"ValueTable", function() return {} end, function() return 5 end}})
	Test("DrawImageTransformed", {{"Vector2", function() return Vector2.one end, function() return 5 end}, {"Vector2", function() return Vector2.one end, function() return 5 end}, {"float", function() return 1 end, function() return {} end}, {"Object", function() return Of("EditableImage") end, function() return 5 end}, {"ValueTable", function() return {} end, function() return 5 end}})
	Test("DrawLine", {{"Vector2", function() return Vector2.one end, function() return 5 end}, {"Vector2", function() return Vector2.one end, function() return 5 end}, {"Color3", function() return Color3.new() end, function() return {} end}, {"float", function() return 1 end, function() return {} end}, {"Enum", function() return Enum.ImageCombineType:GetEnumItems()[1] end, function() return "no such item" end}, {"Enum", function() return Enum.AntiAliasing:GetEnumItems()[1] end, function() return "no such item" end}, {"Enum", function() return Enum.ImageAlphaType:GetEnumItems()[1] end, function() return "no such item" end}})
	Test("DrawRectangle", {{"Vector2", function() return Vector2.one end, function() return 5 end}, {"Vector2", function() return Vector2.one end, function() return 5 end}, {"Color3", function() return Color3.new() end, function() return {} end}, {"float", function() return 1 end, function() return {} end}, {"Enum", function() return Enum.ImageCombineType:GetEnumItems()[1] end, function() return "no such item" end}, {"Enum", function() return Enum.ImageAlphaType:GetEnumItems()[1] end, function() return "no such item" end}})
	Test("ReadPixelsBuffer", {{"Vector2", function() return Vector2.one end, function() return 5 end}, {"Vector2", function() return Vector2.one end, function() return 5 end}})
	Test("SampleImageProjected", {{"Object", function() return workspace end, function() return 5 end}, {"Object", function() return Of("EditableImage") end, function() return 5 end}, {"ValueTable", function() return {} end, function() return 5 end}, {"ValueTable", function() return {} end, function() return 5 end}})
	Test("WritePixelsBuffer", {{"Vector2", function() return Vector2.one end, function() return 5 end}, {"Vector2", function() return Vector2.one end, function() return 5 end}, {"Buffer", function() return buffer.create(4) end, function() return 5 end}})
end)
Class("EditableMesh", "EditableMesh", function(Test)
	Test("AddColor", {{"Color3", function() return Color3.new() end, function() return {} end}, {"float", function() return 1 end, function() return {} end}})
	Test("AddNormal", {{"Vector3", function() return Vector3.one end, function() return 5 end}})
	Test("AddTriangle", {{"int64", function() return 1 end, function() return {} end}, {"int64", function() return 1 end, function() return {} end}, {"int64", function() return 1 end, function() return {} end}})
	Test("AddUV", {{"Vector2", function() return Vector2.one end, function() return 5 end}})
	Test("AddVertex", {{"Vector3", function() return Vector3.one end, function() return 5 end}})
	Test("BatchGetValues", {{"ValueArray", function() return {} end, function() return 5 end}})
	Test("BatchSetValues", {{"ValueArray", function() return {} end, function() return 5 end}, {"ValueArray", function() return {} end, function() return 5 end}})
	Test("GetAdjacentFaces", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetAdjacentVertices", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetBoneCFrame", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetBoneIsVirtual", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetBoneName", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetBoneParent", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetColor", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetColorAlpha", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetFaceColors", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetFaceNormals", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetFaceUVs", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetFaceVertices", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetFacesWithAttribute", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetFacesWithColor", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetFacesWithNormal", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetFacesWithUV", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetNormal", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetPosition", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetUV", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetVertexBoneWeights", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetVertexBones", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetVertexColors", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetVertexFaceColor", {{"int64", function() return 1 end, function() return {} end}, {"int64", function() return 1 end, function() return {} end}})
	Test("GetVertexFaceNormal", {{"int64", function() return 1 end, function() return {} end}, {"int64", function() return 1 end, function() return {} end}})
	Test("GetVertexFaceUV", {{"int64", function() return 1 end, function() return {} end}, {"int64", function() return 1 end, function() return {} end}})
	Test("GetVertexFaces", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetVertexNormals", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetVertexUVs", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetVerticesWithAttribute", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetVerticesWithColor", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetVerticesWithNormal", {{"int64", function() return 1 end, function() return {} end}})
	Test("GetVerticesWithUV", {{"int64", function() return 1 end, function() return {} end}})
	Test("RemoveBone", {{"int64", function() return 1 end, function() return {} end}})
	Test("RemoveFace", {{"int64", function() return 1 end, function() return {} end}})
	Test("ResetNormal", {{"int64", function() return 1 end, function() return {} end}})
	Test("SetBoneCFrame", {{"int64", function() return 1 end, function() return {} end}, {"CoordinateFrame", function() return CFrame.identity end, function() return 5 end}})
	Test("SetBoneIsVirtual", {{"int64", function() return 1 end, function() return {} end}, {"bool", function() return true end, function() return {} end}})
	Test("SetBoneName", {{"int64", function() return 1 end, function() return {} end}, {"string", function() return "x" end, function() return nil end}})
	Test("SetBoneParent", {{"int64", function() return 1 end, function() return {} end}, {"int64", function() return 1 end, function() return {} end}})
	Test("SetColor", {{"int64", function() return 1 end, function() return {} end}, {"Color3", function() return Color3.new() end, function() return {} end}})
	Test("SetColorAlpha", {{"int64", function() return 1 end, function() return {} end}, {"float", function() return 1 end, function() return {} end}})
	Test("SetFaceColors", {{"int64", function() return 1 end, function() return {} end}, {"ValueArray", function() return {} end, function() return 5 end}})
	Test("SetFaceNormals", {{"int64", function() return 1 end, function() return {} end}, {"ValueArray", function() return {} end, function() return 5 end}})
	Test("SetFaceUVs", {{"int64", function() return 1 end, function() return {} end}, {"ValueArray", function() return {} end, function() return 5 end}})
	Test("SetFaceVertices", {{"int64", function() return 1 end, function() return {} end}, {"ValueArray", function() return {} end, function() return 5 end}})
	Test("SetFacsBonePose", {{"Enum", function() return Enum.FacsActionUnit:GetEnumItems()[1] end, function() return "no such item" end}, {"int64", function() return 1 end, function() return {} end}, {"CoordinateFrame", function() return CFrame.identity end, function() return 5 end}})
	Test("SetNormal", {{"int64", function() return 1 end, function() return {} end}, {"Vector3", function() return Vector3.one end, function() return 5 end}})
	Test("SetPosition", {{"int64", function() return 1 end, function() return {} end}, {"Vector3", function() return Vector3.one end, function() return 5 end}})
	Test("SetUV", {{"int64", function() return 1 end, function() return {} end}, {"Vector2", function() return Vector2.one end, function() return 5 end}})
	Test("SetVertexBoneWeights", {{"int64", function() return 1 end, function() return {} end}, {"ValueArray", function() return {} end, function() return 5 end}})
	Test("SetVertexBones", {{"int64", function() return 1 end, function() return {} end}, {"ValueArray", function() return {} end, function() return 5 end}})
	Test("SetVertexFaceColor", {{"int64", function() return 1 end, function() return {} end}, {"int64", function() return 1 end, function() return {} end}, {"int64", function() return 1 end, function() return {} end}})
	Test("SetVertexFaceNormal", {{"int64", function() return 1 end, function() return {} end}, {"int64", function() return 1 end, function() return {} end}, {"int64", function() return 1 end, function() return {} end}})
	Test("SetVertexFaceUV", {{"int64", function() return 1 end, function() return {} end}, {"int64", function() return 1 end, function() return {} end}, {"int64", function() return 1 end, function() return {} end}})
end)
Class("EncodingService", "EncodingService", function(Test)
	Test("CompressBuffer", {{"Buffer", function() return buffer.create(4) end, function() return 5 end}, {"Enum", function() return Enum.CompressionAlgorithm:GetEnumItems()[1] end, function() return "no such item" end}, {"int", function() return 1 end, function() return {} end}})
	Test("DecompressBuffer", {{"Buffer", function() return buffer.create(4) end, function() return 5 end}, {"Enum", function() return Enum.CompressionAlgorithm:GetEnumItems()[1] end, function() return "no such item" end}})
	Test("GetDecompressedBufferSize", {{"Buffer", function() return buffer.create(4) end, function() return 5 end}, {"Enum", function() return Enum.CompressionAlgorithm:GetEnumItems()[1] end, function() return "no such item" end}})
end)
Class("GeneratedFolder", "GeneratedFolder", function(Test)
	Test("SetPrimaryPart", {{"Instance", function() return Of("BasePart") end, function() return 5 end}})
end)
Class("HttpService", "HttpService", function(Test)
	Test("GenerateGUID", {{"bool", function() return true end, function() return {} end}})
	Test("JSONEncode", {{"Variant", function() return 1 end, function() return nil end}})
end)
Class("Humanoid", "Humanoid", function(Test)
	Test("LoadAnimation", {{"Instance", function() return Of("Animation") end, function() return 5 end}})
	Test("loadAnimation", {{"Instance", function() return Of("Animation") end, function() return 5 end}})
end)
Class("InsertService", "InsertService", function(Test)
	Test("CreateMeshPartAsync", {{"ContentId", function() return "rbxassetid://1" end, function() return 5 end}, {"Enum", function() return Enum.CollisionFidelity:GetEnumItems()[1] end, function() return "no such item" end}, {"Enum", function() return Enum.RenderFidelity:GetEnumItems()[1] end, function() return "no such item" end}})
end)
Class("Instance", "Folder", function(Test)
	Test("FindFirstChild", {{"string", function() return "x" end, function() return nil end}, {"bool", function() return true end, function() return {} end}})
	Test("FindFirstChildWhichIsA", {{"string", function() return "x" end, function() return nil end}, {"bool", function() return true end, function() return {} end}})
	Test("findFirstChild", {{"string", function() return "x" end, function() return nil end}, {"bool", function() return true end, function() return {} end}})
end)
Class("Lighting", "Lighting", function(Test)
	Test("SetMinutesAfterMidnight", {{"double", function() return 1 end, function() return {} end}})
	Test("setMinutesAfterMidnight", {{"double", function() return 1 end, function() return {} end}})
end)
Class("LogService", "LogService", function(Test)
	Test("GetLogger", {{"string", function() return "x" end, function() return nil end}})
end)
Class("MeshPart", "MeshPart", function(Test)
	Test("ApplyMesh", {{"Instance", function() return workspace end, function() return 5 end}})
end)
Class("Model", "Model", function(Test)
	Test("MoveTo", {{"Vector3", function() return Vector3.one end, function() return 5 end}})
	Test("ScaleTo", {{"float", function() return 1 end, function() return {} end}})
	Test("TranslateBy", {{"Vector3", function() return Vector3.one end, function() return 5 end}})
	Test("move", {{"Vector3", function() return Vector3.one end, function() return 5 end}})
	Test("moveTo", {{"Vector3", function() return Vector3.one end, function() return 5 end}})
end)
Class("ParticleEmitter", "ParticleEmitter", function(Test)
	Test("Emit", {{"int", function() return 1 end, function() return {} end}})
end)
Class("Path2D", "Path2D", function(Test)
	Test("GetControlPoint", {{"int", function() return 1 end, function() return {} end}})
	Test("GetPositionOnCurve", {{"float", function() return 1 end, function() return {} end}})
	Test("GetPositionOnCurveArcLength", {{"float", function() return 1 end, function() return {} end}})
	Test("GetTangentOnCurve", {{"float", function() return 1 end, function() return {} end}})
	Test("GetTangentOnCurveArcLength", {{"float", function() return 1 end, function() return {} end}})
	Test("InsertControlPoint", {{"int", function() return 1 end, function() return {} end}, {"Path2DControlPoint", function() return Path2DControlPoint.new() end, function() return 5 end}})
	Test("RemoveControlPoint", {{"int", function() return 1 end, function() return {} end}})
	Test("UpdateControlPoint", {{"int", function() return 1 end, function() return {} end}, {"Path2DControlPoint", function() return Path2DControlPoint.new() end, function() return 5 end}})
end)
Class("PhysicsService", "PhysicsService", function(Test)
	Test("CollisionGroupContainsPart", {{"string", function() return "x" end, function() return nil end}, {"Instance", function() return Of("BasePart") end, function() return 5 end}})
end)
Class("Players", "Players", function(Test)
	Test("GetPlayerFromCharacter", {{"Instance", function() return Of("Model") end, function() return 5 end}})
	Test("playerFromCharacter", {{"Instance", function() return Of("Model") end, function() return 5 end}})
end)
Class("RemoteEvent", "RemoteEvent", function(Test)
	Test("FireClient", {{"Player", function() return Of("Player") end, function() return 5 end}, {"Tuple", function() return 1 end, function() return nil end}})
end)
Class("RemoteFunction", "RemoteFunction", function(Test)
	Test("InvokeClient", {{"Player", function() return Of("Player") end, function() return 5 end}, {"Tuple", function() return 1 end, function() return nil end}})
end)
Class("RunService", "RunService", function(Test)
	Test("BindToAnimation", {{"WeakFunctionRef", function() return Nothing end, function() return 5 end}, {"Enum", function() return Enum.StepFrequency:GetEnumItems()[1] end, function() return "no such item" end}, {"int", function() return 1 end, function() return {} end}})
	Test("BindToAnimationParallel", {{"WeakFunctionRef", function() return Nothing end, function() return 5 end}, {"Enum", function() return Enum.StepFrequency:GetEnumItems()[1] end, function() return "no such item" end}, {"int", function() return 1 end, function() return {} end}})
	Test("BindToRenderStep", {{"string", function() return "x" end, function() return nil end}, {"int", function() return 1 end, function() return {} end}, {"WeakFunctionRef", function() return Nothing end, function() return 5 end}})
	Test("BindToSimulation", {{"WeakFunctionRef", function() return Nothing end, function() return 5 end}, {"Enum", function() return Enum.StepFrequency:GetEnumItems()[1] end, function() return "no such item" end}, {"int", function() return 1 end, function() return {} end}})
	Test("BindToSimulationParallel", {{"WeakFunctionRef", function() return Nothing end, function() return 5 end}, {"Enum", function() return Enum.StepFrequency:GetEnumItems()[1] end, function() return "no such item" end}, {"int", function() return 1 end, function() return {} end}})
end)
Class("SoundService", "SoundService", function(Test)
	Test("PlayLocalSound", {{"Instance", function() return workspace end, function() return 5 end}})
end)
Class("TextService", "TextService", function(Test)
	Test("GetTextSize", {{"string", function() return "x" end, function() return nil end}, {"int", function() return 1 end, function() return {} end}, {"Enum", function() return Enum.Font:GetEnumItems()[1] end, function() return "no such item" end}, {"Vector2", function() return Vector2.one end, function() return 5 end}})
end)
Class("TweenService", "TweenService", function(Test)
	Test("GetValue", {{"float", function() return 1 end, function() return {} end}, {"Enum", function() return Enum.EasingStyle:GetEnumItems()[1] end, function() return "no such item" end}, {"Enum", function() return Enum.EasingDirection:GetEnumItems()[1] end, function() return "no such item" end}})
	Test("SmoothDamp", {{"Variant", function() return 1 end, function() return nil end}, {"Variant", function() return 1 end, function() return nil end}, {"Variant", function() return 1 end, function() return nil end}, {"float", function() return 1 end, function() return {} end}, {"float", function() return 1 end, function() return {} end}, {"float", function() return 1 end, function() return {} end}})
end)
Class("UnreliableRemoteEvent", "UnreliableRemoteEvent", function(Test)
	Test("FireClient", {{"Player", function() return Of("Player") end, function() return 5 end}, {"Tuple", function() return 1 end, function() return nil end}})
end)
Class("WireframeHandleAdornment", "WireframeHandleAdornment", function(Test)
	Test("AddText", {{"Vector3", function() return Vector3.one end, function() return 5 end}, {"string", function() return "x" end, function() return nil end}, {"int", function() return 1 end, function() return {} end}})
end)
-- Ordinary valid calls, one or more for each kind of parameter the checks above refuse: what they answer
local Track = Special("AnimationTrack")
local Part = Keep(Instance.new("Part"))
local Model = Keep(Instance.new("Model"))
local Tweens = game:GetService("TweenService")
local function Valid(Name, Function, ...)
	local Arguments = table.pack(...)
	print("valid " .. Name .. ": " .. Run(Function, Arguments[1], { table.unpack(Arguments, 2, Arguments.n) }, Arguments.n - 1))
end
Valid("AdjustSpeed float", Track.AdjustSpeed, Track, 2)
Valid("AdjustWeight float float", Track.AdjustWeight, Track, 1, 0.2)
Valid("Stop float", Track.Stop, Track, 0.1)
Valid("AddItem Instance double", game:GetService("Debris").AddItem, game:GetService("Debris"), Keep(Instance.new("Folder")), 10)
Valid("SetMinutesAfterMidnight double", game:GetService("Lighting").SetMinutesAfterMidnight, game:GetService("Lighting"), 840)
Valid("GenerateGUID bool", game:GetService("HttpService").GenerateGUID, game:GetService("HttpService"), false)
Valid("FindFirstChild string bool", workspace.FindFirstChild, workspace, "Terrain", true)
Valid("FindFirstChildWhichIsA string bool", workspace.FindFirstChildWhichIsA, workspace, "Terrain", false)
Valid("MoveTo Vector3", Model.MoveTo, Model, Vector3.new(0, 20, 0))
Valid("TranslateBy Vector3", Model.TranslateBy, Model, Vector3.new(1, 0, 0))
Valid("ApplyImpulse Vector3", Part.ApplyImpulse, Part, Vector3.zero)
Valid("Resize NormalId int", Part.Resize, Part, Enum.NormalId.Top, 1)
Valid("GetPlayerFromCharacter Instance", Players.GetPlayerFromCharacter, Players, Model)
Valid("GetPlayerFromCharacter nil", Players.GetPlayerFromCharacter, Players, nil)
Valid("GetValue float EasingStyle EasingDirection", Tweens.GetValue, Tweens, 0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
Valid("GetTextSize string int Font Vector2", game:GetService("TextService").GetTextSize, game:GetService("TextService"), "x", 14, Enum.Font.Arial, Vector2.new(100, 100))
Valid("CollisionGroupContainsPart string Instance", game:GetService("PhysicsService").CollisionGroupContainsPart, game:GetService("PhysicsService"), "Default", Part)
Valid("CanCollideWith Instance", Part.CanCollideWith, Part, Keep(Instance.new("Part")))
Valid("JSONEncode Variant", game:GetService("HttpService").JSONEncode, game:GetService("HttpService"), { 1, 2 })
for _, Value in Made do
	pcall(Value.Destroy, Value)
end
