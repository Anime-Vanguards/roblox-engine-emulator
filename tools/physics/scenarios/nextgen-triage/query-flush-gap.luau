-- physics: frames=4 context=server tags=triage,touch,query
-- Studio: GetTouchingParts and GetPartsInPart count a pair only when it overlaps; at exact zero gap they report nothing for every shape pair, and an overlap of 0.001 counts.
workspace.Gravity = 0
local run = game:GetService("RunService")
local pairsList = {}
local offs = { -0.01, -0.001, 0, 0.001, 0.01 }
local kinds = {
	{ "cylEnd", Enum.PartType.Cylinder, Enum.PartType.Ball, function(o) return Vector3.new(2 + o, 0, 0) end },
	{ "cylSide", Enum.PartType.Cylinder, Enum.PartType.Ball, function(o) return Vector3.new(0, 2 + o, 0) end },
	{ "box", Enum.PartType.Block, Enum.PartType.Ball, function(o) return Vector3.new(0, 2 + o, 0) end },
	{ "wedgeBottom", Enum.PartType.Wedge, Enum.PartType.Ball, function(o) return Vector3.new(0, -(2 + o), 0) end },
	{ "ball", Enum.PartType.Ball, Enum.PartType.Ball, function(o) return Vector3.new(2 + o, 0, 0) end },
	{ "boxBox", Enum.PartType.Block, Enum.PartType.Block, function(o) return Vector3.new(0, 2 + o, 0) end },
}
for ki, k in kinds do
	for oi, o in offs do
		for vi, mode in { "A", "F" } do
			local base = Vector3.new(ki * 20, 40 + vi * 20, oi * 20)
			local name = k[1] .. "_" .. tostring(o) .. "_" .. mode
			local host = PH.part({ Name = name .. "_host", Shape = k[2], Anchored = true, CanCollide = true, Size = Vector3.one * 2, Position = base })
			local mover = PH.part({ Name = name .. "_ball", Shape = k[3], Anchored = mode == "A", CanCollide = mode == "A", Size = Vector3.one * 2, Position = base + k[4](o) })
			if mode == "F" then mover:SetNetworkOwner(nil) end
			table.insert(pairsList, { name = name, host = host, ball = mover })
		end
	end
end
local function report(tag)
	for _, p in pairsList do
		local inPart = workspace:GetPartsInPart(p.ball)
		local hit = 0
		for _, q in inPart do if q == p.host then hit = 1 end end
		PH.note(tag .. " " .. p.name, #p.ball:GetTouchingParts() .. "/" .. #p.host:GetTouchingParts() .. "/" .. hit)
	end
end
local post = run.PostSimulation:Connect(function() report("post") end)
PH.at(1, function() report("pre1") end)
PH.at(3, function() report("pre3") end)
PH.run()
post:Disconnect()
