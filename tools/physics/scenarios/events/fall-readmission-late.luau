-- physics: frames=66 context=server tags=fallen,limits,assembly studio-version=0.747
workspace.Gravity = 0
game:GetService("Players").CharacterAutoLoads = false
local plane = workspace.FallenPartsDestroyHeight
local store = game:GetService("ReplicatedStorage")
local kept = Instance.new("Model")
kept.Name, kept.Parent = "Kept", workspace
PH.part({ Name="Anchor", Anchored=true, Position=Vector3.new(0,128,0) }, kept)
local rows = {}
for _, tick in { 9, 62 } do
	for _, name in { "Inherited", "Owner", "Rewritten", "Workspace", "Small", "Horizontal", "Stored", "Fresh" } do
		local x = (#rows + 1) * 32
		local par = if name == "Stored" or name == "Fresh" then store else kept
		local body = PH.part({ Name = name .. tick, CanCollide = false, Size = Vector3.new(1, if name == "Small" then 1 else 6, 1),
			Position = Vector3.new(x, plane + 2, 0) }, par)
		if par == kept then body:SetNetworkOwner(nil) end
		table.insert(rows, { body = body, name = name, tick = tick, x = x })
	end
end
PH.at(3, function()
	for _, r in rows do
		if r.body.Parent == kept then r.body.AssemblyLinearVelocity = -Vector3.yAxis * 60 end
	end
end)
local function note(r, stage)
	local p = r.body
	PH.note(p.Name .. "-" .. stage, string.format("%s %.9g %.9g %.9g %.9g",
		if p.Parent then p.Parent.Name else "-", p.Position.X - r.x, p.Position.Y - plane,
		p.AssemblyLinearVelocity.X, p.AssemblyLinearVelocity.Y))
end
for _, tick in {9, 62} do
	PH.at(tick, function()
		for _, r in rows do
			if r.tick == tick then
				note(r, "before")
				if r.name == "Fresh" then r.body = r.body:Clone() end
				local p = r.body
				p.Position = Vector3.new(r.x, plane + 10, 0)
				p.Parent = if r.name == "Workspace" then workspace else kept
				if r.name == "Owner" then p:SetNetworkOwner(nil) end
				if r.name == "Horizontal" then p.AssemblyLinearVelocity = Vector3.xAxis * 60
				elseif r.name == "Rewritten" or r.name == "Stored" or r.name == "Fresh" then
					p.AssemblyLinearVelocity = -Vector3.yAxis * 60
				end
				note(r, "inline")
			end
		end
	end)
end
local post = game:GetService("RunService").PostSimulation:Connect(function()
	for _, r in rows do if PH.frame() == r.tick or PH.frame() == r.tick + 1 then note(r, "post") end end
end)
PH.trace(PH.part({ Name = "Reference", Position = Vector3.new(640, 180, 0) }))
PH.run()
post:Disconnect()
