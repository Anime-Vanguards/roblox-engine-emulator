-- physics: frames=60 context=server tags=model,translate,edit,assemblies
-- A falling, spinning welded model is moved 6 studs up with Model:TranslateBy at PH15 and with the deprecated SetPrimaryPartCFrame at PH30.
local V = Vector3.new
local function pair(position)
	local body = PH.part({ Name = "Body", Size = V(2, 2, 2), Position = position, CanCollide = false })
	local tip = PH.part({ Name = "Tip", Size = V(1, 1, 3), Position = position + V(0, 0, 2.5), CanCollide = false })
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = body, tip
	weld.Parent = body
	return body, tip
end
local model = Instance.new("Model")
local body, tip = pair(V(0, 40, 0))
body.Parent, tip.Parent = model, model
model.PrimaryPart = body
model.Parent = workspace
PH.trace(body)
PH.trace(tip)
PH.at(2, function() body.AssemblyAngularVelocity = V(0, 2, 0) end)
PH.at(15, function() model:TranslateBy(V(0, 6, 0)) end)
PH.at(30, function() model:SetPrimaryPartCFrame(body.CFrame * CFrame.new(3, 0, 0)) end)

PH.run()
