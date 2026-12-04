-- physics: frames=80 context=server tags=sleep,wake,edit,size,density,cframe,massless
-- Which edits restart the sleep age (CORE-O): twelve 2-stud blocks are born resting exactly on their own anchored pads (no overlap) and would sleep around PH31. Each lane gets one edit, at PH20 (awake) or PH45 (asleep): SizeUp (Size to (2, 2.5, 2), raised 0.25 so the bottom stays on the pad), SizeSame (Size rewritten to its current value), Density (CustomPhysicalProperties density x3), CFrameSame (CFrame rewritten to its current value), Massless (a massless 0.2-stud part welded on), Color (control). Workspace:GetNumAwakeParts is noted every frame from PH18.
local V = Vector3.new
local edits = {
	SizeUp = function(body)
		local c = body.CFrame
		body.Size = V(2, 2.5, 2)
		body.CFrame = c + V(0, 0.25, 0)
	end,
	SizeSame = function(body) body.Size = body.Size end,
	Density = function(body)
		local p = body.CurrentPhysicalProperties
		body.CustomPhysicalProperties = PhysicalProperties.new(p.Density * 3, p.Friction, p.Elasticity, p.FrictionWeight, p.ElasticityWeight)
	end,
	CFrameSame = function(body) body.CFrame = body.CFrame end,
	Massless = function(body)
		local p = PH.part({ Name = body.Name .. "Tag", Size = V(0.2, 0.2, 0.2), CFrame = body.CFrame * CFrame.new(0, 1.1, 0), Massless = true, CanCollide = false })
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = body, p
		w.Parent = p
	end,
	Color = function(body) body.Color = Color3.new(1, 0, 0) end,
}
local x = -66
for _, frame in { 20, 45 } do
	for _, kind in { "SizeUp", "SizeSame", "Density", "CFrameSame", "Massless", "Color" } do
		PH.part({ Name = kind .. frame .. "Pad", Size = V(4, 2, 4), CFrame = CFrame.new(x, -1, 0), Anchored = true })
		local body = PH.part({ Name = kind .. frame, Size = V(2, 2, 2), CFrame = CFrame.new(x, 1, 0) })
		body:SetNetworkOwner(nil)
		PH.trace(body)
		PH.at(frame, function() edits[kind](body) end)
		x += 12
	end
end
for f = 18, 80 do
	PH.at(f, function() PH.note("awake", workspace:GetNumAwakeParts()) end)
end
PH.run()
